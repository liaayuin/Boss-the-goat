extends Node3D
## Grivet monkey thief (placeholder primitives). Non-violent slapstick: it steals a "loot" target (grass bundle or
## coffee sack). Scare it with a shout, or bonk it with the football. King Grivet (boss) winds up and charges.

signal grabbed(monkey, target)
signal dropped(monkey, target, pos)
signal escaped(monkey, target)
signal left(monkey)
signal hit_player(monkey)
signal defeated(monkey)

enum S { SEEK, FLEE, STUNNED, LEAVE, WIND_UP, CHARGE, DEAD }

const PropsScript = preload("res://scripts/props.gd")

var state: int = S.SEEK
var is_boss := false
var hp := 1
var speed := 5.0
var target: Node3D = null
var loot: Node3D = null
var exit_point := Vector3.ZERO
var height_fn: Callable = Callable()
var target_provider: Callable = Callable()
var player_ref: Node3D = null
var cur_speed := 0.0

var _t := 0.0
var _timer := 0.0
var _immune := 0.0
var _charge_dir := Vector3.ZERO
var _charge_cd := 5.0
var _hit_done := false
var _heading := 0.0
var _legs: Array = []
var _arms: Array = []
var _tail: Array = []
var _stars: Node3D
var _carry: Node3D
var _body: Node3D


func _m(c: Color, rough: float = 0.9) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	return m


