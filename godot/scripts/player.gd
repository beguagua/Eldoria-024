extends KinematicBody
const CharacterFactory = preload("res://scripts/character_factory.gd")
# Herói em terceira pessoa: WASD + mouse (clique captura), Q/E giram a câmera,
# Shift corre (gasta fôlego), Espaço pula, F esquiva.

signal stats_changed(health, stamina)

var health := 100.0
var stamina := 100.0
var max_health := 100.0
var max_stamina := 100.0
var bounds_center := Vector3(0, 0, -10)
var bounds_radius := 58.0
var velocity := Vector3.ZERO
var yaw := 0.0
var pitch := -0.32
var cam_distance := 7.5
var control_enabled := true

var _visual: Spatial
var _cam_rig: Spatial
var _camera: Camera
var _walk_time := 0.0
var _dodge_timer := 0.0
var _dodge_dir := Vector3.ZERO

const WALK_SPEED := 5.2
const RUN_SPEED := 8.6
const GRAVITY := 22.0
const JUMP := 8.2

func _ready() -> void:
	_visual = CharacterFactory.make("hero", 1.78)
	_visual.rotation.y = PI
	add_child(_visual)
	var shape := CollisionShape.new()
	var cap := CapsuleShape.new()
	cap.radius = 0.42
	cap.height = 0.95
	shape.shape = cap
	shape.translation.y = 0.92
	add_child(shape)
	_cam_rig = Spatial.new()
	add_child(_cam_rig)
	_camera = Camera.new()
	_camera.fov = 58.0
	_camera.far = 260.0
	_camera.current = true
	_cam_rig.add_child(_camera)
	_update_camera(0.0)

func _unhandled_input(event: InputEvent) -> void:
	if not control_enabled:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == BUTTON_LEFT:
		if Input.get_mouse_mode() != Input.MOUSE_MODE_CAPTURED:
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	if event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		yaw -= event.relative.x * 0.0032
		pitch = clamp(pitch - event.relative.y * 0.0026, -1.05, 0.45)
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == BUTTON_WHEEL_UP:
			cam_distance = clamp(cam_distance - 0.8, 4.0, 12.0)
		elif event.button_index == BUTTON_WHEEL_DOWN:
			cam_distance = clamp(cam_distance + 0.8, 4.0, 12.0)

func _physics_process(delta: float) -> void:
	if Input.is_action_pressed("camera_left"):
		yaw += 1.7 * delta
	if Input.is_action_pressed("camera_right"):
		yaw -= 1.7 * delta
	var input_dir := Vector3.ZERO
	if control_enabled:
		input_dir.z = Input.get_action_strength("move_back") - Input.get_action_strength("move_forward")
		input_dir.x = Input.get_action_strength("move_right") - Input.get_action_strength("move_left")
	var basis := Basis(Vector3.UP, yaw)
	var dir: Vector3 = (basis * input_dir)
	dir.y = 0.0
	if dir.length() > 1.0:
		dir = dir.normalized()
	var sprinting := control_enabled and Input.is_action_pressed("sprint") and dir.length() > 0.1 and stamina > 1.0
	var speed := RUN_SPEED if sprinting else WALK_SPEED
	if sprinting:
		stamina = max(0.0, stamina - 22.0 * delta)
	else:
		stamina = min(max_stamina, stamina + 16.0 * delta)
	health = min(max_health, health + 1.2 * delta)
	# esquiva (F): impulso rápido na direção do movimento
	_dodge_timer = max(0.0, _dodge_timer - delta)
	if control_enabled and Input.is_action_just_pressed("dodge") and _dodge_timer <= 0.0 and stamina >= 18.0:
		stamina -= 18.0
		_dodge_timer = 0.32
		_dodge_dir = dir if dir.length() > 0.1 else -_visual.global_transform.basis.z
		_dodge_dir.y = 0.0
		_dodge_dir = _dodge_dir.normalized()
	var horizontal := dir * speed
	if _dodge_timer > 0.0:
		horizontal = _dodge_dir * 13.0
	velocity.x = horizontal.x
	velocity.z = horizontal.z
	if is_on_floor():
		velocity.y = -0.5
		if control_enabled and Input.is_action_just_pressed("jump"):
			velocity.y = JUMP
	else:
		velocity.y -= GRAVITY * delta
	velocity = move_and_slide(velocity, Vector3.UP, false, 4, 0.9)
	# mantém o herói dentro da região atual (Vale/Basalto/Cobalto/Fornalha)
	translation.x = clamp(translation.x, bounds_center.x - bounds_radius, bounds_center.x + bounds_radius)
	translation.z = clamp(translation.z, bounds_center.z - bounds_radius, bounds_center.z + bounds_radius)
	# visual olha para a direção do movimento + balanço de caminhada
	if dir.length() > 0.1:
		var target_yaw := atan2(dir.x, dir.z)
		_visual.rotation.y = lerp_angle(_visual.rotation.y, target_yaw, 12.0 * delta)
		_walk_time += delta * (11.0 if sprinting else 8.0)
		_visual.translation.y = abs(sin(_walk_time)) * 0.09
		_visual.rotation.z = sin(_walk_time) * 0.045
	else:
		_walk_time += delta * 2.0
		_visual.translation.y = sin(_walk_time) * 0.02
		_visual.rotation.z = lerp(_visual.rotation.z, 0.0, 8.0 * delta)
	_update_camera(delta)
	emit_signal("stats_changed", health, stamina)
	NextEvents.emit_signal("health_changed", health, max_health)
	NextEvents.emit_signal("stamina_changed", stamina, max_stamina)

func _update_camera(_delta: float) -> void:
	if not _camera:
		return
	var target := global_transform.origin + Vector3(0, 2.1, 0)
	var offset := Vector3(sin(yaw) * cos(pitch), -sin(pitch), cos(yaw) * cos(pitch)) * cam_distance
	# câmera atrás do herói em relação ao yaw (olhando para -offset)
	_camera.global_transform.origin = target + offset + Vector3(0, 1.2, 0)
	_camera.look_at(target, Vector3.UP)

func set_camera(yaw_deg: float, pitch_rad: float, distance: float) -> void:
	yaw = deg2rad(yaw_deg)
	pitch = pitch_rad
	cam_distance = distance
	_update_camera(0.0)

func is_invulnerable() -> bool:
	return _dodge_timer > 0.0
