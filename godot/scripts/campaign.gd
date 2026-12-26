extends Spatial
# ELDORIA 1.0.0 - campanha completa "Ecos das Três Fendas" (docs/HISTORIA.md).
# Quatro dimensões jogáveis (Vale, Basalto, Cobalto, Fornalha), NPCs com
# diálogo + vozes reutilizadas (assets/audio/voice_scenes), chefões Eren /
# Vigia / Arconte, inventário, crafting, combate com combos, XP, missões
# secundárias da bíblia, três finais e epílogo. Conteúdo limpo: ninguém
# morre de forma definitiva - quem cai, descansa e levanta; os chefões são
# libertados da máquina que os prendia, não destruídos.

const NextUI = preload("res://next_engine/next_ui.gd")

const REGION_CENTERS := {
	"vale": Vector3(0, 0, -10),
	"basalto": Vector3(320, 0, 0),
	"cobalto": Vector3(640, 0, 0),
	"fornalha": Vector3(960, 0, 0),
}
const REGION_NAMES := {
	"vale": "Vale das Lanternas",
	"basalto": "Grutas de Basalto",
	"cobalto": "Fenda de Cobalto",
	"fornalha": "Fornalha Rubra",
}
const REGION_MUSIC := {
	"vale": "res://assets/audio/eldoria_exploration_theme.mp3",
	"basalto": "res://assets/audio/eldoria_basalt_theme.mp3",
	"cobalto": "res://assets/audio/eldoria_cobalt_theme.mp3",
	"fornalha": "res://assets/audio/eldoria_furnace_theme.mp3",
}
const VOICE := "res://assets/audio/voice_scenes/"
const ITEM_NAMES := {
	"madeira": "Madeira", "ferro": "Ferro", "erva": "Erva de luz",
	"fragmento": "Fragmento de Aurora", "semente": "Semente do Cobalto",
	"basalto": "Pedra de basalto", "cobalto": "Cristal de cobalto",
	"brasa": "Brasa mansa", "pocao": "Poção de luz",
	"lanterna": "Lanterna reforçada", "chave": "Chave de portal",
	"escudo": "Escudo do Vale", "medalhao": "Medalhão da irmã",
	"carta": "Carta da irmã", "mensagem": "Mensagem dos irmãos",
	"gravacao": "Gravação de Eren", "mapa": "Mapa de Bruma",
}
const RECIPES := [
	{"id": "pocao", "nome": "Poção de luz (cura 45)", "custo": {"erva": 2, "fragmento": 1}},
	{"id": "lanterna", "nome": "Lanterna reforçada (+dano)", "custo": {"madeira": 3, "ferro": 2, "fragmento": 1}},
	{"id": "escudo", "nome": "Escudo do Vale (-dano sofrido)", "custo": {"madeira": 4, "basalto": 2}},
	{"id": "chave", "nome": "Chave de portal (história)", "custo": {"ferro": 2, "cobalto": 2}},
]

var world: Node
var player: KinematicBody
var stage := 0  # etapa principal da história (ver _objective_text)
var region := "vale"
var inventory := {}
var xp := 0
var level := 1
var flags := {}
var side := {}  # progresso das missões secundárias
var ending := ""

var _npcs := []       # {name, pos, node, talk:FuncRef? -> id}
var _enemies := []    # {node, hp, max_hp, boss, name, speed, dmg, home, alive, phase}
var _pickups := []    # {node, item, taken, base_y}
var _interacts := []  # {pos, radius, label, id, done}
var _portals := []    # {pos, to, label, locked_stage}
var _t := 0.0
var _rng := RandomNumberGenerator.new()
var _music: AudioStreamPlayer
var _voice: AudioStreamPlayer
var _sfx := {}
var _dialogue := []   # fila de [nome, texto]
var _dialogue_open := false
var _dialogue_done_id := ""
var _ui: CanvasLayer
var _dlg_panel: PanelContainer
var _dlg_name: Label
var _dlg_text: Label
var _prompt: Label
var _boss_panel: PanelContainer
var _boss_label: Label
var _boss_bar: ColorRect
var _inv_panel: PanelContainer
var _inv_label: Label
var _choice_panel: PanelContainer
var _credits_panel: PanelContainer
var _attack_cd := 0.0
var _combo := 0
var _combo_timer := 0.0
var _hurt_cd := 0.0
var _started := false
var _test_mode := false
var _holders := {}  # região -> Spatial (só a região atual fica visível)

func setup(p_world: Node) -> void:
	world = p_world
	player = p_world.player

func _ready() -> void:
	_rng.seed = 777
	for arg in OS.get_cmdline_args():
		if arg == "--eldoria-test" or arg.begins_with("--eldoria-shot"):
			_test_mode = true
	_build_audio()
	_build_regions()
	_build_npcs()
	_build_enemies()
	_build_pickups()
	_build_interacts()
	_build_ui()
	_load_state()
	_apply_region_visibility()
	_apply_stage_unlocks()
	_update_objective()
	_started = true
	if not _test_mode and not flags.get("prologue_seen", false):
		# prólogo com a voz original da abertura (reutilizada)
		flags["prologue_seen"] = true
		_start_dialogue("prologue", [
			["Maela", "A luz não desapareceu. Alguém a está chamando de longe."],
			["Você", "Então por que ninguém responde?"],
			["Maela", "Porque cada reino acredita que a voz pertence a outro. Recolha os Cristais de Aurora e reacenda a lanterna antiga, por favor."],
			["Tutorial", "WASD anda, mouse/Q/E gira a câmera, T fala e usa, J ou clique ataca, TAB abre a mochila, ESC pausa. Siga os feixes de luz azul!"],
		], VOICE + "eldoria_scene_01_prologue.ogg")
	print("[Eldoria] Campanha 1.0.0 pronta. Etapa=", stage, " região=", region)

# ------------------------------------------------------------ estado/save
func _save_state() -> void:
	var data := {
		"stage": stage, "region": region, "inventory": inventory,
		"xp": xp, "level": level, "flags": flags, "side": side,
		"ending": ending,
	}
	NextSave.campaign_json = JSON.print(data)
	NextSave.save()

func _load_state() -> void:
	if not NextSave.continue_game or NextSave.campaign_json == "":
		return
	var parsed = JSON.parse(NextSave.campaign_json)
	if parsed.error != OK or not (parsed.result is Dictionary):
		return
	var d: Dictionary = parsed.result
	stage = int(d.get("stage", 0))
	region = str(d.get("region", "vale"))
	inventory = d.get("inventory", {})
	xp = int(d.get("xp", 0))
	level = int(d.get("level", 1))
	flags = d.get("flags", {})
	side = d.get("side", {})
	ending = str(d.get("ending", ""))
	# restaura coletas/objetivos já feitos
	for p in _pickups:
		if flags.get("pickup_" + p["id"], false):
			p["taken"] = true
			p["node"].visible = false
	for it in _interacts:
		if flags.get("done_" + it["id"], false):
			it["done"] = true
	for e in _enemies:
		if e["boss"] and flags.get("boss_" + e["id"], false):
			e["alive"] = false
			e["node"].visible = false
	if region != "vale":
		_teleport(region, true)
	_apply_level_stats()

func _apply_level_stats() -> void:
	if player:
		player.max_health = 100.0 + (level - 1) * 15.0
		player.max_stamina = 100.0 + (level - 1) * 10.0
		player.health = min(player.health, player.max_health)

func _gain_xp(amount: int) -> void:
	xp += amount
	var need := level * 60
	while xp >= need:
		xp -= need
		level += 1
		need = level * 60
		_apply_level_stats()
		player.health = player.max_health
		player.stamina = player.max_stamina
		_play_sfx("victory")
		NextEvents.emit_signal("message_shown", "Nível %d! Vida e fôlego aumentaram." % level)
	_save_state()

func _give(item: String, amount := 1) -> void:
	inventory[item] = int(inventory.get(item, 0)) + amount
	NextEvents.emit_signal("message_shown", "+%d %s" % [amount, ITEM_NAMES.get(item, item)])
	_save_state()

func _has(item: String, amount := 1) -> bool:
	return int(inventory.get(item, 0)) >= amount

func _take(item: String, amount := 1) -> void:
	inventory[item] = max(0, int(inventory.get(item, 0)) - amount)

# ------------------------------------------------------------------ áudio
func _build_audio() -> void:
	_music = AudioStreamPlayer.new()
	_music.bus = "Music"
	_music.volume_db = linear2db(max(NextSave.music_volume, 0.001)) - 3.0
	add_child(_music)
	_voice = AudioStreamPlayer.new()
	_voice.bus = "SFX"
	_voice.volume_db = linear2db(max(NextSave.sfx_volume, 0.001))
	add_child(_voice)
	for name in ["attack", "hit", "hurt", "craft", "portal", "victory", "pickup"]:
		var p := AudioStreamPlayer.new()
		p.stream = load("res://assets/audio/sfx_%s.wav" % name)
		p.bus = "SFX"
		p.volume_db = linear2db(max(NextSave.sfx_volume, 0.001))
		add_child(p)
		_sfx[name] = p
	_play_music(region)

func _play_music(reg: String) -> void:
	var path: String = REGION_MUSIC.get(reg, REGION_MUSIC["vale"])
	var stream = load(path)
	if stream is AudioStreamMP3:
		stream.loop = true
	if _music.stream != stream:
		_music.stream = stream
		_music.play()

func _play_voice(path: String) -> void:
	if path == "" or not ResourceLoader.exists(path):
		return
	_voice.stream = load(path)
	_voice.play()
	_music.volume_db = linear2db(max(NextSave.music_volume, 0.001)) - 13.0

func _play_sfx(name: String) -> void:
	if _sfx.has(name):
		_sfx[name].play()

# ------------------------------------------------------------- construção
func _mat(color: Color, emission := 0.0) -> SpatialMaterial:
	var m := SpatialMaterial.new()
	m.albedo_color = color
	m.roughness = 0.9
	m.params_diffuse_mode = SpatialMaterial.DIFFUSE_TOON
	if emission > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy = emission
	return m

