extends Node
# Next Engine 2.0 - barramento de sinais/eventos do jogo.
# Qualquer sistema pode ouvir estes sinais sem conhecer quem emitiu.

signal crystal_collected(count, total)
signal quest_completed
signal quality_changed(preset_name)
signal game_paused(paused)
signal message_shown(text)
signal health_changed(value, max_value)
signal stamina_changed(value, max_value)
signal objective_changed(title, description)

const VERSION := "1.0.0"
const ENGINE_LABEL := "Eldoria 1.0.0 • Next Engine 2.0 sobre Godot 3.5"
