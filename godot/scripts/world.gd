extends Spatial
# Vale das Lanternas - mundo jogável do Eldoria 0.2.4 (Godot 3.5).
# Direção de arte voxel/blocky (docs/DIRECAO_DE_ARTE.md): blocos com
# texturas pixel-art 32px pintadas à mão (assets/textures/voxel_*.png,
# nearest + repeat), árvores/montanhas/nuvens em cubos, luz quente com
# sombras roxo-azuladas, fog lavanda e toon shading leve. Cabana,
# lanternas e cristais seguem .glb, retexturizados p/ a mesma paleta.
# Quest: "As Lanternas do Vale" - coletar 3 Cristais de Aurora.

const CRYSTAL_POS := [Vector3(6.5, 0, -6), Vector3(-11, 0, -22), Vector3(13, 0, -30)]
const TOTAL_CRYSTALS := 3

var player: KinematicBody
var crystals_collected := 0
var _crystals := []  # {node, taken, base_y}
var _sun: DirectionalLight
var _env: Environment
var _particles := []
var _omni := []  # {light, priority}
var _clouds: Spatial
var _wind_mats := []  # ShaderMaterials da vegetação (vento por preset)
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
	_build_clouds()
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
	# Céu de aventura: azul profundo no topo, horizonte quente de fim de
	# tarde; fog lavanda (sombra colorida, nunca cinza/preto puro).
	var sky := ProceduralSky.new()
	sky.sky_top_color = Color(0.07, 0.2, 0.48)
	sky.sky_horizon_color = Color(0.84, 0.76, 0.68)
	sky.sky_curve = 0.12
	sky.ground_bottom_color = Color(0.1, 0.12, 0.22)
	sky.ground_horizon_color = Color(0.45, 0.42, 0.58)
	sky.ground_curve = 0.06
	sky.sun_angle_max = 18.0
	sky.sun_curve = 0.08
	_env = Environment.new()
	_env.background_mode = Environment.BG_SKY
	_env.background_sky = sky  # ProceduralSky ja e um Sky no Godot 3.5
	_env.ambient_light_color = Color(0.45, 0.5, 0.78)  # preenchimento violeta
	_env.ambient_light_energy = 0.3
	_env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_env.tonemap_exposure = 0.9
	_env.tonemap_white = 1.15
	_env.glow_enabled = true  # seletivo: bloom baixo, só emissivos estouram
	_env.glow_intensity = 0.55
	_env.glow_strength = 1.05
	_env.glow_bloom = 0.1
	_env.fog_enabled = true
	_env.fog_color = Color(0.55, 0.62, 0.85)
	_env.fog_sun_color = Color(1, 0.72, 0.45)
	_env.fog_sun_amount = 0.25
	_env.fog_depth_begin = 70.0
	_env.fog_depth_end = 195.0
	_env.adjustment_enabled = true
	_env.adjustment_brightness = 1.02
	_env.adjustment_contrast = 1.09
	_env.adjustment_saturation = 1.09
	_env.ssao_enabled = true  # desligado no Baixo em _apply_quality
	_env.ssao_radius = 1.2
	_env.ssao_intensity = 1.4
	var we := WorldEnvironment.new()
	we.environment = _env
	add_child(we)
	_sun = DirectionalLight.new()
	_sun.light_color = Color(1.0, 0.8, 0.55)  # sol quente e contrastado
	_sun.light_energy = 0.9
	_sun.shadow_enabled = true
	_sun.shadow_color = Color(0.35, 0.32, 0.55)  # sombra roxo-azulada
	_sun.directional_shadow_max_distance = 70.0
	_sun.directional_shadow_mode = DirectionalLight.SHADOW_PARALLEL_4_SPLITS
	_sun.directional_shadow_blend_splits = true
	_sun.rotation_degrees = Vector3(-48, -42, 0)
	add_child(_sun)
	# luz de preenchimento violeta do lado oposto (sem sombra, barata)
	var fill := DirectionalLight.new()
	fill.light_color = Color(0.5, 0.55, 0.95)
	fill.light_energy = 0.22
	fill.rotation_degrees = Vector3(-30, 130, 0)
	add_child(fill)

func _toon(m: SpatialMaterial) -> SpatialMaterial:
	# Cel-shading leve (bandas de luz) sem shader customizado: barato e
	# combina com a textura pintada, que já traz luz/sombra/AO.
	m.params_diffuse_mode = SpatialMaterial.DIFFUSE_TOON
	m.params_specular_mode = SpatialMaterial.SPECULAR_TOON
	return m