func _tex_mat(tex: String, uv: float, tint := Color(1, 1, 1)) -> SpatialMaterial:
	var m := SpatialMaterial.new()
	m.albedo_texture = load("res://assets/textures/" + tex + ".png")
	m.albedo_color = tint
	m.uv1_scale = Vector3(uv, uv, uv)
	m.roughness = 0.95
	m.params_diffuse_mode = SpatialMaterial.DIFFUSE_TOON
	return m

var _cube_mesh: CubeMesh
func _box(parent: Node, pos: Vector3, size: Vector3, mat: Material, rot_y := 0.0) -> MeshInstance:
	if _cube_mesh == null:
		_cube_mesh = CubeMesh.new()
		_cube_mesh.size = Vector3.ONE
	var mi := MeshInstance.new()
	mi.mesh = _cube_mesh
	mi.material_override = mat
	mi.translation = pos
	mi.scale = size
	mi.rotation_degrees.y = rot_y
	if parent == self:
		parent = _holder_for(pos)
	parent.add_child(mi)
	return mi

func _solid(pos: Vector3, size: Vector3) -> void:
	var body := StaticBody.new()
	body.translation = pos
	var shape := CollisionShape.new()
	var box := BoxShape.new()
	box.extents = size * 0.5
	shape.shape = box
	body.add_child(shape)
	_holder_for(pos).add_child(body)

func _label3d(parent: Node, text: String, pos: Vector3, color := Color(1, 0.92, 0.7)) -> void:
	var l := Label3D.new()
	l.text = text
	l.pixel_size = 0.012
	l.modulate = color
	l.billboard = SpatialMaterial.BILLBOARD_ENABLED
	l.translation = pos
	if parent == self:
		parent = _holder_for(pos)
	parent.add_child(l)

func _holder_for(pos: Vector3) -> Spatial:
	var reg := "vale"
	if pos.x > 800.0: reg = "fornalha"
	elif pos.x > 480.0: reg = "cobalto"
	elif pos.x > 160.0: reg = "basalto"
	if not _holders.has(reg):
		var h := Spatial.new()
		h.name = "Regiao_" + reg
		add_child(h)
		_holders[reg] = h
	return _holders[reg]

func _apply_region_visibility() -> void:
	for reg in _holders:
		_holders[reg].visible = (reg == region)

func _build_regions() -> void:
	_build_basalto(REGION_CENTERS["basalto"])
	_build_cobalto(REGION_CENTERS["cobalto"])
	_build_fornalha(REGION_CENTERS["fornalha"])
	# portais de ida (Vale -> cada dimensão, conforme a história avança)
	_add_portal(Vector3(-26, 0, -34), "basalto", "Portal das Grutas de Basalto", 1)
	_add_portal(Vector3(26, 0, -34), "cobalto", "Portal da Fenda de Cobalto", 3)
	_add_portal(Vector3(0, 0, -46), "fornalha", "Portal da Fornalha Rubra", 5)

func _region_ground(center: Vector3, tex: String, tint: Color, size := 120.0) -> void:
	var ground := PlaneMesh.new()
	ground.size = Vector2(size, size)
	var mi := MeshInstance.new()
	mi.mesh = ground
	mi.material_override = _tex_mat(tex, size / 2.0, tint)
	mi.translation = center
	_holder_for(center).add_child(mi)
	_solid(center + Vector3(0, -0.6, 0), Vector3(size, 1.0, size))
	# muros de blocos nas bordas (leitura voxel + limite do mapa)
	var wall_mat := _tex_mat("voxel_stone", 6.0, tint)
	var half := size * 0.5 - 4.0
	for side in range(4):
		var pos := center
		var sz := Vector3(size, 7.0, 3.0)
		if side == 0: pos += Vector3(0, 3.0, -half)
		elif side == 1: pos += Vector3(0, 3.0, half)
		elif side == 2:
			pos += Vector3(-half, 3.0, 0)
			sz = Vector3(3.0, 7.0, size)
		else:
			pos += Vector3(half, 3.0, 0)
			sz = Vector3(3.0, 7.0, size)
		_box(self, pos, sz, wall_mat)
		_solid(pos, sz)

func _scatter_blocks(center: Vector3, count: int, tex: String, tint: Color,
		smin: float, smax: float, avoid_r := 8.0) -> void:
	var mat := _tex_mat(tex, 1.0, tint)
	var xf := []
	for i in range(count):
		var x := _rng.randf_range(-48.0, 48.0)
		var z := _rng.randf_range(-48.0, 48.0)
		if Vector2(x, z).length() < avoid_r:
			continue
		var sc := _rng.randf_range(smin, smax)
		var h := sc * _rng.randf_range(0.6, 2.2)
		var pos := center + Vector3(x, h * 0.5 - 0.1, z)
		var basis := Basis(Vector3.UP, float(_rng.randi_range(0, 3)) * PI * 0.5).scaled(Vector3(sc, h, sc))
		xf.append(Transform(basis, pos))
		if sc > 2.2:
			_solid(pos, Vector3(sc, h, sc))
	if xf.empty():
		return
	if _cube_mesh == null:
		_cube_mesh = CubeMesh.new()
		_cube_mesh.size = Vector3.ONE
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _cube_mesh
	mm.instance_count = xf.size()
	for i in range(xf.size()):
		mm.set_instance_transform(i, xf[i])
	var mmi := MultiMeshInstance.new()
	mmi.multimesh = mm
	mmi.material_override = mat
	_holder_for(center).add_child(mmi)

func _build_basalto(c: Vector3) -> void:
	# Grutas de Basalto: pedra escura azulada, trilhos, abrigos, máquina de Eren
	_region_ground(c, "voxel_stone", Color(0.42, 0.46, 0.62))
	_scatter_blocks(c, 90, "voxel_stone", Color(0.36, 0.4, 0.58), 1.2, 4.2)
	_scatter_blocks(c, 40, "voxel_stone_brick", Color(0.5, 0.48, 0.6), 1.0, 2.4)
	# trilhos abandonados (dormentes + trilhos de ferro)
	var wood := _tex_mat("voxel_log", 1.0)
	var iron := _mat(Color(0.45, 0.48, 0.55))
	for i in range(26):
		var z := 40.0 - i * 3.2
		_box(self, c + Vector3(0, 0.12, z), Vector3(3.2, 0.24, 0.8), wood)
	for side in [-1.0, 1.0]:
		_box(self, c + Vector3(1.1 * side, 0.32, 0), Vector3(0.22, 0.18, 84.0), iron)
	# abrigos dos mineiros (casinhas de pedra com telha)
	for pos in [Vector3(-20, 0, -8), Vector3(19, 0, 6), Vector3(-17, 0, 18), Vector3(22, 0, -22)]:
		_box(self, c + pos + Vector3(0, 1.6, 0), Vector3(6.5, 3.2, 5.5),
			_tex_mat("voxel_stone_brick", 2.0, Color(0.72, 0.7, 0.78)))
		_box(self, c + pos + Vector3(0, 3.7, 0), Vector3(7.4, 1.0, 6.4),
			_tex_mat("voxel_roof", 2.0, Color(0.7, 0.62, 0.66)))
		_box(self, c + pos + Vector3(0, 1.1, 2.85), Vector3(1.3, 2.2, 0.2), _mat(Color(0.25, 0.18, 0.12)))
		_box(self, c + pos + Vector3(1.8, 1.9, 2.85), Vector3(0.9, 0.9, 0.2),
			_mat(Color(1.0, 0.75, 0.4), 1.2))
		_solid(c + pos + Vector3(0, 1.6, 0), Vector3(6.5, 3.2, 5.5))
	# máquina drenadora de Eren: torre de ferro + núcleo brilhante + válvulas
	var mach := c + Vector3(0, 0, -34)
	_box(self, mach + Vector3(0, 4.0, 0), Vector3(7.0, 8.0, 7.0), _mat(Color(0.3, 0.32, 0.42)))
	_box(self, mach + Vector3(0, 9.0, 0), Vector3(4.5, 2.2, 4.5), _mat(Color(0.38, 0.4, 0.5)))
	_box(self, mach + Vector3(0, 5.2, 3.7), Vector3(2.4, 2.4, 0.5), _mat(Color(0.4, 0.85, 1.0), 2.0))
	for side in [-1.0, 1.0]:
		_box(self, mach + Vector3(5.2 * side, 2.6, 0), Vector3(1.4, 5.2, 1.4), _mat(Color(0.5, 0.36, 0.2)))
	_solid(mach + Vector3(0, 4.0, 0), Vector3(7.0, 8.0, 7.0))
	_label3d(self, "Máquina de drenagem", mach + Vector3(0, 11.2, 0), Color(0.6, 0.9, 1.0))
	# memorial dos mineiros
	_box(self, c + Vector3(-10, 1.4, -26), Vector3(3.4, 2.8, 0.8),
		_tex_mat("voxel_stone_brick", 1.5, Color(0.8, 0.8, 0.88)))
	_label3d(self, "Memorial dos mineiros", c + Vector3(-10, 3.6, -26))
	_add_portal(c + Vector3(0, 0, 46), "vale", "Voltar ao Vale das Lanternas", 0)

