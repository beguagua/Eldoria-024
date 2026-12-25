extends Spatial
# Vale das Lanternas - mundo jogável do Eldoria 0.2.4 (Godot 3.5).
# Terreno, caminho, montanhas, árvores/lanternas/cabana/cristais (.glb),
# flores/tufos/pedras instanciados, partículas, NPCs, pet e a quest
# "As Lanternas do Vale": coletar 3 Cristais de Aurora.

const CRYSTAL_POS := [Vector3(6.5, 0, -6), Vector3(-11, 0, -22), Vector3(13, 0, -30)]
const TOTAL_CRYSTALS := 3

var player: KinematicBody
var crystals_collected := 0
var _crystals := []  # {node, taken, base_y}
var _sun: DirectionalLight
var _env: Environment
var _particles := []
var _omni := []  # {light, priority}
var _t := 0.0
var _sfx_pickup: AudioStreamPlayer
var _sfx_victory: AudioStreamPlayer
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_rng.seed = 20241225
	_build_environment()
	_build_ground()
	_build_mountains()
	_build_forest()
	_build_village()
	_build_scatter()
	_build_particles()
	_build_crystals()
	_build_people()
	_build_audio()
	add_child(load("res://scenes/HUD.tscn").instance())
	add_child(load("res://scenes/PauseMenu.tscn").instance())
	NextEvents.connect("quality_changed", self, "_apply_quality")
	_apply_quality(NextQuality.current)
	# progresso salvo (Continuar) ou jogo novo
	if NextSave.continue_game and NextSave.crystals > 0:
		for i in range(min(NextSave.crystals, TOTAL_CRYSTALS)):
			_take_crystal(i, true)
		NextEvents.emit_signal("message_shown", "Bem-vindo de volta ao Vale das Lanternas!")
	else:
		NextEvents.emit_signal("message_shown", "Colete os 3 Cristais de Aurora do vale!")
	NextEvents.emit_signal("crystal_collected", crystals_collected, TOTAL_CRYSTALS)
	print("[Eldoria] Vale das Lanternas pronto. Qualidade: ", NextQuality.current)

# ---------------------------------------------------------------- ambiente
func _build_environment() -> void:
	var sky := ProceduralSky.new()
	sky.sky_top_color = Color(0.14, 0.36, 0.72)
	sky.sky_horizon_color = Color(0.86, 0.9, 0.92)
	sky.sky_curve = 0.09
	sky.ground_bottom_color = Color(0.12, 0.2, 0.14)
	sky.ground_horizon_color = Color(0.62, 0.72, 0.68)
	sky.ground_curve = 0.06
	sky.sun_angle_max = 22.0
	sky.sun_curve = 0.05
	_env = Environment.new()
	_env.background_mode = Environment.BG_SKY
	_env.background_sky = sky  # ProceduralSky ja e um Sky no Godot 3.5
	_env.ambient_light_color = Color(0.62, 0.74, 0.9)
	_env.ambient_light_energy = 0.55
	_env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_env.tonemap_exposure = 1.08
	_env.tonemap_white = 1.1
	_env.glow_enabled = true
	_env.glow_intensity = 0.4
	_env.glow_strength = 0.95
	_env.glow_bloom = 0.08
	_env.fog_enabled = true
	_env.fog_color = Color(0.72, 0.83, 0.91)
	_env.fog_sun_color = Color(1, 0.9, 0.7)
	_env.fog_sun_amount = 0.3
	_env.fog_depth_begin = 48.0
	_env.fog_depth_end = 165.0
	_env.adjustment_enabled = true
	_env.adjustment_brightness = 1.03
	_env.adjustment_contrast = 1.06
	_env.adjustment_saturation = 1.14
	var we := WorldEnvironment.new()
	we.environment = _env
	add_child(we)
	_sun = DirectionalLight.new()
	_sun.light_color = Color(1.0, 0.92, 0.78)
	_sun.light_energy = 1.15
	_sun.shadow_enabled = true
	_sun.directional_shadow_max_distance = 70.0
	_sun.rotation_degrees = Vector3(-52, -38, 0)
	add_child(_sun)
	# luz de preenchimento fria do lado oposto (sem sombra, barata)
	var fill := DirectionalLight.new()
	fill.light_color = Color(0.55, 0.68, 0.95)
	fill.light_energy = 0.28
	fill.rotation_degrees = Vector3(-30, 130, 0)
	add_child(fill)

