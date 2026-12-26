extends CanvasLayer
const NextUI = preload("res://next_engine/next_ui.gd")
# HUD: vida, fôlego, contador da quest, mensagem central e FPS.

var _health_bar: ColorRect
var _stamina_bar: ColorRect
var _quest_label: Label
var _message: Label
var _fps_label: Label
var _msg_timer := 0.0
const BAR_W := 250.0

func _ready() -> void:
	layer = 5
	# painel superior esquerdo: vida + fôlego
	var panel := NextUI.panel()
	panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	panel.margin_left = 18
	panel.margin_top = 16
	add_child(panel)
	var v := VBoxContainer.new()
	v.add_constant_override("separation", 6)
	panel.add_child(v)
	v.add_child(NextUI.label("Vida", 20, Color(1, 0.75, 0.75)))
	_health_bar = _bar(v, Color(0.9, 0.28, 0.32))
	v.add_child(NextUI.label("Fôlego", 20, Color(0.65, 0.95, 0.8)))
	_stamina_bar = _bar(v, Color(0.3, 0.85, 0.55))
	# quest no topo central
	var qpanel := NextUI.panel()
	qpanel.anchor_left = 0.5
	qpanel.anchor_right = 0.5
	qpanel.margin_left = -240
	qpanel.margin_right = 240
	qpanel.margin_top = 16
	add_child(qpanel)
	_quest_label = NextUI.label("As Lanternas do Vale\nCristais de Aurora: 0 / 3", 24, NextUI.CREAM)
	_quest_label.align = Label.ALIGN_CENTER
	qpanel.add_child(_quest_label)
	# mensagem central
	_message = NextUI.label("", 36, NextUI.GOLD, true)
	_message.anchor_left = 0.5
	_message.anchor_right = 0.5
	_message.anchor_top = 0.32
	_message.anchor_bottom = 0.32
	_message.margin_left = -500
	_message.margin_right = 500
	_message.margin_top = -30
	_message.margin_bottom = 30
	_message.align = Label.ALIGN_CENTER
	_message.modulate.a = 0.0
	add_child(_message)
	# ajuda + FPS
	var help := NextUI.label("WASD andar • Mouse/QE câmera • T falar/usar • J/clique atacar • TAB mochila • Q poção • F esquiva • ESC pausa", 19, Color(1, 1, 1, 0.85))
	help.anchor_top = 1.0
	help.anchor_bottom = 1.0
	help.margin_left = 18
	help.margin_top = -38
	help.margin_right = 900
	add_child(help)
	_fps_label = NextUI.label("", 18, Color(1, 1, 1, 0.7))
	_fps_label.anchor_left = 1.0
	_fps_label.anchor_right = 1.0
	_fps_label.margin_left = -170
	_fps_label.margin_right = -18
	_fps_label.margin_top = 16
	_fps_label.align = Label.ALIGN_RIGHT
	add_child(_fps_label)
	NextEvents.connect("crystal_collected", self, "_on_crystal")
	NextEvents.connect("objective_changed", self, "_on_objective")
	NextEvents.connect("message_shown", self, "show_message")
	NextEvents.connect("health_changed", self, "_on_health")
	NextEvents.connect("stamina_changed", self, "_on_stamina")

func _bar(parent: Container, color: Color) -> ColorRect:
	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0, 0.55)
	bg.rect_min_size = Vector2(BAR_W, 16)
	parent.add_child(bg)
	var fg := ColorRect.new()
	fg.color = color
	fg.rect_min_size = Vector2(BAR_W, 16)
	fg.rect_size = Vector2(BAR_W, 16)
	bg.add_child(fg)
	return fg

func _on_health(v: float, mx: float) -> void:
	_health_bar.rect_size.x = BAR_W * clamp(v / mx, 0.0, 1.0)

func _on_stamina(v: float, mx: float) -> void:
	_stamina_bar.rect_size.x = BAR_W * clamp(v / mx, 0.0, 1.0)

func _on_crystal(count: int, total: int) -> void:
	_quest_label.text = "Capítulo I — As Lanternas do Vale\nCristais de Aurora: %d / %d" % [count, total]

func _on_objective(title: String, description: String) -> void:
	_quest_label.text = title + "\n" + description

func show_message(text: String) -> void:
	_message.text = text
	_message.modulate.a = 1.0
	_msg_timer = 4.5

func _process(delta: float) -> void:
	_fps_label.text = "%d FPS" % Engine.get_frames_per_second()
	if _msg_timer > 0.0:
		_msg_timer -= delta
		if _msg_timer < 1.0:
			_message.modulate.a = max(0.0, _msg_timer)