func _build_cobalto(c: Vector3) -> void:
	# Fenda de Cobalto: ilhas de pedra azul, pontes, cristais que guardam vozes
	_region_ground(c, "voxel_stone", Color(0.45, 0.58, 0.95))
	_scatter_blocks(c, 70, "voxel_stone", Color(0.4, 0.55, 0.95), 1.2, 3.8)
	_scatter_blocks(c, 34, "voxel_water", Color(0.7, 0.85, 1.0), 1.4, 3.0)
	# cristais de cobalto brilhantes em cubos
	for i in range(26):
		var x := _rng.randf_range(-46.0, 46.0)
		var z := _rng.randf_range(-46.0, 46.0)
		if Vector2(x, z).length() < 9.0:
			continue
		var h := _rng.randf_range(1.2, 3.6)
		_box(self, c + Vector3(x, h * 0.5, z), Vector3(0.8, h, 0.8),
			_mat(Color(0.25, 0.5, 1.0), 1.1), _rng.randf_range(0, 45))
	# três pontes flexíveis (ativar na história)
	for i in range(3):
		var bx := -24.0 + i * 24.0
		var bridge := Spatial.new()
		bridge.translation = c + Vector3(bx, 0, -18)
		_holder_for(c).add_child(bridge)
		for s in range(7):
			_box(bridge, Vector3(0, 0.5 + sin(s * 0.9) * 0.35, -s * 2.2),
				Vector3(3.4, 0.35, 2.0), _tex_mat("voxel_planks", 1.0, Color(0.75, 0.8, 1.0)))
		_box(bridge, Vector3(-2.2, 1.6, 0), Vector3(0.7, 3.2, 0.7), _mat(Color(0.25, 0.45, 0.95), 0.8))
		_box(bridge, Vector3(2.2, 1.6, 0), Vector3(0.7, 3.2, 0.7), _mat(Color(0.25, 0.45, 0.95), 0.8))
		_label3d(self, "Ponte %d" % (i + 1), c + Vector3(bx, 4.2, -18), Color(0.65, 0.85, 1.0))
	# estação do Vigia
	var st := c + Vector3(0, 0, -38)
	_box(self, st + Vector3(0, 3.4, 0), Vector3(8.0, 6.8, 6.0), _mat(Color(0.22, 0.34, 0.72)))
	_box(self, st + Vector3(0, 7.6, 0), Vector3(3.0, 1.8, 3.0), _mat(Color(0.35, 0.65, 1.0), 1.6))
	_solid(st + Vector3(0, 3.4, 0), Vector3(8.0, 6.8, 6.0))
	_label3d(self, "Estação do Vigia", st + Vector3(0, 9.4, 0), Color(0.65, 0.85, 1.0))
	_add_portal(c + Vector3(0, 0, 46), "vale", "Voltar ao Vale das Lanternas", 0)

func _build_fornalha(c: Vector3) -> void:
	# Fornalha Rubra: pedra quente, brasa, casas aquecidas, coração da máquina
	_region_ground(c, "voxel_stone", Color(0.78, 0.5, 0.42))
	_scatter_blocks(c, 80, "voxel_stone", Color(0.62, 0.4, 0.36), 1.2, 4.0)
	_scatter_blocks(c, 30, "voxel_roof", Color(0.95, 0.6, 0.45), 1.0, 2.2)
	# rio de brasa mansa em blocos (não machuca: é calor contido)
	for i in range(16):
		_box(self, c + Vector3(-40.0 + i * 5.2, 0.12, 14.0 + sin(i * 0.8) * 3.0),
			Vector3(5.0, 0.24, 3.4), _mat(Color(1.0, 0.45, 0.16), 1.3))
	# casas da cidade aquecida
	for pos in [Vector3(-22, 0, -6), Vector3(21, 0, 2), Vector3(-19, 0, 24), Vector3(24, 0, -20), Vector3(-30, 0, -24)]:
		_box(self, c + pos + Vector3(0, 1.7, 0), Vector3(6.0, 3.4, 5.5),
			_tex_mat("voxel_planks", 2.0, Color(1.0, 0.82, 0.7)))
		_box(self, c + pos + Vector3(0, 4.0, 0), Vector3(6.9, 1.1, 6.4),
			_tex_mat("voxel_roof", 2.0))
		_box(self, c + pos + Vector3(1.6, 2.0, 2.85), Vector3(1.0, 1.0, 0.2),
			_mat(Color(1.0, 0.8, 0.45), 1.4))
		_box(self, c + pos + Vector3(-1.8, 5.4, 0), Vector3(0.9, 2.2, 0.9),
			_tex_mat("voxel_stone_brick", 1.0))
		_solid(c + pos + Vector3(0, 1.7, 0), Vector3(6.0, 3.4, 5.5))
	# coração da Fornalha: núcleo gigante que canta
	var core := c + Vector3(0, 0, -36)
	_box(self, core + Vector3(0, 2.0, 0), Vector3(12.0, 4.0, 9.0), _mat(Color(0.4, 0.26, 0.24)))
	_box(self, core + Vector3(0, 7.5, 0), Vector3(5.5, 7.0, 5.5), _mat(Color(1.0, 0.5, 0.2), 1.8))
	_box(self, core + Vector3(0, 12.2, 0), Vector3(3.0, 2.4, 3.0), _mat(Color(1.0, 0.75, 0.35), 2.2))
	for side in [-1.0, 1.0]:
		_box(self, core + Vector3(8.0 * side, 4.5, 0), Vector3(2.2, 9.0, 2.2), _mat(Color(0.45, 0.3, 0.26)))
	_solid(core + Vector3(0, 3.0, 0), Vector3(12.0, 6.0, 9.0))
	_label3d(self, "Coração da Fornalha", core + Vector3(0, 14.6, 0), Color(1.0, 0.8, 0.55))
	_add_portal(c + Vector3(0, 0, 46), "vale", "Voltar ao Vale das Lanternas", 0)

func _add_portal(pos: Vector3, to: String, label: String, locked_stage: int) -> void:
	var holder := Spatial.new()
	holder.translation = pos
	_holder_for(pos).add_child(holder)
	var col := Color(0.45, 0.85, 1.0)
	if to == "basalto": col = Color(0.55, 0.6, 0.95)
	elif to == "cobalto": col = Color(0.3, 0.55, 1.0)
	elif to == "fornalha": col = Color(1.0, 0.55, 0.25)
	elif to == "vale": col = Color(0.55, 0.95, 0.6)
	for side in [-1.0, 1.0]:
		_box(holder, Vector3(1.9 * side, 2.2, 0), Vector3(0.8, 4.4, 0.8),
			_tex_mat("voxel_stone_brick", 1.2, Color(0.85, 0.85, 0.95)))
	_box(holder, Vector3(0, 4.7, 0), Vector3(4.6, 0.8, 0.9),
		_tex_mat("voxel_stone_brick", 1.2, Color(0.85, 0.85, 0.95)))
	var veil := _box(holder, Vector3(0, 2.2, 0), Vector3(3.0, 4.4, 0.25), _mat(col, 1.5))
	veil.material_override.flags_transparent = true
	veil.material_override.albedo_color.a = 0.55
	_label3d(holder, label, Vector3(0, 5.8, 0))
	_portals.append({"pos": pos, "to": to, "label": label, "locked_stage": locked_stage, "veil": veil})

# ------------------------------------------------------------------- NPCs
func _make_person(colors: Dictionary, scale_f := 1.0) -> Spatial:
	# Personagem quadradinho chunky: cabeça, tronco, braços, pernas, olhos.
	var root := Spatial.new()
	var skin = _mat(colors.get("skin", Color(0.96, 0.76, 0.58)))
	var cloth := _mat(colors["cloth"])
	var pants = _mat(colors.get("pants", Color(0.32, 0.26, 0.2)))
	var hair = _mat(colors.get("hair", Color(0.3, 0.18, 0.1)))
	for side in [-1.0, 1.0]:
		_box(root, Vector3(0.17 * side, 0.38, 0), Vector3(0.3, 0.76, 0.34), pants)
		_box(root, Vector3(0.17 * side, 0.07, 0.04), Vector3(0.32, 0.14, 0.46), _mat(Color(0.25, 0.16, 0.1)))
		_box(root, Vector3(0.52 * side, 1.08, 0), Vector3(0.26, 0.78, 0.3), cloth)
		_box(root, Vector3(0.52 * side, 0.64, 0), Vector3(0.24, 0.2, 0.26), skin)
	_box(root, Vector3(0, 1.12, 0), Vector3(0.78, 0.82, 0.44), cloth)
	_box(root, Vector3(0, 0.78, 0), Vector3(0.8, 0.16, 0.46), _mat(Color(0.4, 0.26, 0.14)))
	_box(root, Vector3(0, 1.86, 0), Vector3(0.62, 0.62, 0.58), skin)
	_box(root, Vector3(0, 2.2, -0.03), Vector3(0.68, 0.22, 0.64), hair)
	_box(root, Vector3(0, 1.98, -0.3), Vector3(0.68, 0.5, 0.1), hair)
	for side in [-1.0, 1.0]:
		_box(root, Vector3(0.15 * side, 1.9, 0.3), Vector3(0.09, 0.13, 0.03), _mat(Color(0.1, 0.09, 0.14)))
	if colors.has("hat"):
		_box(root, Vector3(0, 2.36, 0), Vector3(0.95, 0.1, 0.95), _mat(colors["hat"]))
		_box(root, Vector3(0, 2.52, 0), Vector3(0.55, 0.3, 0.55), _mat(colors["hat"]))
	if colors.has("cape"):
		_box(root, Vector3(0, 1.15, -0.3), Vector3(0.72, 1.25, 0.1), _mat(colors["cape"]))
	if colors.has("glow"):
		_box(root, Vector3(0.68, 0.85, 0.18), Vector3(0.24, 0.32, 0.24),
			_mat(colors["glow"], 1.6))
	root.scale = Vector3.ONE * scale_f
	return root

func _add_npc(id: String, name: String, pos: Vector3, colors: Dictionary, scale_f := 1.0) -> void:
	var node := _make_person(colors, scale_f)
	node.translation = pos
	node.rotation_degrees.y = 180.0
	_holder_for(pos).add_child(node)
	_label3d(self, name, pos + Vector3(0, 2.75 * scale_f, 0))
	_npcs.append({"id": id, "name": name, "pos": pos, "node": node, "base_y": pos.y})

func _build_npcs() -> void:
	_add_npc("maela", "Maela", Vector3(-3.2, 0, -6.0),
		{"cloth": Color(0.16, 0.3, 0.62), "hair": Color(0.85, 0.85, 0.88),
		 "cape": Color(0.85, 0.68, 0.3), "glow": Color(1.0, 0.75, 0.35)})
	_add_npc("orin", "Orin", Vector3(-6.5, 0, -11.0),
		{"cloth": Color(0.55, 0.36, 0.18), "hair": Color(0.2, 0.12, 0.08)})
	_add_npc("tessa", "Tessa", Vector3(7.5, 0, -2.0),
		{"cloth": Color(0.35, 0.58, 0.28), "hair": Color(0.12, 0.1, 0.1),
		 "hat": Color(0.9, 0.78, 0.45)})
	_add_npc("bruma", "Bruma", Vector3(2.5, 0, -18.0),
		{"cloth": Color(0.42, 0.3, 0.62), "hair": Color(0.35, 0.2, 0.45),
		 "cape": Color(0.25, 0.2, 0.45)})
	var b: Vector3 = REGION_CENTERS["basalto"]
	_add_npc("eren_npc", "Eren", b + Vector3(6, 0, -26),
		{"cloth": Color(0.32, 0.34, 0.45), "hair": Color(0.5, 0.5, 0.55),
		 "cape": Color(0.2, 0.2, 0.28)}, 1.18)
	var c: Vector3 = REGION_CENTERS["cobalto"]
	_add_npc("sera", "Sera", c + Vector3(-6, 0, -12),
		{"cloth": Color(0.2, 0.42, 0.85), "hair": Color(0.15, 0.2, 0.4),
		 "cape": Color(0.5, 0.75, 1.0), "glow": Color(0.45, 0.8, 1.0)})
	var f: Vector3 = REGION_CENTERS["fornalha"]
	_add_npc("asha", "Asha", f + Vector3(7, 0, -24),
		{"cloth": Color(0.72, 0.3, 0.18), "hair": Color(0.25, 0.1, 0.08),
		 "cape": Color(0.95, 0.55, 0.2), "glow": Color(1.0, 0.6, 0.25)})

