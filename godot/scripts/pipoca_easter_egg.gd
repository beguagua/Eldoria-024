extends Spatial
const NextUI = preload("res://next_engine/next_ui.gd")
# Easter egg da 0.2.4: "Pipoca Explosiva do Vale Duvidosa".
# Na porta da cabana há um saco de milho da marca fictícia Vale Duvidosa.
# Pegue o milho (R), plante no canteiro ao lado da cabana (R), espere crescer
# e colha (R): a pipoca EXPLODE e vira comida. Coma com C para recuperar
# vida e fôlego. O ciclo pode repetir quantas vezes quiser.
# (R/C porque Q/E já giram a câmera, F é esquiva e Espaço pula.)
#
# Teste automático (só age com argumentos, como o NextShot):
#   --pipoca-test                      ciclo completo com asserts -> PIPOCA_TEST_OK
#   --pipoca-shot=saco|canteiro|explosao --pipoca-shot-out=/caminho.png

const SACK_POS := Vector3(-10.35, 0.0, -11.15)  # ao lado da porta da cabana
const BED_POS := Vector3(-14.4, 0.0, -9.3)      # canteiro no quintal da cabana
const FACE_Y := 18.0                            # mesmo giro da cabana
const INTERACT_DIST := 2.7
const GROW_TIME := 10.0                         # segundos até ficar pronto
const MAX_MILHO := 5
const PIPOCAS_POR_COLHEITA := 3
const CURA_VIDA := 30.0
const CURA_FOLEGO := 45.0
const VIDA_MAX := 100.0
const FOLEGO_MAX := 100.0

var milho := 0        # espigas de Milho Vale Duvidosa na mochila
var pipocas := 0      # Pipocas Explosivas prontas para comer
var estado := "vazio" # vazio | crescendo | pronto
var crescimento := 0.0

var _planta: Spatial
var _caule_mat: SpatialMaterial
var _espiga: Spatial
var _espiga_mat: SpatialMaterial
var _pronto_label: Label3D
var _brilho: OmniLight
var _faiscas: Particles
var _explosao_branca: Particles
var _explosao_amarela: Particles
var _montinho: Spatial
var _montinho_t := -1.0
var _sfx_explosao: AudioStreamPlayer3D
var _sfx_comer: AudioStreamPlayer
var _sfx_pegar: AudioStreamPlayer

var _hud: CanvasLayer
var _contador: Label
var _contador_panel: PanelContainer
var _prompt: Label
var _msg_grande: Label
var _msg_t := 0.0
var _flash: ColorRect
var _flash_a := 0.0
var _t := 0.0

# modo de teste/screenshot
var _test_mode := ""
var _test_out := ""
var _test_t := 0.0
var _test_step := 0

func _ready() -> void:
	for arg in OS.get_cmdline_args():
		if arg == "--pipoca-test":
			_test_mode = "test"
		elif arg.begins_with("--pipoca-shot="):
			_test_mode = arg.split("=")[1]
		elif arg.begins_with("--pipoca-shot-out="):
			_test_out = arg.split("=", true, 1)[1]
	_build_sack()
	_build_bed()
	_build_plant()
	_build_explosion()
	_build_audio()
	_build_hud()
	_update_counter()
	print("[Pipoca] Easter egg Vale Duvidosa pronto (saco na porta, canteiro no quintal).")

# ------------------------------------------------------------------ helpers
func _mat(color: Color, rough := 0.9, emission := 0.0) -> SpatialMaterial:
	var m := SpatialMaterial.new()
	m.albedo_color = color
	m.roughness = rough
	if emission > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy = emission
	return m

func _mesh(parent: Node, mesh: Mesh, material: Material, pos: Vector3,
		rot := Vector3.ZERO, scl := Vector3.ONE) -> MeshInstance:
	var mi := MeshInstance.new()
	mi.mesh = mesh
	mi.material_override = material
	mi.translation = pos
	mi.rotation_degrees = rot
	mi.scale = scl
	parent.add_child(mi)
	return mi