func _mat_tex(path: String, uv_scale: float, tint := Color(1, 1, 1)) -> SpatialMaterial:
	var m := SpatialMaterial.new()
	m.albedo_texture = load(path)
	m.albedo_color = tint
	m.uv1_scale = Vector3(uv_scale, uv_scale, uv_scale)
	m.roughness = 0.95
	return m

func _mat(color: Color, rough := 0.9, emission := 0.0) -> SpatialMaterial:
	var m := SpatialMaterial.new()
	m.albedo_color = color
	m.roughness = rough
	if emission > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy = emission
	return m

func _mesh(parent: Node, mesh: Mesh, material: Material, pos: Vector3, rot := Vector3.ZERO, scl := Vector3.ONE) -> MeshInstance:
	var mi := MeshInstance.new()
	mi.mesh = mesh
	mi.material_override = material
	mi.translation = pos
	mi.rotation_degrees = rot
	mi.scale = scl
	parent.add_child(mi)
	return mi

func _static_box(pos: Vector3, size: Vector3) -> void:
	var body := StaticBody.new()
	body.translation = pos
	var shape := CollisionShape.new()
	var box := BoxShape.new()
	box.extents = size * 0.5
	shape.shape = box
	body.add_child(shape)
	add_child(body)

func _path_x(z: float) -> float:
	return sin(z * 0.055) * 5.0

func _build_ground() -> void:
	var ground := PlaneMesh.new()
	ground.size = Vector2(170, 170)
	_mesh(self, ground, _mat_tex("res://assets/textures/grass_024.png", 30.0, Color(0.92, 1.0, 0.9)), Vector3(0, 0, -10))
	_static_box(Vector3(0, -0.6, -10), Vector3(170, 1.0, 170))
	# caminho de terra em segmentos seguindo a curva do vale
	var dirt := _mat_tex("res://assets/textures/dirt_path_024.png", 1.6, Color(1.05, 0.98, 0.9))
	var z := 24.0
	while z > -46.0:
		var seg := PlaneMesh.new()
		seg.size = Vector2(3.6, 4.2)
		var x := _path_x(z)
		var dx := _path_x(z - 4.0) - x
		_mesh(self, seg, dirt, Vector3(x, 0.03, z - 2.0), Vector3(0, rad2deg(atan2(dx, -4.0)) + 180.0, 0))
		z -= 3.6
	# praça de pedra ao redor da cabana
	var plaza := CylinderMesh.new()
	plaza.top_radius = 5.2
	plaza.bottom_radius = 5.2
	plaza.height = 0.12
	plaza.radial_segments = 28
	_mesh(self, plaza, _mat_tex("res://assets/textures/stone_024.png", 3.0), Vector3(-9, 0.05, -13))
	# lago pequeno brilhante
	var lake := CylinderMesh.new()
	lake.top_radius = 6.0
	lake.bottom_radius = 6.0
	lake.height = 0.1
	lake.radial_segments = 32
	var water := _mat(Color(0.2, 0.55, 0.85), 0.15)
	water.metallic = 0.35
	_mesh(self, lake, water, Vector3(20, 0.06, -12))
	var sand := CylinderMesh.new()
	sand.top_radius = 6.9
	sand.bottom_radius = 6.9
	sand.height = 0.06
	sand.radial_segments = 32
	_mesh(self, sand, _mat(Color(0.88, 0.8, 0.6)), Vector3(20, 0.03, -12))

