extends Node3D
## Stylized-realistic humanoid from smooth lofted/sculpted meshes (body_mesh.gd): sculpted face with painted lips, nose,
## brow ridge, cheekbones; lofted torso, limbs, clothing; hands with fingers; strand-style hair. Faces +Z.
## API: build(cfg); each frame set speed, talking, emote, look_pos. Outfits are PLACEHOLDERS awaiting cultural review.

const PropsScript = preload("res://scripts/props.gd")
const BM = preload("res://scripts/body_mesh.gd")
const SKIN := [Color(0.80, 0.58, 0.42), Color(0.65, 0.44, 0.30), Color(0.50, 0.33, 0.22), Color(0.38, 0.24, 0.16), Color(0.27, 0.17, 0.12)]
const HAIR_COLORS := [Color(0.06, 0.04, 0.03), Color(0.12, 0.07, 0.05), Color(0.2, 0.12, 0.08)]

var speed: float = 0.0
var talking: bool = false
var emote: String = ""
var look_pos = null
var has_phone := false
var _t := 0.0
var _blink := 3.0
var _body: Node3D
var _chest: Node3D
var _head: Node3D
var _lip_low: Node3D
var _teeth: MeshInstance3D
var _mouth_in: MeshInstance3D
var _lids: Array = []
var _arm_l: Node3D
var _arm_r: Node3D
var _elb_l: Node3D
var _elb_r: Node3D
var _leg_l: Node3D
var _leg_r: Node3D
var _knee_l: Node3D
var _knee_r: Node3D
var _skin_c: Color
var _skin_mat: StandardMaterial3D
var _skin_flat: StandardMaterial3D
var _rng := RandomNumberGenerator.new()
var _fem := true


func _make_skin_mat() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.58
	m.rim_enabled = true
	m.rim = 0.3
	m.rim_tint = 0.6
	var nt := PropsScript.normal_texture("skin")
	if nt != null:
		m.normal_enabled = true
		m.normal_texture = nt
		m.normal_scale = 0.25
		m.uv1_triplanar = true
		m.uv1_scale = Vector3(18, 18, 18)
	return m


func _cloth(c: Color) -> StandardMaterial3D:
	return PropsScript.mat(c, "cloth", Vector3(5, 5, 5))


func _plain(c: Color, rough: float = 0.7) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	return m