func _box(parent: Node, size: Vector3, material: Material, pos: Vector3,
		rot := Vector3.ZERO) -> MeshInstance:
	var m := CubeMesh.new()
	m.size = size
	return _mesh(parent, m, material, pos, rot)

func _sphere(parent: Node, radius: float, material: Material, pos: Vector3,
		scl := Vector3.ONE) -> MeshInstance:
	var m := SphereMesh.new()
	m.radius = radius
	m.height = radius * 2.0
	m.radial_segments = 14
	m.rings = 8
	return _mesh(parent, m, material, pos, Vector3.ZERO, scl)

func _cone(parent: Node, r_bottom: float, height: float, material: Material,
		pos: Vector3, rot := Vector3.ZERO, scl := Vector3.ONE) -> MeshInstance:
	var m := CylinderMesh.new()
	m.top_radius = 0.01
	m.bottom_radius = r_bottom
	m.height = height
	m.radial_segments = 10
	return _mesh(parent, m, material, pos, rot, scl)

func _label3d(parent: Node, text: String, pos: Vector3, pixel: float,
		color: Color, billboard := false) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = NextUI.body_font(96)
	l.pixel_size = pixel
	l.modulate = color
	l.outline_modulate = Color(1, 0.97, 0.88)
	l.horizontal_alignment = Label.ALIGN_CENTER
	l.vertical_alignment = Label.VALIGN_CENTER
	l.double_sided = true
	if billboard:
		l.billboard = 1  # GeometryInstance.BILLBOARD_ENABLED
	l.translation = pos
	parent.add_child(l)
	return l

func _player() -> KinematicBody:
	var world = get_parent()
	if world and world.get("player"):
		return world.player
	return null

func _msg(text: String) -> void:
	NextEvents.emit_signal("message_shown", text)

# ------------------------------------------------------------------ saco
func _build_sack() -> void:
	var sack := Spatial.new()
	sack.translation = SACK_POS
	sack.rotation_degrees.y = FACE_Y
	add_child(sack)
	var juta := _mat(Color(0.72, 0.58, 0.38))
	var juta_escura := _mat(Color(0.58, 0.45, 0.29))
	# corpo do saco (esfera achatada) + boca dobrada
	_sphere(sack, 0.52, juta, Vector3(0, 0.42, 0), Vector3(1.0, 0.92, 0.82))
	var boca := CylinderMesh.new()
	boca.top_radius = 0.34
	boca.bottom_radius = 0.42
	boca.height = 0.22
	boca.radial_segments = 14
	_mesh(sack, boca, juta_escura, Vector3(0, 0.86, 0))
	# espigas de milho saindo do saco
	for cfg in [[-0.16, 1.12, 0.05, 14.0], [0.14, 1.18, -0.04, -18.0], [0.0, 1.24, 0.12, 4.0]]:
		var espiga := Spatial.new()
		espiga.translation = Vector3(cfg[0], cfg[1], cfg[2])
		espiga.rotation_degrees.z = cfg[3]
		sack.add_child(espiga)
		_make_cob(espiga, 0.85)
	# etiqueta da marca fictícia, virada para quem chega pela porta
	var etiqueta := _box(sack, Vector3(0.72, 0.5, 0.03), _mat(Color(0.98, 0.93, 0.8), 0.7),
		Vector3(0, 0.45, 0.43), Vector3(-6, 0, 0))
	etiqueta.cast_shadow = GeometryInstance.SHADOW_CASTING_SETTING_OFF
	_label3d(sack, "VALE\nDUVIDOSA", Vector3(0, 0.52, 0.47), 0.0021, Color(0.45, 0.16, 0.08))
	_label3d(sack, "milho de pipoca", Vector3(0, 0.27, 0.47), 0.0012, Color(0.35, 0.3, 0.2))
	# plaquinha fincada ao lado, para achar o easter egg
	var placa := Spatial.new()
	placa.translation = SACK_POS + Vector3(0.95, 0, 0.55)
	placa.rotation_degrees.y = FACE_Y
	add_child(placa)
	_box(placa, Vector3(0.09, 0.85, 0.09), _mat(Color(0.45, 0.32, 0.2)), Vector3(0, 0.42, 0))
	_box(placa, Vector3(0.95, 0.42, 0.05), _mat(Color(0.55, 0.4, 0.25)), Vector3(0, 0.95, 0))
	_label3d(placa, "Milho Vale\nDuvidosa", Vector3(0, 0.95, 0.05), 0.0016, Color(1, 0.95, 0.82))