# ---------------------------------------------------------------- inimigos
func _make_shadow(scale_f: float, tint: Color) -> Spatial:
	# Criatura do Vazio: cubos escuros com olhos brilhantes (sem terror).
	var root := Spatial.new()
	var body := _mat(tint)
	_box(root, Vector3(0, 0.85, 0), Vector3(0.95, 1.1, 0.8), body)
	_box(root, Vector3(0, 1.75, 0), Vector3(0.72, 0.66, 0.66), body)
	for side in [-1.0, 1.0]:
		_box(root, Vector3(0.62 * side, 0.95, 0), Vector3(0.3, 1.0, 0.34), body)
		_box(root, Vector3(0.24 * side, 0.28, 0), Vector3(0.34, 0.56, 0.38), body)
		_box(root, Vector3(0.17 * side, 1.82, 0.34), Vector3(0.11, 0.11, 0.04),
			_mat(Color(0.65, 0.85, 1.0), 2.0))
	_box(root, Vector3(0, 1.35, 0.42), Vector3(0.34, 0.34, 0.06),
		_mat(Color(0.45, 0.7, 1.0), 1.4))
	root.scale = Vector3.ONE * scale_f
	return root

func _add_enemy(id: String, name: String, pos: Vector3, hp: float, dmg: float,
		speed: float, scale_f: float, tint: Color, boss := false, min_stage := 0) -> void:
	var node := _make_shadow(scale_f, tint)
	node.translation = pos
	_holder_for(pos).add_child(node)
	if boss:
		_label3d(self, name, pos + Vector3(0, 2.6 * scale_f, 0), Color(1.0, 0.75, 0.6))
	_enemies.append({
		"id": id, "name": name, "node": node, "hp": hp, "max_hp": hp,
		"dmg": dmg, "speed": speed, "home": pos, "alive": true,
		"boss": boss, "min_stage": min_stage, "attack_cd": 0.0,
		"enraged": false, "scale": scale_f,
	})

func _build_enemies() -> void:
	var dark := Color(0.16, 0.15, 0.3)
	var b: Vector3 = REGION_CENTERS["basalto"]
	for i in range(5):
		_add_enemy("sombra_b%d" % i, "Sombra do Vazio",
			b + Vector3(_rng.randf_range(-30, 30), 0, _rng.randf_range(-30, 25)),
			55.0, 8.0, 3.4, 1.0, dark, false, 1)
	_add_enemy("eren", "Eren, o Escavador de Cinzas", b + Vector3(0, 0, -24),
		320.0, 15.0, 3.0, 1.65, Color(0.3, 0.3, 0.42), true, 1)
	var c: Vector3 = REGION_CENTERS["cobalto"]
	for i in range(5):
		_add_enemy("sombra_c%d" % i, "Sombra do Vazio",
			c + Vector3(_rng.randf_range(-32, 32), 0, _rng.randf_range(-32, 25)),
			75.0, 10.0, 3.8, 1.05, Color(0.14, 0.2, 0.42), false, 3)
	_add_enemy("vigia", "Vigia de Cobalto", c + Vector3(0, 0, -30),
		430.0, 17.0, 3.4, 1.75, Color(0.18, 0.3, 0.62), true, 3)
	var f: Vector3 = REGION_CENTERS["fornalha"]
	for i in range(6):
		_add_enemy("sombra_f%d" % i, "Sombra do Vazio",
			f + Vector3(_rng.randf_range(-34, 34), 0, _rng.randf_range(-30, 26)),
			95.0, 12.0, 4.1, 1.1, Color(0.3, 0.16, 0.2), false, 5)
	_add_enemy("arconte", "A Arconte da Fornalha", f + Vector3(0, 0, -27),
		580.0, 20.0, 3.7, 1.9, Color(0.45, 0.2, 0.18), true, 5)

# ----------------------------------------------------------------- coletas
func _add_pickup(id: String, item: String, pos: Vector3, color: Color, amount := 1) -> void:
	var holder := Spatial.new()
	holder.translation = pos + Vector3(0, 0.65, 0)
	_holder_for(pos).add_child(holder)
	_box(holder, Vector3.ZERO, Vector3(0.55, 0.55, 0.55), _mat(color, 0.9), 45.0)
	_pickups.append({"id": id, "item": item, "node": holder, "taken": false,
		"base_y": pos.y + 0.65, "amount": amount, "phase": _rng.randf() * TAU})

func _build_pickups() -> void:
	# Vale: recursos de crafting e viveiro da Tessa
	var vale_items := [
		["madeira", Vector3(-14, 0, 2), Color(0.55, 0.38, 0.2)],
		["madeira", Vector3(12, 0, 6), Color(0.55, 0.38, 0.2)],
		["madeira", Vector3(-18, 0, -24), Color(0.55, 0.38, 0.2)],
		["madeira", Vector3(16, 0, -26), Color(0.55, 0.38, 0.2)],
		["ferro", Vector3(9, 0, -14), Color(0.7, 0.72, 0.78)],
		["ferro", Vector3(-12, 0, -30), Color(0.7, 0.72, 0.78)],
		["erva", Vector3(5, 0, 2), Color(0.4, 0.85, 0.45)],
		["erva", Vector3(-7, 0, 6), Color(0.4, 0.85, 0.45)],
		["erva", Vector3(14, 0, -8), Color(0.4, 0.85, 0.45)],
		["fragmento", Vector3(0, 0, -24), Color(0.5, 0.9, 1.0)],
		["fragmento", Vector3(-20, 0, -14), Color(0.5, 0.9, 1.0)],
	]
	for i in range(vale_items.size()):
		_add_pickup("vale_%d" % i, vale_items[i][0], vale_items[i][1], vale_items[i][2])
	var b: Vector3 = REGION_CENTERS["basalto"]
	for i in range(4):
		_add_pickup("basalto_pedra_%d" % i, "basalto",
			b + Vector3(_rng.randf_range(-34, 34), 0, _rng.randf_range(-30, 30)),
			Color(0.4, 0.42, 0.55))
	for i in range(3):
		_add_pickup("basalto_ferro_%d" % i, "ferro",
			b + Vector3(_rng.randf_range(-30, 30), 0, _rng.randf_range(-28, 28)),
			Color(0.7, 0.72, 0.78))
	_add_pickup("basalto_fragmento", "fragmento", b + Vector3(14, 0, -30), Color(0.5, 0.9, 1.0))
	var c: Vector3 = REGION_CENTERS["cobalto"]
	for i in range(5):
		_add_pickup("cobalto_cristal_%d" % i, "cobalto",
			c + Vector3(_rng.randf_range(-36, 36), 0, _rng.randf_range(-34, 30)),
			Color(0.3, 0.55, 1.0))
	for i in range(3):  # sementes da missão da Tessa
		_add_pickup("semente_%d" % i, "semente",
			c + [Vector3(-18, 0, 8), Vector3(16, 0, -4), Vector3(8, 0, 22)][i],
			Color(0.65, 0.95, 0.4))
	_add_pickup("cobalto_fragmento", "fragmento", c + Vector3(-14, 0, -28), Color(0.5, 0.9, 1.0))
	var f: Vector3 = REGION_CENTERS["fornalha"]
	for i in range(4):
		_add_pickup("brasa_%d" % i, "brasa",
			f + Vector3(_rng.randf_range(-34, 34), 0, _rng.randf_range(-26, 28)),
			Color(1.0, 0.55, 0.2))
	_add_pickup("fornalha_fragmento", "fragmento", f + Vector3(16, 0, -26), Color(0.5, 0.9, 1.0))
	_add_pickup("fornalha_erva", "erva", f + Vector3(-16, 0, 10), Color(0.4, 0.85, 0.45))

# -------------------------------------------------------------- interações
func _add_interact(id: String, pos: Vector3, label: String, radius := 3.2) -> void:
	_interacts.append({"id": id, "pos": pos, "label": label, "radius": radius, "done": false})

