extends Node3D
## Goat or sheep built from primitives, with leg animation. The goat ("Boss") has simple herding AI.
## Kinds: "goat", "sheep". For the goat call think(delta, player_pos) every frame (world does that).

signal penned

var kind: String = "goat"
var speed: float = 0.0
var herding_enabled := false
var is_penned := false
var pen_center := Vector3.ZERO
var pen_radius := 3.4
var bounds := Rect2(10, -240, 50, 80)   # x, z, width, height of the allowed meadow
var height_fn: Callable = Callable()
var chase_time := 0.0

var _t := 0.0
var _legs: Array = []
var _head: Node3D
var _heading := 0.0
var _wander_dir := Vector3.ZERO
var _wander_t := 0.0
var _bleat_t := 4.0
var _graze := 0.0
var _body: Node3D


func _m(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.95
	return m


func _p(parent: Node, mesh: Mesh, color: Color, pos: Vector3, scl: Vector3 = Vector3.ONE, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _m(color)
	mi.position = pos
	mi.scale = scl
	mi.rotation = rot
	parent.add_child(mi)
	return mi


func _sph(r: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 12
	s.rings = 8
	return s


func _cap(r: float, h: float) -> CapsuleMesh:
	var c := CapsuleMesh.new()
	c.radius = r
	c.height = h
	c.radial_segments = 10
	c.rings = 3
	return c


func _cone(r: float, h: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = 0.0
	c.bottom_radius = r
	c.height = h
	c.radial_segments = 8
	c.rings = 1
	return c


func build(animal_kind: String, seed_: int = 1) -> void:
	kind = animal_kind
	var r := RandomNumberGenerator.new()
	r.seed = seed_
	_body = Node3D.new()
	add_child(_body)
	var coat := Color(0.45, 0.30, 0.18) if kind == "goat" else Color(0.92, 0.9, 0.83)
	if kind == "wolf":
		coat = Color(0.80, 0.40, 0.16)
	elif kind == "nyala":
		coat = Color(0.42, 0.36, 0.30)
	var dark := Color(0.18, 0.12, 0.09)
	if kind == "sheep":
		for i in 7:
			_p(_body, _sph(0.2), coat, Vector3(r.randf_range(-0.12, 0.12), 0.55 + r.randf_range(-0.04, 0.08), (i - 3) * 0.1))
		_p(_body, _sph(0.26), coat, Vector3(0, 0.55, 0.0), Vector3(1, 0.9, 1.5))
	else:
		_p(_body, _cap(0.2, 0.85), coat, Vector3(0, 0.62, 0), Vector3(1, 1, 1), Vector3(PI / 2.0, 0, 0))
		_p(_body, _sph(0.14), Color(0.92, 0.9, 0.85), Vector3(0.1, 0.7, -0.05), Vector3(0.6, 0.5, 1.3))  # white patch
		if kind == "nyala":
			for k in 5:
				_p(_body, _box_small(), Color(0.9, 0.88, 0.8), Vector3(0.19, 0.65, -0.3 + k * 0.15), Vector3(0.4, 1.4, 3.0))
				_p(_body, _box_small(), Color(0.9, 0.88, 0.8), Vector3(-0.19, 0.65, -0.3 + k * 0.15), Vector3(0.4, 1.4, 3.0))
		_p(_body, _box_small(), coat.darkened(0.2), Vector3(0, 0.78, -0.48), Vector3.ONE, Vector3(0.9, 0, 0))  # tail
	# legs
	for lx in [-0.12, 0.12]:
		for lz in [-0.28, 0.3]:
			var pv := Node3D.new()
			pv.position = Vector3(lx, 0.42, lz)
			_body.add_child(pv)
			_p(pv, _cap(0.04, 0.46), dark if kind == "goat" else dark.lightened(0.1), Vector3(0, -0.2, 0))
			_legs.append(pv)
	# neck + head
	_head = Node3D.new()
	_head.position = Vector3(0, 0.78, 0.42)
	_body.add_child(_head)
	_p(_head, _cap(0.07, 0.34), coat, Vector3(0, 0.08, 0.0), Vector3.ONE, Vector3(0.6, 0, 0))
	var face := Node3D.new()
	face.position = Vector3(0, 0.2, 0.1)
	_head.add_child(face)
	_p(face, _sph(0.1), dark if kind == "sheep" else coat.lightened(0.05), Vector3.ZERO, Vector3(0.8, 0.85, 1.25))
	for sx in [-1.0, 1.0]:
		_p(face, _sph(0.016), Color(0.9, 0.85, 0.3), Vector3(sx * 0.07, 0.04, 0.07))
		_p(face, _sph(0.008), Color.BLACK, Vector3(sx * 0.074, 0.04, 0.078), Vector3(0.4, 1.0, 1.0))
		_p(face, _sph(0.05), coat.darkened(0.1), Vector3(sx * 0.11, 0.0, -0.03), Vector3(0.3, 0.6, 1.2), Vector3(0, 0, sx * 0.5))  # ears
		if kind == "goat" or kind == "nyala":
			_p(face, _cone(0.025, 0.2 if kind == "goat" else 0.4), Color(0.8, 0.75, 0.62), Vector3(sx * 0.05, 0.14, -0.03), Vector3.ONE, Vector3(-0.8, 0, sx * 0.2))
	if kind == "goat":
		_p(face, _cone(0.02, 0.1), Color(0.9, 0.88, 0.8), Vector3(0, -0.11, 0.08), Vector3.ONE, Vector3(PI, 0, 0))  # beard
	_p(face, _sph(0.022), Color(0.15, 0.1, 0.1), Vector3(0, -0.01, 0.15))
	if kind == "nyala":
		scale = Vector3.ONE * 1.5


func _box_small() -> BoxMesh:
	var b := BoxMesh.new()
	b.size = Vector3(0.05, 0.16, 0.04)
	return b


func _ground_y(x: float, z: float) -> float:
	if height_fn.is_valid():
		return height_fn.call(x, z)
	return position.y


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)  # keeps smoothing stable on slow frames
	_t += delta
	var freq := 9.0 + speed * 1.5
	var amp := clampf(speed / 4.0, 0.0, 1.0) * 0.8
	for i in _legs.size():
		var sgn := 1.0 if (i == 0 or i == 3) else -1.0
		_legs[i].rotation.x = sin(_t * freq) * amp * sgn
	_body.position.y = absf(sin(_t * freq)) * 0.12 * amp
	if speed < 0.2:
		_graze = maxf(_graze - delta, -2.0)
		if _graze < -1.5:
			_graze = randf_range(2.0, 5.0)
		var down := 0.9 if _graze < 0.0 else 0.0
		_head.rotation.x = lerpf(_head.rotation.x, down, 3.0 * delta)
	else:
		_head.rotation.x = lerpf(_head.rotation.x, -0.2, 6.0 * delta)


## Goat herding AI. Runs away from a nearby player, with a mild pull toward the pen so it is fun, not frustrating.
func think(delta: float, player_pos: Vector3) -> void:
	delta = minf(delta, 0.05)
	if kind != "goat" or not herding_enabled:
		speed = 0.0
		return
	var pos := global_position
	var flat_to_pen := Vector3(pen_center.x - pos.x, 0.0, pen_center.z - pos.z)
	if is_penned:
		_move_toward_dir(delta, flat_to_pen if flat_to_pen.length() > 1.4 else Vector3.ZERO, 1.6)
		return
	var away := Vector3(pos.x - player_pos.x, 0.0, pos.z - player_pos.z)
	var dist := away.length()
	var spd := 0.0
	var dir := Vector3.ZERO
	if dist < 7.5:
		chase_time += delta
		var tired := clampf(1.0 - (chase_time - 40.0) / 80.0, 0.45, 1.0)
		spd = 4.6 * tired
		var side := Vector3(-away.z, 0.0, away.x).normalized() * sin(_t * 1.3) * 0.35
		dir = away.normalized() + flat_to_pen.normalized() * 0.5 + side
	else:
		_wander_t -= delta
		if _wander_t <= 0.0:
			_wander_t = randf_range(2.0, 5.0)
			_wander_dir = Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized() if randf() < 0.55 else Vector3.ZERO
		dir = _wander_dir
		spd = 1.2 if dir != Vector3.ZERO else 0.0
	_move_toward_dir(delta, dir, spd)
	_bleat_t -= delta
	if _bleat_t <= 0.0:
		_bleat_t = randf_range(5.0, 11.0)
		var s = get_node_or_null("/root/Sfx")
		if s:
			s.play_3d("goat_bleat" if randf() < 0.5 else "goat_bleat_2", self, 0.0, randf_range(0.9, 1.1))
	if Vector2(pos.x - pen_center.x, pos.z - pen_center.z).length() < pen_radius - 0.6:
		is_penned = true
		penned.emit()
	# Gentle help: if this takes very long, Boss gets bored and trots home
	if chase_time > 150.0:
		is_penned = true
		penned.emit()


func _move_toward_dir(delta: float, dir: Vector3, spd: float) -> void:
	if dir.length() < 0.01 or spd <= 0.0:
		speed = lerpf(speed, 0.0, 8.0 * delta)
		return
	dir = dir.normalized()
	var np := position + dir * spd * delta
	np.x = clampf(np.x, bounds.position.x, bounds.position.x + bounds.size.x)
	np.z = clampf(np.z, bounds.position.y, bounds.position.y + bounds.size.y)
	np.y = _ground_y(np.x, np.z)
	position = np
	speed = spd
	_heading = lerp_angle(_heading, atan2(dir.x, dir.z), 10.0 * delta)
	rotation.y = _heading