func _mat_tex(path: String, uv_scale: float, tint := Color(1, 1, 1)) -> SpatialMaterial:
	var m := SpatialMaterial.new()
	m.albedo_texture = load(path)
	m.albedo_color = tint
	m.uv1_scale = Vector3(uv_scale, uv_scale, uv_scale)
	m.roughness = 0.95
	return _toon(m)

func _mat(color: Color, rough := 0.9, emission := 0.0) -> SpatialMaterial:
	var m := SpatialMaterial.new()
	m.albedo_color = color
	m.roughness = rough
	if emission > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy = emission
	return _toon(m)

# cor menos pastel: mais saturação, um pouco mais profunda (paleta aventura)
func _deepen(c: Color) -> Color:
	if c.v > 0.92 and c.s < 0.15:
		return Color(0.96, 0.92, 0.82)  # branco puro vira creme quente
	return Color.from_hsv(c.h, min(1.0, c.s * 1.4 + 0.1), c.v * 0.9, c.a)

const VOXEL_TEX_BY_NAME := {
	"telha": "voxel_roof", "parede": "voxel_planks", "tronco": "voxel_log",
	"madeiraescura": "voxel_log", "madeira": "voxel_planks",
	"pedra": "voxel_stone", "rocha": "voxel_stone",
	"copaescura": "voxel_leaves_dark", "copa": "voxel_leaves",
}

# Retexturiza um .glb (cabana/lanterna) p/ a paleta voxel: troca o albedo
# liso pela textura pixel-art conforme o nome do material, aprofunda as
# cores restantes e liga toon. Emissivos (janela/cristal) são preservados.
func _restyle_glb(inst: Node) -> void:
	var stack := [inst]
	while not stack.empty():
		var n: Node = stack.pop_back()
		for c in n.get_children():
			stack.append(c)
		if not (n is MeshInstance):
			continue
		var mi := n as MeshInstance
		for i in range(mi.mesh.get_surface_count()):
			var mat = mi.get_surface_material(i)
			if mat == null:
				mat = mi.mesh.surface_get_material(i)
			if not (mat is SpatialMaterial):
				continue
			var m: SpatialMaterial = mat.duplicate()
			var name := m.resource_name.to_lower().replace(" ", "")
			var tex := ""
			for key in VOXEL_TEX_BY_NAME:
				if name.find(key) >= 0:
					tex = VOXEL_TEX_BY_NAME[key]
					break
			if m.albedo_texture != null:
				# modelo voxel ja vem texturizado do Blender: so nearest
				m.albedo_texture.flags = Texture.FLAG_MIPMAPS | Texture.FLAG_REPEAT  # nearest
			elif tex != "":
				m.albedo_texture = load("res://assets/textures/" + tex + ".png")
				m.albedo_color = Color(1, 1, 1)
				m.uv1_triplanar = true  # UV do .glb não é de bloco; triplanar resolve
				m.uv1_scale = Vector3(0.45, 0.45, 0.45)
			elif not m.emission_enabled:
				m.albedo_color = _deepen(m.albedo_color)
			mi.set_surface_material(i, _toon(m))

var _unit_cube: CubeMesh
func _cube() -> CubeMesh:
	if _unit_cube == null:
		_unit_cube = CubeMesh.new()
		_unit_cube.size = Vector3.ONE
	return _unit_cube