func _make_cob(parent: Node, scl: float) -> Spatial:
	# espiga: miolo amarelo com grãozinhos + palha verde embaixo
	var cob := Spatial.new()
	cob.scale = Vector3.ONE * scl
	parent.add_child(cob)
	var amarelo := _mat(Color(0.98, 0.78, 0.22), 0.55)
	var corpo := CylinderMesh.new()
	corpo.top_radius = 0.085
	corpo.bottom_radius = 0.11
	corpo.height = 0.52
	corpo.radial_segments = 10
	_mesh(cob, corpo, amarelo, Vector3(0, 0.1, 0))
	_sphere(cob, 0.085, amarelo, Vector3(0, 0.36, 0))
	var grao := _mat(Color(1.0, 0.86, 0.35), 0.5)
	for row in range(4):
		for k in range(6):
			var a := TAU * k / 6.0 + row * 0.5
			_sphere(cob, 0.032, grao,
				Vector3(cos(a) * 0.1, -0.06 + row * 0.13, sin(a) * 0.1))
	var palha := _mat(Color(0.3, 0.62, 0.28))
	for k in range(3):
		var a := TAU * k / 3.0
		_cone(cob, 0.09, 0.42, palha,
			Vector3(cos(a) * 0.1, -0.2, sin(a) * 0.1),
			Vector3(sin(a) * 38.0, 0, -cos(a) * 38.0), Vector3(1, 1, 0.45))
	return cob

# ------------------------------------------------------------------ canteiro
func _build_bed() -> void:
	var bed := Spatial.new()
	bed.translation = BED_POS
	bed.rotation_degrees.y = FACE_Y
	add_child(bed)
	# terra fofa com sulcos
	_box(bed, Vector3(2.7, 0.28, 1.7), _mat(Color(0.32, 0.22, 0.14)), Vector3(0, 0.14, 0))
	for i in range(3):
		_box(bed, Vector3(2.5, 0.1, 0.34), _mat(Color(0.4, 0.28, 0.18)),
			Vector3(0, 0.3, -0.52 + i * 0.52))
	# moldura de madeira
	var madeira := _mat(Color(0.5, 0.36, 0.22))
	_box(bed, Vector3(2.9, 0.34, 0.14), madeira, Vector3(0, 0.17, 0.92))
	_box(bed, Vector3(2.9, 0.34, 0.14), madeira, Vector3(0, 0.17, -0.92))
	_box(bed, Vector3(0.14, 0.34, 1.98), madeira, Vector3(1.45, 0.17, 0))
	_box(bed, Vector3(0.14, 0.34, 1.98), madeira, Vector3(-1.45, 0.17, 0))
	# plaquinha do canteiro
	var placa := Spatial.new()
	placa.translation = Vector3(1.15, 0, 1.05)
	placa.rotation_degrees.y = -12.0
	bed.add_child(placa)
	_box(placa, Vector3(0.08, 0.7, 0.08), madeira, Vector3(0, 0.35, 0))
	_box(placa, Vector3(1.05, 0.4, 0.05), _mat(Color(0.55, 0.4, 0.25)), Vector3(0, 0.82, 0))
	_label3d(placa, "Canteiro Vale\nDuvidosa", Vector3(0, 0.82, 0.05), 0.0015, Color(1, 0.95, 0.82))

