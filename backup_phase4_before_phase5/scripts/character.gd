extends Node3D
## Procedural humanoid (stylized-realistic): tapered limbs with elbows/knees, hands with fingers, a face with
## eyelids/irises/nose/lips/jaw, strand-style hair, textured cloth. Faces +Z.
## API: build(cfg); each frame set speed, talking, emote, look_pos. Outfits are PLACEHOLDERS awaiting cultural review.

const PropsScript = preload("res://scripts/props.gd")

const SKIN := [Color(0.80, 0.58, 0.42), Color(0.65, 0.44, 0.30), Color(0.50, 0.33, 0.22), Color(0.38, 0.24, 0.16), Color(0.27, 0.17, 0.12)]
const HAIR_COLORS := [Color(0.06, 0.04, 0.03), Color(0.12, 0.07, 0.05), Color(0.2, 0.12, 0.08)]

var speed: float = 0.0
var talking: bool = false
var emote: String = ""
var look_pos = null   # Vector3 or null
var has_phone := false

var _t := 0.0
var _blink := 3.0
var _body: Node3D
var _chest: Node3D
var _head: Node3D
var _jaw: Node3D
var _lids: Array = []
var _teeth: MeshInstance3D
var _arm_l: Node3D
var _arm_r: Node3D
var _elb_l: Node3D
var _elb_r: Node3D
var _leg_l: Node3D
var _leg_r: Node3D
var _knee_l: Node3D
var _knee_r: Node3D
var _skin_c: Color
var _rng := RandomNumberGenerator.new()
static var _skin_mats := {}


# ------------------------------------------------------------------ material + mesh helpers
func _skin_mat(c: Color) -> StandardMaterial3D:
	var key := c.to_html()
	if _skin_mats.has(key):
		return _skin_mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.62
	m.rim_enabled = true
	m.rim = 0.35
	m.rim_tint = 0.55
	_skin_mats[key] = m
	return m


func _cloth(c: Color) -> StandardMaterial3D:
	return PropsScript.mat(c, "cloth", Vector3(5, 5, 5))


func _plain(c: Color, rough: float = 0.7) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	return m