func _build_mountains() -> void:
	var rock := _mat(Color(0.38, 0.5, 0.62))
	var rock2 := _mat(Color(0.3, 0.44, 0.55))
	var snow := _mat(Color(0.96, 0.98, 1.0), 0.6)
	var peaks := [
		[-70, -95, 34, 46], [-30, -110, 42, 58], [15, -105, 38, 52], [60, -95, 34, 44],
		[-95, -45, 30, 40], [95, -40, 32, 42], [-90, 25, 28, 36], [90, 30, 30, 38],
		[-45, 75, 34, 40], [40, 80, 38, 44],
	]
	for i in range(peaks.size()):
		var p = peaks[i]
		var cone := CylinderMesh.new()
		cone.top_radius = 0.5
		cone.bottom_radius = p[2]
		cone.height = p[3]
		cone.radial_segments = 9
		_mesh(self, cone, rock if i % 2 == 0 else rock2, Vector3(p[0], p[3] * 0.5 - 2.0, p[1]), Vector3(0, i * 23.0, 0))
		var cap := CylinderMesh.new()
		cap.top_radius = 0.4
		cap.bottom_radius = p[2] * 0.3
		cap.height = p[3] * 0.3
		cap.radial_segments = 9
		_mesh(self, cap, snow, Vector3(p[0], p[3] * 0.85 - 2.0, p[1]), Vector3(0, i * 23.0, 0))
	# colinas verdes próximas
	var hill := _mat(Color(0.34, 0.58, 0.34))
	for h in [[-48, -38, 20, 7], [50, -34, 22, 8], [-52, 12, 18, 6], [54, 16, 19, 6.5], [0, -62, 26, 9]]:
		var sph := SphereMesh.new()
		sph.radius = 1.0
		sph.height = 2.0
		sph.radial_segments = 20
		sph.rings = 10
		_mesh(self, sph, hill, Vector3(h[0], -h[3] * 0.35, h[1]), Vector3.ZERO, Vector3(h[2], h[3], h[2] * 0.8))

func _instance_glb(path: String, pos: Vector3, rot_y := 0.0, scl := 1.0) -> Spatial:
	var scene = load(path)
	if not scene:
		return null
	var inst = scene.instance()
	inst.translation = pos
	inst.rotation_degrees.y = rot_y
	inst.scale = Vector3.ONE * scl
	add_child(inst)
	return inst

func _build_forest() -> void:
	var placed := 0
	var tries := 0
	while placed < 44 and tries < 400:
		tries += 1
		var x := _rng.randf_range(-58.0, 58.0)
		var z := _rng.randf_range(-56.0, 30.0)
		if abs(x - _path_x(z)) < 5.0:
			continue
		if Vector2(x + 9, z + 13).length() < 9.0:
			continue
		if Vector2(x - 20, z + 12).length() < 10.0:
			continue
		if Vector2(x, z - 14).length() < 7.0:
			continue
		var s := _rng.randf_range(0.95, 1.75)
		_instance_glb("res://assets/models/eldoria_tree_024.glb", Vector3(x, 0, z), _rng.randf_range(0, 360), s)
		_static_box(Vector3(x, 1.0, z), Vector3(0.7, 2.0, 0.7))
		placed += 1

func _add_omni(pos: Vector3, color: Color, energy: float, range_: float, priority: int) -> OmniLight:
	var light := OmniLight.new()
	light.translation = pos
	light.light_color = color
	light.light_energy = energy
	light.omni_range = range_
	light.omni_attenuation = 1.2
	add_child(light)
	_omni.append({"light": light, "priority": priority})
	return light