func _build_plant() -> void:
	_planta = Spatial.new()
	_planta.translation = BED_POS + Vector3(0, 0.32, 0)
	_planta.visible = false
	add_child(_planta)
	_caule_mat = _mat(Color(0.45, 0.78, 0.35))
	var caule := CylinderMesh.new()
	caule.top_radius = 0.035
	caule.bottom_radius = 0.055
	caule.height = 1.25
	caule.radial_segments = 8
	_mesh(_planta, caule, _caule_mat, Vector3(0, 0.62, 0))
	var folha := _mat(Color(0.3, 0.68, 0.3))
	for k in range(5):
		var a := TAU * k / 5.0
		_cone(_planta, 0.13, 0.85, folha,
			Vector3(cos(a) * 0.3, 0.45 + 0.11 * k, sin(a) * 0.3),
			Vector3(sin(a) * 62.0, 0, -cos(a) * 62.0), Vector3(1, 1, 0.35))
	_espiga = Spatial.new()
	_espiga.translation = Vector3(0.22, 0.95, 0.1)
	_espiga.rotation_degrees.z = -24.0
	_planta.add_child(_espiga)
	_make_cob(_espiga, 1.25)
	_espiga_mat = _mat(Color(0.98, 0.78, 0.22), 0.5, 0.0)
	# aviso de "pronto" + brilho + faisquinhas
	_pronto_label = _label3d(self, "PRONTO!", BED_POS + Vector3(0, 2.15, 0),
		0.0032, Color(1.0, 0.85, 0.3), true)
	_pronto_label.visible = false
	_brilho = OmniLight.new()
	_brilho.translation = BED_POS + Vector3(0, 1.5, 0)
	_brilho.light_color = Color(1.0, 0.82, 0.4)
	_brilho.light_energy = 0.0
	_brilho.omni_range = 5.0
	add_child(_brilho)
	_faiscas = _make_particles(BED_POS + Vector3(0, 1.1, 0), 26, 1.4, false,
		Color(1.0, 0.88, 0.45), 0.035, 0.55, 40.0, Vector3(0, 0.5, 0))
	_faiscas.emitting = false
	# montinho de pipoca que sobra no canteiro depois da explosão
	_montinho = Spatial.new()
	_montinho.translation = BED_POS + Vector3(0, 0.35, 0)
	_montinho.visible = false
	add_child(_montinho)
	var rng := RandomNumberGenerator.new()
	rng.seed = 777
	var branca := _mat(Color(1.0, 0.97, 0.9), 0.65)
	var amarelada := _mat(Color(1.0, 0.9, 0.62), 0.65)
	for i in range(26):
		var a := rng.randf_range(0, TAU)
		var r := rng.randf_range(0, 0.75)
		_sphere(_montinho, rng.randf_range(0.09, 0.16),
			branca if i % 3 else amarelada,
			Vector3(cos(a) * r, 0.32 - r * 0.3 + rng.randf_range(0, 0.08), sin(a) * r))

func _make_particles(pos: Vector3, amount: int, lifetime: float, one_shot: bool,
		color: Color, radius: float, velocity: float, spread: float,
		gravity: Vector3) -> Particles:
	var p := Particles.new()
	p.amount = amount
	p.lifetime = lifetime
	p.one_shot = one_shot
	p.explosiveness = 0.92 if one_shot else 0.0
	p.translation = pos
	var pm := ParticlesMaterial.new()
	pm.direction = Vector3(0, 1, 0)
	pm.spread = spread
	pm.gravity = gravity
	pm.initial_velocity = velocity
	pm.initial_velocity_random = 0.45
	pm.damping = 1.1
	pm.scale_amount = 1.0
	pm.scale_amount_random = 0.55
	pm.angular_velocity = 320.0
	pm.angular_velocity_random = 1.0
	pm.color = color
	p.process_material = pm
	var dot := SphereMesh.new()
	dot.radius = radius
	dot.height = radius * 2.0
	dot.radial_segments = 8
	dot.rings = 5
	var dot_mat := _mat(color, 0.6, 0.35)
	dot_mat.flags_unshaded = true
	dot.material = dot_mat
	p.draw_pass_1 = dot
	add_child(p)
	return p

