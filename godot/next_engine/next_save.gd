extends Node
# Next Engine 2.0 - save simples em ConfigFile (user://eldoria_save.cfg).
# Guarda preset de qualidade, volumes e progresso da quest.

const PATH := "user://eldoria_save.cfg"

var quality := "Médio"
var music_volume := 0.7
var sfx_volume := 0.9
var fullscreen := false
var crystals := 0
var quest_done := false
var campaign_json := ""
var continue_game := false  # definido pelo menu (Jogar x Continuar)

func _ready() -> void:
	load_save()

func load_save() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) != OK:
		return
	quality = str(cfg.get_value("options", "quality", quality))
	music_volume = float(cfg.get_value("options", "music_volume", music_volume))
	sfx_volume = float(cfg.get_value("options", "sfx_volume", sfx_volume))
	fullscreen = bool(cfg.get_value("options", "fullscreen", fullscreen))
	crystals = int(cfg.get_value("progress", "crystals", 0))
	quest_done = bool(cfg.get_value("progress", "quest_done", false))
	campaign_json = str(cfg.get_value("progress", "campaign_json", ""))

func save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("options", "quality", quality)
	cfg.set_value("options", "music_volume", music_volume)
	cfg.set_value("options", "sfx_volume", sfx_volume)
	cfg.set_value("options", "fullscreen", fullscreen)
	cfg.set_value("progress", "crystals", crystals)
	cfg.set_value("progress", "quest_done", quest_done)
	cfg.set_value("progress", "campaign_json", campaign_json)
	cfg.save(PATH)

func reset_progress() -> void:
	crystals = 0
	quest_done = false
	campaign_json = ""
	save()