# Bloco de grama de verdade: topo voxel_grass_top, laterais voxel_grass_side
# (franja de grama + terra). ArrayMesh de 2 superfícies, 1m, centro na origem.
var _grass_block: ArrayMesh
func _block_mesh() -> ArrayMesh:
	if _grass_block != null:
		return _grass_block
	var faces := [
		# normal, 4 cantos (quad) - superfície 0 = topo, 1 = resto
		[Vector3.UP, [Vector3(-.5,.5,-.5), Vector3(.5,.5,-.5), Vector3(.5,.5,.5), Vector3(-.5,.5,.5)]],
		[Vector3.DOWN, [Vector3(-.5,-.5,.5), Vector3(.5,-.5,.5), Vector3(.5,-.5,-.5), Vector3(-.5,-.5,-.5)]],
		[Vector3(0,0,-1), [Vector3(.5,.5,-.5), Vector3(-.5,.5,-.5), Vector3(-.5,-.5,-.5), Vector3(.5,-.5,-.5)]],
		[Vector3(0,0,1), [Vector3(-.5,.5,.5), Vector3(.5,.5,.5), Vector3(.5,-.5,.5), Vector3(-.5,-.5,.5)]],
		[Vector3(-1,0,0), [Vector3(-.5,.5,-.5), Vector3(-.5,.5,.5), Vector3(-.5,-.5,.5), Vector3(-.5,-.5,-.5)]],
		[Vector3(1,0,0), [Vector3(.5,.5,.5), Vector3(.5,.5,-.5), Vector3(.5,-.5,-.5), Vector3(.5,-.5,.5)]],
	]
	_grass_block = ArrayMesh.new()
	for surf in range(2):
		var verts := PoolVector3Array()
		var normals := PoolVector3Array()
		var uvs := PoolVector2Array()
		for fi in range(faces.size()):
			if (surf == 0) != (fi == 0):
				continue
			var quad: Array = faces[fi][1]
			for idx in [0, 1, 2, 0, 2, 3]:
				verts.append(quad[idx])
				normals.append(faces[fi][0])
				uvs.append([Vector2(0,0), Vector2(1,0), Vector2(1,1), Vector2(0,1)][idx])
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_TEX_UV] = uvs
		_grass_block.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var top := _mat_tex("res://assets/textures/voxel_grass_top.png", 1.0, Color(0.78, 0.86, 0.74))
	top.vertex_color_use_as_albedo = true
	var side := _mat_tex("res://assets/textures/voxel_grass_side.png", 1.0, Color(0.82, 0.84, 0.78))
	side.vertex_color_use_as_albedo = true
	_grass_block.surface_set_material(0, top)
	_grass_block.surface_set_material(1, side)
	return _grass_block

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
	# Chão = grade de blocos de 2m: a textura 32px tem AO pintado nas
	# bordas, então o repeat (nearest) desenha o quadriculado voxel.
	var ground := PlaneMesh.new()
	ground.size = Vector2(170, 170)
	_mesh(self, ground, _mat_tex("res://assets/textures/voxel_grass_top.png", 85.0, Color(0.78, 0.86, 0.76)), Vector3(0, 0, -10))
	_static_box(Vector3(0, -0.6, -10), Vector3(170, 1.0, 170))
	# caminho de terra em lajes-bloco com espessura (degrau visível)
	var dirt := _mat_tex("res://assets/textures/voxel_path.png", 2.0, Color(0.8, 0.74, 0.7))
	var edge_xf := []
	var edge_colors := []
	var z := 24.0
	var seg_i := 0
	while z > -46.0:
		var x := _path_x(z)
		var dx := _path_x(z - 4.0) - x
		var yaw := atan2(dx, -4.0) + PI
		_mesh(self, _cube(), dirt, Vector3(x, -0.02, z - 2.0),
			Vector3(0, rad2deg(yaw), 0), Vector3(3.8, 0.2, 4.1))
		# bloquinhos de borda alternando pedra/madeira, como meio-fio voxel
		for side in [-1.0, 1.0]:
			var off: Vector3 = Vector3(cos(yaw), 0, -sin(yaw)) * 2.05 * side
			var basis := Basis(Vector3.UP, yaw + (0.2 if seg_i % 2 else -0.15)).scaled(Vector3(0.42, 0.3, 0.42))
			edge_xf.append(Transform(basis, Vector3(x, 0.13, z - 2.0) + off))
			edge_colors.append(Color(0.85, 0.82, 0.95) if seg_i % 2 else Color(0.95, 0.8, 0.62))
		z -= 3.6
		seg_i += 1
	var edge_mat := _mat_tex("res://assets/textures/voxel_stone.png", 1.0)
	edge_mat.vertex_color_use_as_albedo = true
	_multimesh(_cube(), edge_mat, edge_xf, edge_colors)
	_build_terrain_blocks()
	# praça quadrada de tijolo de pedra ao redor da cabana
	_mesh(self, _cube(), _mat_tex("res://assets/textures/voxel_stone_brick.png", 5.0),
		Vector3(-9, 0.0, -12), Vector3(0, 18, 0), Vector3(11.5, 0.18, 11.5))
	# lago quadradinho: areia em bloco + água pixel-art + vitórias-régias
	_mesh(self, _cube(), _mat_tex("res://assets/textures/voxel_sand.png", 6.0),
		Vector3(20, 0.0, -12), Vector3.ZERO, Vector3(14.5, 0.14, 14.5))
	var water := _mat_tex("res://assets/textures/voxel_water.png", 6.0)
	water.roughness = 0.25
	water.metallic = 0.25
	_mesh(self, _cube(), water, Vector3(20, 0.05, -12), Vector3.ZERO, Vector3(12.5, 0.14, 12.5))
	var lily := _mat(Color(0.2, 0.55, 0.32))
	for lp in [Vector3(16.5, 0.16, -9), Vector3(23, 0.16, -14.5), Vector3(18, 0.16, -15.5)]:
		_mesh(self, _cube(), lily, lp, Vector3(0, _rng.randf_range(0, 90), 0), Vector3(0.9, 0.08, 0.9))
		_mesh(self, _cube(), _mat(Color(0.95, 0.45, 0.6), 0.6, 0.4), lp + Vector3(0.15, 0.12, 0.1),
			Vector3.ZERO, Vector3(0.22, 0.18, 0.22))