func _build_explosion() -> void:
	var origem := BED_POS + Vector3(0, 1.25, 0)
	# pipocas branquinhas voando + grãozinhos amarelos no meio
	_explosao_branca = _make_particles(origem, 80, 1.9, true,
		Color(1.0, 0.97, 0.9), 0.1, 7.2, 40.0, Vector3(0, -10.5, 0))
	_explosao_branca.emitting = false
	_explosao_amarela = _make_particles(origem, 55, 1.6, true,
		Color(1.0, 0.8, 0.3), 0.05, 9.0, 48.0, Vector3(0, -11.5, 0))
	_explosao_amarela.emitting = false

func _build_audio() -> void:
	var vol := linear2db(max(NextSave.sfx_volume, 0.001))
	_sfx_explosao = AudioStreamPlayer3D.new()
	_sfx_explosao.stream = load("res://assets/audio/sfx_pipoca.wav")
	_sfx_explosao.bus = "SFX"
	_sfx_explosao.translation = BED_POS + Vector3(0, 1.2, 0)
	_sfx_explosao.unit_db = vol
	_sfx_explosao.max_distance = 40.0
	add_child(_sfx_explosao)
	_sfx_comer = AudioStreamPlayer.new()
	_sfx_comer.stream = load("res://assets/audio/sfx_pipoca_comer.wav")
	_sfx_comer.bus = "SFX"
	_sfx_comer.volume_db = vol
	add_child(_sfx_comer)
	_sfx_pegar = AudioStreamPlayer.new()
	_sfx_pegar.stream = load("res://assets/audio/sfx_pickup.wav")
	_sfx_pegar.bus = "SFX"
	_sfx_pegar.volume_db = vol
	add_child(_sfx_pegar)

# ------------------------------------------------------------------ HUD
func _build_hud() -> void:
	_hud = CanvasLayer.new()
	_hud.layer = 6
	add_child(_hud)
	_flash = ColorRect.new()
	_flash.color = Color(1, 0.97, 0.88, 0)
	_flash.set_anchors_preset(Control.PRESET_WIDE)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(_flash)
	# contador (canto inferior direito; aparece ao descobrir o easter egg)
	_contador_panel = NextUI.panel()
	_contador_panel.anchor_left = 1.0
	_contador_panel.anchor_right = 1.0
	_contador_panel.anchor_top = 1.0
	_contador_panel.anchor_bottom = 1.0
	_contador_panel.margin_left = -360
	_contador_panel.margin_right = -18
	_contador_panel.margin_top = -128
	_contador_panel.margin_bottom = -18
	_hud.add_child(_contador_panel)
	_contador = NextUI.label("", 22, NextUI.CREAM)
	_contador_panel.add_child(_contador)
	# dica de interação (centro, embaixo)
	_prompt = NextUI.label("", 28, NextUI.GOLD)
	_prompt.anchor_left = 0.5
	_prompt.anchor_right = 0.5
	_prompt.anchor_top = 0.8
	_prompt.anchor_bottom = 0.8
	_prompt.margin_left = -500
	_prompt.margin_right = 500
	_prompt.align = Label.ALIGN_CENTER
	_hud.add_child(_prompt)
	# mensagem gigante da explosão
	_msg_grande = NextUI.label("", 54, Color(1.0, 0.85, 0.3), true)
	_msg_grande.anchor_left = 0.5
	_msg_grande.anchor_right = 0.5
	_msg_grande.anchor_top = 0.2
	_msg_grande.anchor_bottom = 0.2
	_msg_grande.margin_left = -620
	_msg_grande.margin_right = 620
	_msg_grande.margin_top = -45
	_msg_grande.margin_bottom = 45
	_msg_grande.align = Label.ALIGN_CENTER
	_msg_grande.rect_pivot_offset = Vector2(620, 45)
	_msg_grande.modulate.a = 0.0
	_hud.add_child(_msg_grande)

func _update_counter() -> void:
	_contador_panel.visible = milho > 0 or pipocas > 0 or estado != "vazio"
	_contador.text = "Milho Vale Duvidosa: %d\nPipoca Explosiva: %d  [C] comer" % [milho, pipocas]

