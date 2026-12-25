extends CenterContainer
const NextUI = preload("res://next_engine/next_ui.gd")
# Painel de opções reutilizável (menu principal e pausa):
# qualidade Baixo/Médio/Alto, volumes e tela cheia.

signal closed

var _quality_btn: OptionButton
var _music: HSlider
var _sfx: HSlider
var _fullscreen: CheckBox

func _ready() -> void:
	pause_mode = Node.PAUSE_MODE_PROCESS
	set_anchors_preset(Control.PRESET_WIDE)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.05, 0.09, 0.72)
	dim.set_anchors_preset(Control.PRESET_WIDE)
	add_child(dim)
	var panel := NextUI.panel()
	add_child(panel)
	var v := VBoxContainer.new()
	v.add_constant_override("separation", 14)
	panel.add_child(v)
	var title := NextUI.label("Opções", 40, NextUI.GOLD, true)
	title.align = Label.ALIGN_CENTER
	v.add_child(title)
	v.add_child(NextUI.label("Qualidade gráfica", 24))
	_quality_btn = OptionButton.new()
	_quality_btn.rect_min_size = Vector2(340, 46)
	_quality_btn.add_font_override("font", NextUI.body_font(24))
	for name in ["Baixo", "Médio", "Alto"]:
		_quality_btn.add_item(name + _hint(name))
	_quality_btn.selected = ["Baixo", "Médio", "Alto"].find(NextQuality.current)
	_quality_btn.connect("item_selected", self, "_on_quality")
	v.add_child(_quality_btn)
	v.add_child(NextUI.label("Música", 24))
	_music = _slider(NextSave.music_volume)
	_music.connect("value_changed", self, "_on_music")
	v.add_child(_music)
	v.add_child(NextUI.label("Efeitos sonoros", 24))
	_sfx = _slider(NextSave.sfx_volume)
	_sfx.connect("value_changed", self, "_on_sfx")
	v.add_child(_sfx)
	_fullscreen = CheckBox.new()
	_fullscreen.text = "Tela cheia"
	_fullscreen.pressed = NextSave.fullscreen
	_fullscreen.add_font_override("font", NextUI.body_font(24))
	_fullscreen.add_color_override("font_color", NextUI.CREAM)
	_fullscreen.connect("toggled", self, "_on_fullscreen")
	v.add_child(_fullscreen)
	var back := NextUI.button("Voltar", 340)
	back.connect("pressed", self, "_on_back")
	v.add_child(back)
	visible = false

func _hint(name: String) -> String:
	match name:
		"Baixo": return "  (960×540, iMac 2011)"
		"Médio": return "  (1280×720)"
		_: return "  (1920×1080)"

func _slider(value: float) -> HSlider:
	var s := HSlider.new()
	s.min_value = 0.0
	s.max_value = 1.0
	s.step = 0.05
	s.value = value
	s.rect_min_size = Vector2(340, 32)
	return s

func open() -> void:
	_quality_btn.selected = ["Baixo", "Médio", "Alto"].find(NextQuality.current)
	visible = true

func _on_quality(idx: int) -> void:
	NextQuality.apply(["Baixo", "Médio", "Alto"][idx])

func _on_music(v: float) -> void:
	NextSave.music_volume = v
	NextSave.save()
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), linear2db(max(v, 0.001)))

func _on_sfx(v: float) -> void:
	NextSave.sfx_volume = v
	NextSave.save()
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("SFX"), linear2db(max(v, 0.001)))

func _on_fullscreen(on: bool) -> void:
	NextSave.fullscreen = on
	NextSave.save()
	OS.window_fullscreen = on

func _on_back() -> void:
	visible = false
	emit_signal("closed")