func _build_interacts() -> void:
	# lanterna antiga do Vale (fim do Capítulo I)
	var lantern_pos := Vector3(0, 0, -20)
	var inst = load("res://assets/models/eldoria_lantern_024.glb").instance()
	inst.translation = lantern_pos
	inst.scale = Vector3.ONE * 2.2
	_holder_for(lantern_pos).add_child(inst)
	_label3d(self, "Lanterna antiga", lantern_pos + Vector3(0, 4.6, 0), Color(1.0, 0.85, 0.5))
	_add_interact("lanterna_antiga", lantern_pos, "Reacender a lanterna antiga", 4.0)
	# bancada do Orin (crafting)
	_box(self, Vector3(-6.5, 0.55, -13.5), Vector3(2.6, 1.1, 1.4), _tex_mat("voxel_planks", 1.0))
	_label3d(self, "Bancada do Orin (crafting)", Vector3(-6.5, 2.2, -13.5))
	_add_interact("bancada", Vector3(-6.5, 0, -13.5), "Usar a bancada (crafting)", 3.6)
	# marcos do mapa de Bruma (missão secundária)
	for i in range(3):
		var mp: Vector3 = [Vector3(-30, 0, -38), Vector3(32, 0, -20), Vector3(-34, 0, 14)][i]
		_box(self, mp + Vector3(0, 1.5, 0), Vector3(0.8, 3.0, 0.8),
			_tex_mat("voxel_stone_brick", 1.0, Color(0.8, 0.75, 0.95)))
		_box(self, mp + Vector3(0, 3.3, 0), Vector3(0.6, 0.6, 0.6), _mat(Color(0.7, 0.55, 1.0), 1.2), 45.0)
		_add_interact("marco_%d" % i, mp, "Marcar no mapa de Bruma (%d/3)" % (i + 1))
	var b: Vector3 = REGION_CENTERS["basalto"]
	# três válvulas da máquina de Eren
	for i in range(3):
		var vp: Vector3 = b + [Vector3(-13, 0, -30), Vector3(13, 0, -30), Vector3(0, 0, -16)][i]
		_box(self, vp + Vector3(0, 0.9, 0), Vector3(1.1, 1.8, 1.1), _mat(Color(0.55, 0.4, 0.22)))
		_box(self, vp + Vector3(0, 2.1, 0), Vector3(1.3, 0.35, 1.3), _mat(Color(0.9, 0.35, 0.25), 0.5))
		_label3d(self, "Válvula %d" % (i + 1), vp + Vector3(0, 3.2, 0), Color(1.0, 0.8, 0.6))
		_add_interact("valvula_%d" % i, vp, "Girar a válvula %d/3" % (i + 1))
	_add_interact("memorial", b + Vector3(-10, 0, -26), "Ouvir a gravação no memorial", 3.6)
	var c: Vector3 = REGION_CENTERS["cobalto"]
	for i in range(3):
		_add_interact("ponte_%d" % i, c + Vector3(-24.0 + i * 24.0, 0, -15),
			"Reativar a ponte %d/3" % (i + 1), 4.0)
	var f: Vector3 = REGION_CENTERS["fornalha"]
	# três âncoras do núcleo
	for i in range(3):
		var ap: Vector3 = f + [Vector3(-16, 0, -30), Vector3(16, 0, -30), Vector3(0, 0, -16)][i]
		_box(self, ap + Vector3(0, 1.8, 0), Vector3(1.4, 3.6, 1.4), _mat(Color(0.5, 0.3, 0.24)))
		_box(self, ap + Vector3(0, 4.1, 0), Vector3(1.0, 1.0, 1.0), _mat(Color(1.0, 0.55, 0.2), 1.6), 45.0)
		_label3d(self, "Âncora %d" % (i + 1), ap + Vector3(0, 5.4, 0), Color(1.0, 0.8, 0.55))
		_add_interact("ancora_%d" % i, ap, "Desligar a âncora %d/3" % (i + 1), 3.8)
	# braseiros da missão do calor
	for i in range(3):
		var bp: Vector3 = f + [Vector3(-24, 0, 12), Vector3(24, 0, 14), Vector3(0, 0, 28)][i]
		_box(self, bp + Vector3(0, 0.6, 0), Vector3(1.6, 1.2, 1.6),
			_tex_mat("voxel_stone_brick", 1.0, Color(0.9, 0.75, 0.65)))
		_box(self, bp + Vector3(0, 1.45, 0), Vector3(1.1, 0.5, 1.1), _mat(Color(1.0, 0.5, 0.18), 1.2))
		_add_interact("braseiro_%d" % i, bp, "Acender o braseiro %d/3 (precisa de brasa)" % (i + 1))

# --------------------------------------------------------------------- UI
func _build_ui() -> void:
	_ui = CanvasLayer.new()
	_ui.layer = 6
	add_child(_ui)
	_prompt = NextUI.label("", 24, NextUI.CREAM, true)
	_prompt.anchor_left = 0.5
	_prompt.anchor_right = 0.5
	_prompt.anchor_top = 1.0
	_prompt.anchor_bottom = 1.0
	_prompt.margin_left = -420
	_prompt.margin_right = 420
	_prompt.margin_top = -96
	_prompt.margin_bottom = -60
	_prompt.align = Label.ALIGN_CENTER
	_ui.add_child(_prompt)
	# caixa de diálogo
	_dlg_panel = NextUI.panel()
	_dlg_panel.anchor_left = 0.5
	_dlg_panel.anchor_right = 0.5
	_dlg_panel.anchor_top = 1.0
	_dlg_panel.anchor_bottom = 1.0
	_dlg_panel.margin_left = -460
	_dlg_panel.margin_right = 460
	_dlg_panel.margin_top = -210
	_dlg_panel.margin_bottom = -24
	_dlg_panel.visible = false
	_ui.add_child(_dlg_panel)
	var dv := VBoxContainer.new()
	dv.add_constant_override("separation", 8)
	_dlg_panel.add_child(dv)
	_dlg_name = NextUI.label("", 26, NextUI.GOLD)
	dv.add_child(_dlg_name)
	_dlg_text = NextUI.label("", 25, NextUI.CREAM)
	_dlg_text.autowrap = true
	_dlg_text.rect_min_size = Vector2(860, 84)
	dv.add_child(_dlg_text)
	var hint := NextUI.label("[T] continuar", 19, Color(1, 1, 1, 0.7))
	hint.align = Label.ALIGN_RIGHT
	dv.add_child(hint)
	# barra do chefão
	_boss_panel = NextUI.panel()
	_boss_panel.anchor_left = 0.5
	_boss_panel.anchor_right = 0.5
	_boss_panel.margin_left = -330
	_boss_panel.margin_right = 330
	_boss_panel.margin_top = 96
	_boss_panel.visible = false
	_ui.add_child(_boss_panel)
	var bv := VBoxContainer.new()
	bv.add_constant_override("separation", 5)
	_boss_panel.add_child(bv)
	_boss_label = NextUI.label("", 24, Color(1.0, 0.8, 0.65))
	_boss_label.align = Label.ALIGN_CENTER
	bv.add_child(_boss_label)
	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0, 0.55)
	bg.rect_min_size = Vector2(620, 18)
	bv.add_child(bg)
	_boss_bar = ColorRect.new()
	_boss_bar.color = Color(0.9, 0.42, 0.25)
	_boss_bar.rect_min_size = Vector2(620, 18)
	_boss_bar.rect_size = Vector2(620, 18)
	bg.add_child(_boss_bar)
	# inventário / crafting
	_inv_panel = NextUI.panel()
	_inv_panel.anchor_left = 0.5
	_inv_panel.anchor_right = 0.5
	_inv_panel.anchor_top = 0.5
	_inv_panel.anchor_bottom = 0.5
	_inv_panel.margin_left = -380
	_inv_panel.margin_right = 380
	_inv_panel.margin_top = -270
	_inv_panel.margin_bottom = 270
	_inv_panel.visible = false
	_ui.add_child(_inv_panel)
	_inv_label = NextUI.label("", 23, NextUI.CREAM)
	_inv_panel.add_child(_inv_label)
	# escolha do final
	_choice_panel = NextUI.panel()
	_choice_panel.anchor_left = 0.5
	_choice_panel.anchor_right = 0.5
	_choice_panel.anchor_top = 0.5
	_choice_panel.anchor_bottom = 0.5
	_choice_panel.margin_left = -420
	_choice_panel.margin_right = 420
	_choice_panel.margin_top = -240
	_choice_panel.margin_bottom = 240
	_choice_panel.visible = false
	_ui.add_child(_choice_panel)
	var cv := VBoxContainer.new()
	cv.add_constant_override("separation", 14)
	_choice_panel.add_child(cv)
	var ct := NextUI.label("O destino do Canto está nas suas mãos.\nComo a luz deve voltar?", 30, NextUI.GOLD)
	ct.align = Label.ALIGN_CENTER
	cv.add_child(ct)
	var opts := [
		["fonte", "A Fonte Compartilhada — dividir o Canto entre todos os povos"],
		["lanterna", "A Grande Lanterna — concentrar a luz no Vale, rápido"],
		["silencio", "O Silêncio das Fendas — fechar tudo, ninguém controla o Canto"],
	]
	for o in opts:
		var btn := NextUI.button(o[1], 780)
		btn.connect("pressed", self, "_choose_ending", [o[0]])
		cv.add_child(btn)
	# créditos / fim
	_credits_panel = NextUI.panel()
	_credits_panel.anchor_left = 0.5
	_credits_panel.anchor_right = 0.5
	_credits_panel.anchor_top = 0.5
	_credits_panel.anchor_bottom = 0.5
	_credits_panel.margin_left = -440
	_credits_panel.margin_right = 440
	_credits_panel.margin_top = -300
	_credits_panel.margin_bottom = 300
	_credits_panel.visible = false
	_ui.add_child(_credits_panel)
	# botões de toque (Android): interagir e atacar
	var touch_i := NextUI.button("Falar / Usar [T]", 220)
	touch_i.anchor_left = 1.0
	touch_i.anchor_right = 1.0
	touch_i.anchor_top = 1.0
	touch_i.anchor_bottom = 1.0
	touch_i.margin_left = -470
	touch_i.margin_right = -250
	touch_i.margin_top = -110
	touch_i.margin_bottom = -40
	touch_i.connect("pressed", self, "_on_touch_interact")
	_ui.add_child(touch_i)
	var touch_a := NextUI.button("Atacar", 200)
	touch_a.anchor_left = 1.0
	touch_a.anchor_right = 1.0
	touch_a.anchor_top = 1.0
	touch_a.anchor_bottom = 1.0
	touch_a.margin_left = -230
	touch_a.margin_right = -30
	touch_a.margin_top = -110
	touch_a.margin_bottom = -40
	touch_a.connect("pressed", self, "_attack")
	_ui.add_child(touch_a)

func _on_touch_interact() -> void:
	if _dialogue_open:
		_advance_dialogue()
	else:
		_try_interact()

# ---------------------------------------------------------------- diálogo
func _start_dialogue(done_id: String, lines: Array, voice_path := "") -> void:
	_dialogue = lines.duplicate()
	_dialogue_done_id = done_id
	_dialogue_open = true
	_dlg_panel.visible = true
	player.control_enabled = false
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	_play_voice(voice_path)
	_show_dialogue_line()

func _show_dialogue_line() -> void:
	if _dialogue.empty():
		_end_dialogue()
		return
	_dlg_name.text = _dialogue[0][0]
	_dlg_text.text = _dialogue[0][1]