# Degraus/blocos de grama espalhados (lateral de terra visível): o terreno
# deixa de ser um plano liso e ganha leitura de mundo de blocos.
func _build_terrain_blocks() -> void:
	var xf := []
	var colors := []
	var placed := 0
	var tries := 0
	while placed < 52 and tries < 500:
		tries += 1
		var cx := _rng.randf_range(-54.0, 54.0)
		var cz := _rng.randf_range(-52.0, 28.0)
		if abs(cx - _path_x(cz)) < 4.5:
			continue
		if Vector2(cx + 9, cz + 13).length() < 10.0:
			continue
		if Vector2(cx - 20, cz + 12).length() < 11.0:
			continue
		if Vector2(cx, cz - 14).length() < 6.0:
			continue
		var blocks := _rng.randi_range(1, 4)
		for b in range(blocks):
			var bx := cx + float(b % 2) * 1.02
			var bz := cz + float(b / 2) * 1.02
			var h := 0.5 if _rng.randf() < 0.7 else 1.0
			if b > 0 and _rng.randf() < 0.4:
				h = 0.5
			var basis := Basis(Vector3.UP, float(_rng.randi_range(0, 3)) * PI * 0.5).scaled(Vector3(1.0, h, 1.0))
			xf.append(Transform(basis, Vector3(bx, h * 0.5 - 0.02, bz)))
			var tint := _rng.randf_range(0.82, 1.0)
			colors.append(Color(tint, tint * _rng.randf_range(0.95, 1.05), tint * 0.92))
		placed += 1
	_multimesh(_block_mesh(), null, xf, colors)

