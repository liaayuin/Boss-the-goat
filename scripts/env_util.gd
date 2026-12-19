extends RefCounted
const Props = preload("res://scripts/props.gd")
## Shared look for every world: shader sky with clouds, golden-hour sun, fog, glow, cinematic grade.

static func build(parent: Node3D, c: Dictionary) -> void:
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/sky.gdshader")
	sm.set_shader_parameter("top_color", c.get("top", Color(0.16, 0.30, 0.62)))
	sm.set_shader_parameter("horizon_color", c.get("horizon", Color(0.93, 0.72, 0.52)))
	sm.set_shader_parameter("ground_color", c.get("ground", Color(0.45, 0.4, 0.36)))
	sm.set_shader_parameter("sun_color", c.get("sun_color", Color(1.0, 0.82, 0.58)))
	sm.set_shader_parameter("coverage", c.get("cloud", 0.5))
	var sky := Sky.new()
	sky.sky_material = sm
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = c.get("ambient", Color(0.52, 0.60, 0.78))
	env.ambient_light_energy = c.get("ambient_energy", 0.9)
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = c.get("fog", Color(0.86, 0.74, 0.64))
	env.fog_density = c.get("fog_density", 0.0011)
	env.fog_sun_scatter = 0.35
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_bloom = 0.06
	env.glow_hdr_threshold = 1.1
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.10
	env.adjustment_contrast = 1.06
	var we := WorldEnvironment.new()
	we.environment = env
	parent.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = c.get("sun_rot", Vector3(-27, -38, 0))
	sun.light_color = c.get("sun_light", Color(1.0, 0.80, 0.58))
	sun.light_energy = c.get("sun_energy", 1.1)
	sun.shadow_enabled = true
	sun.shadow_blur = 1.6
	sun.directional_shadow_max_distance = 110.0
	parent.add_child(sun)
	if Game.quality > 0:
		var layer := CanvasLayer.new()
		layer.layer = 1
		var rect := ColorRect.new()
		rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var gm := ShaderMaterial.new()
		gm.shader = load("res://shaders/grade.gdshader")
		rect.material = gm
		layer.add_child(rect)
		parent.add_child(layer)


static func water_material(shallow: Color, deep: Color, glow: float = 0.0, speed: float = 0.6, foam: float = 1.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/water.gdshader")
	m.set_shader_parameter("shallow_color", shallow)
	m.set_shader_parameter("deep_color", deep)
	m.set_shader_parameter("glow", glow)
	m.set_shader_parameter("flow_speed", speed)
	m.set_shader_parameter("foam_amount", foam)
	return m


## Ribbon mesh along a polyline of Vector3 (y = water level). UV.x runs 0..1 across the width (foam at both banks).
static func ribbon(parent: Node3D, points: Array, half_w: float, mat: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in points.size() - 1:
		var a: Vector3 = points[i]
		var b: Vector3 = points[i + 1]
		var dir := b - a
		dir.y = 0.0
		var n := Vector3(-dir.z, 0, dir.x).normalized() * half_w
		var quad := [[a + n, 1.0], [b + n, 1.0], [a - n, 0.0], [b + n, 1.0], [b - n, 0.0], [a - n, 0.0]]
		for v in quad:
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(v[1], 0.0))
			st.add_vertex(v[0])
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


## Round pool / lake disc. UV.x = 0.5 - radius fraction/2 (so the foam shader rings the shoreline).
static func disc(parent: Node3D, center: Vector3, radius: float, mat: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var seg := 40
	for i in seg:
		var a0 := i * TAU / seg
		var a1 := (i + 1) * TAU / seg
		for v in [[Vector3.ZERO, 0.5], [Vector3(cos(a1), 0, sin(a1)) * radius, 1.0], [Vector3(cos(a0), 0, sin(a0)) * radius, 1.0]]:
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(v[1], 0.0))
			st.add_vertex(v[0])
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.position = center
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


## Plank bridge / boardwalk / rope bridge deck from a to b (XZ), flat at deck_y, with collision. kind: bridge | boardwalk | rope
static func deck(parent: Node3D, a: Vector2, b: Vector2, deck_y: float, kind: String, width: float = 3.2) -> void:
	var dir := b - a
	var len := dir.length()
	var yaw := atan2(dir.x, dir.y)
	var root := Node3D.new()
	root.position = Vector3((a.x + b.x) / 2.0, deck_y, (a.y + b.y) / 2.0)
	root.rotation.y = yaw
	parent.add_child(root)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(width, 0.4, len)
	cs.shape = sh
	cs.position.y = -0.2
	body.add_child(cs)
	root.add_child(body)
	var n := int(len / 0.46)
	var wood := Color(0.50, 0.36, 0.22) if kind != "boardwalk" else Color(0.55, 0.42, 0.28)
	for i in n:
		var z := -len / 2.0 + (i + 0.5) * (len / n)
		Props.box(root, Vector3(width, 0.07, len / n - 0.05), wood.darkened(0.08 * float(i % 3)), Vector3(0, -0.03, z), "wood")
	for side in [-1.0, 1.0]:
		Props.box(root, Vector3(0.1, 0.12, len), wood.darkened(0.25), Vector3(side * width / 2.0, -0.1, 0), "wood")
		var posts := int(len / 3.0) + 2
		for i in posts:
			var z2 := -len / 2.0 + i * (len / (posts - 1))
			Props.cyl(root, 0.05, 0.06, 1.1, wood.darkened(0.3), Vector3(side * width / 2.0, 0.5, z2), "wood")
		if kind == "rope":
			for hgt in [0.45, 1.0]:
				Props.box(root, Vector3(0.03, 0.03, len), Color(0.75, 0.65, 0.45), Vector3(side * width / 2.0, hgt, 0))
		else:
			Props.box(root, Vector3(0.07, 0.07, len), wood.darkened(0.2), Vector3(side * width / 2.0, 1.0, 0), "wood")
			Props.box(root, Vector3(0.05, 0.05, len), wood.darkened(0.2), Vector3(side * width / 2.0, 0.55, 0), "wood")
