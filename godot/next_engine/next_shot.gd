extends Node
# Next Engine 2.0 - modo de captura/teste automático (só age com argumentos):
#   --eldoria-shot=menu|vale|perto|hud --eldoria-shot-out=/caminho/shot.png
#   --eldoria-test   (menu -> mundo -> 3 cristais -> pausa -> qualidade -> menu)
# Usado para screenshots reais e verificação sem interface manual.

var _mode := ""
var _out := ""
var _frames := 0

func _ready() -> void:
	pause_mode = Node.PAUSE_MODE_PROCESS
	for arg in OS.get_cmdline_args():
		if arg.begins_with("--eldoria-shot="):
			_mode = arg.split("=")[1]
		elif arg.begins_with("--eldoria-shot-out="):
			_out = arg.split("=", true, 1)[1]
		elif arg == "--eldoria-test":
			_mode = "test"
		elif arg == "--eldoria-campaign-test":
			_mode = "campaign"
		elif arg.begins_with("--eldoria-quality="):
			NextQuality.current = arg.split("=")[1]
	if _mode == "":
		set_process(false)
		return
	NextQuality.apply_window_size = false
	if _mode != "test" and _mode != "campaign":
		NextQuality.current = "Baixo"  # screenshot rápido e leve (preset do iMac)
	NextSave.continue_game = false
	NextSave.reset_progress()
	print("[NextShot] modo=", _mode, " out=", _out)

func _process(_delta: float) -> void:
	_frames += 1
	match _mode:
		"menu":
			if _frames == 90:
				_save_and_quit()
		"vale", "perto", "hud":
			if _frames == 5:
				get_tree().change_scene("res://scenes/World.tscn")
			elif _frames == 40:
				_stage_world()
			elif _frames == 55:
				_save_and_quit()
		"test":
			_run_test()
		"campaign":
			_run_campaign_test()
		"basalto", "cobalto", "fornalha":
			if _frames == 5:
				get_tree().change_scene("res://scenes/World.tscn")
			elif _frames == 40:
				var world = get_tree().current_scene
				var camp = world.get_node_or_null("Campaign")
				if camp:
					camp.stage = 6
					camp._apply_stage_unlocks()
					camp._teleport(_mode, true)
					camp._update_objective()
					world.player.translation += Vector3(0, 0, -14)
					world.player.set_camera(0.0, -0.3, 13.0)
			elif _frames == 65:
				_save_and_quit()

func _stage_world() -> void:
	var world = get_tree().current_scene
	if not world or not world.get("player"):
		return
	var player = world.player
	match _mode:
		"vale":
			player.translation = Vector3(0, 0.2, 16)
			player.set_camera(0.0, -0.27, 12.0)
		"perto":
			# perto da cabana, do guardião e da raposa
			player.translation = Vector3(-1.5, 0.2, -6.5)
			player.set_camera(38.0, -0.2, 6.5)
			player._visual.rotation.y = deg2rad(160.0)
		"hud":
			# coleta o 1º cristal de verdade andando até ele (teleporte de teste)
			player.translation = Vector3(6.5, 0.2, -4.3)
			player.set_camera(0.0, -0.3, 7.5)

func _save_and_quit() -> void:
	yield(VisualServer, "frame_post_draw")
	var img := get_viewport().get_texture().get_data()
	img.flip_y()
	var err := img.save_png(_out)
	print("[NextShot] screenshot ", _out, " err=", err, " tamanho=", img.get_size(),
		" fps=", Engine.get_frames_per_second(),
		" ram_mb=", OS.get_static_memory_usage() / 1048576)
	get_tree().quit()

var _test_step := 0
func _run_test() -> void:
	var world = get_tree().current_scene
	match _test_step:
		0:
			if _frames >= 10:
				print("[Test] menu OK, indo para o mundo")
				get_tree().change_scene("res://scenes/World.tscn")
				_test_step = 1
				_frames = 0
		1:
			if _frames >= 30 and world and world.get("player"):
				print("[Test] mundo OK, coletando cristais andando até eles")
				_test_step = 2
				_frames = 0
		2:
			# teleporta para cada cristal (a coleta é por distância, como no jogo)
			var idx: int = world.crystals_collected
			if idx >= 3:
				_test_step = 3
				_frames = 0
			elif _frames % 15 == 0:
				world.player.translation = world.CRYSTAL_POS[idx] + Vector3(0, 0.2, 1.2)
				print("[Test] teleport cristal ", idx, " coletados=", world.crystals_collected, " fps=", Engine.get_frames_per_second())
		3:
			if _frames >= 10:
				assert(world.crystals_collected == 3)
				assert(NextSave.quest_done)
				print("[Test] quest completa OK (3/3)")
				# pausa liga/desliga
				var pause = world.get_node_or_null("PauseMenu")
				pause.pause()
				assert(get_tree().paused)
				pause.resume()
				assert(not get_tree().paused)
				print("[Test] pausa OK")
				for q in ["Baixo", "Médio", "Alto", "Médio"]:
					NextQuality.apply(q)
				print("[Test] presets de qualidade OK")
				print("[Test] fps=", Engine.get_frames_per_second(),
					" ram_mb=", OS.get_static_memory_usage() / 1048576)
				get_tree().change_scene("res://scenes/MainMenu.tscn")
				_test_step = 4
				_frames = 0
		4:
			if _frames >= 20:
				print("ELDORIA_TEST_OK")
				get_tree().quit()

# Teste da campanha completa 1.0.0: joga a história inteira por script
# (cristais -> lanterna -> Basalto/válvulas/Eren -> chave -> Cobalto/
# pontes/Sera/Vigia -> Fornalha/âncoras/Arconte -> final -> créditos).
var _camp_step := 0
func _run_campaign_test() -> void:
	var world = get_tree().current_scene
	if _camp_step == 0:
		if _frames >= 10:
			get_tree().change_scene("res://scenes/World.tscn")
			_camp_step = 1
			_frames = 0
		return
	if not world or not world.get("player"):
		return
	var camp = world.get_node_or_null("Campaign")
	if camp == null:
		return
	if _frames < 12:
		return
	_frames = 0
	match _camp_step:
		1:
			for i in range(3):
				world.player.translation = world.CRYSTAL_POS[i] + Vector3(0, 0.2, 1.2)
				world._take_crystal(i)
			assert(world.crystals_collected == 3)
			camp.debug_interact("lanterna_antiga")
			camp.debug_skip_dialogue()
			assert(camp.stage == 1)
			print("[Campaign] Cap I OK (cristais + lanterna + medalhão)")
			_camp_step = 2
		2:
			camp._teleport("basalto", true)
			assert(camp.stage == 2)
			for i in range(3):
				camp.debug_interact("valvula_%d" % i)
			camp.debug_interact("memorial")
			camp.debug_skip_dialogue()
			camp.debug_defeat("eren")
			camp.debug_skip_dialogue()
			assert(camp.stage == 3)
			print("[Campaign] Cap II OK (válvulas + Eren libertado)")
			_camp_step = 3
		3:
			camp._teleport("vale", true)
			camp.debug_talk("orin")
			camp.debug_skip_dialogue()
			camp._give("ferro", 2)
			camp._inv_panel.visible = true
			camp._inv_panel.set_meta("crafting", true)
			camp._craft(3)  # chave de portal
			camp.debug_skip_dialogue()
			camp._inv_panel.visible = false
			assert(camp._has("chave"))
			# usa o portal do Cobalto de verdade
			world.player.translation = Vector3(26, 0.3, -32.5)
			camp._try_interact()
			assert(camp.region == "cobalto" and camp.stage == 4)
			print("[Campaign] Chave de portal + portal OK")
			_camp_step = 4
		4:
			camp.debug_talk("sera")
			camp.debug_skip_dialogue()
			for i in range(3):
				camp.debug_interact("ponte_%d" % i)
			camp.debug_defeat("vigia")
			camp.debug_skip_dialogue()
			assert(camp.stage == 5)
			print("[Campaign] Cap III OK (pontes + Sera + Vigia)")
			_camp_step = 5
		5:
			camp._teleport("fornalha", true)
			assert(camp.stage == 6)
			camp.debug_talk("asha")
			camp.debug_skip_dialogue()
			for i in range(3):
				camp.debug_interact("ancora_%d" % i)
			camp.debug_defeat("arconte")
			camp.debug_skip_dialogue()
			assert(camp.stage == 7)
			print("[Campaign] Cap IV OK (âncoras + Arconte)")
			_camp_step = 6
		6:
			camp._choose_ending("fonte")
			camp.debug_skip_dialogue()
			assert(camp.ending == "fonte" and camp.stage == 8)
			assert(camp._credits_panel.visible)
			var st: Dictionary = camp.debug_state()
			print("[Campaign] final + créditos OK; nível=", st["level"],
				" side=", st["side"], " fps=", Engine.get_frames_per_second(),
				" ram_mb=", OS.get_static_memory_usage() / 1048576)
			print("ELDORIA_CAMPAIGN_OK")
			get_tree().quit()