func _build_mountains() -> void:
	# Montanhas em degraus de cubos (zigurate voxel) com neve creme no topo
	# e tom violeta de distância; colinas em terraços de bloco de grama.
	var stone_xf := []
	var stone_colors := []
	var snow_xf := []
	var peaks := [
		[-70, -95, 34, 46], [-30, -110, 42, 58], [15, -105, 38, 52], [60, -95, 34, 44],
		[-95, -45, 30, 40], [95, -40, 32, 42], [-90, 25, 28, 36], [90, 30, 30, 38],
		[-45, 75, 34, 40], [40, 80, 38, 44],
	]
	for i in range(peaks.size()):
		var p = peaks[i]
		var layers := 7
		var layer_h: float = float(p[3]) / layers
		for layer in range(layers):
			var frac := float(layer) / layers
			var size: float = float(p[2]) * 2.0 * (1.0 - frac * 0.8)
			var basis := Basis(Vector3.UP, i * 0.4 + layer * 0.1).scaled(
				Vector3(size, layer_h + 0.6, size * 0.85))
			var xf := Transform(basis, Vector3(p[0], layer * layer_h + layer_h * 0.5 - 2.0, p[1]))
			if layer >= layers - 2:
				snow_xf.append(xf)
			else:
				stone_xf.append(xf)
				var d := 0.72 + frac * 0.28  # mais claro/violeta perto do topo
				stone_colors.append(Color(d * 0.92, d * 0.95, d * 1.12))
	var stone_mat := _mat_tex("res://assets/textures/voxel_stone.png", 7.0)
	stone_mat.vertex_color_use_as_albedo = true
	_multimesh(_cube(), stone_mat, stone_xf, stone_colors, false)
	_multimesh(_cube(), _mat(Color(0.94, 0.92, 0.86), 0.65), snow_xf, [], false)
	# colinas próximas em terraços quadrados
	var hill_xf := []
	var hill_colors := []
	for h in [[-48, -38, 20, 7], [50, -34, 22, 8], [-52, 12, 18, 6], [54, 16, 19, 6.5], [0, -62, 26, 9]]:
		for layer in range(3):
			var frac := float(layer) / 3.0
			var size: float = float(h[2]) * 2.0 * (1.0 - frac * 0.45)
			var lh: float = float(h[3]) / 3.0
			var basis := Basis(Vector3.UP, layer * 0.16).scaled(Vector3(size, lh + 0.4, size * 0.8))
			hill_xf.append(Transform(basis, Vector3(h[0], layer * lh + lh * 0.5 - 1.2, h[1])))
			var tint := 0.58 + frac * 0.24
			hill_colors.append(Color(tint * 0.88, tint, tint * 0.92))
	_multimesh(_block_mesh(), null, hill_xf, hill_colors, false)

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
	# Árvores voxel: tronco em cubo de casca + copa em camadas de cubos de
	# folhas (dois tons + pinheiros escuros em degraus). Tudo MultiMesh:
	# 3 draw calls p/ a floresta inteira, leve no Baixo.
	var trunk_xf := []
	var leaf_xf := []
	var leaf_colors := []
	var dark_xf := []
	var dark_colors := []
	var fruit_xf := []
	var placed := 0
	var tries := 0
	while placed < 46 and tries < 500:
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
		if z > 8.0 and abs(x) < 10.0:
			continue  # corredor da câmera do spawn
		var sc := _rng.randf_range(0.95, 1.7)
		var yaw := float(_rng.randi_range(0, 3)) * PI * 0.5 + _rng.randf_range(-0.12, 0.12)
		var pine := _rng.randf() < 0.3
		var trunk_h := (3.4 if pine else 2.3) * sc
		trunk_xf.append(Transform(
			Basis(Vector3.UP, yaw).scaled(Vector3(0.55 * sc, trunk_h, 0.55 * sc)),
			Vector3(x, trunk_h * 0.5, z)))
		var layers := [[3.1, 0.0], [2.3, 0.95], [1.45, 1.8]]  # tamanho, altura rel.
		if pine:
			layers = [[2.5, 0.0], [1.9, 1.0], [1.3, 2.0], [0.7, 2.95]]
		for li in range(layers.size()):
			var size: float = layers[li][0] * sc
			var cy: float = trunk_h + (float(layers[li][1]) + 0.45) * sc
			var basis := Basis(Vector3.UP, yaw + li * 0.22).scaled(Vector3(size, 0.95 * sc, size))
			var tint := _rng.randf_range(0.85, 1.0)
			var color := Color(tint * 0.94, tint, tint * 0.9)
			if pine or placed % 3 == 2:
				dark_xf.append(Transform(basis, Vector3(x, cy, z)))
				dark_colors.append(color)
			else:
				leaf_xf.append(Transform(basis, Vector3(x, cy, z)))
				leaf_colors.append(color)
			# cubinhos salientes nos cantos quebram o "bolo" perfeito
			if not pine and li == 0:
				for corner in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
					if _rng.randf() < 0.55:
						continue
					var cb := Basis(Vector3.UP, yaw).scaled(Vector3(0.95 * sc, 0.8 * sc, 0.95 * sc))
					var pos := Vector3(x + corner.x * size * 0.42, cy - 0.25 * sc, z + corner.y * size * 0.42)
					leaf_xf.append(Transform(cb, pos))
					leaf_colors.append(Color(tint, tint, tint * 0.92))
		if _rng.randf() < 0.4:  # frutinhas âmbar brilhando na copa
			for f in range(3):
				var a := _rng.randf_range(0, TAU)
				fruit_xf.append(Transform(Basis().scaled(Vector3.ONE * 0.2 * sc),
					Vector3(x + cos(a) * 1.5 * sc, trunk_h + _rng.randf_range(0.2, 1.4) * sc, z + sin(a) * 1.5 * sc)))
		_static_box(Vector3(x, 1.0, z), Vector3(0.7, 2.0, 0.7))
		placed += 1
	_multimesh(_cube(), _mat_tex("res://assets/textures/voxel_log.png", 1.0), trunk_xf, [])
	var leaf_mat := _mat_tex("res://assets/textures/voxel_leaves.png", 1.6, Color(0.84, 0.9, 0.82))
	leaf_mat.vertex_color_use_as_albedo = true
	_multimesh(_cube(), leaf_mat, leaf_xf, leaf_colors)
	var dark_mat := _mat_tex("res://assets/textures/voxel_leaves_dark.png", 1.6, Color(0.84, 0.9, 0.84))
	dark_mat.vertex_color_use_as_albedo = true
	_multimesh(_cube(), dark_mat, dark_xf, dark_colors)
	_multimesh(_cube(), _mat(Color(1.0, 0.62, 0.22), 0.5, 0.9), fruit_xf, [], false)