func _advance_dialogue() -> void:
	if not _dialogue_open:
		return
	_dialogue.pop_front()
	_show_dialogue_line()

func _end_dialogue() -> void:
	_dialogue_open = false
	_dlg_panel.visible = false
	player.control_enabled = true
	var id := _dialogue_done_id
	_dialogue_done_id = ""
	_on_dialogue_finished(id)

func _on_dialogue_finished(id: String) -> void:
	match id:
		"prologue":
			_save_state()
		"maela_stage1":
			_set_stage(1)
		"orin_key":
			NextEvents.emit_signal("message_shown", "Crafting liberado: aperte TAB perto da bancada.")
		"eren_done", "vigia_done", "arconte_done":
			pass
		"ending_choice":
			_show_ending_choice()
		"credits":
			_show_credits()

# --------------------------------------------------------------- objetivos
# Etapas: 0 cristais do Vale | 1 falar c/ Maela e ir ao Basalto |
# 2 válvulas+Eren | 3 craft chave e ir ao Cobalto | 4 pontes+Sera+Vigia |
# 5 ir à Fornalha | 6 âncoras+Arconte | 7 escolha do final | 8 epílogo
func _objective_text() -> Array:
	match stage:
		0: return ["Capítulo I — As Lanternas do Vale", "Cristais de Aurora: %d / 3" % world.crystals_collected]
		1: return ["Capítulo I — As Lanternas do Vale", "Reacenda a lanterna antiga e fale com Maela"]
		2: return ["Capítulo II — Ecos sob a Pedra", "Válvulas: %d/3 • Liberte Eren da máquina" % _count_done("valvula_")]
		3: return ["Capítulo III — A Chave de Cobalto", "Faça a Chave de portal (TAB na bancada) e entre no portal azul"]
		4: return ["Capítulo III — A Chave de Cobalto", "Pontes: %d/3 • Converse com Sera e pare o Vigia" % _count_done("ponte_")]
		5: return ["Capítulo IV — Coração da Fornalha", "Entre no portal laranja, rumo à Fornalha Rubra"]
		6: return ["Capítulo IV — Coração da Fornalha", "Âncoras: %d/3 • Escute Asha e enfrente a Arconte" % _count_done("ancora_")]
		7: return ["O destino do Canto", "Escolha como a luz vai voltar"]
		_: return ["Epílogo — O que a luz deixa ver", "Explore livremente. Obrigado por jogar Eldoria!"]

func _count_done(prefix: String) -> int:
	var n := 0
	for it in _interacts:
		if it["id"].begins_with(prefix) and it["done"]:
			n += 1
	return n

func _update_objective() -> void:
	var o := _objective_text()
	NextEvents.emit_signal("objective_changed", o[0], o[1])

func _set_stage(s: int) -> void:
	if s <= stage:
		return
	stage = s
	_apply_stage_unlocks()
	_update_objective()
	_save_state()
	NextEvents.emit_signal("message_shown", _objective_text()[0])

func _apply_stage_unlocks() -> void:
	for e in _enemies:
		var active: bool = e["alive"] and stage >= int(e["min_stage"])
		e["node"].visible = active
	for npc in _npcs:
		# Eren/Asha só aparecem "em paz" depois dos chefões; antes, o chefão fala
		if npc["id"] == "eren_npc":
			npc["node"].visible = flags.get("boss_eren", false)
		elif npc["id"] == "asha":
			npc["node"].visible = flags.get("boss_arconte", false) or stage >= 6

func _teleport(to: String, silent := false) -> void:
	region = to
	var c: Vector3 = REGION_CENTERS[to]
	var spawn := c + Vector3(0, 0.3, 40) if to != "vale" else Vector3(0, 0.3, 14)
	player.translation = spawn
	player.velocity = Vector3.ZERO
	player.bounds_center = c
	player.bounds_radius = 56.0
	_apply_region_visibility()
	_play_music(to)
	if to == "basalto" and stage == 1:
		_set_stage(2)
	elif to == "fornalha" and stage == 5:
		_set_stage(6)
	if not silent:
		_play_sfx("portal")
		NextEvents.emit_signal("message_shown", REGION_NAMES[to])
	_save_state()

# -------------------------------------------------------------- interação
func _nearest_interact() -> Dictionary:
	var best := {}
	var best_d := 999.0
	var pp: Vector3 = player.global_transform.origin
	for it in _interacts:
		if it["done"] and it["id"] != "bancada":
			continue
		var d: float = pp.distance_to(it["pos"] + Vector3(0, 1, 0))
		if d < float(it["radius"]) and d < best_d:
			best = it
			best_d = d
	for npc in _npcs:
		if not npc["node"].visible:
			continue
		var d2: float = pp.distance_to(npc["pos"] + Vector3(0, 1, 0))
		if d2 < 3.6 and d2 < best_d:
			best = {"id": "npc_" + npc["id"], "pos": npc["pos"],
				"label": "Falar com " + npc["name"], "radius": 3.6, "done": false}
			best_d = d2
	for portal in _portals:
		var d3: float = pp.distance_to(portal["pos"] + Vector3(0, 1, 0))
		if d3 < 3.6 and d3 < best_d:
			best = {"id": "portal", "pos": portal["pos"], "portal": portal,
				"label": portal["label"], "radius": 3.6, "done": false}
			best_d = d3
	return best

func _try_interact() -> void:
	var it := _nearest_interact()
	if it.empty():
		return
	var id: String = it["id"]
	if id == "portal":
		var portal: Dictionary = it["portal"]
		if stage < int(portal["locked_stage"]):
			NextEvents.emit_signal("message_shown", "O portal ainda está apagado. Siga a história do Vale primeiro.")
			return
		if portal["to"] == "cobalto" and stage == 3 and not _has("chave") and not flags.get("chave_usada", false):
			NextEvents.emit_signal("message_shown", "Falta a Chave de portal: ferro + cristal de cobalto, na bancada do Orin (TAB).")
			return
		if portal["to"] == "cobalto" and _has("chave"):
			_take("chave")
			flags["chave_usada"] = true
			_set_stage(4)
		_teleport(portal["to"])
		return
	if id.begins_with("npc_"):
		_talk_npc(id.substr(4))
		return
	match id:
		"bancada":
			_toggle_inventory(true)
		"lanterna_antiga":
			if world.crystals_collected < 3:
				NextEvents.emit_signal("message_shown", "A lanterna espera os 3 Cristais de Aurora (%d/3)." % world.crystals_collected)
			elif stage == 0:
				it["done"] = true
				flags["done_lanterna_antiga"] = true
				_play_sfx("victory")
				_start_dialogue("maela_stage1", [
					["Bruma", "Olhem o céu: três fendas, três terras feridas. A trilha de basalto está aberta."],
					["Maela", "Leve o medalhão da minha irmã. Se encontrar alguém do outro lado, pergunte o que aconteceu. E fique para ouvir a resposta."],
					["Maela", "Uma lanterna não escolhe quem merece luz. Ela só fica acesa. Vá pelo portal roxo, atrás da vila."],
				], VOICE + "eldoria_scene_07_maela_medalhao.ogg")
				_give("medalhao")
				_gain_xp(40)
		"memorial":
			if not it["done"]:
				it["done"] = true
				flags["done_memorial"] = true
				side["gravacao"] = true
				_give("gravacao")
				_gain_xp(30)
				_start_dialogue("", [
					["Gravação de Eren", "Mineiros, saiam pelos túneis do sul. Eu seguro a máquina. A luz de vocês vale mais que o meu medo."],
				], VOICE + "eldoria_scene_05_basalto_gravacao.ogg")
			else:
				NextEvents.emit_signal("message_shown", "O memorial guarda os nomes de quem trabalhou aqui.")
		_:
			if id.begins_with("valvula_") or id.begins_with("ponte_") or id.begins_with("ancora_"):
				if stage < (2 if id.begins_with("valvula_") else (4 if id.begins_with("ponte_") else 6)):
					NextEvents.emit_signal("message_shown", "Ainda não é a hora. Siga o objetivo atual.")
					return
				it["done"] = true
				flags["done_" + id] = true
				_play_sfx("craft")
				_gain_xp(25)
				_update_objective()
				_save_state()
				var prefix := id.split("_")[0] + "_"
				if _count_done(prefix) >= 3:
					NextEvents.emit_signal("message_shown", "A máquina perdeu força! O chefão está vulnerável.")
					_weaken_boss(prefix)
			elif id.begins_with("marco_"):
				it["done"] = true
				flags["done_" + id] = true
				_play_sfx("pickup")
				_gain_xp(15)
				if _count_done("marco_") >= 3 and not side.get("mapa", false):
					side["mapa"] = true
					_give("mapa")
					_start_dialogue("", [
						["Bruma", "O mapa não está errado. Nós é que mudamos enquanto caminhamos. Obrigada pelos marcos."],
					], VOICE + "eldoria_scene_15_missao_mapa.ogg")
				else:
					NextEvents.emit_signal("message_shown", "Marco anotado (%d/3)." % _count_done("marco_"))
				_save_state()
			elif id.begins_with("braseiro_"):
				if not _has("brasa"):
					NextEvents.emit_signal("message_shown", "Precisa de uma Brasa mansa (cubos laranja brilhando).")
					return
				_take("brasa")
				it["done"] = true
				flags["done_" + id] = true
				_play_sfx("craft")
				_gain_xp(20)
				if _count_done("braseiro_") >= 3 and not side.get("calor", false):
					side["calor"] = true
					_start_dialogue("", [
						["Moradora da Fornalha", "Calor de verdade, sem roubar de ninguém. Hoje a gente dorme em paz. Obrigada."],
					], VOICE + "eldoria_scene_18_missao_calor.ogg")
				_save_state()

func _weaken_boss(prefix: String) -> void:
	var boss_id = {"valvula_": "eren", "ponte_": "vigia", "ancora_": "arconte"}.get(prefix, "")
	for e in _enemies:
		if e["id"] == boss_id and e["alive"]:
			e["hp"] = min(e["hp"], e["max_hp"] * 0.55)
			e["dmg"] *= 0.7

