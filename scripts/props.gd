extends RefCounted
## Static builders for scenery props (all placeholder primitives with procedural noise textures).
## Drop real CC0/licensed textures into res://assets/textures/<kind>.jpg (or .png) and they replace the
## procedural ones automatically. Kinds: mud, thatch, stone, bark, wood, metal, grass.
## Record every external file in docs/asset_license_register.md.

static var _tex := {}
static var _ntex := {}
static var _mats := {}
static var leaf_materials: Array = []   # world updates their wind gust each frame
static var _leaf_tex := {}


static func texture(kind: String) -> Texture2D:
	if _tex.has(kind):
		return _tex[kind]
	var t: Texture2D = null
	for ext in ["jpg", "png"]:
		var path := "res://assets/textures/%s.%s" % [kind, ext]
		if ResourceLoader.exists(path):
			t = load(path)
			break
	if t == null:
		var n := FastNoiseLite.new()
		n.seed = kind.hash() % 1000
		n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		n.frequency = 0.04
		match kind:
			"stone":
				n.noise_type = FastNoiseLite.TYPE_CELLULAR
				n.frequency = 0.05
			"skin":
				n.noise_type = FastNoiseLite.TYPE_CELLULAR
				n.frequency = 0.5
			"cloth":
				n.noise_type = FastNoiseLite.TYPE_VALUE
				n.frequency = 0.35
			"thatch", "bark", "wood":
				n.frequency = 0.09
			"metal":
				n.frequency = 0.02
		var img := n.get_seamless_image(128, 128)
		var out := Image.create(128, 128, false, Image.FORMAT_RGB8)
		for y in 128:
			for x in 128:
				var g := img.get_pixel(x, y).r
				var v := 0.66 + 0.34 * g
				out.set_pixel(x, y, Color(v, v, v))
		t = ImageTexture.create_from_image(out)
		var nimg: Image = out.duplicate()
		nimg.bump_map_to_normal_map(4.0 if kind != "metal" else 1.5)
		_ntex[kind] = ImageTexture.create_from_image(nimg)
	_tex[kind] = t
	return t


static func normal_texture(kind: String) -> Texture2D:
	texture(kind)
	return _ntex.get(kind, null)


static func mat(color: Color, kind: String = "", scale: Vector3 = Vector3(1.2, 1.2, 1.2)) -> StandardMaterial3D:
	var key := "%s|%s|%s" % [color.to_html(), kind, scale]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.95
	if kind != "":
		m.albedo_texture = texture(kind)
		m.uv1_triplanar = true
		m.uv1_scale = scale
		var nt := normal_texture(kind)
		if nt != null:
			m.normal_enabled = true
			m.normal_texture = nt
			m.normal_scale = 0.9
	if kind == "metal":
		m.metallic = 0.5
		m.roughness = 0.5
	_mats[key] = m
	return m