# Nuvens em blocos brancos achatados derivando devagar (sem sombra).
func _build_clouds() -> void:
	_clouds = Spatial.new()
	add_child(_clouds)
	var xf := []
	for i in range(15):
		var cx := _rng.randf_range(-115.0, 115.0)
		var cz := _rng.randf_range(-115.0, 70.0)
		var cy := _rng.randf_range(30.0, 43.0)
		var puffs := _rng.randi_range(4, 7)
		for puff in range(puffs):
			var basis := Basis().scaled(Vector3(
				_rng.randf_range(4.5, 9.5), _rng.randf_range(1.0, 1.5), _rng.randf_range(2.8, 4.8)))
			xf.append(Transform(basis, Vector3(
				cx + (puff - puffs * 0.5) * 3.4, cy + _rng.randf_range(-0.4, 0.7),
				cz + _rng.randf_range(-1.6, 1.6))))
	var cloud_mat := _mat(Color(0.98, 0.94, 0.88), 1.0)
	cloud_mat.flags_unshaded = true
	_multimesh(_cube(), cloud_mat, xf, [], false, _clouds)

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
	# cabana .glb retexturizada p/ voxel (telha/tábuas/pedra pixel-art)
	var cabin = _instance_glb("res://assets/models/eldoria_cabin_024.glb", Vector3(-9, 0.05, -15), 18.0, 1.12)
	if cabin:
		_restyle_glb(cabin)
	_static_box(Vector3(-9, 1.6, -15), Vector3(6.4, 3.2, 4.8))
	# lenha empilhada em cubos de tronco (a chaminé já vem no modelo)
	var chimney := _mat_tex("res://assets/textures/voxel_stone_brick.png", 1.6)
	var log_mat := _mat_tex("res://assets/textures/voxel_log.png", 1.0)
	for i in range(6):
		_mesh(self, _cube(), log_mat,
			Vector3(-13.8 + float(i % 3) * 0.52, 0.28 + float(i / 3) * 0.5, -13.4),
			Vector3(0, 18, 0), Vector3(0.48, 0.48, 1.5))
	# árvores .glb voxel de destaque (a floresta é MultiMesh de cubos)
	for tp in [Vector3(-16.5, 0, -19), Vector3(8.5, 0, -19.5), Vector3(-12.5, 0, 3.5)]:
		var hero_tree = _instance_glb("res://assets/models/eldoria_tree_024.glb", tp, _rng.randf_range(0, 360), 1.05)
		if hero_tree:
			_restyle_glb(hero_tree)
		_static_box(tp + Vector3(0, 1.0, 0), Vector3(0.8, 2.0, 0.8))
	# lanternas ao longo do caminho (mesma paleta aprofundada)
	var z := 18.0
	var idx := 0
	while z > -42.0:
		var side := 1.0 if idx % 2 == 0 else -1.0
		var x := _path_x(z) + 2.6 * side
		var lantern = _instance_glb("res://assets/models/eldoria_lantern_024.glb", Vector3(x, 0, z), _rng.randf_range(0, 360), 0.8)
		if lantern:
			_restyle_glb(lantern)
		if idx % 2 == 0:
			_add_omni(Vector3(x, 1.55, z), Color(1.0, 0.72, 0.38), 0.85, 7.5, idx / 2)
		z -= 8.0
		idx += 1
	# barris viram cubos de tronco, caixas de tábuas, cerca de madeira
	var wood := _mat_tex("res://assets/textures/voxel_planks.png", 1.0)
	for pos in [Vector3(-4.6, 0.42, -11.5), Vector3(-3.7, 0.42, -12.4), Vector3(-4.2, 1.26, -11.9)]:
		_mesh(self, _cube(), log_mat, pos, Vector3(0, _rng.randf_range(0, 40), 0), Vector3(0.8, 0.84, 0.8))
	for pos in [Vector3(-13.5, 0.4, -10.5), Vector3(-12.6, 0.4, -11.2), Vector3(-13.0, 1.18, -10.8)]:
		_mesh(self, _cube(), wood, pos, Vector3(0, _rng.randf_range(0, 40), 0), Vector3(0.8, 0.8, 0.8))
	var post_mat := _mat_tex("res://assets/textures/voxel_log.png", 1.0)
	for i in range(9):
		_mesh(self, _cube(), post_mat, Vector3(-16.0 + i * 1.7, 0.5, -8.6),
			Vector3.ZERO, Vector3(0.16, 1.0, 0.16))
	_mesh(self, _cube(), post_mat, Vector3(-9.2, 0.78, -8.6), Vector3.ZERO, Vector3(13.8, 0.12, 0.1))
	_mesh(self, _cube(), post_mat, Vector3(-9.2, 0.42, -8.6), Vector3.ZERO, Vector3(13.8, 0.1, 0.08))
	# poço quadrado de tijolo de pedra com telhadinho de telha voxel
	_mesh(self, _cube(), chimney, Vector3(-5.5, 0.42, -16.5), Vector3.ZERO, Vector3(1.9, 0.85, 1.9))
	_mesh(self, _cube(), _mat(Color(0.16, 0.3, 0.5), 0.3), Vector3(-5.5, 0.86, -16.5),
		Vector3.ZERO, Vector3(1.5, 0.06, 1.5))
	for side in [-1.0, 1.0]:
		_mesh(self, _cube(), post_mat, Vector3(-5.5 + 0.95 * side, 0.95, -16.5),
			Vector3.ZERO, Vector3(0.16, 1.9, 0.16))
	var roof := CylinderMesh.new()
	roof.top_radius = 0.05
	roof.bottom_radius = 1.6
	roof.height = 0.85
	roof.radial_segments = 4
	_mesh(self, roof, _mat_tex("res://assets/textures/voxel_roof.png", 1.6), Vector3(-5.5, 2.3, -16.5), Vector3(0, 45, 0))