func _build_village() -> void:
	# cabana + colisão
	_instance_glb("res://assets/models/eldoria_cabin_024.glb", Vector3(-9, 0.1, -15), 18.0, 1.45)
	_static_box(Vector3(-9, 1.6, -15), Vector3(6.4, 3.2, 4.8))
	# lanternas ao longo do caminho
	var z := 18.0
	var idx := 0
	while z > -42.0:
		var side := 1.0 if idx % 2 == 0 else -1.0
		var x := _path_x(z) + 2.6 * side
		_instance_glb("res://assets/models/eldoria_lantern_024.glb", Vector3(x, 0, z), _rng.randf_range(0, 360), 1.15)
		if idx % 2 == 0:
			_add_omni(Vector3(x, 1.9, z), Color(1.0, 0.72, 0.38), 0.85, 7.5, idx / 2)
		z -= 8.0
		idx += 1
	# barris, caixas e cerca perto da cabana
	var wood := _mat_tex("res://assets/textures/wood_024.png", 1.0)
	for p in [Vector3(-4.6, 0.45, -11.5), Vector3(-3.7, 0.45, -12.4), Vector3(-4.2, 1.32, -11.9)]:
		var barrel := CylinderMesh.new()
		barrel.top_radius = 0.38
		barrel.bottom_radius = 0.42
		barrel.height = 0.9
		barrel.radial_segments = 14
		_mesh(self, barrel, wood, p)
	for p in [Vector3(-13.5, 0.4, -10.5), Vector3(-12.6, 0.4, -11.2), Vector3(-13.0, 1.18, -10.8)]:
		var crate := CubeMesh.new()
		crate.size = Vector3(0.8, 0.8, 0.8)
		_mesh(self, crate, wood, p, Vector3(0, _rng.randf_range(0, 40), 0))
	var post_mat := _mat(Color(0.45, 0.32, 0.2))
	for i in range(9):
		var post := CubeMesh.new()
		post.size = Vector3(0.14, 1.0, 0.14)
		_mesh(self, post, post_mat, Vector3(-16.0 + i * 1.7, 0.5, -8.6))
	var rail := CubeMesh.new()
	rail.size = Vector3(13.8, 0.1, 0.08)
	_mesh(self, rail, post_mat, Vector3(-9.2, 0.78, -8.6))
	# poço de pedra com telhadinho
	var well := CylinderMesh.new()
	well.top_radius = 0.95
	well.bottom_radius = 1.05
	well.height = 0.85
	well.radial_segments = 16
	_mesh(self, well, _mat_tex("res://assets/textures/stone_024.png", 2.0), Vector3(-5.5, 0.42, -16.5))
	for side in [-1.0, 1.0]:
		var p := CubeMesh.new()
		p.size = Vector3(0.14, 1.9, 0.14)
		_mesh(self, p, post_mat, Vector3(-5.5 + 0.95 * side, 0.95, -16.5))
	var roof := CylinderMesh.new()
	roof.top_radius = 0.05
	roof.bottom_radius = 1.5
	roof.height = 0.8
	roof.radial_segments = 4
	_mesh(self, roof, _mat(Color(0.72, 0.32, 0.22)), Vector3(-5.5, 2.25, -16.5), Vector3(0, 45, 0))

func _multimesh(mesh: Mesh, material: Material, transforms: Array, colors: Array) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.color_format = MultiMesh.COLOR_8BIT if colors.size() > 0 else MultiMesh.COLOR_NONE
	mm.mesh = mesh
	mm.instance_count = transforms.size()
	for i in range(transforms.size()):
		mm.set_instance_transform(i, transforms[i])
		if colors.size() > 0:
			mm.set_instance_color(i, colors[i])
	var mmi := MultiMeshInstance.new()
	mmi.multimesh = mm
	mmi.material_override = material
	add_child(mmi)

func _scatter_transforms(count: int, y: float, smin: float, smax: float, squash_y := 1.0) -> Array:
	var out := []
	var tries := 0
	while out.size() < count and tries < count * 8:
		tries += 1
		var x := _rng.randf_range(-56.0, 56.0)
		var z := _rng.randf_range(-54.0, 30.0)
		if abs(x - _path_x(z)) < 2.4:
			continue
		if Vector2(x - 20, z + 12).length() < 7.5:
			continue
		var s := _rng.randf_range(smin, smax)
		var basis := Basis(Vector3.UP, _rng.randf_range(0, TAU)).scaled(Vector3(s, s * squash_y, s))
		out.append(Transform(basis, Vector3(x, y, z)))
	return out

