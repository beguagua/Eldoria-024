extends CanvasLayer
const NextUI = preload("res://next_engine/next_ui.gd")
# Menu de pausa (ESC): continuar, opções, voltar ao menu principal.

var _root: CenterContainer
var _options: CenterContainer

func _ready() -> void:
	layer = 10
	pause_mode = Node.PAUSE_MODE_PROCESS
	_root = CenterContainer.new()
	_root.set_anchors_preset(Control.PRESET_WIDE)
	add_child(_root)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.05, 0.09, 0.66)
	dim.set_anchors_preset(Control.PRESET_WIDE)
	_root.add_child(dim)
	var panel := NextUI.panel()
	_root.add_child(panel)
	var v := VBoxContainer.new()
	v.add_constant_override("separation", 14)
	panel.add_child(v)
	var title := NextUI.label("Pausa", 44, NextUI.GOLD, true)
	title.align = Label.ALIGN_CENTER
	v.add_child(title)
	var resume := NextUI.button("Continuar")
	resume.connect("pressed", self, "resume")
	v.add_child(resume)
	var opts := NextUI.button("Opções")
	opts.connect("pressed", self, "_open_options")
	v.add_child(opts)
	var menu := NextUI.button("Menu principal")
	menu.connect("pressed", self, "_to_menu")
	v.add_child(menu)
	_options = load("res://scenes/OptionsPanel.tscn").instance()
	add_child(_options)
	_root.visible = false

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause_game"):
		if _options.visible:
			_options.visible = false
		elif _root.visible:
			resume()
		else:
			pause()

func pause() -> void:
	_root.visible = true
	get_tree().paused = true
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	NextEvents.emit_signal("game_paused", true)

func resume() -> void:
	_root.visible = false
	_options.visible = false
	get_tree().paused = false
	NextEvents.emit_signal("game_paused", false)

func _open_options() -> void:
	_options.open()

func _to_menu() -> void:
	get_tree().paused = false
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	get_tree().change_scene("res://scenes/MainMenu.tscn")
