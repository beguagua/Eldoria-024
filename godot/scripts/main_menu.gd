extends Control
const NextUI = preload("res://next_engine/next_ui.gd")
# Menu principal do Eldoria: céu em degradê, montanhas, lanternas acesas,
# título, Jogar / Continuar / Opções / Sair e a versão da Next Engine.

var _options: CenterContainer
var _t := 0.0
var _lanterns := []

func _ready() -> void:
	set_anchors_preset(Control.PRESET_WIDE)
	NextQuality.apply(NextQuality.current)
	_build_background()
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_WIDE)
	add_child(center)
	var v := VBoxContainer.new()
	v.add_constant_override("separation", 16)
	center.add_child(v)
	var title := NextUI.label("ELDORIA", 96, NextUI.GOLD, true)
	title.align = Label.ALIGN_CENTER
	v.add_child(title)
	var sub := NextUI.label("✦  Ecos das Três Fendas  ✦", 32, NextUI.CREAM)
	sub.align = Label.ALIGN_CENTER
	v.add_child(sub)
	var spacer := Control.new()
	spacer.rect_min_size.y = 18
	v.add_child(spacer)
	var play := NextUI.button("Jogar", 360)
	play.connect("pressed", self, "_on_play", [false])
	v.add_child(play)
	if NextSave.crystals > 0 or NextSave.campaign_json != "":
		var cont := NextUI.button("Continuar a aventura", 360)
		cont.connect("pressed", self, "_on_play", [true])
		v.add_child(cont)
	var opts := NextUI.button("Opções", 360)
	opts.connect("pressed", self, "_on_options")
	v.add_child(opts)
	var quit := NextUI.button("Sair", 360)
	quit.connect("pressed", self, "_on_quit")
	v.add_child(quit)
	var version := NextUI.label(NextEvents.ENGINE_LABEL, 22, Color(1, 1, 1, 0.85))
	version.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	version.align = Label.ALIGN_CENTER
	version.margin_top = -44
	add_child(version)
	var credit := NextUI.label("Publicado pela Ghosted Studios • Feito pela Raycast Corp.", 19, Color(1, 1, 1, 0.65))
	credit.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	credit.align = Label.ALIGN_CENTER
	credit.margin_top = -74
	add_child(credit)
	_options = load("res://scenes/OptionsPanel.tscn").instance()
	add_child(_options)
	_show_cartelas()
	# música do menu
	var music := AudioStreamPlayer.new()
	var stream: AudioStreamMP3 = load("res://assets/audio/eldoria_realm_suite.mp3")
	if stream:
		stream.loop = true
	music.stream = stream
	music.bus = "Music"
	music.volume_db = linear2db(max(NextSave.music_volume, 0.001)) - 4.0
	add_child(music)
	music.play()

func _build_background() -> void:
	# céu em degradê (azul profundo -> dourado no horizonte)
	var grad := Gradient.new()
	grad.colors = PoolColorArray([Color(0.05, 0.13, 0.32), Color(0.16, 0.36, 0.62), Color(0.98, 0.72, 0.42), Color(0.24, 0.42, 0.3)])
	grad.offsets = PoolRealArray([0.0, 0.45, 0.78, 1.0])
	var img := Image.new()
	img.create(4, 512, false, Image.FORMAT_RGB8)
	img.lock()
	for y in range(512):
		var c: Color = grad.interpolate(float(y) / 511.0)
		for x in range(4):
			img.set_pixel(x, y, c)
	img.unlock()
	var tex := ImageTexture.new()
	tex.create_from_image(img)
	var bg := TextureRect.new()
	bg.texture = tex
	bg.expand = true
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.set_anchors_preset(Control.PRESET_WIDE)
	add_child(bg)
	# estrelas
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for _i in range(90):
		var star := ColorRect.new()
		star.color = Color(1, 1, 1, rng.randf_range(0.35, 0.95))
		var s := rng.randf_range(1.5, 3.5)
		star.rect_position = Vector2(rng.randf_range(0, 1280), rng.randf_range(0, 330))
		star.rect_size = Vector2(s, s)
		add_child(star)
	# montanhas em silhueta (duas camadas)
	_mountain_layer(Color(0.1, 0.22, 0.38, 0.9), 470.0, [0, 150, 300, 470, 640, 820, 990, 1140, 1280], [560, 400, 520, 360, 500, 390, 530, 430, 560])
	_mountain_layer(Color(0.07, 0.2, 0.2, 0.96), 720.0, [0, 200, 420, 650, 880, 1080, 1280], [650, 540, 630, 520, 640, 560, 660])
	# lanternas acesas flutuando
	for i in range(14):
		var lantern := Label.new()
		lantern.text = "✦"
		lantern.add_font_override("font", NextUI.body_font(34))
		lantern.rect_position = Vector2(60 + i * 88 + rng.randf_range(-18, 18), rng.randf_range(430, 620))
		add_child(lantern)
		_lanterns.append({"node": lantern, "base_y": lantern.rect_position.y, "phase": rng.randf() * TAU})