func _big_message(text: String) -> void:
	_msg_grande.text = text
	_msg_t = 3.2
	_msg_grande.modulate.a = 1.0
	_msg_grande.rect_scale = Vector2(1.35, 1.35)
	_msg_grande.rect_rotation = -2.5

# ------------------------------------------------------------------ ações
func pegar_milho() -> bool:
	if milho >= MAX_MILHO:
		_msg("A mochila já está cheia de Milho Vale Duvidosa!")
		return false
	milho += 1
	_sfx_pegar.pitch_scale = 1.15
	_sfx_pegar.play()
	_msg("Você pegou um Milho Vale Duvidosa! Plante no canteiro ao lado da cabana.")
	_update_counter()
	return true

func plantar() -> bool:
	if estado != "vazio":
		_msg("Já tem um milho crescendo no canteiro!")
		return false
	if milho <= 0:
		_msg("Sem milho não dá para plantar! Pegue um no saco da porta da cabana.")
		return false
	milho -= 1
	estado = "crescendo"
	crescimento = 0.0
	_montinho.visible = false
	_montinho_t = -1.0
	_planta.visible = true
	_sfx_pegar.pitch_scale = 0.8
	_sfx_pegar.play()
	_msg("Milho Vale Duvidosa plantado! Cresce rapidinho...")
	_update_plant_visual()
	_update_counter()
	return true

func colher() -> bool:
	if estado == "vazio":
		_msg("O canteiro está vazio. Plante um Milho Vale Duvidosa primeiro!")
		return false
	if estado == "crescendo":
		_msg("Calma! O milho ainda está crescendo (%d s)..." % int(ceil((1.0 - crescimento) * GROW_TIME)))
		return false
	estado = "vazio"
	crescimento = 0.0
	_planta.visible = false
	_pronto_label.visible = false
	_brilho.light_energy = 0.0
	_faiscas.emitting = false
	pipocas += PIPOCAS_POR_COLHEITA
	# A EXPLOSÃO!
	_explosao_branca.restart()
	_explosao_amarela.restart()
	_sfx_explosao.play()
	_flash_a = 0.55
	_montinho.visible = true
	_montinho.scale = Vector3.ONE
	_montinho_t = 5.0
	_big_message("PIPOCA EXPLOSIVA\nDO VALE DUVIDOSA!")
	_msg("+%d Pipoca Explosiva do Vale Duvidosa! Aperte C para comer." % PIPOCAS_POR_COLHEITA)
	# o estouro dá um pulinho no herói
	var player = _player()
	if player and player.global_transform.origin.distance_to(BED_POS) < 4.0:
		player.velocity.y = max(player.velocity.y, 6.0)
	_update_counter()
	return true

func comer() -> bool:
	if pipocas <= 0:
		_msg("Você não tem Pipoca Explosiva. Plante um milho no canteiro!")
		return false
	var player = _player()
	if not player:
		return false
	if player.health >= VIDA_MAX and player.stamina >= FOLEGO_MAX:
		_msg("Você já está cheio! Guarde a pipoca para depois.")
		return false
	pipocas -= 1
	player.health = min(VIDA_MAX, player.health + CURA_VIDA)
	player.stamina = min(FOLEGO_MAX, player.stamina + CURA_FOLEGO)
	NextEvents.emit_signal("health_changed", player.health, VIDA_MAX)
	NextEvents.emit_signal("stamina_changed", player.stamina, FOLEGO_MAX)
	_sfx_comer.play()
	_msg("Croc croc! Pipoca Explosiva: +%d de vida e +%d de fôlego." % [int(CURA_VIDA), int(CURA_FOLEGO)])
	_update_counter()
	return true

# R perto do saco pega milho; perto do canteiro planta/colhe.
func interagir() -> bool:
	var player = _player()
	if not player:
		return false
	var pos: Vector3 = player.global_transform.origin
	var d_sack := pos.distance_to(SACK_POS)
	var d_bed := pos.distance_to(BED_POS)
	if d_bed <= INTERACT_DIST and d_bed <= d_sack:
		return colher() if estado != "vazio" else plantar()
	if d_sack <= INTERACT_DIST:
		return pegar_milho()
	return false

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.scancode == KEY_R:
			interagir()
		elif event.scancode == KEY_C:
			comer()