func _mi(parent: Node, mesh: Mesh, mat: Material, pos: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.scale = scl
	mi.rotation = rot
	parent.add_child(mi)
	return mi


func _sph(r: float, seg: int = 18) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = seg
	s.rings = seg / 2
	return s


func _cyl(rt: float, rb: float, h: float, seg: int = 16) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = rt
	c.bottom_radius = rb
	c.height = h
	c.radial_segments = seg
	c.rings = 1
	return c


func _box(s: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = s
	return b


func _cap(r: float, h: float) -> CapsuleMesh:
	var c := CapsuleMesh.new()
	c.radius = r
	c.height = h
	c.radial_segments = 12
	c.rings = 4
	return c


func _pivot(parent: Node3D, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	parent.add_child(n)
	return n


# ------------------------------------------------------------------ build
## cfg: skin(int), hair("bun","afro","braids","cap","short","scarf","none"), hair_color, outfit("dress","jersey","jacket","shawl"),
## top, bottom, trim, shoes (Colors), phone(bool), scale(float), stripes(Array of Color), elder(bool), build("f"/"m")
func build(cfg: Dictionary) -> void:
	_rng.seed = 7
	_skin_c = SKIN[clampi(int(cfg.get("skin", 2)), 0, SKIN.size() - 1)]
	var hair_c: Color = cfg.get("hair_color", HAIR_COLORS[0])
	var top: Color = cfg.get("top", Color(0.2, 0.4, 0.6))
	var bottom: Color = cfg.get("bottom", Color(0.2, 0.22, 0.3))
	var trim: Color = cfg.get("trim", Color(0.75, 0.2, 0.15))
	var shoes: Color = cfg.get("shoes", Color(0.9, 0.9, 0.9))
	var outfit: String = cfg.get("outfit", "jacket")
	var fem: bool = String(cfg.get("build", "f" if outfit in ["dress", "shawl"] else "m")) == "f"
	var skirt := outfit == "dress" or outfit == "shawl"
	var shorts := outfit == "jersey"
	scale = Vector3.ONE * float(cfg.get("scale", 1.0))
	has_phone = bool(cfg.get("phone", false))
	var sk := _skin_mat(_skin_c)
	var sw := 0.20 if fem else 0.225   # half shoulder width
	var hip_w := 0.10 if fem else 0.09

	_body = _pivot(self, Vector3.ZERO)

	# ---- legs: thigh -> knee -> shin -> foot
	var leg_mat: Material = sk if (skirt or shorts) else _cloth(bottom)
	for side in [1.0, -1.0]:
		var hip := _pivot(_body, Vector3(side * hip_w, 0.95, 0))
		_mi(hip, _cyl(0.085, 0.066, 0.46), leg_mat if not shorts else _cloth(bottom), Vector3(0, -0.23, 0))
		var knee := _pivot(hip, Vector3(0, -0.46, 0))
		_mi(knee, _sph(0.062), leg_mat if not shorts else sk)
		_mi(knee, _cyl(0.062, 0.042, 0.43), leg_mat if not shorts else sk, Vector3(0, -0.215, 0))
		var ankle := _pivot(knee, Vector3(0, -0.43, 0))
		_mi(ankle, _sph(0.045), sk if (skirt or shorts) else _cloth(bottom))
		_mi(ankle, _box(Vector3(0.095, 0.06, 0.26)), _plain(shoes, 0.55), Vector3(0, -0.035, 0.06))
		_mi(ankle, _sph(0.05), _plain(shoes, 0.55), Vector3(0, -0.032, 0.17), Vector3(0.95, 0.6, 1.0))
		_mi(ankle, _box(Vector3(0.1, 0.03, 0.27)), _plain(shoes.darkened(0.5), 0.9), Vector3(0, -0.07, 0.06))
		if shorts:
			_mi(hip, _cyl(0.1, 0.095, 0.28), _cloth(bottom), Vector3(0, -0.14, 0))
		if side > 0:
			_leg_l = hip
			_knee_l = knee
		else:
			_leg_r = hip
			_knee_r = knee

	# ---- torso: pelvis, abdomen, chest
	var torso_mat: Material = _cloth(top)
	_mi(_body, _sph(0.15), _cloth(bottom if not skirt else top), Vector3(0, 0.95, 0), Vector3(1.0 + (0.1 if fem else 0.0), 0.72, 0.8))
	_mi(_body, _cyl(0.135, 0.15, 0.24), torso_mat, Vector3(0, 1.08, 0), Vector3(1, 1, 0.78))
	_chest = _pivot(_body, Vector3(0, 1.3, 0))
	_mi(_chest, _sph(0.17), torso_mat, Vector3.ZERO, Vector3(1.0 + sw - 0.2 + 0.1, 1.3, 0.78))
	_mi(_body, _cyl(0.05, 0.058, 0.12), sk, Vector3(0, 1.52, 0))   # neck
	if skirt:
		_mi(_body, _cyl(0.17, 0.355, 0.8, 24), _cloth(top), Vector3(0, 0.6, 0), Vector3(1, 1, 0.92))
		_mi(_body, _cyl(0.362, 0.368, 0.075, 24), _cloth(trim), Vector3(0, 0.23, 0), Vector3(1, 1, 0.92))
		_mi(_body, _cyl(0.342, 0.346, 0.025, 24), _cloth(trim.lightened(0.25)), Vector3(0, 0.35, 0), Vector3(1, 1, 0.92))
		_mi(_body, _cyl(0.172, 0.172, 0.05, 20), _cloth(trim), Vector3(0, 1.12, 0), Vector3(1, 1, 0.8))
		_mi(_chest, _box(Vector3(0.09, 0.42, 0.015)), _cloth(trim), Vector3(0, 0.0, 0.14))
		for i in 5:
			_mi(_chest, _sph(0.012), _cloth(trim.lightened(0.3)), Vector3(0, 0.15 - i * 0.075, 0.153))
	if outfit == "jersey":
		var stripes: Array = cfg.get("stripes", [Color(0.1, 0.55, 0.25), Color(0.95, 0.8, 0.1), Color(0.8, 0.12, 0.12)])
		for i in stripes.size():
			_mi(_chest, _cyl(0.175, 0.175, 0.06), _cloth(stripes[i]), Vector3(0, 0.1 - i * 0.12, 0), Vector3(1.12, 1.0, 0.8))
		_mi(_chest, _cyl(0.09, 0.09, 0.03, 16), _cloth(Color.WHITE), Vector3(0, 0.22, 0.0), Vector3(1.4, 1.0, 1.0))  # collar
	if outfit == "jacket":
		_mi(_chest, _cyl(0.17, 0.19, 0.08), _cloth(top.darkened(0.15)), Vector3(0, -0.2, 0), Vector3(1.15, 1.0, 0.82))  # hem
		_mi(_chest, _sph(0.085), _cloth(top.darkened(0.2)), Vector3(0, 0.2, -0.07), Vector3(1.3, 0.8, 1.0))          # hood
		_mi(_chest, _box(Vector3(0.012, 0.34, 0.012)), _plain(Color(0.9, 0.9, 0.9)), Vector3(0, -0.02, 0.138))        # zip
	if outfit == "shawl":
		_mi(_chest, _cyl(0.235, 0.205, 0.2, 24), _cloth(Color(0.96, 0.95, 0.9)), Vector3(0, 0.1, 0), Vector3(1.0, 1.0, 0.86))
		_mi(_chest, _box(Vector3(0.13, 0.55, 0.02)), _cloth(Color(0.96, 0.95, 0.9)), Vector3(0.04, -0.04, 0.15), Vector3.ONE, Vector3(0, 0, 0.55))
		_mi(_chest, _box(Vector3(0.012, 0.55, 0.024)), _cloth(trim), Vector3(0.08, -0.04, 0.16), Vector3.ONE, Vector3(0, 0, 0.55))
		_mi(_body, _box(Vector3(0.38, 0.8, 0.04)), _cloth(Color(0.96, 0.95, 0.9)), Vector3(0, 0.95, -0.18))
		_mi(_body, _box(Vector3(0.38, 0.05, 0.05)), _cloth(trim), Vector3(0, 0.55, -0.18))

	# ---- arms: shoulder -> upper arm -> elbow -> forearm -> hand
	var long_sleeve := outfit == "jacket"
	var short_sleeve := outfit != "jersey" or true
	var hand_nodes := []
	for side in [1.0, -1.0]:
		var sh := _pivot(_body, Vector3(side * (sw + 0.02), 1.42, 0))
		_mi(sh, _sph(0.062), _cloth(top))
		_mi(sh, _cyl(0.052, 0.045, 0.3), sk, Vector3(0, -0.15, 0))
		_mi(sh, _cyl(0.062, 0.056, 0.3 if long_sleeve else 0.19), _cloth(top), Vector3(0, -0.15 if long_sleeve else -0.095, 0))
		var el := _pivot(sh, Vector3(0, -0.3, 0))
		_mi(el, _sph(0.046), _cloth(top) if long_sleeve else sk)
		_mi(el, _cyl(0.044, 0.034, 0.28), sk, Vector3(0, -0.14, 0))
		if long_sleeve:
			_mi(el, _cyl(0.054, 0.046, 0.24), _cloth(top), Vector3(0, -0.12, 0))
			_mi(el, _cyl(0.05, 0.05, 0.03), _cloth(top.darkened(0.2)), Vector3(0, -0.245, 0))
		var wrist := _pivot(el, Vector3(0, -0.28, 0))
		_mi(wrist, _box(Vector3(0.07, 0.085, 0.026)), sk, Vector3(0, -0.045, 0))
		for f in 4:
			_mi(wrist, _cap(0.0075, 0.065), sk, Vector3(-0.026 + f * 0.0173, -0.108, 0.002))
		_mi(wrist, _cap(0.0085, 0.05), sk, Vector3(side * -0.04, -0.06, 0.012), Vector3.ONE, Vector3(0, 0, side * 0.6))
		hand_nodes.append(wrist)
		if side > 0:
			_arm_l = sh
			_elb_l = el
		else:
			_arm_r = sh
			_elb_r = el
	if has_phone:
		var ph := _pivot(hand_nodes[1], Vector3(0, -0.07, 0.03))
		_mi(ph, _box(Vector3(0.07, 0.14, 0.01)), _plain(Color(0.08, 0.08, 0.1), 0.3))
		var scr := _mi(ph, _box(Vector3(0.062, 0.12, 0.004)), _plain(Color(0.4, 0.75, 1.0), 0.2), Vector3(0, 0, 0.007))
		var sm: StandardMaterial3D = scr.material_override
		sm.emission_enabled = true
		sm.emission = Color(0.3, 0.6, 1.0)
		sm.emission_energy_multiplier = 0.8

	# ---- head
	_head = _pivot(_body, Vector3(0, 1.57, 0))
	_mi(_head, _sph(0.125, 28), sk, Vector3(0, 0.12, 0), Vector3(0.9, 1.08, 0.98))          # cranium
	_mi(_head, _sph(0.085, 22), sk, Vector3(0, 0.055, 0.035), Vector3(1.0, 0.9, 0.95))      # cheeks / lower face
	_mi(_head, _sph(0.04, 14), sk, Vector3(0, 0.02, 0.07), Vector3(1.0, 0.8, 0.9))          # chin
	for sx in [-1.0, 1.0]:
		_mi(_head, _sph(0.028, 12), sk, Vector3(sx * 0.115, 0.115, -0.005), Vector3(0.45, 1.25, 0.8))   # ears
		_mi(_head, _sph(0.024, 10), sk.duplicate() if false else sk, Vector3(sx * 0.07, 0.085, 0.085), Vector3(1.2, 0.9, 0.8))  # cheekbones
		# eye: sclera, iris, pupil, highlight, eyelid
		var eye := _pivot(_head, Vector3(sx * 0.046, 0.135, 0.103))
		_mi(eye, _sph(0.0225, 14), _plain(Color(0.96, 0.95, 0.92), 0.3), Vector3.ZERO, Vector3(1.0, 0.9, 0.8))
		_mi(eye, _sph(0.0125, 12), _plain(Color(0.28, 0.15, 0.07), 0.25), Vector3(0, 0, 0.0145), Vector3(1.0, 1.0, 0.35))
		_mi(eye, _sph(0.0065, 8), _plain(Color(0.01, 0.01, 0.01), 0.2), Vector3(0, 0, 0.0185), Vector3(1.0, 1.0, 0.3))
		_mi(eye, _sph(0.0028, 6), _plain(Color(1, 1, 1), 0.1), Vector3(sx * 0.004, 0.005, 0.0205), Vector3(1.0, 1.0, 0.3))
		var lid_pivot := _pivot(eye, Vector3.ZERO)
		var hs := SphereMesh.new()
		hs.radius = 0.0262
		hs.height = 0.0262
		hs.is_hemisphere = true
		_mi(lid_pivot, hs, sk, Vector3.ZERO, Vector3(1.0, 1.0, 1.0))
		lid_pivot.rotation.x = -0.55
		_lids.append(lid_pivot)
		# brow: two segments for a gentle arch
		_mi(_head, _box(Vector3(0.028, 0.0075, 0.012)), _plain(hair_c.darkened(0.15)), Vector3(sx * 0.03, 0.177, 0.104), Vector3.ONE, Vector3(0, 0, -sx * -0.12))
		_mi(_head, _box(Vector3(0.028, 0.0075, 0.012)), _plain(hair_c.darkened(0.15)), Vector3(sx * 0.063, 0.172, 0.096), Vector3.ONE, Vector3(0, 0.3 * -sx, sx * 0.22))
	# nose: bridge, tip, nostrils
	_mi(_head, _cap(0.012, 0.07), sk, Vector3(0, 0.12, 0.112), Vector3.ONE, Vector3(-0.25, 0, 0))
	_mi(_head, _sph(0.0225, 12), sk, Vector3(0, 0.095, 0.128), Vector3(1.0, 0.85, 1.0))
	for sx in [-1.0, 1.0]:
		_mi(_head, _sph(0.014, 8), sk, Vector3(sx * 0.017, 0.093, 0.118), Vector3(1.0, 0.8, 0.9))
		_mi(_head, _sph(0.005, 6), _plain(Color(0.08, 0.04, 0.03)), Vector3(sx * 0.012, 0.088, 0.141), Vector3(1.0, 0.7, 0.5))
	# mouth: upper lip fixed, lower lip + chin on the jaw pivot
	var lip := _skin_c.lerp(Color(0.55, 0.22, 0.20), 0.45)
	_mi(_head, _cap(0.0075, 0.046), _plain(lip, 0.45), Vector3(0, 0.061, 0.114), Vector3(1, 1, 1), Vector3(0, 0, PI / 2.0))
	_jaw = _pivot(_head, Vector3(0, 0.07, 0.02))
	_mi(_jaw, _cap(0.0095, 0.05), _plain(lip, 0.45), Vector3(0, -0.012, 0.094), Vector3(1, 1, 1), Vector3(0, 0, PI / 2.0))
	_teeth = _mi(_jaw, _box(Vector3(0.03, 0.006, 0.006)), _plain(Color(0.97, 0.96, 0.92), 0.3), Vector3(0, -0.004, 0.096))
	_teeth.visible = false
	_mi(_head, _box(Vector3(0.04, 0.003, 0.004)), _plain(Color(0.25, 0.08, 0.07)), Vector3(0, 0.052, 0.1135))
	_build_hair(String(cfg.get("hair", "short")), hair_c, trim, top)
	if bool(cfg.get("elder", false)):
		for sx in [-1.0, 1.0]:
			_mi(_head, _box(Vector3(0.05, 0.003, 0.006)), _plain(_skin_c.darkened(0.25)), Vector3(sx * 0.05, 0.195, 0.105))
			_mi(_head, _box(Vector3(0.012, 0.003, 0.006)), _plain(_skin_c.darkened(0.2)), Vector3(sx * 0.075, 0.105, 0.098), Vector3.ONE, Vector3(0, 0, sx * 0.8))
	look_pos = null


func _hair_dome(count: int, r_head: float, size_min: float, size_max: float, col: Color, back_bias: float = 0.0) -> void:
	var hm := _plain(col, 0.75)
	for i in count:
		var a := _rng.randf() * TAU
		var e := _rng.randf_range(0.0, 1.75)            # polar angle from the top
		var rr := r_head * _rng.randf_range(0.97, 1.12)
		var p := Vector3(sin(e) * cos(a) * rr * 0.92, cos(e) * rr * 1.08 + 0.125, sin(e) * sin(a) * rr * 0.98 - back_bias)
		if p.z > 0.06 and p.y < 0.19:
			continue   # keep the forehead and face clear
		var s := _rng.randf_range(size_min, size_max)
		_mi(_head, _sph(s, 8), PropsScript.mat(col.lightened(_rng.randf_range(-0.05, 0.06)), ""), p)


func _build_hair(style: String, c: Color, trim: Color, top: Color) -> void:
	match style:
		"bun":
			_hair_dome(45, 0.125, 0.026, 0.04, c)
			for k in 7:
				var a := k * TAU / 7.0
				_mi(_head, _sph(0.032, 8), _plain(c.lightened(0.04), 0.75), Vector3(cos(a) * 0.04, 0.275 + sin(a) * 0.03, -0.06 + sin(a) * 0.02))
		"afro":
			_hair_dome(95, 0.15, 0.034, 0.055, c, 0.01)
			_mi(_head, _sph(0.145, 14), _plain(c, 0.8), Vector3(0, 0.15, -0.015), Vector3(1.0, 0.95, 1.0))
		"braids":
			_hair_dome(40, 0.125, 0.026, 0.038, c)
			for i in 13:
				var a := PI * 0.12 + i * (PI * 0.76 / 12.0)
				var base := Vector3(cos(a) * 0.115, 0.14, -sin(a) * 0.11)
				for j in 6:
					_mi(_head, _sph(0.0155, 6), _plain(c, 0.7), base + Vector3(cos(a) * 0.012 * j, -0.045 * j, -sin(a) * 0.012 * j))
				_mi(_head, _sph(0.011, 6), _plain(trim, 0.4), base + Vector3(cos(a) * 0.072, -0.285, -sin(a) * 0.072))
		"cap":
			_hair_dome(14, 0.12, 0.02, 0.03, c.darkened(0.2))
			_mi(_head, _sph(0.132, 16), _cloth(top.darkened(0.1)), Vector3(0, 0.155, -0.005), Vector3(0.96, 0.7, 1.02))
			_mi(_head, _box(Vector3(0.16, 0.012, 0.095)), _cloth(top.darkened(0.1)), Vector3(0, 0.152, 0.13), Vector3.ONE, Vector3(0.15, 0, 0))
		"scarf":
			_mi(_head, _sph(0.138, 20), _cloth(Color(0.95, 0.94, 0.9)), Vector3(0, 0.14, -0.012), Vector3(0.97, 0.96, 1.03))
			_mi(_head, _cyl(0.138, 0.138, 0.022, 20), _cloth(trim), Vector3(0, 0.205, -0.002), Vector3(1.0, 1.0, 1.05))
			_mi(_head, _cap(0.075, 0.34), _cloth(Color(0.95, 0.94, 0.9)), Vector3(0, -0.04, -0.06))
			for sx in [-1.0, 1.0]:
				_mi(_head, _cap(0.03, 0.14), _cloth(Color(0.95, 0.94, 0.9)), Vector3(sx * 0.115, 0.04, 0.03), Vector3.ONE, Vector3(0, 0, sx * -0.15))
		"short":
			_hair_dome(70, 0.128, 0.018, 0.028, c)
		_:
			pass


# ------------------------------------------------------------------ animation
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
		_:
			_elb_r.rotation.z = 0.0
	_body.position.y = bob + sin(_t * 1.7) * 0.004
	_body.rotation.z = lerpf(_body.rotation.z, sway, 10.0 * delta)
	_chest.scale.y = 1.0 + sin(_t * 1.8) * 0.012
	if has_phone and emote == "" and not moving:
		_arm_r.rotation = Vector3(-0.55, 0, -0.1)
		_elb_r.rotation.x = -1.1 + sin(_t * 0.9) * 0.03

	# jaw / mouth
	var open := 0.0
	if talking:
		open = 0.1 + absf(sin(_t * 13.0)) * 0.3
	_jaw.rotation.x = lerpf(_jaw.rotation.x, open, 18.0 * delta)
	_teeth.visible = _jaw.rotation.x > 0.12
	# blinking via eyelids
	_blink -= delta
	var closed := _blink < 0.0 and _blink > -0.14
	if _blink < -0.14:
		_blink = randf_range(2.5, 5.5)
	for lid in _lids:
		lid.rotation.x = lerpf(lid.rotation.x, 1.3 if closed else -0.55, 30.0 * delta)

	# head follows what it looks at
	if look_pos != null:
		var local: Vector3 = global_transform.affine_inverse() * (look_pos as Vector3)
		var yaw := clampf(atan2(local.x, local.z), -1.0, 1.0)
		var pitch := clampf(-atan2(local.y - 1.6, Vector2(local.x, local.z).length()), -0.4, 0.4)
		_head.rotation.y = lerp_angle(_head.rotation.y, yaw, 6.0 * delta)
		_head.rotation.x = lerp_angle(_head.rotation.x, pitch * 0.6, 6.0 * delta)
	else:
		_head.rotation.y = lerp_angle(_head.rotation.y, 0.0, 4.0 * delta)
		_head.rotation.x = lerp_angle(_head.rotation.x, 0.0, 4.0 * delta)