func _talk_npc(id: String) -> void:
	side["nomes_" + id] = true
	_check_nomes()
	match id:
		"maela":
			if stage == 0:
				_start_dialogue("", [
					["Maela", "Recolha os três Cristais de Aurora do vale e reacenda a lanterna antiga. A Raposa de Aurora, a Nilo, vai com você."],
				], VOICE + "eldoria_scene_02_vale_viveiro.ogg")
			elif flags.get("carta_entregue", false):
				_start_dialogue("", [
					["Maela", "Ela construiu uma vida própria. Obrigada por me deixar ouvir isso. Agora eu divido a guarda das lanternas."],
				])
			else:
				_start_dialogue("", [["Maela", "Uma lanterna não escolhe quem merece luz. Ela só fica acesa."]])
		"orin":
			if not flags.get("orin_mensagem", false) and _has("mensagem"):
				flags["orin_mensagem"] = true
				side["irmaos"] = true
				_take("mensagem")
				_gain_xp(40)
				_start_dialogue("", [
					["Orin", "Meu irmão... da Fornalha. Não vou fingir que está tudo bem, mas vou responder. Obrigado por trazer."],
				])
			elif stage >= 2 and not flags.get("orin_chave", false):
				flags["orin_chave"] = true
				_start_dialogue("orin_key", [
					["Orin", "Toda ferramenta pergunta o que você pretende fazer com ela. Para o Cobalto, faça uma Chave de portal: 2 ferros e 2 cristais de cobalto."],
					["Orin", "Cristal de cobalto você acha... hmm, eu guardei dois de uma troca antiga. Leve, e devolva em cuidado."],
				], VOICE + "eldoria_scene_03_orin_ferramenta.ogg")
				_give("cobalto", 2)
				if stage == 2:
					pass
			else:
				_start_dialogue("", [
					["Orin", "Madeira, ferro e um fragmento viram lanterna reforçada na minha bancada. Aperte TAB perto dela."],
				])
		"tessa":
			if _has("semente", 3) and not side.get("sementes", false):
				side["sementes"] = true
				_take("semente", 3)
				_gain_xp(50)
				_start_dialogue("", [
					["Tessa", "Você pediu licença ao povo do Cobalto antes de trazer? Então plantamos juntas. Uma semente não restaura a floresta antiga. Ela começa outra."],
				], VOICE + "eldoria_scene_13_missao_sementes.ogg")
			else:
				_start_dialogue("", [
					["Tessa", "Guardo sementes de cada reino. Se um dia for ao Cobalto, traga três sementes — com a permissão de quem vive lá."],
				], VOICE + "eldoria_scene_02_vale_viveiro.ogg")
		"bruma":
			_start_dialogue("", [
				["Bruma", "Meu mapa do retorno se perdeu. Marque os três marcos de pedra do Vale e eu desenho um caminho de volta."],
			], VOICE + "eldoria_scene_15_missao_mapa.ogg")
		"sera":
			if _has("medalhao") and not flags.get("medalhao_entregue", false):
				flags["medalhao_entregue"] = true
				side["medalhao"] = true
				_take("medalhao")
				_give("carta")
				_gain_xp(50)
				_start_dialogue("", [
					["Sera", "Vocês chamam de recurso. Nós chamamos de lembrança. A irmã de Maela vive aqui, ajudou a construir nossas pontes. Leve a carta dela."],
					["Sera", "Ela não estava esperando resgate. Estava vivendo. Diga isso a Maela, com carinho."],
				], VOICE + "eldoria_scene_06_cobalto_sera.ogg")
			elif stage == 4 and not flags.get("sera_conversa", false):
				flags["sera_conversa"] = true
				_start_dialogue("", [
					["Sera", "Não posso devolver o que não trouxe, você diria. Pode parar de levar. Para começar, já seria diferente. Reative as pontes e pare o Vigia."],
				], VOICE + "eldoria_scene_06_cobalto_sera.ogg")
			else:
				_start_dialogue("", [["Sera", "As pontes respiram de novo. Obrigada por escutar antes de agir."]])
		"asha":
			if not flags.get("asha_conversa", false):
				flags["asha_conversa"] = true
				_start_dialogue("", [
					["Asha", "Diga que vai devolver a luz. Diga também quem ficará no escuro enquanto ela volta."],
					["Você", "Ainda não sei."],
					["Asha", "Então não confunda certeza com coragem. Desligue as três âncoras, se conseguir. Eu já não controlo o que libertei."],
				], VOICE + "eldoria_scene_09_fornalha_asha.ogg")
			else:
				_start_dialogue("", [["Asha", "O núcleo canta a noite toda. Ninguém aqui dorme direito. Faça o que precisa ser feito — com cuidado."]])
		"eren_npc":
			_start_dialogue("", [
				["Eren", "Eu ouvia passos e achava que era a vila. Era só a máquina. Obrigado por desligar sem me apagar junto."],
			])
	if _has("carta") and id == "maela" and not flags.get("carta_entregue", false):
		flags["carta_entregue"] = true
		_take("carta")
		_gain_xp(40)
	_save_state()

func _check_nomes() -> void:
	if side.get("nomes", false):
		return
	var count := 0
	for id in ["maela", "orin", "tessa", "bruma", "sera"]:
		if side.get("nomes_" + id, false):
			count += 1
	if count >= 5:
		side["nomes"] = true
		_gain_xp(40)
		NextEvents.emit_signal("message_shown", "Missão 'Os nomes do Vale' completa: você conhece todo mundo pelo nome.")

# ----------------------------------------------------------------- combate
func _attack() -> void:
	if _dialogue_open or _attack_cd > 0.0 or not player.control_enabled:
		return
	_attack_cd = 0.38
	_combo = _combo + 1 if _combo_timer > 0.0 else 1
	if _combo > 3:
		_combo = 1
	_combo_timer = 1.1
	_play_sfx("attack")
	var dmg := 16.0 + _combo * 5.0 + (level - 1) * 3.0
	if _has("lanterna"):
		dmg += 10.0
	var pp: Vector3 = player.global_transform.origin
	var facing: Vector3 = -player._visual.global_transform.basis.z
	facing.y = 0.0
	facing = facing.normalized()
	var hit_any := false
	for e in _enemies:
		if not e["alive"] or not e["node"].visible:
			continue
		var ep: Vector3 = e["node"].global_transform.origin
		var to_e: Vector3 = ep - pp
		to_e.y = 0.0
		var dist := to_e.length()
		if dist < 3.4 * float(e["scale"]) and (dist < 1.4 or facing.dot(to_e.normalized()) > 0.25):
			_damage_enemy(e, dmg)
			hit_any = true
	if hit_any:
		_play_sfx("hit")

func _damage_enemy(e: Dictionary, dmg: float) -> void:
	e["hp"] -= dmg
	# empurrãozinho
	var dir: Vector3 = e["node"].global_transform.origin - player.global_transform.origin
	dir.y = 0.0
	if dir.length() > 0.01:
		e["node"].translation += dir.normalized() * 0.45
	if e["boss"]:
		_show_boss_bar(e)
		if not e["enraged"] and e["hp"] < e["max_hp"] * 0.5:
			e["enraged"] = true
			e["speed"] *= 1.35
			e["dmg"] *= 1.3
			e["node"].scale *= 1.08
			NextEvents.emit_signal("message_shown", e["name"] + " entrou em fase enfurecida!")
	if e["hp"] <= 0.0:
		_defeat_enemy(e)

func _defeat_enemy(e: Dictionary) -> void:
	e["alive"] = false
	e["node"].visible = false
	_boss_panel.visible = false
	_play_sfx("victory")
	if not e["boss"]:
		_gain_xp(18)
		NextEvents.emit_signal("message_shown", "A sombra se dissipou. O caminho clareou.")
		# renasce depois, longe (o Vazio insiste, mas sem punir)
		e["respawn"] = 45.0
		return
	flags["boss_" + e["id"]] = true
	_gain_xp(120)
	match e["id"]:
		"eren":
			_start_dialogue("eren_done", [
				["Eren", "Fechem o portão... não. A vila está vazia. Eu estava guardando o silêncio."],
				["Você", "A máquina desligou. Ninguém precisa carregar a luz sozinho, Eren."],
				["Eren", "Leve minha chave de manutenção. Os cristais foram ao Cobalto sem acordo. Contem isso ao Vale."],
			], VOICE + "eldoria_scene_04_basalto_eren.ogg")
			_give("ferro", 2)
			_set_stage(3)
			_apply_stage_unlocks()
		"vigia":
			_start_dialogue("vigia_done", [
				["Sera", "O Vigia parou. As pontes voltam a respirar e o chão recupera a cor."],
				["Sera", "Agora o acordo pode começar. E leve isto: uma mensagem para Orin, do irmão dele na Fornalha."],
			], VOICE + "eldoria_scene_08_cobalto_vigia.ogg")
			_give("mensagem")
			_set_stage(5)
		"arconte":
			_start_dialogue("ending_choice", [
				["Asha", "O coração parou de gritar. Agora a escolha é de verdade — e não é só minha, nem só sua."],
				["Maela (rádio de cristal)", "Estamos todos ouvindo. Decida com a gente, não pela gente."],
			], VOICE + "eldoria_scene_09_fornalha_asha.ogg")
			_set_stage(7)
			_apply_stage_unlocks()
	_save_state()

func _show_boss_bar(e: Dictionary) -> void:
	_boss_panel.visible = true
	_boss_label.text = e["name"]
	_boss_bar.rect_size.x = 620.0 * clamp(e["hp"] / e["max_hp"], 0.0, 1.0)

func _hurt_player(dmg: float) -> void:
	if _hurt_cd > 0.0 or player.is_invulnerable():
		return
	_hurt_cd = 0.7
	if _has("escudo"):
		dmg *= 0.65
	player.health -= dmg
	_play_sfx("hurt")
	if player.health <= 0.0:
		# sem morte definitiva: descansa e levanta na entrada da região
		player.health = player.max_health * 0.7
		player.stamina = player.max_stamina
		var c: Vector3 = REGION_CENTERS[region]
		player.translation = (c + Vector3(0, 0.3, 40)) if region != "vale" else Vector3(0, 0.3, 14)
		NextEvents.emit_signal("message_shown", "Você caiu, descansou e levantou. A luz continua com você.")

# ------------------------------------------------------- inventário/craft
func _toggle_inventory(crafting := false) -> void:
	_inv_panel.visible = not _inv_panel.visible
	if _inv_panel.visible:
		player.control_enabled = false
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		_refresh_inventory(crafting)
	else:
		player.control_enabled = true

func _refresh_inventory(crafting: bool) -> void:
	var text := "INVENTÁRIO — Nível %d (XP %d/%d)\n\n" % [level, xp, level * 60]
	if inventory.empty():
		text += "Mochila vazia. Colete cubos brilhando pelo mundo.\n"
	for item in inventory:
		if int(inventory[item]) > 0:
			text += "• %s: %d\n" % [ITEM_NAMES.get(item, item), int(inventory[item])]
	text += "\nCRAFTING (perto da bancada do Orin):\n"
	for i in range(RECIPES.size()):
		var r: Dictionary = RECIPES[i]
		var custo := ""
		for item in r["custo"]:
			custo += "%s x%d  " % [ITEM_NAMES.get(item, item), int(r["custo"][item])]
		text += "[%d] %s — %s\n" % [i + 1, r["nome"], custo]
	text += "\n[Q] usar Poção de luz • [TAB] fechar"
	if not crafting:
		text += "\n(para criar itens, fique perto da bancada do Orin)"
	_inv_label.text = text
	_inv_panel.set_meta("crafting", crafting)

func _craft(index: int) -> void:
	if index < 0 or index >= RECIPES.size():
		return
	if not _inv_panel.get_meta("crafting"):
		NextEvents.emit_signal("message_shown", "Crafting só na bancada do Orin, no Vale.")
		return
	var r: Dictionary = RECIPES[index]
	for item in r["custo"]:
		if not _has(item, int(r["custo"][item])):
			NextEvents.emit_signal("message_shown", "Falta material para " + r["nome"])
			return
	for item in r["custo"]:
		_take(item, int(r["custo"][item]))
	_give(r["id"])
	_play_sfx("craft")
	_gain_xp(12)
	if r["id"] == "chave":
		_start_dialogue("", [
			["Orin", "Chave pronta. O portal azul do Vale leva ao Cobalto. Cuide das pontes — e das pessoas."],
		], VOICE + "eldoria_scene_14_missao_chave.ogg")
	_refresh_inventory(true)
	_save_state()

func _use_potion() -> void:
	if _has("pocao"):
		_take("pocao")
		player.health = min(player.max_health, player.health + 45.0)
		_play_sfx("pickup")
		NextEvents.emit_signal("message_shown", "Poção de luz usada. Vida restaurada.")
	else:
		NextEvents.emit_signal("message_shown", "Sem Poção de luz. Faça uma na bancada (erva x2 + fragmento).")

# ------------------------------------------------------------------ finais
func _show_ending_choice() -> void:
	_choice_panel.visible = true
	player.control_enabled = false
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

func _choose_ending(which: String) -> void:
	ending = which
	_choice_panel.visible = false
	_set_stage(8)
	var voice_path := ""
	var lines := []
	match which:
		"fonte":
			voice_path = VOICE + "eldoria_scene_10_final_fonte_compartilhada.ogg"
			lines = [
				["Asha", "Não vai ser a mesma luz."],
				["Maela", "Ainda bem. A mesma luz nos trouxe até aqui."],
				["Narrador", "Orin e Sera construíram a rede. Tessa plantou nas bordas da Fornalha. O Canto voltou a circular, com todas as vozes."],
			]
		"lanterna":
			voice_path = VOICE + "eldoria_scene_11_final_grande_lanterna.ogg"
			lines = [
				["Maela", "Salvamos nossa casa."],
				["Bruma", "E agora sabemos exatamente o tamanho do que ficou de fora. Há uma missão de reparação esperando."],
			]
		"silencio":
			voice_path = VOICE + "eldoria_scene_12_final_silencio_fendas.ogg"
			lines = [
				["Sera", "Não sei se fizemos a coisa certa."],
				["Você", "Nem eu. Mas desta vez ninguém decidiu por todos sem nos perguntar."],
			]
	# tema + voz de encerramento reutilizados
	var stream = load("res://assets/audio/eldoria_ending_theme.mp3")
	if stream is AudioStreamMP3:
		stream.loop = false
	_music.stream = stream
	_music.play()
	_start_dialogue("credits", lines, voice_path)
	_save_state()

func _show_credits() -> void:
	var side_done := 0
	for k in ["sementes", "irmaos", "mapa", "gravacao", "medalhao", "calor", "nomes"]:
		if side.get(k, false):
			side_done += 1
	var ending_name = {"fonte": "A Fonte Compartilhada", "lanterna": "A Grande Lanterna",
		"silencio": "O Silêncio das Fendas"}.get(ending, "—")
	var label := NextUI.label(
		"ELDORIA — Ecos das Três Fendas\n\nFinal: %s\nMissões secundárias: %d/7 • Nível %d\n\n" % [ending_name, side_done, level] +
		"publicado pela Ghosted Studios\nfeito pela Raycast Corp.\nfeito na Next Engine, feito pela Softman Software.\n" +
		"Obrigado por jogar! O mundo continua aberto no epílogo.\n\n[T] continuar explorando",
		28, NextUI.CREAM)
	label.align = Label.ALIGN_CENTER
	label.autowrap = true
	_credits_panel.add_child(label)
	_credits_panel.visible = true
	player.control_enabled = false
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	_play_voice("res://assets/audio/eldoria_ending_voice.ogg")

# ------------------------------------------------------------------- loop
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.scancode:
			KEY_T, KEY_ENTER:
				if _credits_panel.visible:
					_credits_panel.visible = false
					player.control_enabled = true
					_teleport("vale")
				elif _dialogue_open:
					_advance_dialogue()
				else:
					_try_interact()
			KEY_TAB, KEY_I:
				if not _dialogue_open:
					_toggle_inventory(false)
			KEY_J:
				_attack()
			KEY_Q:
				if _inv_panel.visible:
					_use_potion()
					_refresh_inventory(_inv_panel.get_meta("crafting"))
			KEY_1, KEY_2, KEY_3, KEY_4:
				if _inv_panel.visible:
					_craft(event.scancode - KEY_1)
	if event is InputEventMouseButton and event.pressed and event.button_index == BUTTON_LEFT:
		if _dialogue_open:
			_advance_dialogue()
		elif Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
			_attack()

func _process(delta: float) -> void:
	if not _started or not player:
		return
	_t += delta
	if not _voice.playing:
		_music.volume_db = linear2db(max(NextSave.music_volume, 0.001)) - 3.0
	_attack_cd = max(0.0, _attack_cd - delta)
	_combo_timer = max(0.0, _combo_timer - delta)
	_hurt_cd = max(0.0, _hurt_cd - delta)
	var pp: Vector3 = player.global_transform.origin
	# etapa 0 -> 1 quando os cristais acabam (lanterna interativa faz o resto)
	# prompt de interação
	if _dialogue_open or _inv_panel.visible or _choice_panel.visible or _credits_panel.visible:
		_prompt.text = ""
	else:
		var it := _nearest_interact()
		_prompt.text = ("[T] " + it["label"]) if not it.empty() else ""
	# coletas
	for p in _pickups:
		if p["taken"]:
			continue
		var node: Spatial = p["node"]
		node.translation.y = p["base_y"] + sin(_t * 2.2 + p["phase"]) * 0.14
		node.rotation.y += delta * 1.6
		if pp.distance_to(node.global_transform.origin) < 2.0:
			p["taken"] = true
			node.visible = false
			flags["pickup_" + p["id"]] = true
			_play_sfx("pickup")
			_give(p["item"], int(p["amount"]))
	# NPCs respirando/balançando
	for npc in _npcs:
		if npc["node"].visible:
			npc["node"].translation.y = npc["base_y"] + abs(sin(_t * 1.8 + npc["pos"].x)) * 0.04
	# inimigos
	var boss_near: Dictionary = {}
	for e in _enemies:
		if not e["alive"]:
			if e.has("respawn"):
				e["respawn"] -= delta
				if e["respawn"] <= 0.0 and stage >= int(e["min_stage"]):
					e["alive"] = true
					e["hp"] = e["max_hp"]
					e["node"].translation = e["home"]
					e["node"].visible = true
					e.erase("respawn")
			continue
		if not e["node"].visible:
			continue
		var ep: Vector3 = e["node"].global_transform.origin
		var dist: float = pp.distance_to(ep)
		if e["boss"] and dist < 26.0:
			boss_near = e
		e["attack_cd"] = max(0.0, e["attack_cd"] - delta)
		var aggro := 30.0 if e["boss"] else 17.0
		if dist < aggro and dist > 2.1 * float(e["scale"]) and not _dialogue_open:
			var dir: Vector3 = pp - ep
			dir.y = 0.0
			dir = dir.normalized()
			e["node"].translation += dir * float(e["speed"]) * delta
			e["node"].rotation.y = atan2(dir.x, dir.z)
			e["node"].translation.y = abs(sin(_t * 7.0 + ep.x)) * 0.12
		elif dist <= 2.4 * float(e["scale"]) and e["attack_cd"] <= 0.0 and not _dialogue_open:
			e["attack_cd"] = 1.15
			_hurt_player(float(e["dmg"]))
	if not boss_near.empty():
		_show_boss_bar(boss_near)
	elif _boss_panel.visible:
		_boss_panel.visible = false
	# portais girando o véu
	for portal in _portals:
		portal["veil"].rotation.y += delta * 0.8

# --------------------------------------------------------- API para testes
func debug_state() -> Dictionary:
	return {"stage": stage, "region": region, "level": level, "xp": xp,
		"inventory": inventory, "flags": flags, "side": side, "ending": ending}

func debug_defeat(boss_id: String) -> void:
	for e in _enemies:
		if e["id"] == boss_id and e["alive"]:
			e["node"].visible = true
			_damage_enemy(e, 99999.0)

func debug_interact(id: String) -> void:
	for it in _interacts:
		if it["id"] == id:
			player.translation = it["pos"] + Vector3(0, 0.3, 1.5)
			_try_interact()
			return

func debug_talk(npc_id: String) -> void:
	_talk_npc(npc_id)

func debug_skip_dialogue() -> void:
	while _dialogue_open:
		_advance_dialogue()