func _p(parent: Node, mesh: Mesh, c: Color, pos: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _m(c)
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
	s.rings = 7
	return s


func _cap(r: float, h: float) -> CapsuleMesh:
	var c := CapsuleMesh.new()
	c.radius = r
	c.height = h
	c.radial_segments = 8
	c.rings = 3
	return c


func build(boss: bool) -> void:
	is_boss = boss
	hp = 4 if boss else 1
	speed = 4.4 if boss else randf_range(4.8, 5.8)
	var fur := Color(0.36, 0.34, 0.26)
	var belly := Color(0.62, 0.60, 0.50)
	var face := Color(0.10, 0.09, 0.09)
	_body = Node3D.new()
	add_child(_body)
	_body.position.y = 0.0
	scale = Vector3.ONE * (2.2 if boss else randf_range(0.9, 1.1))
	_p(_body, _cap(0.13, 0.42), fur, Vector3(0, 0.45, 0), Vector3.ONE, Vector3(0.45, 0, 0))
	_p(_body, _sph(0.1), belly, Vector3(0, 0.42, 0.1), Vector3(1.0, 1.1, 0.7))
	var head := Node3D.new()
	head.position = Vector3(0, 0.72, 0.16)
	_body.add_child(head)
	_p(head, _sph(0.1), face, Vector3.ZERO, Vector3(1, 1, 1.05))
	_p(head, _sph(0.075), face, Vector3(0, -0.03, 0.08), Vector3(1.0, 0.8, 0.9))
	_p(head, _sph(0.07), Color(0.9, 0.9, 0.84), Vector3(0, 0.07, 0.03), Vector3(1.4, 0.35, 0.9))   # white brow band
	for sx in [-1.0, 1.0]:
		_p(head, _sph(0.032), Color(0.92, 0.9, 0.84), Vector3(sx * 0.1, -0.02, 0.02), Vector3(0.7, 1.0, 1.0))  # cheek tufts
		_p(head, _sph(0.022), fur.darkened(0.3), Vector3(sx * 0.1, 0.03, -0.01))                                # ears
		_p(head, _sph(0.017), Color(0.95, 0.85, 0.3), Vector3(sx * 0.04, 0.02, 0.09))
		_p(head, _sph(0.009), Color.BLACK, Vector3(sx * 0.04, 0.02, 0.105))
	for sx in [-1.0, 1.0]:  # arms and legs on pivots
		var arm := Node3D.new()
		arm.position = Vector3(sx * 0.14, 0.62, 0.05)
		_body.add_child(arm)
		_p(arm, _cap(0.04, 0.34), fur, Vector3(0, -0.15, 0.04))
		_p(arm, _sph(0.045), face, Vector3(0, -0.33, 0.06))
		_arms.append(arm)
		var leg := Node3D.new()
		leg.position = Vector3(sx * 0.09, 0.3, -0.05)
		_body.add_child(leg)
		_p(leg, _cap(0.05, 0.32), fur, Vector3(0, -0.13, 0))
		_p(leg, _sph(0.05), face, Vector3(0, -0.28, 0.04), Vector3(1, 0.7, 1.5))
		_legs.append(leg)
	for i in 8:  # tail: chain of segments animated in a wave
		var seg := Node3D.new()
		seg.position = Vector3(0, 0.38 + i * 0.045, -0.2 - i * 0.07)
		_body.add_child(seg)
		_p(seg, _sph(0.032 - i * 0.002), face if i > 6 else fur)
		_tail.append(seg)
	if boss:  # crown of leaves
		for i in 7:
			var a := i * TAU / 7.0
			_p(head, _sph(0.03), Color(0.25, 0.55, 0.2), Vector3(cos(a) * 0.08, 0.12, sin(a) * 0.08), Vector3(0.7, 1.6, 0.7))
	_stars = Node3D.new()
	_stars.position = Vector3(0, 0.98, 0.16)
	_body.add_child(_stars)
	for i in 3:
		_p(_stars, _sph(0.025), Color(1.0, 0.9, 0.2), Vector3(cos(i * TAU / 3.0) * 0.16, 0, sin(i * TAU / 3.0) * 0.16))
	_stars.visible = false
	_carry = Node3D.new()
	_carry.position = Vector3(0, 0.5, 0.2)
	_body.add_child(_carry)
	for i in 6:
		var a := i * TAU / 6.0
		_p(_carry, _cap(0.015, 0.3), Color(0.6, 0.72, 0.26), Vector3(cos(a) * 0.04, 0.0, sin(a) * 0.04), Vector3.ONE, Vector3(sin(a) * 0.4, 0, -cos(a) * 0.4))
	_carry.visible = false


func _ground_y(x: float, z: float) -> float:
	return height_fn.call(x, z) if height_fn.is_valid() else position.y


func _step_toward(pos: Vector3, spd: float, delta: float) -> float:
	var d := Vector3(pos.x - global_position.x, 0.0, pos.z - global_position.z)
	var dist := d.length()
	if dist < 0.02:
		cur_speed = 0.0
		return dist
	var step := minf(spd * delta, dist)
	var np := global_position + d.normalized() * step
	np.y = _ground_y(np.x, np.z)
	global_position = np
	_heading = lerp_angle(_heading, atan2(d.x, d.z), 12.0 * delta)
	rotation.y = _heading
	cur_speed = spd
	return dist - step


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	_t += delta
	_immune = maxf(0.0, _immune - delta)
	match state:
		S.SEEK:
			if target == null or not is_instance_valid(target) or not target.visible or (target.get_meta("claimed_by") if target.has_meta("claimed_by") else null) != self:
				target = target_provider.call(self) if target_provider.is_valid() else null
				if target == null:
					_go_leave()
					return
			var rem := _step_toward(target.global_position, speed, delta)
			if rem < 0.9:
				loot = target
				_carry.visible = true
				state = S.FLEE
				grabbed.emit(self, loot)
				_say("monkey_chatter")
			elif is_boss:
				_charge_cd -= delta
				if _charge_cd <= 0.0 and player_ref and global_position.distance_to(player_ref.global_position) < 22.0:
					_start_wind_up()
		S.FLEE:
			if _step_toward(exit_point, speed * 1.25, delta) < 2.0:
				escaped.emit(self, loot)
				loot = null
				left.emit(self)
				queue_free()
		S.LEAVE:
			if _step_toward(exit_point, speed * 1.1, delta) < 2.0:
				left.emit(self)
				queue_free()
		S.STUNNED:
			cur_speed = 0.0
			_timer -= delta
			_stars.rotation.y += delta * 6.0
			if _timer <= 0.0:
				_stars.visible = false
				if hp <= 0:
					state = S.LEAVE
					defeated.emit(self)
				elif is_boss:
					state = S.SEEK
					_charge_cd = 4.0
				else:
					state = S.LEAVE
		S.WIND_UP:
			cur_speed = 0.0
			_timer -= delta
			if player_ref:
				var d := player_ref.global_position - global_position
				_heading = lerp_angle(_heading, atan2(d.x, d.z), 10.0 * delta)
				rotation.y = _heading
				_charge_dir = Vector3(d.x, 0, d.z).normalized()
			_body.rotation.z = sin(_t * 40.0) * 0.08
			if _timer <= 0.0:
				_body.rotation.z = 0.0
				state = S.CHARGE
				_timer = 0.85
				_hit_done = false
				_say("monkey_screech")
		S.CHARGE:
			_timer -= delta
			var np := global_position + _charge_dir * 11.0 * delta
			np.y = _ground_y(np.x, np.z)
			global_position = np
			cur_speed = 11.0
			if not _hit_done and player_ref and global_position.distance_to(player_ref.global_position) < 1.6:
				_hit_done = true
				hit_player.emit(self)
			if _timer <= 0.0:
				stun(1.6, false)   # dizzy after charging: the moment to bonk the boss
				_charge_cd = 6.0
		_:
			pass
	_animate(delta)


func _animate(delta: float) -> void:
	var f := 12.0 + cur_speed * 0.8
	var a := clampf(cur_speed / 5.0, 0.0, 1.2) * 0.9
	var sw := sin(_t * f)
	_legs[0].rotation.x = sw * a
	_legs[1].rotation.x = -sw * a
	_arms[0].rotation.x = -sw * a
	_arms[1].rotation.x = sw * a
	_body.position.y = absf(sin(_t * f)) * 0.08 * a
	for i in _tail.size():
		_tail[i].position.x = sin(_t * 5.0 - i * 0.6) * 0.05 * (i * 0.3)
	_carry.visible = loot != null
	if state == S.STUNNED:
		_body.rotation.z = sin(_t * 10.0) * 0.18


func _start_wind_up() -> void:
	state = S.WIND_UP
	_timer = 1.0
	_pop("!", Color(1, 0.3, 0.2))


func _go_leave() -> void:
	if state != S.DEAD:
		state = S.LEAVE


func _say(snd: String) -> void:
	var s = get_node_or_null("/root/Sfx")
	if s:
		s.play_3d(snd, self, 0.0, randf_range(0.9, 1.15) if not is_boss else 0.6)


func _pop(text: String, col: Color) -> void:
	var l := Label3D.new()
	l.text = text
	l.font_size = 64
	l.pixel_size = 0.006
	l.outline_size = 14
	l.modulate = col
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.position = Vector3(0, 1.4, 0)
	add_child(l)
	var tw := create_tween()
	tw.tween_property(l, "position:y", 2.2, 0.8)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.8)
	tw.tween_callback(l.queue_free)


func _drop_loot() -> void:
	if loot != null:
		dropped.emit(self, loot, global_position)
		loot = null


## Football hit: returns true if the bonk landed.
func bonk() -> bool:
	if _immune > 0.0 or state == S.DEAD or hp <= 0 or (state == S.STUNNED and not is_boss):
		return false
	_immune = 1.2 if is_boss else 0.5
	hp -= 1
	_drop_loot()
	_pop("BONK!", Color(1, 0.85, 0.2))
	_say("bonk")
	_say("monkey_screech")
	stun(2.8 if not is_boss else 2.2, hp <= 0)
	return true


func stun(secs: float, final: bool) -> void:
	state = S.STUNNED
	_timer = secs
	_stars.visible = true
	_drop_loot()
	cur_speed = 0.0


## Shout: runs off (dropping loot). The boss only flinches.
func scare(from_pos: Vector3, radius: float) -> void:
	if state == S.DEAD or state == S.STUNNED or global_position.distance_to(from_pos) > radius:
		return
	if is_boss:
		if state == S.SEEK:
			_charge_cd = maxf(_charge_cd, 2.0)
		return
	_drop_loot()
	_pop("EEK!", Color(1, 0.6, 0.3))
	state = S.LEAVE