func _build_scatter() -> void:
	var p: Dictionary = NextQuality.preset()
	# tufos de grama (cones)
	var tuft := CylinderMesh.new()
	tuft.top_radius = 0.01
	tuft.bottom_radius = 0.22
	tuft.height = 0.55
	tuft.radial_segments = 6
	var tuft_colors := []
	var tuft_xf := _scatter_transforms(int(p["grass_tufts"]), 0.26, 0.7, 1.5)
	for _i in range(tuft_xf.size()):
		tuft_colors.append(Color(0.25, _rng.randf_range(0.5, 0.75), 0.25))
	var tuft_mat := _mat(Color(1, 1, 1))
	tuft_mat.vertex_color_use_as_albedo = true
	_multimesh(tuft, tuft_mat, tuft_xf, tuft_colors)
	# flores coloridas
	var flower := SphereMesh.new()
	flower.radius = 0.11
	flower.height = 0.22
	flower.radial_segments = 8
	flower.rings = 5
	var palette := [Color(1, 0.55, 0.65), Color(1, 0.85, 0.35), Color(0.75, 0.6, 1), Color(1, 1, 1), Color(1, 0.45, 0.35)]
	var flower_colors := []
	var flower_xf := _scatter_transforms(int(p["flowers"]), 0.3, 0.8, 1.4)
	for _i in range(flower_xf.size()):
		flower_colors.append(palette[_rng.randi() % palette.size()])
	var flower_mat := _mat(Color(1, 1, 1), 0.6, 0.25)
	flower_mat.vertex_color_use_as_albedo = true
	_multimesh(flower, flower_mat, flower_xf, flower_colors)
	# pedras
	var rock := SphereMesh.new()
	rock.radius = 0.5
	rock.height = 1.0
	rock.radial_segments = 9
	rock.rings = 6
	_multimesh(rock, _mat_tex("res://assets/textures/stone_024.png", 1.0),
		_scatter_transforms(70, 0.12, 0.4, 1.6, 0.55), [])
	# cogumelos simpáticos perto das árvores
	var cap := SphereMesh.new()
	cap.radius = 0.22
	cap.height = 0.3
	cap.radial_segments = 10
	cap.rings = 5
	_multimesh(cap, _mat(Color(0.85, 0.3, 0.25), 0.6),
		_scatter_transforms(36, 0.3, 0.7, 1.3, 0.7), [])

func _build_particles() -> void:
	# pólen dourado flutuando + vagalumes suaves perto do lago
	for cfg in [
		{"pos": Vector3(0, 2.2, -8), "color": Color(1.0, 0.85, 0.45, 0.75), "amount": 140, "box": Vector3(34, 3.2, 40)},
		{"pos": Vector3(16, 1.6, -14), "color": Color(0.65, 1.0, 0.6, 0.8), "amount": 50, "box": Vector3(14, 2.4, 14)},
	]:
		var particles := Particles.new()
		particles.amount = cfg["amount"]
		particles.lifetime = 6.0
		particles.translation = cfg["pos"]
		var pm := ParticlesMaterial.new()
		pm.emission_shape = ParticlesMaterial.EMISSION_SHAPE_BOX
		pm.emission_box_extents = cfg["box"]
		pm.direction = Vector3(0.3, 1, 0.1)
		pm.spread = 55.0
		pm.gravity = Vector3(0, 0.12, 0)
		pm.initial_velocity = 0.35
		pm.scale_amount = 0.05
		pm.color = cfg["color"]
		particles.process_material = pm
		var dot := SphereMesh.new()
		dot.radius = 0.05
		dot.height = 0.1
		dot.radial_segments = 6
		dot.rings = 4
		var dot_mat := _mat(Color(cfg["color"].r, cfg["color"].g, cfg["color"].b), 0.4, 2.2)
		dot_mat.flags_unshaded = true
		dot.material = dot_mat
		particles.draw_pass_1 = dot
		add_child(particles)
		_particles.append(particles)

func _build_crystals() -> void:
	for i in range(CRYSTAL_POS.size()):
		var holder := Spatial.new()
		holder.translation = CRYSTAL_POS[i]
		add_child(holder)
		var inst = load("res://assets/models/eldoria_crystal_024.glb").instance()
		inst.scale = Vector3.ONE * 1.9
		holder.add_child(inst)
		# feixe de luz vertical para achar de longe
		var beam := CylinderMesh.new()
		beam.top_radius = 0.32
		beam.bottom_radius = 0.55
		beam.height = 9.0
		beam.radial_segments = 12
		var beam_mat := _mat(Color(0.45, 0.9, 1.0, 0.16), 0.2, 1.4)
		beam_mat.flags_transparent = true
		beam_mat.flags_unshaded = true
		_mesh(holder, beam, beam_mat, Vector3(0, 4.5, 0))
		_add_omni(CRYSTAL_POS[i] + Vector3(0, 1.6, 0), Color(0.45, 0.85, 1.0), 1.1, 8.0, 10 + i)
		_crystals.append({"node": holder, "taken": false, "phase": i * 2.1})
	# cristais decorativos menores
	for p in [Vector3(15, 0, -4), Vector3(-16, 0, -28), Vector3(4, 0, -38), Vector3(-20, 0, 2)]:
		_instance_glb("res://assets/models/eldoria_crystal_024.glb", p, _rng.randf_range(0, 360), _rng.randf_range(0.8, 1.2))

