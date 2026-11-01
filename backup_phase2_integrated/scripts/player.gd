extends CharacterBody3D
## Third-person player: walk, run, mouse/stick camera, collision, nearest-interactable prompt.
## Built entirely in code so there is nothing to wire up in the editor.

signal prompt_changed(text: String)

@export var walk_speed: float = 4.0
@export var run_speed: float = 7.5
@export var acceleration: float = 20.0
@export var mouse_sensitivity: float = 0.0025
@export var stick_sensitivity: float = 2.6

const GRAVITY := 22.0

var input_enabled: bool = true

var _yaw: float = 0.0
var _pitch: float = -0.22
var _pivot: Node3D
var _arm: SpringArm3D
var _cam: Camera3D
var _visual: Node3D
var _current = null
var _last_prompt: String = ""


func _ready() -> void:
	_build()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func get_yaw() -> float:
	return _yaw


func _build() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE

	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.8
	cs.shape = cap
	cs.position.y = 0.9
	add_child(cs)

	# Placeholder body (replace with a real character in Phase 4)
	_visual = Node3D.new()
	add_child(_visual)
	var body := CapsuleMesh.new()
	body.radius = 0.32
	body.height = 1.7
	_add_part(body, Color(0.2, 0.42, 0.62), Vector3(0, 0.85, 0))
	var head := SphereMesh.new()
	head.radius = 0.19
	head.height = 0.38
	_add_part(head, Color(0.42, 0.28, 0.2), Vector3(0, 1.62, 0))
	var nose := BoxMesh.new()
	nose.size = Vector3(0.09, 0.09, 0.14)
	_add_part(nose, Color(0.3, 0.2, 0.14), Vector3(0, 1.6, 0.2))

	_pivot = Node3D.new()
	_pivot.position.y = 1.5
	add_child(_pivot)
	_arm = SpringArm3D.new()
	_arm.spring_length = 5.0
	_arm.margin = 0.3
	_arm.collision_mask = 1
	_arm.add_excluded_object(get_rid())
	_pivot.add_child(_arm)
	_cam = Camera3D.new()
	_cam.fov = 70.0
	_arm.add_child(_cam)
	_cam.current = true


func _add_part(mesh: Mesh, color: Color, pos: Vector3) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.9
	mi.material_override = m
	mi.position = pos
	_visual.add_child(mi)


func _unhandled_input(event: InputEvent) -> void:
	if not input_enabled:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_yaw -= event.relative.x * mouse_sensitivity
		_pitch = clampf(_pitch - event.relative.y * mouse_sensitivity, -1.2, 0.35)
	elif event.is_action_pressed("interact") and _current != null:
		_current.interact(self)
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if input_enabled:
		var look := Input.get_vector("look_left", "look_right", "look_up", "look_down")
		_yaw -= look.x * stick_sensitivity * delta
		_pitch = clampf(_pitch - look.y * stick_sensitivity * delta, -1.2, 0.35)
	_pivot.rotation = Vector3(_pitch, _yaw, 0.0)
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
	if is_on_floor():
		velocity.y = -0.5
	else:
		velocity.y -= GRAVITY * delta
	move_and_slide()

	if wish.length() > 0.1:
		_visual.rotation.y = lerp_angle(_visual.rotation.y, atan2(wish.x, wish.z), 12.0 * delta)
	var fov_target := 76.0 if running else 70.0
	_cam.fov = lerpf(_cam.fov, fov_target, 6.0 * delta)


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