func _multimesh(mesh: Mesh, material: Material, transforms: Array, colors: Array,
		cast_shadow := true, parent: Node = null) -> void:
	if transforms.empty():
		return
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
	if material != null:
		mmi.material_override = material
	if not cast_shadow:
		mmi.cast_shadow = GeometryInstance.SHADOW_CASTING_SETTING_OFF
	(parent if parent != null else self).add_child(mmi)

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
		if Vector2(x + 9, z + 13).length() < 7.5:
			continue
		var s := _rng.randf_range(smin, smax)
		var basis := Basis(Vector3.UP, _rng.randf_range(0, TAU)).scaled(Vector3(s, s * squash_y, s))
		out.append(Transform(basis, Vector3(x, y, z)))
	return out

# Vegetação em cubinhos balançando no vento (shader; desligado no Baixo).
func _wind_material() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode diffuse_toon, specular_disabled;
uniform float wind_strength : hint_range(0.0, 1.0) = 0.7;
void vertex() {
	float phase = WORLD_MATRIX[3][0] * 0.7 + WORLD_MATRIX[3][2] * 0.9;
	float sway = sin(TIME * 2.3 + phase) * 0.14 * wind_strength * max(VERTEX.y + 0.5, 0.0);
	VERTEX.x += sway;
	VERTEX.z += sway * 0.55;
}
void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.95;
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	_wind_mats.append(m)
	return m