# ------------------------------------------------------------------ crescimento
func avancar_crescimento(segundos: float) -> void:
	if estado != "crescendo":
		return
	crescimento = min(1.0, crescimento + segundos / GROW_TIME)
	_update_plant_visual()
	if crescimento >= 1.0:
		estado = "pronto"
		_pronto_label.visible = true
		_brilho.light_energy = 0.9
		_faiscas.emitting = true
		_sfx_pegar.pitch_scale = 1.5
		_sfx_pegar.play()
		_msg("O milho do Vale Duvidosa está PRONTO! Chegue perto e aperte R para colher...")
		_update_counter()

func _update_plant_visual() -> void:
	var s := 0.16 + 0.99 * crescimento
	_planta.scale = Vector3.ONE * s
	_caule_mat.albedo_color = Color(0.45, 0.78, 0.35).linear_interpolate(
		Color(0.22, 0.55, 0.24), crescimento)
	_espiga.visible = crescimento > 0.55
	if _espiga.visible:
		var es := clamp((crescimento - 0.55) / 0.45, 0.15, 1.0)
		_espiga.scale = Vector3.ONE * es

func _prompt_text() -> String:
	var player = _player()
	if not player:
		return ""
	var pos: Vector3 = player.global_transform.origin
	var d_sack := pos.distance_to(SACK_POS)
	var d_bed := pos.distance_to(BED_POS)
	if d_bed <= INTERACT_DIST and d_bed <= d_sack:
		match estado:
			"vazio":
				if milho > 0:
					return "[R] Plantar Milho Vale Duvidosa"
				return "Canteiro vazio — pegue milho no saco da porta da cabana"
			"crescendo":
				return "Milho crescendo... %d s" % int(ceil((1.0 - crescimento) * GROW_TIME))
			"pronto":
				return "[R] Colher o milho (cuidado...)"
	elif d_sack <= INTERACT_DIST:
		return "[R] Pegar Milho Vale Duvidosa"
	return ""

func _process(delta: float) -> void:
	_t += delta
	avancar_crescimento(delta)
	_prompt.text = _prompt_text()
	if estado == "pronto":
		_pronto_label.translation.y = 2.15 + sin(_t * 4.0) * 0.09
		_brilho.light_energy = 0.75 + sin(_t * 5.0) * 0.3
	if _montinho_t > 0.0:
		_montinho_t -= delta
		if _montinho_t < 1.2:
			var s := max(_montinho_t / 1.2, 0.001)
			_montinho.scale = Vector3.ONE * s
		if _montinho_t <= 0.0:
			_montinho.visible = false
	if _flash_a > 0.0:
		_flash_a = max(0.0, _flash_a - delta * 1.6)
		_flash.color.a = _flash_a
	if _msg_t > 0.0:
		_msg_t -= delta
		var k := clamp(1.0 - _msg_t / 3.2, 0.0, 1.0)
		_msg_grande.rect_scale = Vector2.ONE * lerp(1.35, 1.0, min(k * 3.0, 1.0))
		_msg_grande.rect_rotation = lerp(-2.5, 0.0, min(k * 3.0, 1.0))
		_msg_grande.modulate.a = clamp(_msg_t / 0.8, 0.0, 1.0)
	if _test_mode != "":
		_run_test(delta)

