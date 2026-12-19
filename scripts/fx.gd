extends Node3D
## Living-air effects: drifting dust/pollen, falling leaves, butterflies, circling birds over the gorge.
## Cheap on purpose (few particles, simple meshes). Follows the player.

var player
var height_fn: Callable
var _t := 0.0
var _dust: GPUParticles3D
var _leaves: GPUParticles3D
var _butterflies: Array = []
var _birds: Array = []
var _rng := RandomNumberGenerator.new()

var bird_center := Vector3(0, 12, -330)
var with_butterflies := true


func setup(p, hfn: Callable, quality: int) -> void:
	player = p
	height_fn = hfn
	_rng.seed = 99
	_dust = _make_particles(260 if quality > 0 else 120, 10.0, Color(1.0, 0.95, 0.8, 0.55), 0.05, Vector3(0.5, 0.04, 0.2), Vector3(26, 7, 26), 0.0)
	_leaves = _make_particles(36 if quality > 0 else 14, 9.0, Color(0.62, 0.52, 0.22, 0.95), 0.13, Vector3(0.8, -0.35, 0.3), Vector3(30, 6, 30), 1.5)
	add_child(_dust)
	add_child(_leaves)
	var nb := (14 if quality > 0 else 6) if with_butterflies else 0
	for i in nb:
		_butterflies.append(_make_butterfly(i))
	for i in 7:
		_birds.append(_make_bird(i))


func _make_particles(amount: int, life: float, color: Color, size: float, dir: Vector3, extents: Vector3, spin: float) -> GPUParticles3D:
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = extents
	pm.direction = dir.normalized()
	pm.spread = 25.0
	pm.initial_velocity_min = 0.3
	pm.initial_velocity_max = 1.0 + dir.length()
	pm.gravity = Vector3(0.15, -0.05 if spin == 0.0 else -0.45, 0.05)
	pm.angular_velocity_min = -spin * 90.0
	pm.angular_velocity_max = spin * 90.0
	pm.scale_min = 0.6
	pm.scale_max = 1.4
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 1, 1, 0))
	ramp.add_point(0.15, Color(1, 1, 1, 1))
	ramp.add_point(0.85, Color(1, 1, 1, 1))
	ramp.set_color(ramp.get_point_count() - 1, Color(1, 1, 1, 0))
	var gt := GradientTexture1D.new()
	gt.gradient = ramp
	pm.color_ramp = gt
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = color
	m.vertex_color_use_as_albedo = true
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES if spin == 0.0 else BaseMaterial3D.BILLBOARD_DISABLED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.billboard_keep_scale = true
	if spin == 0.0:
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	q.material = m
	var gp := GPUParticles3D.new()
	gp.amount = amount
	gp.lifetime = life
	gp.preprocess = life
	gp.local_coords = false
	gp.process_material = pm
	gp.draw_pass_1 = q
	gp.visibility_aabb = AABB(Vector3(-40, -20, -40), Vector3(80, 40, 80))
	gp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return gp


func _make_butterfly(i: int) -> Node3D:
	var n := Node3D.new()
	var cols := [Color(1.0, 0.85, 0.15), Color(0.97, 0.97, 0.92), Color(0.95, 0.5, 0.15), Color(0.5, 0.7, 1.0)]
	var m := StandardMaterial3D.new()
	m.albedo_color = cols[i % cols.size()]
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for side in [-1.0, 1.0]:
		var pivot := Node3D.new()
		pivot.name = "W" + ("L" if side < 0 else "R")
		n.add_child(pivot)
		var q := QuadMesh.new()
		q.size = Vector2(0.11, 0.08)
		var mi := MeshInstance3D.new()
		mi.mesh = q
		mi.material_override = m
		mi.rotation.x = -PI / 2.0
		mi.position = Vector3(side * 0.055, 0, 0)
		pivot.add_child(mi)
	n.set_meta("phase", _rng.randf() * TAU)
	n.set_meta("center", Vector3.ZERO)
	n.set_meta("radius", _rng.randf_range(2.0, 6.0))
	n.set_meta("speed", _rng.randf_range(0.5, 1.0))
	add_child(n)
	return n


func _make_bird(i: int) -> Node3D:
	var n := Node3D.new()
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.13, 0.11, 0.1)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var body := BoxMesh.new()
	body.size = Vector3(0.18, 0.14, 0.6)
	var bm := MeshInstance3D.new()
	bm.mesh = body
	bm.material_override = m
	n.add_child(bm)
	for side in [-1.0, 1.0]:
		var pivot := Node3D.new()
		pivot.name = "W" + ("L" if side < 0 else "R")
		n.add_child(pivot)
		var wing := BoxMesh.new()
		wing.size = Vector3(1.2, 0.03, 0.4)
		var wm := MeshInstance3D.new()
		wm.mesh = wing
		wm.material_override = m
		wm.position = Vector3(side * 0.6, 0, 0)
		pivot.add_child(wm)
	n.set_meta("phase", i * 0.9)
	n.set_meta("radius", 28.0 + i * 6.0)
	n.set_meta("height", 10.0 + (i % 3) * 7.0)
	n.set_meta("speed", 0.12 + 0.02 * (i % 3))
	add_child(n)
	return n


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	_t += delta
	if player == null:
		return
	var pp: Vector3 = player.global_position
	_dust.global_position = pp + Vector3(0, 3, 0)
	_leaves.global_position = pp + Vector3(0, 6, 0)
	for b in _butterflies:
		var c: Vector3 = b.get_meta("center")
		if c.distance_to(pp) > 28.0 or c == Vector3.ZERO:
			var a := _rng.randf() * TAU
			var d := _rng.randf_range(4.0, 20.0)
			var cx := pp.x + cos(a) * d
			var cz := pp.z + sin(a) * d
			c = Vector3(cx, height_fn.call(cx, cz) + _rng.randf_range(0.6, 1.8), cz)
			b.set_meta("center", c)
		var ph: float = b.get_meta("phase") + _t * float(b.get_meta("speed")) * 1.4
		var r: float = b.get_meta("radius")
		var pos := c + Vector3(cos(ph) * r, sin(ph * 2.3) * 0.4, sin(ph * 0.8) * r)
		b.look_at_from_position(pos, pos + Vector3(-sin(ph), 0, cos(ph * 0.8)), Vector3.UP)
		var flap := sin(_t * 26.0 + ph * 5.0) * 0.9
		b.get_node("WL").rotation.z = flap
		b.get_node("WR").rotation.z = -flap
	for bd in _birds:
		var ph2: float = float(bd.get_meta("phase")) + _t * float(bd.get_meta("speed"))
		var rr: float = bd.get_meta("radius")
		var hh: float = bd.get_meta("height")
		var pos2 := bird_center + Vector3(cos(ph2) * rr, hh + sin(ph2 * 1.7) * 2.0, sin(ph2) * rr)
		bd.look_at_from_position(pos2, pos2 + Vector3(-sin(ph2), 0.0, cos(ph2)), Vector3.UP)
		var f2 := sin(_t * 2.2 + ph2 * 3.0) * 0.28
		bd.get_node("WL").rotation.z = f2
		bd.get_node("WR").rotation.z = -f2