func _mesh(parent: Node, mesh: Mesh, mat: Material, pos: Vector3 = Vector3.ZERO, rot: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	if mat == _skin_mat and not (mesh is ArrayMesh):
		mat = _skin_flat
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	mi.scale = scl
	parent.add_child(mi)
	return mi


func _sph(r: float, seg: int = 16) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = seg
	s.rings = seg / 2
	return s


func _cap(r: float, h: float) -> CapsuleMesh:
	var c := CapsuleMesh.new()
	c.radius = r
	c.height = h
	c.radial_segments = 10
	c.rings = 3
	return c


func _box(s: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = s
	return b


func _pivot(parent: Node3D, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	parent.add_child(n)
	return n


func _skin_tube(parent: Node, prof: Array) -> MeshInstance3D:
	return _mesh(parent, BM.tube(BM.resample(prof, 3), 18, _skin_c), _skin_mat)


func _cloth_tube(parent: Node, prof: Array, col: Color, segs: int = 22) -> MeshInstance3D:
	return _mesh(parent, BM.tube(BM.resample(prof, 3), segs, Color.WHITE), _cloth(col))


## cfg: skin(int), hair("bun","afro","braids","cap","short","scarf","none"), hair_color, outfit("dress","jersey","jacket","shawl"),
## top, bottom, trim, shoes (Colors), phone(bool), scale(float), stripes(Array), elder(bool), build("f"/"m"), child(bool)
func build(cfg: Dictionary) -> void:
	_rng.seed = 7
	_skin_c = SKIN[clampi(int(cfg.get("skin", 2)), 0, SKIN.size() - 1)]
	var hair_c: Color = cfg.get("hair_color", HAIR_COLORS[0])
	var top: Color = cfg.get("top", Color(0.2, 0.4, 0.6))
	var bottom: Color = cfg.get("bottom", Color(0.2, 0.22, 0.3))
	var trim: Color = cfg.get("trim", Color(0.75, 0.2, 0.15))
	var shoes: Color = cfg.get("shoes", Color(0.9, 0.9, 0.9))
	var outfit: String = cfg.get("outfit", "jacket")
	_fem = String(cfg.get("build", "f" if outfit in ["dress", "shawl"] else "m")) == "f"
	var child: bool = bool(cfg.get("child", false))
	var skirt := outfit == "dress" or outfit == "shawl"
	var shorts := outfit == "jersey"
	scale = Vector3.ONE * float(cfg.get("scale", 0.96)) * (0.66 if child else 1.0)
	has_phone = bool(cfg.get("phone", false))
	_skin_mat = _make_skin_mat()
	_skin_flat = _make_skin_mat()
	_skin_flat.vertex_color_use_as_albedo = false
	_skin_flat.albedo_color = _skin_c
	var sw := 0.19 if _fem else 0.215
	var hip_w := 0.095 if _fem else 0.088
	_body = _pivot(self, Vector3.ZERO)

	var thigh := [Vector3(0.094, 0.0, 0.100), Vector3(0.090, -0.06, 0.097), Vector3(0.080, -0.22, 0.083), Vector3(0.056, -0.45, 0.060)]
	var shin := [Vector3(0.056, 0.0, 0.058), Vector3(0.060, -0.10, 0.066), Vector3(0.046, -0.30, 0.050), Vector3(0.031, -0.43, 0.034)]
	for side in [1.0, -1.0]:
		var hip := _pivot(_body, Vector3(side * hip_w, 0.93, 0))
		_skin_tube(hip, thigh)
		var knee := _pivot(hip, Vector3(0, -0.46, 0))
		_mesh(knee, _sph(0.055), _skin_mat)
		_skin_tube(knee, shin)
		if not skirt and not shorts:
			_cloth_tube(hip, BM.offset(thigh, 0.011), bottom)
			_mesh(knee, _sph(0.062), _cloth(bottom))
			_cloth_tube(knee, BM.offset(shin, 0.010), bottom)
		elif shorts:
			_cloth_tube(hip, BM.offset(BM.slice(thigh, -0.30, 0.0), 0.014), bottom)
		var ankle := _pivot(knee, Vector3(0, -0.43, 0))
		_mesh(ankle, _sph(0.036), _skin_mat if (skirt or shorts) else _cloth(bottom))
		_mesh(ankle, _sph(0.052, 12), _plain(shoes, 0.55), Vector3(0, -0.03, 0.07), Vector3.ZERO, Vector3(0.95, 0.6, 2.3))
		_mesh(ankle, _sph(0.046, 12), _plain(shoes, 0.55), Vector3(0, -0.026, 0.155), Vector3.ZERO, Vector3(1.0, 0.65, 1.2))
		_mesh(ankle, _box(Vector3(0.095, 0.022, 0.27)), _plain(shoes.darkened(0.55), 0.9), Vector3(0, -0.066, 0.085))
		if side > 0:
			_leg_l = hip
			_knee_l = knee
		else:
			_leg_r = hip
			_knee_r = knee

	var torso := [Vector3(0.056, 1.50, 0.056), Vector3(0.09, 1.47, 0.07), Vector3(0.14, 1.435, 0.084), Vector3(sw - 0.005, 1.395, 0.092),
		Vector3(0.158 if _fem else 0.172, 1.32, 0.108 if _fem else 0.104), Vector3(0.142 if _fem else 0.158, 1.22, 0.096),
		Vector3(0.122 if _fem else 0.138, 1.10, 0.084 if _fem else 0.09), Vector3(0.150, 1.01, 0.094),
		Vector3(0.166 if _fem else 0.156, 0.95, 0.104 if _fem else 0.098), Vector3(0.158, 0.90, 0.100), Vector3(0.12, 0.865, 0.085)]
	_skin_tube(_body, torso)
	_chest = _pivot(_body, Vector3(0, 1.3, 0))
	if outfit == "jacket" or outfit == "jersey":
		_cloth_tube(_body, BM.offset(BM.slice(torso, 0.93, 1.47), 0.014), top)
		_cloth_tube(_body, BM.offset(BM.slice(torso, 0.86, 0.95), 0.012), top.darkened(0.15))
		if not shorts:
			_cloth_tube(_body, BM.offset(BM.slice(torso, 0.86, 1.0), 0.012), bottom)
	if outfit == "jersey":
		var stripes: Array = cfg.get("stripes", [Color(0.1, 0.55, 0.25), Color(0.95, 0.8, 0.1), Color(0.8, 0.12, 0.12)])
		var dense := BM.resample(torso, 8)
		for i in stripes.size():
			var yc := 1.27 - i * 0.1
			_cloth_tube(_body, BM.offset(BM.slice(dense, yc - 0.03, yc + 0.03), 0.017), stripes[i])
	if outfit == "jacket":
		_mesh(_chest, _sph(0.075), _cloth(top.darkened(0.2)), Vector3(0, 0.17, -0.085), Vector3.ZERO, Vector3(1.5, 0.8, 1.0))
		_mesh(_chest, _box(Vector3(0.012, 0.34, 0.012)), _plain(Color(0.9, 0.9, 0.9)), Vector3(0, -0.04, 0.125))
	if skirt:
		_cloth_tube(_body, BM.offset(BM.slice(torso, 1.0, 1.40), 0.012), top)
		var dress := [Vector3(0.140, 1.12, 0.098), Vector3(0.170, 1.02, 0.108), Vector3(0.215, 0.85, 0.135), Vector3(0.275, 0.62, 0.17), Vector3(0.325, 0.40, 0.20), Vector3(0.352, 0.24, 0.215)]
		_cloth_tube(_body, dress, top, 28)
		_cloth_tube(_body, [Vector3(0.356, 0.265, 0.218), Vector3(0.361, 0.24, 0.222), Vector3(0.361, 0.20, 0.222), Vector3(0.356, 0.18, 0.218)], trim, 28)
		_cloth_tube(_body, [Vector3(0.246, 0.64, 0.158), Vector3(0.250, 0.62, 0.16), Vector3(0.250, 0.585, 0.16), Vector3(0.246, 0.565, 0.158)], trim.lightened(0.2), 28)
		_cloth_tube(_body, [Vector3(0.150, 1.065, 0.100), Vector3(0.154, 1.06, 0.102), Vector3(0.154, 1.03, 0.102), Vector3(0.150, 1.02, 0.1)], trim, 26)
		_mesh(_chest, _box(Vector3(0.09, 0.42, 0.012)), _cloth(trim), Vector3(0, 0.0, 0.125))
		for i in 5:
			_mesh(_chest, _sph(0.011, 8), _cloth(trim.lightened(0.3)), Vector3(0, 0.15 - i * 0.075, 0.13))
	if outfit == "shawl":
		_cloth_tube(_body, [Vector3(0.20, 1.50, 0.12), Vector3(0.235, 1.44, 0.13), Vector3(0.225, 1.33, 0.125), Vector3(0.205, 1.30, 0.115)], Color(0.96, 0.95, 0.9), 26)
		_cloth_tube(_body, [Vector3(0.206, 1.315, 0.116), Vector3(0.208, 1.29, 0.117), Vector3(0.208, 1.275, 0.117), Vector3(0.206, 1.26, 0.116)], trim, 26)
		_mesh(_chest, _box(Vector3(0.14, 0.58, 0.016)), _cloth(Color(0.96, 0.95, 0.9)), Vector3(0.05, -0.05, 0.124), Vector3(0, 0, 0.55))
		_mesh(_chest, _box(Vector3(0.012, 0.58, 0.02)), _cloth(trim), Vector3(0.095, -0.05, 0.13), Vector3(0, 0, 0.55))
		_mesh(_body, _box(Vector3(0.40, 0.85, 0.03)), _cloth(Color(0.96, 0.95, 0.9)), Vector3(0, 0.98, -0.155))
		_mesh(_body, _box(Vector3(0.40, 0.05, 0.04)), _cloth(trim), Vector3(0, 0.56, -0.155))

	_skin_tube(_body, [Vector3(0.052, 1.60, 0.054), Vector3(0.056, 1.54, 0.058), Vector3(0.068, 1.47, 0.07)])

	var upper := [Vector3(0.050, 0.0, 0.052), Vector3(0.046, -0.14, 0.048), Vector3(0.041, -0.30, 0.043)]
	var fore := [Vector3(0.041, 0.0, 0.043), Vector3(0.039, -0.10, 0.041), Vector3(0.027, -0.27, 0.030)]
	var long_sleeve := outfit == "jacket"
	var hands := []
	for side in [1.0, -1.0]:
		var sh := _pivot(_body, Vector3(side * (sw + 0.015), 1.40, 0))
		_mesh(sh, _sph(0.056), _cloth(top) if outfit != "dress" else _skin_mat)
		_skin_tube(sh, upper)
		if outfit != "dress":
			_cloth_tube(sh, BM.offset(BM.slice(upper, -0.31 if long_sleeve else -0.17, 0.0), 0.012), top)
		var el := _pivot(sh, Vector3(0, -0.30, 0))
		_mesh(el, _sph(0.043), _cloth(top) if long_sleeve else _skin_mat)
		_skin_tube(el, fore)
		if long_sleeve:
			_cloth_tube(el, BM.offset(BM.slice(fore, -0.24, 0.0), 0.010), top)
		var wrist := _pivot(el, Vector3(0, -0.27, 0))
		_mesh(wrist, _box(Vector3(0.068, 0.082, 0.024)), _skin_mat, Vector3(0, -0.044, 0))
		for f in 4:
			_mesh(wrist, _cap(0.0075, 0.062 - abs(f - 1.5) * 0.004), _skin_mat, Vector3(-0.026 + f * 0.0173, -0.106, 0.002))
		_mesh(wrist, _cap(0.0085, 0.05), _skin_mat, Vector3(side * -0.04, -0.06, 0.012), Vector3(0, 0, side * 0.6))
		hands.append(wrist)
		if side > 0:
			_arm_l = sh
			_elb_l = el
		else:
			_arm_r = sh
			_elb_r = el
	if has_phone:
		var ph := _pivot(hands[1], Vector3(0, -0.07, 0.03))
		_mesh(ph, _box(Vector3(0.07, 0.14, 0.01)), _plain(Color(0.08, 0.08, 0.1), 0.3))
		var scr := _mesh(ph, _box(Vector3(0.062, 0.12, 0.004)), _plain(Color(0.4, 0.75, 1.0), 0.2), Vector3(0, 0, 0.007))
		var sm: StandardMaterial3D = scr.material_override
		sm.emission_enabled = true
		sm.emission = Color(0.3, 0.6, 1.0)
		sm.emission_energy_multiplier = 0.8

	_head = _pivot(_body, Vector3(0, 1.552, 0))
	var lip := _skin_c.lerp(Color(0.52, 0.2, 0.18), 0.5)
	var hs: float = 1.30 if child else 1.12
	var hnode := _pivot(_head, Vector3(0, 0.10 * hs, 0.012))
	hnode.scale = Vector3.ONE * hs
	_mesh(hnode, BM.head(_skin_c, lip, _fem, 0.8 if bool(cfg.get("elder", false)) else 0.0), _skin_mat)
	for sx in [-1.0, 1.0]:
		_mesh(hnode, _sph(0.026, 12), _skin_mat, Vector3(sx * 0.088, 0.0, -0.01), Vector3(0, 0, sx * 0.25), Vector3(0.4, 1.25, 0.85))
		var eye := _pivot(hnode, Vector3(sx * 0.034, 0.02, 0.083))
		_mesh(eye, _sph(0.0128, 14), _plain(Color(0.96, 0.95, 0.92), 0.25), Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 0.9, 0.85))
		_mesh(eye, _sph(0.0068, 12), _plain(Color(0.30, 0.16, 0.07), 0.22), Vector3(0, 0, 0.0085), Vector3.ZERO, Vector3(1, 1, 0.4))
		_mesh(eye, _sph(0.0036, 8), _plain(Color(0.01, 0.01, 0.01), 0.2), Vector3(0, 0, 0.0108), Vector3.ZERO, Vector3(1, 1, 0.3))
		_mesh(eye, _sph(0.0016, 6), _plain(Color(1, 1, 1), 0.1), Vector3(sx * 0.0025, 0.003, 0.0118), Vector3.ZERO, Vector3(1, 1, 0.3))
		var lid_pivot := _pivot(eye, Vector3.ZERO)
		var hsph := SphereMesh.new()
		hsph.radius = 0.0142
		hsph.height = 0.0142
		hsph.is_hemisphere = true
		_mesh(lid_pivot, hsph, _plain(_skin_c.darkened(0.04), 0.55))
		lid_pivot.rotation.x = -0.5
		_lids.append(lid_pivot)
		_mesh(hnode, _box(Vector3(0.032, 0.0055, 0.008)), _plain(hair_c.darkened(0.1)), Vector3(sx * 0.034, 0.056, 0.094), Vector3(0, 0, sx * 0.12))
		_mesh(hnode, _box(Vector3(0.028, 0.0050, 0.007)), _plain(hair_c.darkened(0.1)), Vector3(sx * 0.064, 0.053, 0.086), Vector3(0, sx * -0.35, sx * -0.22))
		_mesh(hnode, _box(Vector3(0.026, 0.0016, 0.006)), _plain(Color(0.02, 0.015, 0.012)), Vector3(sx * 0.034, 0.033, 0.0925))
	_lip_low = _pivot(hnode, Vector3(0, -0.071, 0.095))
	_mesh(_lip_low, _cap(0.0075, 0.04), _plain(lip, 0.4), Vector3(0, -0.001, 0.0), Vector3(0, 0, PI / 2.0))
	_mouth_in = _mesh(hnode, _box(Vector3(0.034, 0.002, 0.006)), _plain(Color(0.18, 0.04, 0.04)), Vector3(0, -0.0625, 0.0955))
	_teeth = _mesh(hnode, _box(Vector3(0.026, 0.006, 0.004)), _plain(Color(0.97, 0.96, 0.92), 0.3), Vector3(0, -0.0585, 0.0965))
	_teeth.visible = false
	_build_hair(String(cfg.get("hair", "short")), hair_c, trim, top, hnode)
	look_pos = null


func _hair_dome(parent: Node3D, count: int, r_head: float, size_min: float, size_max: float, col: Color, back_bias: float = 0.0) -> void:
	for i in count:
		var a := _rng.randf() * TAU
		var e := _rng.randf_range(0.0, 1.8)
		var rr := r_head * _rng.randf_range(0.96, 1.1)
		var p := Vector3(sin(e) * cos(a) * rr * 0.9, cos(e) * rr * 1.18, sin(e) * sin(a) * rr * 1.0 - back_bias)
		if p.z > 0.02 and p.y < 0.112:
			continue
		p.z -= 0.01
		_mesh(parent, _sph(_rng.randf_range(size_min, size_max), 8), PropsScript.mat(col.lightened(_rng.randf_range(-0.05, 0.07)), ""), p)


func _build_hair(style: String, c: Color, trim: Color, top: Color, h: Node3D) -> void:
	match style:
		"bun":
			_hair_dome(h, 50, 0.098, 0.022, 0.034, c)
			for k in 8:
				var a := k * TAU / 8.0
				_mesh(h, _sph(0.03, 8), _plain(c.lightened(0.04), 0.75), Vector3(cos(a) * 0.04, 0.155 + sin(a) * 0.03, -0.06 + sin(a) * 0.02))
		"afro":
			_hair_dome(h, 120, 0.13, 0.030, 0.050, c, 0.01)
			_mesh(h, _sph(0.125, 14), _plain(c, 0.8), Vector3(0, 0.06, -0.01), Vector3.ZERO, Vector3(1.0, 0.95, 1.0))
		"braids":
			_hair_dome(h, 45, 0.098, 0.022, 0.032, c)
			for i in 14:
				var a := PI * 0.1 + i * (PI * 0.8 / 13.0)
				var base := Vector3(cos(a) * 0.092, 0.06, -sin(a) * 0.09)
				for j in 7:
					_mesh(h, _sph(0.0145, 6), _plain(c, 0.7), base + Vector3(cos(a) * 0.012 * j, -0.045 * j, -sin(a) * 0.012 * j))
				_mesh(h, _sph(0.011, 6), _plain(trim, 0.4), base + Vector3(cos(a) * 0.085, -0.32, -sin(a) * 0.085))
		"cap":
			_hair_dome(h, 16, 0.095, 0.018, 0.026, c.darkened(0.2))
			_mesh(h, _sph(0.104, 16), _cloth(top.darkened(0.1)), Vector3(0, 0.055, -0.005), Vector3.ZERO, Vector3(0.98, 0.72, 1.03))
			_mesh(h, _box(Vector3(0.14, 0.01, 0.085)), _cloth(top.darkened(0.1)), Vector3(0, 0.05, 0.105), Vector3(0.12, 0, 0))
		"scarf":
			_mesh(h, _sph(0.112, 20), _cloth(Color(0.95, 0.94, 0.9)), Vector3(0, 0.045, -0.012), Vector3.ZERO, Vector3(1.0, 1.0, 1.04))
			_mesh(h, _cap(0.058, 0.26), _cloth(Color(0.95, 0.94, 0.9)), Vector3(0, -0.11, -0.065))
			var band := CylinderMesh.new()
			band.top_radius = 0.11
			band.bottom_radius = 0.11
			band.height = 0.02
			_mesh(h, band, _cloth(trim), Vector3(0, 0.082, 0.0), Vector3.ZERO, Vector3(1.0, 1.0, 1.05))
			for sx in [-1.0, 1.0]:
				_mesh(h, _cap(0.025, 0.12), _cloth(Color(0.95, 0.94, 0.9)), Vector3(sx * 0.092, -0.04, 0.02), Vector3(0, 0, sx * -0.12))
		"short":
			_hair_dome(h, 170, 0.1, 0.015, 0.025, c)
		_:
			pass


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	_t += delta
	var moving := speed > 0.3
	var freq := 6.5 + speed * 0.8
	var amp := clampf(speed / 4.0, 0.0, 1.3) * 0.75
	var sw := sin(_t * freq)
	var bob := 0.0
	_leg_l.rotation.x = sw * amp
	_leg_r.rotation.x = -sw * amp
	_knee_l.rotation.x = maxf(sw, 0.0) * amp * 0.95
	_knee_r.rotation.x = maxf(-sw, 0.0) * amp * 0.95
	_arm_l.rotation = Vector3(-sw * amp * 0.85, 0, 0.06)
	_arm_r.rotation = Vector3(sw * amp * 0.85, 0, -0.06)
	var elbow_base := -0.18 - amp * 0.5
	_elb_l.rotation.x = elbow_base
	_elb_r.rotation.x = elbow_base
	if moving:
		bob = absf(sin(_t * freq)) * 0.035 * amp
		_chest.rotation.y = sw * 0.08 * amp
	else:
		_chest.rotation.y = lerpf(_chest.rotation.y, 0.0, 6.0 * delta)
	var sway := 0.0
	match emote:
		"wave":
			_arm_r.rotation = Vector3(0, 0, -2.5)
			_elb_r.rotation.x = 0.0
			_elb_r.rotation.z = sin(_t * 11.0) * 0.5
		"dance":
			var d := sin(_t * 7.0)
			_arm_l.rotation = Vector3(0.0, 0.0, 2.2 + d * 0.5)
			_arm_r.rotation = Vector3(0.0, 0.0, -2.2 + d * 0.5)
			_leg_l.rotation.x = d * 0.5
			_leg_r.rotation.x = -d * 0.5
			bob = absf(sin(_t * 7.0)) * 0.09
			sway = d * 0.14
		"hide":
			_arm_l.rotation = Vector3(-1.6, 0, 0.3)
			_arm_r.rotation = Vector3(-1.6, 0, -0.3)
			_elb_l.rotation.x = -1.9
			_elb_r.rotation.x = -1.9
		_:
			_elb_r.rotation.z = 0.0
	_body.position.y = bob + sin(_t * 1.7) * 0.004
	_body.rotation.z = lerpf(_body.rotation.z, sway, 10.0 * delta)
	_chest.scale.y = 1.0 + sin(_t * 1.8) * 0.012
	if has_phone and emote == "" and not moving:
		_arm_r.rotation = Vector3(-0.55, 0, -0.1)
		_elb_r.rotation.x = -1.1 + sin(_t * 0.9) * 0.03
	var open := 0.0
	if talking:
		open = 0.006 + absf(sin(_t * 13.0)) * 0.016
	_lip_low.position.y = lerpf(_lip_low.position.y, -0.071 - open, 18.0 * delta)
	_lip_low.position.z = lerpf(_lip_low.position.z, 0.095 - open * 0.3, 18.0 * delta)
	_teeth.visible = open > 0.012
	_mouth_in.scale.y = 1.0 + open * 400.0
	_blink -= delta
	var closed := _blink < 0.0 and _blink > -0.14
	if _blink < -0.14:
		_blink = randf_range(2.5, 5.5)
	for lid in _lids:
		lid.rotation.x = lerpf(lid.rotation.x, 1.3 if closed else -0.5, 30.0 * delta)
	if look_pos != null:
		var local: Vector3 = global_transform.affine_inverse() * (look_pos as Vector3)
		var yaw := clampf(atan2(local.x, local.z), -1.0, 1.0)
		var pitch := clampf(-atan2(local.y - 1.6, Vector2(local.x, local.z).length()), -0.4, 0.4)
		_head.rotation.y = lerp_angle(_head.rotation.y, yaw, 6.0 * delta)
		_head.rotation.x = lerp_angle(_head.rotation.x, pitch * 0.6, 6.0 * delta)
	else:
		_head.rotation.y = lerp_angle(_head.rotation.y, 0.0, 4.0 * delta)
		_head.rotation.x = lerp_angle(_head.rotation.x, 0.0, 4.0 * delta)