func _build_scatter() -> void:
	var p: Dictionary = NextQuality.preset()
	# tufos de grama em cubinhos (não mais cones lisos)
	var tuft_colors := []
	var tuft_xf := []
	for xf in _scatter_transforms(int(p["grass_tufts"]), 0.0, 1.0, 1.0):
		var h := _rng.randf_range(0.34, 0.72)
		var w := _rng.randf_range(0.2, 0.36)
		var basis := Basis(Vector3.UP, _rng.randf_range(0, TAU)).scaled(Vector3(w, h, w))
		tuft_xf.append(Transform(basis, xf.origin + Vector3(0, h * 0.5, 0)))
		tuft_colors.append(Color(_rng.randf_range(0.05, 0.12), _rng.randf_range(0.28, 0.42), _rng.randf_range(0.13, 0.22)))
	_multimesh(_cube(), _wind_material(), tuft_xf, tuft_colors, false)
	# flores: cubinho colorido saturado em cima de caule cubinho
	var palette := [Color(0.95, 0.35, 0.55), Color(1, 0.72, 0.2), Color(0.62, 0.42, 0.98),
		Color(0.98, 0.93, 0.8), Color(0.98, 0.42, 0.3)]
	var flower_colors := []
	var flower_xf := []
	var stem_xf := []
	var stem_colors := []
	for xf in _scatter_transforms(int(p["flowers"]), 0.0, 1.0, 1.0):
		var basis := Basis(Vector3.UP, _rng.randf_range(0, TAU)).scaled(Vector3.ONE * 0.2)
		flower_xf.append(Transform(basis, xf.origin + Vector3(0, 0.38, 0)))
		flower_colors.append(palette[_rng.randi() % palette.size()])
		stem_xf.append(Transform(Basis().scaled(Vector3(0.07, 0.34, 0.07)), xf.origin + Vector3(0, 0.17, 0)))
		stem_colors.append(Color(0.18, 0.48, 0.26))
	_multimesh(_cube(), _wind_material(), flower_xf, flower_colors, false)
	_multimesh(_cube(), _wind_material(), stem_xf, stem_colors, false)
	# pedras em cubos de pedra voxel (giro só no eixo Y, leitura de bloco)
	var rock_xf := []
	for xf in _scatter_transforms(70, 0.0, 1.0, 1.0):
		var sc := _rng.randf_range(0.45, 1.5)
		var basis := Basis(Vector3.UP, float(_rng.randi_range(0, 3)) * PI * 0.5 + _rng.randf_range(-0.2, 0.2)).scaled(
			Vector3(sc, sc * _rng.randf_range(0.45, 0.75), sc * _rng.randf_range(0.8, 1.1)))
		rock_xf.append(Transform(basis, xf.origin + Vector3(0, sc * 0.22, 0)))
	_multimesh(_cube(), _mat_tex("res://assets/textures/voxel_stone.png", 1.0, Color(0.78, 0.8, 0.88)), rock_xf, [])
	# cogumelos em cubinhos perto das árvores
	var cap_xf := []
	var mush_stem_xf := []
	for xf in _scatter_transforms(36, 0.0, 1.0, 1.0):
		var sc := _rng.randf_range(0.7, 1.3)
		cap_xf.append(Transform(Basis(Vector3.UP, _rng.randf_range(0, TAU)).scaled(
			Vector3(0.42 * sc, 0.24 * sc, 0.42 * sc)), xf.origin + Vector3(0, 0.36 * sc, 0)))
		mush_stem_xf.append(Transform(Basis().scaled(Vector3(0.18 * sc, 0.3 * sc, 0.18 * sc)),
			xf.origin + Vector3(0, 0.15 * sc, 0)))
	_multimesh(_cube(), _mat(Color(0.82, 0.3, 0.24), 0.65), cap_xf, [], false)
	_multimesh(_cube(), _mat(Color(0.94, 0.88, 0.74), 0.8), mush_stem_xf, [], false)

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
		inst.scale = Vector3.ONE * 1.2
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
		_instance_glb("res://assets/models/eldoria_crystal_024.glb", p, _rng.randf_range(0, 360), _rng.randf_range(0.5, 0.8))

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
	_env.ssao_enabled = _name != "Baixo"
	for wm in _wind_mats:
		wm.set_shader_param("wind_strength", 0.0 if _name == "Baixo" else 0.7)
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
		NextEvents.emit_signal("message_shown", "As lanternas do vale brilham de novo! Obrigado, herói!")
	else:
		NextEvents.emit_signal("message_shown", "Cristal de Aurora coletado! (%d/%d)" % [crystals_collected, TOTAL_CRYSTALS])

func _process(delta: float) -> void:
	_t += delta
	if _clouds:
		_clouds.translation.x += delta * 0.8
		if _clouds.translation.x > 150.0:
			_clouds.translation.x -= 300.0
	for i in range(_crystals.size()):
		var c: Dictionary = _crystals[i]
		if c["taken"]:
			continue
		var node: Spatial = c["node"]
		node.translation.y = 0.25 + sin(_t * 1.8 + c["phase"]) * 0.16
		node.rotation.y += delta * 0.7
		if player and player.global_transform.origin.distance_to(node.global_transform.origin + Vector3(0, 0.8, 0)) < 2.1:
			_take_crystal(i)
