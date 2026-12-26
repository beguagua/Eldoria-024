extends Node
# Next Engine 2.0 - presets de qualidade Baixo / Médio / Alto.
# Aplica resolução, MSAA e avisa o mundo (sombras, glow, partículas, luzes)
# pelo sinal NextEvents.quality_changed. Pensado para o mínimo do Eldoria:
# iMac 2011 / i3 2ª geração / 6 GB RAM / 256 MB VRAM no preset Baixo.

const PRESETS := {
	"Baixo": {
		"resolution": Vector2(960, 540), "msaa": 0,
		"shadows": false, "shadow_distance": 0.0,
		"glow": false, "particles": false, "omni_lights": 2,
		"grass_tufts": 400, "flowers": 60,
	},
	"Médio": {
		"resolution": Vector2(1280, 720), "msaa": 2,
		"shadows": true, "shadow_distance": 70.0,
		"glow": true, "particles": true, "omni_lights": 5,
		"grass_tufts": 1200, "flowers": 160,
	},
	"Alto": {
		"resolution": Vector2(1920, 1080), "msaa": 4,
		"shadows": true, "shadow_distance": 110.0,
		"glow": true, "particles": true, "omni_lights": 9,
		"grass_tufts": 2400, "flowers": 320,
	},
}

var current := "Médio"
var apply_window_size := true  # desligado no modo screenshot/teste

func _ready() -> void:
	current = NextSave.quality
	if not PRESETS.has(current):
		current = "Médio"

func preset() -> Dictionary:
	return PRESETS[current]

func apply(preset_name: String) -> void:
	if not PRESETS.has(preset_name):
		preset_name = "Médio"
	current = preset_name
	NextSave.quality = preset_name
	NextSave.save()
	var p: Dictionary = PRESETS[current]
	# MSAA do viewport (0=off, 1=2x, 2=4x... aqui usamos 0/2/4 como amostras)
	var vp := get_viewport()
	if vp:
		match int(p["msaa"]):
			0: vp.msaa = Viewport.MSAA_DISABLED
			2: vp.msaa = Viewport.MSAA_2X
			_: vp.msaa = Viewport.MSAA_4X
	if apply_window_size and OS.get_name() != "Android" and not OS.window_fullscreen:
		OS.window_size = p["resolution"]
		# recentraliza a janela na tela
		var screen := OS.get_screen_size()
		OS.window_position = (screen - OS.window_size) * 0.5
	NextEvents.emit_signal("quality_changed", current)
	print("[NextEngine] Qualidade aplicada: ", current, " ", p["resolution"])