# ------------------------------------------------------------------ teste
func _run_test(delta: float) -> void:
	_test_t += delta
	var player = _player()
	if not player:
		return
	match _test_mode:
		"saco", "canteiro":
			if _test_step == 0 and _test_t > 0.6:
				_test_step = 1
				if _test_mode == "saco":
					player.translation = SACK_POS + Vector3(0.7, 0.2, 2.3)
					player.set_camera(-10.0, -0.16, 5.2)
					pegar_milho()
				else:
					player.translation = BED_POS + Vector3(2.1, 0.2, 2.0)
					player.set_camera(38.0, -0.24, 6.0)
					milho = 1
					plantar()
					avancar_crescimento(GROW_TIME)  # pronto, com brilho
				_update_counter()
			elif _test_step == 1 and _test_t > 1.6:
				_test_step = 2
				_save_shot_and_quit()
		"explosao":
			if _test_step == 0 and _test_t > 0.6:
				_test_step = 1
				player.translation = BED_POS + Vector3(2.0, 0.2, 2.1)
				player.set_camera(40.0, -0.2, 6.2)
				milho = 1
				plantar()
				avancar_crescimento(GROW_TIME)
			elif _test_step == 1 and _test_t > 1.1:
				_test_step = 2
				_test_t = 0.0
				colher()  # BOOM
			elif _test_step == 2 and _test_t > 0.45:
				_test_step = 3
				_save_shot_and_quit()
		"test":
			_run_full_test(player)

func _run_full_test(player: KinematicBody) -> void:
	match _test_step:
		0:
			if _test_t < 0.6:
				return
			_test_step = 1
			# sem milho e sem pipoca: plantar/colher/comer têm de falhar
			player.translation = BED_POS + Vector3(1.6, 0.2, 1.6)
			assert(not plantar())
			assert(not colher())
			assert(not comer())
			print("[PipocaTest] vazio OK (sem milho não planta/colhe/come)")
			# pegar milho no saco
			player.translation = SACK_POS + Vector3(0.6, 0.2, 1.6)
			assert(interagir())
			assert(milho == 1)
			print("[PipocaTest] pegou Milho Vale Duvidosa OK")
		1:
			# plantar no canteiro e tentar colher antes da hora
			player.translation = BED_POS + Vector3(1.6, 0.2, 1.6)
			assert(interagir())
			assert(estado == "crescendo" and milho == 0)
			assert(not colher())
			avancar_crescimento(GROW_TIME * 0.5)
			assert(estado == "crescendo" and crescimento > 0.45)
			avancar_crescimento(GROW_TIME)
			assert(estado == "pronto")
			print("[PipocaTest] plantou, cresceu e ficou pronto OK")
			_test_step = 2
			_test_t = 0.0
		2:
			if _test_t < 0.3:
				return
			# colher -> explosão -> +pipocas
			assert(interagir())
			assert(estado == "vazio" and pipocas == PIPOCAS_POR_COLHEITA)
			assert(_explosao_branca.emitting or _explosao_amarela.emitting)
			print("[PipocaTest] EXPLOSAO OK, pipocas=", pipocas)
			# comer machucado/cansado recupera sem passar do máximo
			player.health = 40.0
			player.stamina = 30.0
			assert(comer())
			assert(pipocas == PIPOCAS_POR_COLHEITA - 1)
			assert(player.health > 65.0 and player.health <= VIDA_MAX)
			assert(player.stamina > 70.0 and player.stamina <= FOLEGO_MAX)
			player.health = VIDA_MAX
			player.stamina = FOLEGO_MAX
			assert(not comer())  # cheio: não gasta pipoca
			print("[PipocaTest] comer recupera vida/folego OK")
			_test_step = 3
		3:
			# ciclo repete: pegar de novo e plantar de novo
			player.translation = SACK_POS + Vector3(0.6, 0.2, 1.6)
			assert(interagir() and milho == 1)
			player.translation = BED_POS + Vector3(1.6, 0.2, 1.6)
			assert(interagir() and estado == "crescendo")
			print("[PipocaTest] ciclo repete OK")
			print("PIPOCA_TEST_OK")
			get_tree().quit()

func _save_shot_and_quit() -> void:
	yield(VisualServer, "frame_post_draw")
	var img := get_viewport().get_texture().get_data()
	img.flip_y()
	var err := img.save_png(_test_out)
	print("[Pipoca] screenshot ", _test_out, " err=", err, " tamanho=", img.get_size())
	get_tree().quit()