func _mountain_layer(color: Color, bottom: float, xs: Array, ys: Array) -> void:
	var poly := Polygon2D.new()
	var points := PoolVector2Array()
	for i in range(xs.size()):
		points.append(Vector2(xs[i], ys[i]))
	points.append(Vector2(1280, bottom))
	points.append(Vector2(0, bottom))
	poly.polygon = points
	poly.color = color
	add_child(poly)

func _process(delta: float) -> void:
	_t += delta
	for l in _lanterns:
		l["node"].rect_position.y = l["base_y"] + sin(_t * 1.3 + l["phase"]) * 9.0

func _on_play(continue_game: bool) -> void:
	NextSave.continue_game = continue_game
	if not continue_game:
		NextSave.reset_progress()
	get_tree().change_scene("res://scenes/World.tscn")

func _on_options() -> void:
	_options.open()

func _on_quit() -> void:
	get_tree().quit()

var _cartela_i := 0
var _cartela_label: Label
var _cartela_bg: ColorRect
const CARTELAS := [
	"publicada pela Ghosted Studios.",
	"feito pela Raycast Corp.",
	"feito na Next Engine, feito pela Softman Software.",
]

func _show_cartelas() -> void:
	for arg in OS.get_cmdline_args():
		if arg.begins_with("--eldoria-"):
			return
	_cartela_bg = ColorRect.new()
	_cartela_bg.color = Color(0.03, 0.04, 0.1)
	_cartela_bg.set_anchors_preset(Control.PRESET_WIDE)
	add_child(_cartela_bg)
	_cartela_label = NextUI.label(CARTELAS[0], 40, NextUI.CREAM)
	_cartela_label.set_anchors_preset(Control.PRESET_WIDE)
	_cartela_label.align = Label.ALIGN_CENTER
	_cartela_label.valign = Label.VALIGN_CENTER
	_cartela_label.autowrap = true
	_cartela_bg.add_child(_cartela_label)
	var timer := Timer.new()
	timer.wait_time = 2.2
	timer.autostart = true
	timer.connect("timeout", self, "_next_cartela")
	_cartela_bg.add_child(timer)
	var skip := NextUI.label("clique para pular", 18, Color(1, 1, 1, 0.55))
	skip.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	skip.align = Label.ALIGN_CENTER
	skip.margin_top = -40
	_cartela_bg.add_child(skip)

func _next_cartela() -> void:
	_cartela_i += 1
	if _cartela_i >= CARTELAS.size():
		_cartela_bg.queue_free()
	else:
		_cartela_label.text = CARTELAS[_cartela_i]

func _unhandled_input(event: InputEvent) -> void:
	if _cartela_bg and is_instance_valid(_cartela_bg) and event is InputEventMouseButton and event.pressed:
		_cartela_bg.queue_free()
		_cartela_bg = null
