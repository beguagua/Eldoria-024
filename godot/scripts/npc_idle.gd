extends Spatial
const CharacterFactory = preload("res://scripts/character_factory.gd")
# NPC/pet parado com vida: respiração, balanço e olhar ocasional.
# A raposa (follow=true) acompanha o herói a uma distância carinhosa.

var kind := "npc_guardian"
var height := 1.8
var follow_target: Spatial = null
var follow_distance := 2.6
var _t := 0.0
var _visual: Spatial
var _base_y := 0.0
var _phase := 0.0

func setup(p_kind: String, p_height: float) -> void:
	kind = p_kind
	height = p_height

func _ready() -> void:
	_visual = CharacterFactory.make(kind, height)
	add_child(_visual)
	_base_y = translation.y
	_phase = randf() * TAU

func _process(delta: float) -> void:
	_t += delta
	if follow_target:
		var to: Vector3 = follow_target.global_transform.origin - global_transform.origin
		to.y = 0.0
		var dist := to.length()
		if dist > follow_distance:
			var step: Vector3 = to.normalized() * min(dist - follow_distance, 4.6 * delta)
			translation += step
			rotation.y = lerp_angle(rotation.y, atan2(to.x, to.z), 8.0 * delta)
			_visual.translation.y = abs(sin(_t * 13.0)) * 0.07
		else:
			_visual.translation.y = sin(_t * 3.0 + _phase) * 0.015
			if dist > 0.4:
				rotation.y = lerp_angle(rotation.y, atan2(to.x, to.z), 3.0 * delta)
	else:
		_visual.translation.y = sin(_t * 2.2 + _phase) * 0.025
		_visual.rotation.y = sin(_t * 0.45 + _phase) * 0.22
		_visual.rotation.z = sin(_t * 1.6 + _phase) * 0.02