func _build_people() -> void:
	player = load("res://scripts/player.gd").new()
	player.translation = Vector3(_path_x(14.0), 0.2, 14)
	player.yaw = 0.0  # câmera atrás (+Z), olhando para o vale (-Z)
	add_child(player)
	var npc_script = load("res://scripts/npc_idle.gd")
	var guardian = npc_script.new()
	guardian.setup("npc_guardian", 1.86)
	guardian.translation = Vector3(-3.2, 0, -9.5)
	guardian.rotation_degrees.y = 35.0
	add_child(guardian)
	var villager = npc_script.new()
	villager.setup("npc_villager", 1.68)
	villager.translation = Vector3(3.4, 0, 2.0)
	villager.rotation_degrees.y = -50.0
	add_child(villager)
	var fox = npc_script.new()
	fox.setup("pet_fox", 0.85)
	fox.translation = player.translation + Vector3(2.2, 0, 1.5)
	fox.follow_target = player
	add_child(fox)

func _build_audio() -> void:
	var music := AudioStreamPlayer.new()
	var stream: AudioStreamMP3 = load("res://assets/audio/eldoria_exploration_theme.mp3")
	if stream:
		stream.loop = true
	music.stream = stream
	music.bus = "Music"
	music.volume_db = linear2db(max(NextSave.music_volume, 0.001))
	add_child(music)
	music.play()
	_sfx_pickup = AudioStreamPlayer.new()
	_sfx_pickup.stream = load("res://assets/audio/sfx_pickup.wav")
	_sfx_pickup.bus = "SFX"
	_sfx_pickup.volume_db = linear2db(max(NextSave.sfx_volume, 0.001))
	add_child(_sfx_pickup)
	_sfx_victory = AudioStreamPlayer.new()
	_sfx_victory.stream = load("res://assets/audio/sfx_victory.wav")
	_sfx_victory.bus = "SFX"
	_sfx_victory.volume_db = linear2db(max(NextSave.sfx_volume, 0.001))
	add_child(_sfx_victory)

func _apply_quality(_name: String) -> void:
	var p: Dictionary = NextQuality.preset()
	_sun.shadow_enabled = bool(p["shadows"])
	if p["shadow_distance"] > 0.0:
		_sun.directional_shadow_max_distance = float(p["shadow_distance"])
	_env.glow_enabled = bool(p["glow"])
	for particles in _particles:
		particles.emitting = bool(p["particles"])
		particles.visible = bool(p["particles"])
	var sorted := _omni.duplicate()
	sorted.sort_custom(self, "_by_priority")
	for i in range(sorted.size()):
		sorted[i]["light"].visible = i < int(p["omni_lights"])

func _by_priority(a: Dictionary, b: Dictionary) -> bool:
	return int(a["priority"]) < int(b["priority"])

func _take_crystal(i: int, silent := false) -> void:
	if _crystals[i]["taken"]:
		return
	_crystals[i]["taken"] = true
	_crystals[i]["node"].visible = false
	crystals_collected += 1
	NextSave.crystals = crystals_collected
	NextSave.save()
	NextEvents.emit_signal("crystal_collected", crystals_collected, TOTAL_CRYSTALS)
	if silent:
		return
	_sfx_pickup.play()
	if crystals_collected >= TOTAL_CRYSTALS:
		NextSave.quest_done = true
		NextSave.save()
		_sfx_victory.play()
		NextEvents.emit_signal("quest_completed")
		NextEvents.emit_signal("message_shown", "✨ As lanternas do vale brilham de novo! Obrigado, herói! ✨")
	else:
		NextEvents.emit_signal("message_shown", "Cristal de Aurora coletado! (%d/%d)" % [crystals_collected, TOTAL_CRYSTALS])

func _process(delta: float) -> void:
	_t += delta
	for i in range(_crystals.size()):
		var c: Dictionary = _crystals[i]
		if c["taken"]:
			continue
		var node: Spatial = c["node"]
		node.translation.y = 0.25 + sin(_t * 1.8 + c["phase"]) * 0.16
		node.rotation.y += delta * 0.7
		if player and player.global_transform.origin.distance_to(node.global_transform.origin + Vector3(0, 0.8, 0)) < 2.1:
			_take_crystal(i)
