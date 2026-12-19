extends CharacterBody3D
## Third-person player: walk, run, camera, collision, interaction prompt, emotes, footsteps, ball pushing.
## Appearance comes from Game.player_look (chosen in the menu). Everything is built in code.

signal prompt_changed(text: String)
signal stepped
signal photo_requested
signal hint_requested
signal emote_started(kind: String)
signal shout_requested
signal kick_requested

const CharScript = preload("res://scripts/character.gd")

@export var walk_speed: float = 4.0
@export var run_speed: float = 7.5
@export var acceleration: float = 20.0
@export var mouse_sensitivity: float = 0.0025
@export var stick_sensitivity: float = 2.6

const GRAVITY := 22.0

var input_enabled: bool = true
var rig

var _yaw: float = 0.0
var _pitch: float = -0.22
var _pivot: Node3D
var _arm: SpringArm3D
var _cam: Camera3D
var _current = null
var _last_prompt: String = ""
var _step_dist := 0.0
var _emote_t := 0.0
var _kb_t := 0.0
var _kb_vel := Vector3.ZERO


func _ready() -> void:
	_build()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func get_yaw() -> float:
	return _yaw


func aim_dir() -> Vector3:
	return Vector3(-sin(_yaw), 0.0, -cos(_yaw))


func knockback(dir: Vector3, power: float) -> void:
	_kb_vel = dir * power
	_kb_t = 0.35


func get_camera() -> Camera3D:
	return _cam


func _build() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.8
	cs.shape = cap
	cs.position.y = 0.9
	add_child(cs)

	rig = CharScript.new()
	add_child(rig)
	var look: Dictionary = Game.player_look
	rig.build({
		"skin": look["skin"],
		"hair": Game.HAIR_STYLES[int(look["hair"])],
		"hair_color": Color(0.06, 0.04, 0.03),
		"outfit": "jacket",
		"top": Game.JACKET_COLORS[int(look["jacket"])],
		"bottom": Color(0.2, 0.25, 0.38),
		"trim": Color(0.9, 0.9, 0.9),
		"shoes": Color(0.92, 0.92, 0.92),
		"phone": true,
	})

	_pivot = Node3D.new()
	_pivot.position.y = 1.5
	add_child(_pivot)
	_arm = SpringArm3D.new()
	_arm.spring_length = 5.2
	_arm.margin = 0.3
	_arm.collision_mask = 1
	_arm.add_excluded_object(get_rid())
	_pivot.add_child(_arm)
	_cam = Camera3D.new()
	_cam.fov = 70.0
	_cam.far = 1500.0
	_arm.add_child(_cam)
	_cam.current = true


func _unhandled_input(event: InputEvent) -> void:
	if not input_enabled:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_yaw -= event.relative.x * mouse_sensitivity
		_pitch = clampf(_pitch - event.relative.y * mouse_sensitivity, -1.2, 0.35)
	elif event.is_action_pressed("interact") and _current != null:
		_current.interact(self)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("emote_wave"):
		_start_emote("wave", 2.4)
	elif event.is_action_pressed("emote_dance"):
		_start_emote("dance", 4.5)
	elif event.is_action_pressed("photo"):
		photo_requested.emit()
	elif event.is_action_pressed("hint"):
		hint_requested.emit()
	elif event.is_action_pressed("shout"):
		shout_requested.emit()
	elif event.is_action_pressed("kick"):
		kick_requested.emit()


func _start_emote(kind: String, secs: float) -> void:
	rig.emote = kind
	_emote_t = secs
	emote_started.emit(kind)


func _process(delta: float) -> void:
	if input_enabled:
		var look := Input.get_vector("look_left", "look_right", "look_up", "look_down")
		_yaw -= look.x * stick_sensitivity * delta
		_pitch = clampf(_pitch - look.y * stick_sensitivity * delta, -1.2, 0.35)
	_pivot.rotation = Vector3(_pitch, _yaw, 0.0)
	if _emote_t > 0.0:
		_emote_t -= delta
		if _emote_t <= 0.0:
			rig.emote = ""
	_update_interaction()


func _physics_process(delta: float) -> void:
	var wish := Vector3.ZERO
	var running := false
	if input_enabled:
		var v := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		wish = Basis(Vector3.UP, _yaw) * Vector3(v.x, 0.0, v.y)
		running = Input.is_action_pressed("sprint") and v.length() > 0.1
	var speed := run_speed if running else walk_speed
	var target := wish * speed
	velocity.x = move_toward(velocity.x, target.x, acceleration * delta)
	velocity.z = move_toward(velocity.z, target.z, acceleration * delta)
	if _kb_t > 0.0:
		_kb_t -= delta
		velocity.x = _kb_vel.x * (_kb_t / 0.35)
		velocity.z = _kb_vel.z * (_kb_t / 0.35)
	if is_on_floor():
		velocity.y = -1.5
	else:
		velocity.y -= GRAVITY * delta
	move_and_slide()

	# push loose balls
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		var col = c.get_collider()
		if col is RigidBody3D:
			var hs := Vector2(velocity.x, velocity.z).length()
			col.apply_central_impulse(-c.get_normal() * (0.35 + hs * 0.16) + Vector3(0, 0.12, 0))

	var hspeed := Vector2(velocity.x, velocity.z).length()
	rig.speed = hspeed
	if hspeed > 1.0 and rig.emote != "":
		rig.emote = ""
		_emote_t = 0.0
	if wish.length() > 0.1:
		rig.rotation.y = lerp_angle(rig.rotation.y, atan2(wish.x, wish.z), 12.0 * delta)
	if is_on_floor() and hspeed > 1.0:
		_step_dist += hspeed * delta
		if _step_dist > (2.8 if running else 2.0):
			_step_dist = 0.0
			stepped.emit()
	_cam.fov = lerpf(_cam.fov, 76.0 if running else 70.0, 6.0 * delta)


func _update_interaction() -> void:
	var best = null
	var best_d := INF
	if input_enabled:
		for n in get_tree().get_nodes_in_group("interactable"):
			if not n.can_interact():
				continue
			var d := Vector2(n.global_position.x - global_position.x, n.global_position.z - global_position.z).length()
			if d <= n.radius and d < best_d:
				best = n
				best_d = d
	_current = best
	var text: String = ""
	if _current != null:
		text = _current.prompt_text
	if text != _last_prompt:
		_last_prompt = text
		prompt_changed.emit(text)