static func add(parent: Node, mesh: Mesh, color: Color, pos: Vector3, kind: String = "", rot: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat(color, kind)
	mi.position = pos
	mi.rotation = rot
	mi.scale = scl
	parent.add_child(mi)
	return mi


static func box(parent: Node, size: Vector3, color: Color, pos: Vector3, kind: String = "", rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var m := BoxMesh.new()
	m.size = size
	return add(parent, m, color, pos, kind, rot)


static func cyl(parent: Node, r_top: float, r_bot: float, h: float, color: Color, pos: Vector3, kind: String = "", rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.top_radius = r_top
	m.bottom_radius = r_bot
	m.height = h
	m.radial_segments = 14
	m.rings = 1
	return add(parent, m, color, pos, kind, rot)


static func sphere(parent: Node, r: float, color: Color, pos: Vector3, kind: String = "", scl: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = 14
	m.rings = 8
	return add(parent, m, color, pos, kind, Vector3.ZERO, scl)


static func body_with_shape(shape: Shape3D, shape_pos: Vector3) -> StaticBody3D:
	var b := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.position = shape_pos
	b.add_child(cs)
	return b


static func label(parent: Node, text: String, pos: Vector3, size: int = 40, color: Color = Color.WHITE) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.pixel_size = 0.004
	l.font_size = size
	l.outline_size = 10
	l.modulate = color
	l.position = pos
	if Game.ui_font:
		l.font = Game.ui_font
	parent.add_child(l)
	return l


# ------------------------------------------------------------------ houses
static func tukul(radius: float) -> StaticBody3D:
	# Round house with a conical thatched roof (placeholder; real details need reviewer input)
	var wall_h := 2.2
	var roof_h := 2.6
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = wall_h + 1.0
	var b := body_with_shape(shape, Vector3(0, (wall_h + 1.0) / 2.0 - 0.5, 0))
	cyl(b, radius + 0.1, radius + 0.16, 0.7, Color(0.50, 0.46, 0.40), Vector3(0, 0.05, 0), "stone")   # stone footing
	cyl(b, radius, radius + 0.04, wall_h + 0.6, Color(0.62, 0.45, 0.32), Vector3(0, wall_h / 2.0 - 0.2 + 0.35, 0), "mud")
	cyl(b, radius + 0.03, radius + 0.03, 0.12, Color(0.70, 0.55, 0.40), Vector3(0, wall_h - 0.05 + 0.35, 0), "mud")  # plaster band
	for i in 3:  # layered thatch rings
		var rb := radius + 0.7 - i * 0.12
		var rh := roof_h * (1.0 - i * 0.22)
		cyl(b, 0.04 + i * 0.12, rb, rh, Color(0.74, 0.62, 0.32).darkened(i * 0.06), Vector3(0, wall_h + 0.35 + rh / 2.0 - i * 0.3, 0), "thatch")
	for i in 28:  # thatch fringe / eave sticks
		var a := i * TAU / 28.0
		var rr := radius + 0.62
		cyl(b, 0.012, 0.03, 0.35, Color(0.62, 0.50, 0.28), Vector3(cos(a) * rr, wall_h + 0.2, sin(a) * rr), "thatch", Vector3(sin(a) * 0.35, 0, -cos(a) * 0.35))
	cyl(b, 0.02, 0.1, 0.55, Color(0.30, 0.22, 0.14), Vector3(0, wall_h + roof_h + 0.4, 0), "wood")
	sphere(b, 0.12, Color(0.28, 0.20, 0.14), Vector3(0, wall_h + roof_h + 0.7, 0), "wood")
	box(b, Vector3(0.95, 1.65, 0.16), Color(0.36, 0.25, 0.16), Vector3(0, 0.82 + 0.1, radius), "wood")
	box(b, Vector3(1.2, 0.12, 0.24), Color(0.30, 0.20, 0.12), Vector3(0, 1.8, radius), "wood")
	for dx in [-0.58, 0.58]:
		box(b, Vector3(0.12, 1.75, 0.24), Color(0.30, 0.20, 0.12), Vector3(dx, 0.95, radius), "wood")
	var a2 := 1.9  # a small shuttered window
	box(b, Vector3(0.5, 0.5, 0.1), Color(0.10, 0.08, 0.07), Vector3(cos(a2) * (radius + 0.02), 1.3, sin(a2) * (radius + 0.02)), "", Vector3(0, -a2 + PI / 2.0, 0))
	box(b, Vector3(0.28, 0.5, 0.05), Color(0.40, 0.28, 0.18), Vector3(cos(a2 + 0.14) * (radius + 0.08), 1.3, sin(a2 + 0.14) * (radius + 0.08)), "wood", Vector3(0, -a2 + PI / 2.0 + 0.4, 0))
	return b


static func fence_ring(radius: float, count: int, gap_from: float, gap_to: float) -> Node3D:
	# Woven stick fence around a compound (visual only)
	var n := Node3D.new()
	for i in count:
		var a := i * TAU / count
		if a > gap_from and a < gap_to:
			continue
		var h := 1.15 + 0.15 * sin(i * 12.9898)
		cyl(n, 0.025, 0.035, h, Color(0.55, 0.42, 0.28), Vector3(cos(a) * radius, h / 2.0, sin(a) * radius), "wood", Vector3(0.05 * sin(i * 7.0), 0, 0.05 * cos(i * 3.0)))
	for y in [0.35, 0.8]:
		var ring_pts := 40
		for i in ring_pts:
			var a0 := i * TAU / ring_pts
			if a0 > gap_from and a0 < gap_to:
				continue
			var a1 := a0 + TAU / ring_pts
			var p0 := Vector3(cos(a0) * radius, y, sin(a0) * radius)
			var p1 := Vector3(cos(a1) * radius, y, sin(a1) * radius)
			var seg := box(n, Vector3(0.04, 0.04, p0.distance_to(p1)), Color(0.48, 0.38, 0.24), (p0 + p1) / 2.0, "wood")
			seg.look_at_from_position((p0 + p1) / 2.0, p1, Vector3.UP)
	return n


static func jebena_set() -> Node3D:
	# Clay coffee pot, charcoal brazier and small cups (placeholder props for the coffee theme)
	var n := Node3D.new()
	var clay := Color(0.14, 0.11, 0.10)
	cyl(n, 0.2, 0.22, 0.14, Color(0.25, 0.22, 0.2), Vector3(0, 0.07, 0), "stone")
	var coals := cyl(n, 0.17, 0.17, 0.03, Color(1.0, 0.4, 0.1), Vector3(0, 0.15, 0))
	var cm := StandardMaterial3D.new()
	cm.albedo_color = Color(0.9, 0.3, 0.05)
	cm.emission_enabled = true
	cm.emission = Color(1.0, 0.35, 0.05)
	cm.emission_energy_multiplier = 1.4
	coals.material_override = cm
	sphere(n, 0.15, clay, Vector3(0, 0.36, 0), "", Vector3(1, 0.95, 1))
	cyl(n, 0.045, 0.07, 0.22, clay, Vector3(0, 0.56, 0))
	cyl(n, 0.02, 0.05, 0.22, clay, Vector3(0.14, 0.5, 0), "", Vector3(0, 0, -0.9))
	box(n, Vector3(0.03, 0.2, 0.05), clay, Vector3(-0.15, 0.42, 0), "", Vector3(0, 0, 0.35))
	for i in 4:
		var a := i * TAU / 4.0
		cyl(n, 0.032, 0.025, 0.05, Color(0.95, 0.93, 0.88), Vector3(0.55 + cos(a) * 0.14, 0.03, sin(a) * 0.14))
	return n
static func tin_house(w: float, d: float) -> StaticBody3D:
	# Modern corrugated-iron roof house with a small solar panel and TV dish (a common sight in villages today)
	var wall_h := 2.4
	var shape := BoxShape3D.new()
	shape.size = Vector3(w, wall_h + 1.0, d)
	var b := body_with_shape(shape, Vector3(0, (wall_h + 1.0) / 2.0 - 0.5, 0))
	box(b, Vector3(w, wall_h + 0.6, d), Color(0.74, 0.70, 0.55), Vector3(0, wall_h / 2.0 - 0.2, 0), "mud")
	var tin := Color(0.55, 0.58, 0.60)
	for side in [-1.0, 1.0]:
		box(b, Vector3(w + 0.6, 0.06, d / 2.0 + 0.5), tin, Vector3(0, wall_h + 0.55, side * (d / 4.0 + 0.1)), "metal", Vector3(-side * 0.38, 0, 0))
	for i in 9:  # corrugation ridges
		var rx := -w / 2.0 + 0.2 + i * (w - 0.4) / 8.0
		for side in [-1.0, 1.0]:
			box(b, Vector3(0.04, 0.05, d / 2.0 + 0.4), tin.darkened(0.2), Vector3(rx, wall_h + 0.6, side * (d / 4.0 + 0.1)), "", Vector3(-side * 0.38, 0, 0))
	box(b, Vector3(0.9, 1.8, 0.12), Color(0.20, 0.35, 0.55), Vector3(-w / 4.0, 0.85, d / 2.0), "wood")
	box(b, Vector3(0.7, 0.6, 0.1), Color(0.14, 0.22, 0.28), Vector3(w / 4.0, 1.4, d / 2.0))
	# solar panel
	box(b, Vector3(1.1, 0.05, 0.7), Color(0.10, 0.16, 0.30), Vector3(w / 4.0, wall_h + 1.05, d / 4.0 + 0.1), "", Vector3(-0.5, 0, 0))
	# satellite dish
	sphere(b, 0.28, Color(0.8, 0.8, 0.82), Vector3(-w / 3.0, wall_h + 1.2, -d / 4.0), "", Vector3(1, 0.3, 1)).rotation.x = -0.9
	return b


static func kiosk() -> StaticBody3D:
	# Roadside kiosk: phone charging, coffee, airtime. Generic words only, no brands.
	var shape := BoxShape3D.new()
	shape.size = Vector3(3.2, 2.6, 2.4)
	var b := body_with_shape(shape, Vector3(0, 1.3, 0))
	box(b, Vector3(3.2, 2.4, 2.4), Color(0.88, 0.72, 0.25), Vector3(0, 1.2, 0), "wood")
	box(b, Vector3(3.6, 0.1, 2.8), Color(0.5, 0.55, 0.58), Vector3(0, 2.5, 0), "metal", Vector3(0.1, 0, 0))
	box(b, Vector3(3.0, 0.8, 0.1), Color(0.2, 0.45, 0.25), Vector3(0, 2.0, 1.25))
	label(b, "PHONE CHARGING", Vector3(0, 2.0, 1.32), 52, Color(1, 1, 0.9))
	label(b, "COFFEE  -  AIRTIME", Vector3(0, 0.75, 1.25), 36, Color(0.15, 0.1, 0.05))
	box(b, Vector3(1.2, 0.9, 0.12), Color(0.15, 0.1, 0.07), Vector3(-0.8, 0.9, 1.22))
	return b


static func motorbike() -> Node3D:
	var n := Node3D.new()
	var dark := Color(0.12, 0.12, 0.14)
	for z in [-0.6, 0.65]:
		var wheel := cyl(n, 0.32, 0.32, 0.12, dark, Vector3(0, 0.32, z), "", Vector3(0, 0, PI / 2.0))
		wheel.name = "Wheel"
	box(n, Vector3(0.22, 0.28, 0.9), Color(0.75, 0.15, 0.12), Vector3(0, 0.78, 0.05), "metal")
	box(n, Vector3(0.18, 0.1, 0.55), Color(0.1, 0.1, 0.1), Vector3(0, 0.98, -0.3))
	box(n, Vector3(0.7, 0.05, 0.05), dark, Vector3(0, 1.05, 0.55))
	box(n, Vector3(0.08, 0.7, 0.08), dark, Vector3(0, 0.65, 0.65), "", Vector3(0.3, 0, 0))
	return n


# ------------------------------------------------------------------ nature
static func acacia(scale_: float, seed_: int) -> StaticBody3D:
	var r := RandomNumberGenerator.new()
	r.seed = seed_
	var shape := CylinderShape3D.new()
	shape.radius = 0.35 * scale_
	shape.height = 3.4 * scale_
	var b := body_with_shape(shape, Vector3(0, 1.7 * scale_, 0))
	cyl(b, 0.16 * scale_, 0.38 * scale_, 3.5 * scale_, Color(0.40, 0.31, 0.24), Vector3(0, 1.75 * scale_, 0), "bark")
	var leaf := leaf_variant("acacia", seed_)
	for i in 4:
		var a := i * TAU / 4.0 + r.randf() * 0.8
		var br := cyl(b, 0.06 * scale_, 0.12 * scale_, 1.9 * scale_, Color(0.38, 0.29, 0.22), Vector3(cos(a) * 0.7 * scale_, 3.6 * scale_, sin(a) * 0.7 * scale_), "bark", Vector3(sin(a) * 1.0, 0, -cos(a) * 1.0))
		br.name = "Branch"
	for layer in 5:
		var y := (4.0 + layer * 0.32) * scale_
		var rad := (3.4 - absf(layer - 2) * 0.55) * scale_
		for k in 3:
			leaf_card(b, Vector2(rad * 2.0, rad * 2.0), leaf, Vector3(r.randf_range(-0.4, 0.4) * scale_, y, r.randf_range(-0.4, 0.4) * scale_), Vector3(-PI / 2.0 + r.randf_range(-0.1, 0.1), k * PI / 3.0 + r.randf(), 0))
	return b


static func eucalyptus(h: float, seed_: int) -> StaticBody3D:
	# Tall slim planted tree, very common around highland villages (needs reviewer confirmation for this area)
	var r := RandomNumberGenerator.new()
	r.seed = seed_
	var shape := CylinderShape3D.new()
	shape.radius = 0.25
	shape.height = h
	var b := body_with_shape(shape, Vector3(0, h / 2.0, 0))
	cyl(b, 0.09, 0.26, h, Color(0.70, 0.64, 0.56), Vector3(0, h / 2.0, 0), "bark", Vector3(r.randf_range(-0.03, 0.03), 0, r.randf_range(-0.03, 0.03)))
	var leaf := leaf_variant("euc", seed_)
	for i in 14:
		var y := h * (0.5 + r.randf() * 0.5)
		var a := r.randf() * TAU
		var rad := r.randf_range(0.4, 1.3) * (1.2 - (y / h - 0.5))
		var pos := Vector3(cos(a) * rad, y, sin(a) * rad)
		leaf_card(b, Vector2(3.0, 3.8), leaf, pos, Vector3(r.randf_range(-0.25, 0.25), r.randf() * PI, r.randf_range(-0.3, 0.3)))
		leaf_card(b, Vector2(3.0, 3.8), leaf, pos, Vector3(r.randf_range(-0.25, 0.25), r.randf() * PI + PI / 2.0, r.randf_range(-0.3, 0.3)))
	return b


static func boulder(r: RandomNumberGenerator, size: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var m := SphereMesh.new()
	m.radius = size
	m.height = size * 1.4
	m.radial_segments = 10
	m.rings = 6
	mi.mesh = m
	var c := r.randf_range(0.0, 0.1)
	mi.material_override = mat(Color(0.50 + c, 0.46 + c, 0.40 + c), "stone")
	mi.scale = Vector3(r.randf_range(0.8, 1.3), r.randf_range(0.6, 0.9), r.randf_range(0.8, 1.3))
	mi.rotation.y = r.randf() * TAU
	return mi


static func cairn() -> Node3D:
	var n := Node3D.new()
	for k in 4:
		sphere(n, 0.4 - k * 0.075, Color(0.58, 0.55, 0.50), Vector3(0.03 * k, 0.1 + k * 0.2, 0), "stone", Vector3(1.0, 0.65, 1.0))
	return n


# ------------------------------------------------------------------ infrastructure (modern touches)
static func power_pole(h: float = 7.0) -> Node3D:
	var n := Node3D.new()
	cyl(n, 0.1, 0.16, h, Color(0.36, 0.30, 0.24), Vector3(0, h / 2.0, 0), "wood")
	box(n, Vector3(1.6, 0.1, 0.1), Color(0.35, 0.26, 0.18), Vector3(0, h - 0.4, 0), "wood")
	for dx in [-0.65, 0.0, 0.65]:
		cyl(n, 0.04, 0.05, 0.14, Color(0.7, 0.7, 0.72), Vector3(dx, h - 0.28, 0))
	return n


static func wire(parent: Node, a: Vector3, b: Vector3) -> void:
	var mid := (a + b) / 2.0
	mid.y -= 0.35  # a little sag
	var len := a.distance_to(b)
	var m := box(parent, Vector3(0.02, 0.02, len), Color(0.08, 0.08, 0.08), mid)
	m.look_at_from_position(mid, b, Vector3.UP)


static func signal_tower(h: float = 26.0) -> Node3D:
	var n := Node3D.new()
	var steel := Color(0.72, 0.74, 0.76)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			box(n, Vector3(0.14, h, 0.14), steel, Vector3(sx * 0.9, h / 2.0, sz * 0.9), "metal")
	for k in 9:
		var y := 1.5 + k * (h - 3.0) / 8.0
		var s := 0.9 - 0.04 * k
		box(n, Vector3(s * 2.0, 0.07, 0.07), steel, Vector3(0, y, s))
		box(n, Vector3(s * 2.0, 0.07, 0.07), steel, Vector3(0, y, -s))
		box(n, Vector3(0.07, 0.07, s * 2.0), steel, Vector3(s, y, 0))
		box(n, Vector3(0.07, 0.07, s * 2.0), steel, Vector3(-s, y, 0))
	for k in 3:
		box(n, Vector3(0.5, 1.2, 0.2), Color(0.9, 0.9, 0.92), Vector3(cos(k * TAU / 3.0) * 1.2, h - 1.5, sin(k * TAU / 3.0) * 1.2), "", Vector3(0, -k * TAU / 3.0, 0))
	var light := sphere(n, 0.22, Color(1, 0.1, 0.05), Vector3(0, h + 0.3, 0))
	light.name = "BlinkLight"
	var lm := StandardMaterial3D.new()
	lm.albedo_color = Color(1, 0.1, 0.05)
	lm.emission_enabled = true
	lm.emission = Color(1, 0.1, 0.05)
	lm.emission_energy_multiplier = 2.0
	light.material_override = lm
	return n


static func goalpost() -> Node3D:
	# Makeshift football goal from sticks, as on any village pitch. Faces +X.
	var n := Node3D.new()
	var wood := Color(0.55, 0.42, 0.28)
	for z in [-2.0, 2.0]:
		cyl(n, 0.06, 0.07, 2.1, wood, Vector3(0, 1.05, z), "wood")
	cyl(n, 0.06, 0.06, 4.0, wood, Vector3(0, 2.1, 0), "wood", Vector3(PI / 2.0, 0, 0))
	for z in [-2.0, 2.0]:
		cyl(n, 0.04, 0.04, 1.6, wood, Vector3(-0.8, 1.1, z), "wood", Vector3(0, 0, 0.5))
	box(n, Vector3(0.04, 1.4, 4.0), Color(0.9, 0.9, 0.9, 0.5), Vector3(-0.8, 1.2, 0))
	return n


static func signpost(text_left: String, text_right: String) -> Node3D:
	var n := Node3D.new()
	cyl(n, 0.08, 0.1, 2.5, Color(0.40, 0.28, 0.18), Vector3(0, 1.25, 0), "wood")
	box(n, Vector3(1.6, 0.4, 0.08), Color(0.58, 0.42, 0.26), Vector3(-0.8, 2.1, 0), "wood")
	box(n, Vector3(1.6, 0.4, 0.08), Color(0.58, 0.42, 0.26), Vector3(0.8, 1.6, 0), "wood")
	label(n, text_left + " <", Vector3(-0.8, 2.1, 0.07), 34, Color(0.1, 0.06, 0.03))
	label(n, "> " + text_right, Vector3(0.8, 1.6, 0.07), 34, Color(0.1, 0.06, 0.03))
	return n


# ------------------------------------------------------------------ leaf cards (realistic canopies)
static func leaf_texture(kind: String) -> Texture2D:
	if _leaf_tex.has(kind):
		return _leaf_tex[kind]
	var img := Image.create(256, 256, true, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var r := RandomNumberGenerator.new()
	r.seed = kind.hash()
	var acacia := kind == "acacia"
	var count := 560 if acacia else 150
	for k in count:
		var cx := r.randf_range(8, 248)
		var cy := r.randf_range(8, 248)
		var ang := r.randf() * PI
		var ln := (6.0 if acacia else 20.0) * r.randf_range(0.8, 1.3)
		var wd := (2.8 if acacia else 4.5) * r.randf_range(0.8, 1.2)
		var shade := r.randf_range(0.5, 1.0)
		var col := Color(0.20 + 0.16 * shade, 0.38 + 0.26 * shade, 0.12 + 0.10 * shade, 1.0)
		if not acacia:
			col = Color(0.30 + 0.12 * shade, 0.42 + 0.20 * shade, 0.26 + 0.12 * shade, 1.0)
		var ca := cos(ang)
		var sa := sin(ang)
		var ext := int(ceil(ln))
		for dy in range(-ext, ext + 1):
			for dx in range(-ext, ext + 1):
				var u := (dx * ca + dy * sa) / ln
				var v := (-dx * sa + dy * ca) / wd
				if u * u + v * v <= 1.0:
					var px := int(cx) + dx
					var py := int(cy) + dy
					if px >= 0 and px < 256 and py >= 0 and py < 256:
						var edge := clampf(1.0 - (u * u + v * v), 0.0, 1.0)
						img.set_pixel(px, py, col.darkened(0.25 * (1.0 - edge)))
	img.generate_mipmaps()
	var t := ImageTexture.create_from_image(img)
	_leaf_tex[kind] = t
	return t


static func leaf_material(kind: String, tint: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/foliage.gdshader")
	m.set_shader_parameter("leaf_tex", leaf_texture(kind))
	m.set_shader_parameter("tint", tint)
	m.set_shader_parameter("uv_scale", Vector2(2.2, 2.2) if kind == "acacia" else Vector2(1.0, 1.0))
	m.set_shader_parameter("sway", 0.09 if kind == "acacia" else 0.16)
	leaf_materials.append(m)
	return m


static var _leaf_variants := {}

static func leaf_variant(kind: String, i: int) -> ShaderMaterial:
	var key := "%s%d" % [kind, i % 3]
	if not _leaf_variants.has(key):
		var tints := [Color(1.0, 1.0, 1.0), Color(0.92, 1.0, 0.85), Color(1.05, 0.98, 0.8)]
		_leaf_variants[key] = leaf_material(kind, tints[i % 3])
	return _leaf_variants[key]


static func leaf_card(parent: Node, size: Vector2, mat: Material, pos: Vector3, rot: Vector3) -> MeshInstance3D:
	var q := QuadMesh.new()
	q.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi
