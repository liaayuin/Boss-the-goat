extends Node3D
## Generic region chapter (Afar, Harari, Tigray, Oromia). Driven by scripts/region_data.gd.
## Flow: talk to guide -> collect items -> cross the hazard by bridge/boardwalk -> region game -> group photo.
## Everything is FICTIONAL and placeholder; cultural details await local reviewers (docs/regions.md).

const TerrainScript = preload("res://scripts/terrain2.gd")
const RegionData = preload("res://scripts/region_data.gd")
const PropsScript = preload("res://scripts/props.gd")
const CharScript = preload("res://scripts/character.gd")
const AnimalScript = preload("res://scripts/animal.gd")
const PlayerScript = preload("res://scripts/player.gd")
const InteractableScript = preload("res://scripts/interactable.gd")
const HudScript = preload("res://scripts/hud.gd")
const FxScript = preload("res://scripts/fx.gd")
const RaidScript = preload("res://scripts/raid.gd")
const EnvUtil = preload("res://scripts/env_util.gd")
const GebetaScript = preload("res://scripts/gebeta.gd")
const RhythmScript = preload("res://scripts/rhythm.gd")
const BunaScript = preload("res://scripts/buna.gd")

var rid := "afar"
var cfg := {}
var terrain
var player
var hud
var fx
var raid
var guide
var game_spot
var ball = null
var grass_nodes: Array = []     # the collectible items (name shared with the raid director)
var photo_targets: Array = []
var npcs: Array = []

var _rng := RandomNumberGenerator.new()
var _time := 0.0
var _checkpoint := Vector3(0, 1, 40)
var _cp_t := 0.0
var _respawn_cool := 0.0
var _in_dialogue := false
var _lines: Array = []
var _line_i := 0
var _line_done := Callable()
var _cur_speaker := ""
var _cur_text := ""
var _voice_file := false
var _collected := 0
var _timer := -1.0
var _shout_cd := 0.0
var _taking_photo := false
var _bridge_hint := false
var _game_started := false
var _photos := 0
var _raids_started := false
var _blocked: Array = []
var _wild: Array = []
var _camels: Array = []
var _bridge_mid := Vector2.ZERO
var _hint_count := 0
var _last_hint_time := -100.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = false
	rid = Game.region
	cfg = RegionData.get_region_data(rid)
	if cfg.is_empty():
		push_error("No region configuration found for: %s" % rid)
		return
	Game.reset()
	_rng.seed = rid.hash()
	terrain = TerrainScript.new()
	terrain.setup(rid)
	terrain.north_z = cfg["north_z"]
	terrain.south_z = cfg["south_z"]
	terrain.path_points = cfg["path"]
	terrain.hazards = cfg["hazards"]
	terrain.zones = cfg["zones"]
	terrain.mounds = cfg["mounds"]
	var sky: Dictionary = cfg["sky"]
	var sun: Dictionary = cfg["sun"]
	EnvUtil.build(self, {"top": sky["top"], "horizon": sky["horizon"], "ground": sky["ground"], "cloud": sky["cloud"], "fog": sky["fog"], "fog_density": sky["fog_density"],
		"sun_rot": sun["rot"], "sun_light": sun["color"], "sun_energy": sun["energy"], "ambient": sky["horizon"].lerp(sky["top"], 0.6), "ambient_energy": sky.get("ambient_energy", 0.95), "sun_color": sun["color"]})
	_build_terrain()
	_build_hazards()
	_build_props()
	_build_items()
	_build_npcs()
	_build_player()
	hud = HudScript.new()
	add_child(hud)
	hud.resume_pressed.connect(_toggle_pause)
	hud.menu_pressed.connect(_go_menu)
	hud.again_pressed.connect(_play_again)
	hud.text_size_pressed.connect(_on_text_size)
	hud.typed.connect(_on_typed)
	hud.passport_closed.connect(_close_passport)
	fx = FxScript.new()
	add_child(fx)
	fx.bird_center = Vector3(0, 16, float(cfg["north_z"]) - 25.0)
	fx.with_butterflies = rid != "afar"
	fx.setup(player, Callable(self, "_gy"), Game.quality)
	raid = RaidScript.new()
	add_child(raid)
	raid.setup(self)
	Game.stage_changed.connect(_refresh_state)
	Game.passport_changed.connect(func():
		if hud.passport_visible():
			hud.refresh_passport())
	_refresh_state()
	hud.set_help(Game.t("ui.controls_help"))
	hud.set_bars({"afar": 1, "oromia": 2}.get(rid, 3))
	hud.toast(Game.t(cfg["title_key"]), 3.5)
	Sfx.start_world_audio()


func _gy(x: float, z: float) -> float:
	return terrain.h(x, z)


func _v3(v: Vector2, y_off: float = 0.0) -> Vector3:
	return Vector3(v.x, _gy(v.x, v.y) + y_off, v.y)


func spawn_beans(_pos: Vector3, _n: int) -> void:
	pass   # beans are an Amhara-chapter feature (shop at the kiosk)


# ============================================================ terrain and hazards
func _build_terrain() -> void:
	var mesh: ArrayMesh = terrain.build_mesh()
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	var kind: String = {"afar": "stone", "harari": "mud", "tigray": "mud", "oromia": "grass"}.get(rid, "grass")
	m.albedo_texture = PropsScript.texture(kind)
	if PropsScript.normal_texture(kind) != null:
		m.normal_enabled = true
		m.normal_texture = PropsScript.normal_texture(kind)
		m.normal_scale = 0.7
	m.roughness = 1.0
	mi.material_override = m
	add_child(mi)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = mesh.create_trimesh_shape()
	body.add_child(cs)
	add_child(body)
	var nz: float = cfg["north_z"]
	var sz: float = cfg["south_z"]
	_wall(Vector3(150, 12, 1), Vector3(0, 4, nz - 3.0))
	_wall(Vector3(150, 12, 1), Vector3(0, 4, sz + 12.0))
	_wall(Vector3(1, 12, abs(nz) + sz + 40.0), Vector3(71, 4, (nz + sz) / 2.0))
	_wall(Vector3(1, 12, abs(nz) + sz + 40.0), Vector3(-71, 4, (nz + sz) / 2.0))


func _wall(size: Vector3, pos: Vector3) -> void:
	var b := StaticBody3D.new()
	b.position = pos
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	b.add_child(cs)
	add_child(b)


func _build_hazards() -> void:
	for hz in cfg["hazards"]:
		if hz["type"] == "chasm":
			continue
		var col: Color = hz["color"]
		var is_acid: bool = hz["type"] == "acid"
		var mat := EnvUtil.water_material(Color(col.r, col.g, col.b, 0.88), Color(col.r * 0.55, col.g * 0.55, col.b * 0.55, 0.97), 0.28 if is_acid else 0.0, 0.25 if is_acid else 0.6, 0.6)
		if hz["shape"] == "band":
			var pts := []
			var x := -70.0
			while x <= 70.0:
				pts.append(Vector3(x, terrain.rim(x, hz["z"]) - 0.55, hz["z"]))
				x += 3.0
			EnvUtil.ribbon(self, pts, float(hz["w"]) * 0.5 + 1.3, mat)
		else:
			var c: Vector2 = hz["c"]
			EnvUtil.disc(self, Vector3(c.x, terrain.rim(c.x, c.y) - 0.5, c.y), float(hz["r"]) * 0.93, mat)
	for br in cfg["bridges"]:
		var a: Vector2 = br["a"]
		var b: Vector2 = br["b"]
		var y := maxf(terrain.rim(a.x, a.y), terrain.rim(b.x, b.y)) + 0.05
		EnvUtil.deck(self, a, b, y, br["kind"], 3.4 if br["kind"] != "rope" else 2.6)
		_bridge_mid = (a + b) / 2.0
		var snd := Node3D.new()
		snd.position = Vector3(_bridge_mid.x, y - 0.5, _bridge_mid.y)
		add_child(snd)
		if rid == "harari" or rid == "oromia":
			Sfx.make_loop_3d("stream", snd, 0.0, 60.0)


func _check_hazard(delta: float) -> void:
	_respawn_cool = maxf(0.0, _respawn_cool - delta)
	_cp_t -= delta
	var p: Vector3 = player.global_position
	var hz: String = terrain.hazard_at(p.x, p.z, p.y)
	if hz != "" and _respawn_cool <= 0.0:
		_respawn_cool = 1.5
		hud.toast(Game.t("toast.swallowed") if hz == "acid" else Game.t("toast.swept"), 3.0)
		hud.flash()
		Sfx.play("splash")
		player.global_position = _checkpoint + Vector3(0, 0.4, 0)
		player.velocity = Vector3.ZERO
		return
	if _cp_t <= 0.0 and player.is_on_floor() and (terrain.hazard_distance(p.x, p.z) > 3.0 or absf(p.y - terrain.rim(p.x, p.z)) < 0.25):
		_cp_t = 0.3
		_checkpoint = p


# ============================================================ prop helpers
func _place(node: Node3D, xz: Vector2, y_off: float = 0.0, rot_y: float = 0.0) -> Node3D:
	node.position = _v3(xz, y_off)
	node.rotation.y = rot_y
	add_child(node)
	return node


func _free_spot(x: float, z: float, clear: float) -> bool:
	if terrain.dist_main(x, z) < clear or terrain.hazard_distance(x, z) < 3.0 or terrain.normal_y(x, z) < 0.8:
		return false
	for b in _blocked:
		if Vector2(x - b.x, z - b.y).length() < b.z:
			return false
	return true


func _scatter(count: int, clear: float, make: Callable, zmin: float = -9999.0, zmax: float = 9999.0) -> void:
	var placed := 0
	var tries := 0
	var nz: float = maxf(float(cfg["north_z"]) + 6.0, zmin)
	var sz: float = minf(float(cfg["south_z"]) - 4.0, zmax)
	while placed < count and tries < count * 12:
		tries += 1
		var x := _rng.randf_range(-66, 66)
		var z := _rng.randf_range(nz, sz)
		if not _free_spot(x, z, clear):
			continue
		make.call(Vector2(x, z))
		placed += 1


func _grass_field(count: int, col_a: Color, col_b: Color, clear: float = 2.0) -> void:
	var mesh := _grass_blade_mesh()
	var gmat := ShaderMaterial.new()
	gmat.shader = load("res://shaders/grass.gdshader")
	var cells := {}
	var placed := 0
	var tries := 0
	var nz: float = float(cfg["north_z"]) + 4.0
	var sz: float = float(cfg["south_z"]) - 2.0
	while placed < count and tries < count * 3:
		tries += 1
		var x := _rng.randf_range(-68, 68)
		var z := _rng.randf_range(nz, sz)
		if not _free_spot(x, z, clear):
			continue
		var key := Vector2i(floori(x / 32.0), floori(z / 32.0))
		if not cells.has(key):
			cells[key] = []
		var sc := _rng.randf_range(0.8, 1.6)
		var n: float = (terrain._col.get_noise_2d(x, z) + 1.0) * 0.5
		cells[key].append([Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(sc, sc, sc)), Vector3(x, _gy(x, z) - 0.02, z)), col_a.lerp(col_b, n)])
		placed += 1
	for key in cells:
		var list: Array = cells[key]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = mesh
		mm.instance_count = list.size()
		for i in list.size():
			mm.set_instance_transform(i, list[i][0])
			mm.set_instance_custom_data(i, list[i][1])
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = gmat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = 85.0
		mi.visibility_range_end_margin = 12.0
		mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		add_child(mi)
	gmat.set_shader_parameter("sway", 0.2)
	set_meta("grass_mat", gmat)


func _grass_blade_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r := RandomNumberGenerator.new()
	r.seed = 5
	for i in 7:
		var a := i * TAU / 7.0 + r.randf() * 0.6
		var dir := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-dir.z, 0, dir.x)
		var off := dir * r.randf_range(0.02, 0.12)
		var h := r.randf_range(0.30, 0.55)
		var w := 0.03
		var bend := dir * r.randf_range(0.04, 0.16)
		var p0l := off - side * w
		var p0r := off + side * w
		var p1l := off + bend * 0.4 - side * w * 0.65 + Vector3(0, h * 0.5, 0)
		var p1r := off + bend * 0.4 + side * w * 0.65 + Vector3(0, h * 0.5, 0)
		var p2 := off + bend + Vector3(0, h, 0)
		for v in [[p0l, 0.0], [p0r, 0.0], [p1r, 0.5], [p0l, 0.0], [p1r, 0.5], [p1l, 0.5], [p1l, 0.5], [p1r, 0.5], [p2, 1.0]]:
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(0.5, v[1]))
			st.add_vertex(v[0])
	return st.commit()


func _stone_boulder(size: float, col: Color) -> MeshInstance3D:
	var b := PropsScript.boulder(_rng, size)
	b.material_override = PropsScript.mat(col, "stone")
	return b


func _box_building(size: Vector3, col: Color, door_col: Color, kind: String = "mud") -> StaticBody3D:
	var shape := BoxShape3D.new()
	shape.size = Vector3(size.x, size.y + 1.0, size.z)
	var b := PropsScript.body_with_shape(shape, Vector3(0, (size.y + 1.0) / 2.0 - 0.5, 0))
	PropsScript.box(b, Vector3(size.x, size.y + 0.6, size.z), col, Vector3(0, size.y / 2.0 - 0.2, 0), "")
	PropsScript.box(b, Vector3(size.x + 0.3, 0.25, size.z + 0.3), col.darkened(0.12), Vector3(0, size.y + 0.15, 0), kind)
	for sx in [-1.0, 1.0]:
		PropsScript.box(b, Vector3(0.25, 0.4, size.z + 0.3), col.darkened(0.08), Vector3(sx * (size.x / 2.0), size.y + 0.4, 0), kind)
	PropsScript.box(b, Vector3(0.95, 1.9, 0.14), door_col, Vector3(-size.x * 0.2, 0.95, size.z / 2.0 + 0.02), "wood")
	PropsScript.box(b, Vector3(0.7, 0.8, 0.12), Color(0.12, 0.1, 0.09), Vector3(size.x * 0.22, 1.7, size.z / 2.0 + 0.02))
	PropsScript.box(b, Vector3(0.38, 0.8, 0.06), door_col, Vector3(size.x * 0.22 - 0.42, 1.7, size.z / 2.0 + 0.08), "wood")
	PropsScript.box(b, Vector3(0.38, 0.8, 0.06), door_col, Vector3(size.x * 0.22 + 0.42, 1.7, size.z / 2.0 + 0.08), "wood")
	return b


func _camel() -> Node3D:
	var n := Node3D.new()
	var fur := Color(0.72, 0.58, 0.40)
	PropsScript.add(n, CapsuleMesh.new(), fur, Vector3(0, 1.55, 0), "", Vector3(PI / 2.0, 0, 0), Vector3(1.6, 2.6, 1.6)).name = "Body"
	PropsScript.sphere(n, 0.42, fur.darkened(0.08), Vector3(0, 2.2, -0.3), "", Vector3(1, 1, 1.2))
	var neck := Node3D.new()
	neck.name = "Neck"
	neck.position = Vector3(0, 1.8, 1.15)
	n.add_child(neck)
	PropsScript.cyl(neck, 0.16, 0.24, 1.3, fur, Vector3(0, 0.55, 0.22), "", Vector3(-0.45, 0, 0))
	PropsScript.sphere(neck, 0.24, fur, Vector3(0, 1.22, 0.55), "", Vector3(0.9, 0.9, 1.3))
	PropsScript.sphere(neck, 0.1, Color(0.1, 0.08, 0.07), Vector3(0, 1.18, 0.82))
	for sx in [-1.0, 1.0]:
		PropsScript.sphere(neck, 0.05, Color(0.05, 0.04, 0.04), Vector3(sx * 0.15, 1.3, 0.62))
		for sz in [-0.8, 0.9]:
			PropsScript.cyl(n, 0.09, 0.07, 1.5, fur.darkened(0.12), Vector3(sx * 0.4, 0.75, sz))
	for k in 3:   # salt packs
		PropsScript.box(n, Vector3(0.5, 0.35, 0.7), Color(0.92, 0.9, 0.84), Vector3(0.55 * (1 if k % 2 == 0 else -1), 1.5 + (k / 2) * 0.35, -0.2 + (k % 2) * 0.1), "stone")
	_camels.append(neck)
	return n


func _tower(r: float, h: float, seed_: int) -> StaticBody3D:
	var shape := CylinderShape3D.new()
	shape.radius = r
	shape.height = h
	var b := PropsScript.body_with_shape(shape, Vector3(0, h / 2.0, 0))
	var bands := int(h / 3.2)
	var cols := [Color(0.72, 0.45, 0.32), Color(0.82, 0.58, 0.40), Color(0.62, 0.38, 0.28), Color(0.78, 0.52, 0.36)]
	for i in bands:
		var rr := r * (1.0 + 0.1 * sin(i * 1.7 + seed_))
		PropsScript.cyl(b, rr * 0.97, rr, h / bands + 0.1, cols[(i + seed_) % 4], Vector3(0, (i + 0.5) * h / bands, 0), "stone")
	PropsScript.cyl(b, r * 0.7, r * 1.05, 1.6, cols[seed_ % 4].darkened(0.1), Vector3(0, h + 0.4, 0), "stone")
	return b


# ============================================================ region props
func _build_props() -> void:
	match rid:
		"addis_ababa":
			_props_addis_ababa()
		"afar":
			_props_afar()
		"harari":
			_props_harari()
		"tigray":
			_props_tigray()
		_:
			_props_oromia()
	var d: Vector2 = cfg["dest"]
	var sign := Node3D.new()
	PropsScript.cyl(sign, 0.1, 0.12, 2.2, Color(0.4, 0.28, 0.18), Vector3(0, 1.1, 0), "wood")
	PropsScript.box(sign, Vector3(1.4, 0.5, 0.1), Color(0.52, 0.38, 0.24), Vector3(0, 1.95, 0), "wood")
	_place(sign, d + Vector2(3.5, 2.0))
	_blocked.append(Vector3(d.x, d.y, 8.0))



func _props_addis_ababa() -> void:
	# Fictional compact city blocks and an open civic plaza; no ritual or event is gamified.
	var road := Node3D.new()
	PropsScript.box(road, Vector3(12, 0.12, 220), Color(0.23, 0.25, 0.27), Vector3(0, 0.02, -68), "stone")
	PropsScript.box(road, Vector3(26, 0.10, 220), Color(0.58, 0.54, 0.48), Vector3(0, -0.03, -68), "stone")
	_place(road, Vector2.ZERO)
	var facade_colors := [Color(0.77, 0.54, 0.38), Color(0.68, 0.72, 0.68), Color(0.72, 0.46, 0.38), Color(0.80, 0.70, 0.48)]
	for i in cfg["districts"].size():
		var district: Dictionary = cfg["districts"][i]
		var pos: Vector2 = district["pos"]
		var marker := Node3D.new()
		PropsScript.cyl(marker, 0.08, 0.10, 1.8, Color(0.25, 0.22, 0.18), Vector3(0, 0.9, 0), "wood")
		PropsScript.box(marker, Vector3(2.5, 0.62, 0.12), Color(0.17, 0.35, 0.49), Vector3(0, 1.95, 0), "metal")
		PropsScript.label(marker, Game.t(district["name_key"]), Vector3(0, 2.0, 0.09), 24, Color.WHITE).billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_place(marker, pos + Vector2(-5.0, 0))
		match district["id"]:
			"entoto":
				for k in 3:
					PropsScript.sphere(self, 8.0 + k, Color(0.24, 0.34, 0.23).lerp(Color(0.42, 0.46, 0.32), float(k) / 3.0), Vector3(-24 + k * 11, 2 + k * 1.4, pos.y - 7), "grass", Vector3(1.8, 0.5, 1.1))
			"meskel":
				for k in 4:
					PropsScript.box(self, Vector3(2.4, 0.42, 0.45), Color(0.38, 0.34, 0.30), Vector3(-7.0 + k * 4.5, 0.32, pos.y + 5), "stone")
			"piazza":
				for side in [-1.0, 1.0]:
					var b := Node3D.new()
					PropsScript.box(b, Vector3(5.0, 5.2, 4.2), facade_colors[i % facade_colors.size()], Vector3(0, 2.6, 0), "mud")
					PropsScript.box(b, Vector3(1.0, 1.4, 0.12), Color(0.20, 0.34, 0.40), Vector3(-1.0, 3.0, 2.16), "metal")
					_place(b, pos + Vector2(side * 9.0, 0), 0, PI if side > 0 else 0)
			"merkato":
				for k in 4:
					var stall := Node3D.new()
					PropsScript.cyl(stall, 0.07, 0.08, 2.4, Color(0.30, 0.23, 0.17), Vector3(-1.5, 1.2, 0), "wood")
					PropsScript.cyl(stall, 0.07, 0.08, 2.4, Color(0.30, 0.23, 0.17), Vector3(1.5, 1.2, 0), "wood")
					PropsScript.box(stall, Vector3(3.8, 0.14, 2.8), [Color(0.72, 0.27, 0.18), Color(0.22, 0.43, 0.56), Color(0.85, 0.68, 0.30), Color(0.35, 0.52, 0.34)][k], Vector3(0, 2.42, 0), "cloth")
					_place(stall, pos + Vector2(-7.5 + k * 5.0, 3.5))
			"museum":
				var gallery := Node3D.new()
				PropsScript.box(gallery, Vector3(14, 5.8, 7), Color(0.70, 0.65, 0.56), Vector3(0, 2.9, 0), "stone")
				PropsScript.box(gallery, Vector3(3.2, 2.1, 0.14), Color(0.20, 0.35, 0.42), Vector3(0, 3.3, 3.58), "metal")
				PropsScript.label(gallery, Game.t("addis.gallery_label"), Vector3(0, 3.35, 3.68), 20, Color.WHITE)
				_place(gallery, pos + Vector2(10, 0))
			"cafe":
				_place(PropsScript.kiosk(), pos + Vector2(10, 0), 0, -0.5)
	# Unbranded blue-and-white minibus silhouette.
	var bus := Node3D.new()
	PropsScript.box(bus, Vector3(3.0, 1.65, 5.6), Color(0.90, 0.90, 0.82), Vector3(0, 1.1, 0), "metal")
	PropsScript.box(bus, Vector3(3.02, 0.38, 5.62), Color(0.20, 0.43, 0.66), Vector3(0, 0.42, 0), "metal")
	PropsScript.box(bus, Vector3(2.45, 0.72, 3.4), Color(0.22, 0.34, 0.40), Vector3(0, 1.55, -0.15), "metal")
	_place(bus, Vector2(-9, -47), 0, -0.3)
	# Elevated transport silhouette, without an exact route or operator branding.
	for z in range(-130, 5, 34):
		PropsScript.box(self, Vector3(0.55, 6.4, 0.55), Color(0.52, 0.49, 0.44), Vector3(15.0, 3.2, z), "stone")
	PropsScript.box(self, Vector3(1.0, 0.45, 150), Color(0.54, 0.51, 0.46), Vector3(15.0, 6.45, -63), "stone")
	var railcar := Node3D.new()
	PropsScript.box(railcar, Vector3(2.8, 2.6, 13), Color(0.88, 0.89, 0.84), Vector3.ZERO, "metal")
	PropsScript.box(railcar, Vector3(2.82, 0.35, 13.02), Color(0.20, 0.40, 0.58), Vector3(0, -0.78, 0), "metal")
	_place(railcar, Vector2(15, -83), 7.15)
	var game_pos: Vector2 = cfg["districts"][2]["pos"] + Vector2(5.0, -3.0)
	var stage := Node3D.new()
	PropsScript.box(stage, Vector3(5.0, 0.35, 3.2), Color(0.46, 0.36, 0.28), Vector3(0, 0.18, 0), "wood")
	_place(stage, game_pos)
	game_spot = _make_interactable(game_pos, 3.0, false)
	game_spot.interacted.connect(func(_w): _launch_game())
func _props_afar() -> void:
	_scatter(55, 5.0, func(xz: Vector2):
		_place(_stone_boulder(_rng.randf_range(0.4, 1.6), Color(0.17, 0.15, 0.14)), xz, 0.1))
	for k in 3:   # salt block stacks beside the start
		var st := Node3D.new()
		for i in 5:
			PropsScript.box(st, Vector3(0.9, 0.35, 0.6), Color(0.93, 0.91, 0.85), Vector3(0.05 * i, 0.18 + (i % 3) * 0.35, 0.12 * (i % 2)), "stone")
		_place(st, Vector2(-12 - k * 1.8, 34 + k * 1.2), 0.0, k * 0.4)
		_blocked.append(Vector3(-12 - k * 1.8, 34 + k * 1.2, 2.0))
	for hut in [Vector2(-14, 22), Vector2(14, 24), Vector2(-16, 31)]:   # dome huts (placeholder)
		var n := PropsScript.body_with_shape(SphereShape3D.new(), Vector3(0, 0.6, 0))
		(n.get_child(0).shape as SphereShape3D).radius = 2.0
		PropsScript.sphere(n, 2.1, Color(0.70, 0.58, 0.38), Vector3(0, 0.1, 0), "thatch", Vector3(1, 0.62, 1))
		PropsScript.box(n, Vector3(0.9, 1.2, 0.2), Color(0.18, 0.12, 0.08), Vector3(0, 0.6, 1.95))
		_place(n, hut, 0.0, _rng.randf() * TAU)
		_blocked.append(Vector3(hut.x, hut.y, 4.0))
	for k in 3:
		var c := _camel()
		_place(c, Vector2(-8 + k * 2.6, 34 + (k % 2) * 1.5), 0.0, 0.3 + k * 0.5)
	for m in cfg["mounds"]:   # chimney-like sulfur cones on the colorful hills
		for i in 4:
			var cone := Node3D.new()
			PropsScript.cyl(cone, 0.1, 0.9 + (i % 2) * 0.4, 1.4 + i * 0.3, Color(0.95, 0.8, 0.2).lerp(Color(0.9, 0.45, 0.12), i / 4.0), Vector3(0, 0.7, 0), "stone")
			_place(cone, Vector2(m.x + _rng.randf_range(-m.z * 0.5, m.z * 0.5), m.y + _rng.randf_range(-m.z * 0.5, m.z * 0.5)), 0.0)
	for t in cfg["photo_targets"]:
		_make_photo_target(t, 4.0)


func _props_harari() -> void:
	var wcol := Color(0.86, 0.68, 0.46)
	_wall_seg(Vector2(-26, -16), Vector2(-26, -132), wcol)
	_wall_seg(Vector2(26, -16), Vector2(26, -132), wcol)
	_wall_seg(Vector2(-26, -132), Vector2(26, -132), wcol)
	_wall_seg(Vector2(-26, -16), Vector2(-4.2, -16), wcol)
	_wall_seg(Vector2(4.2, -16), Vector2(26, -16), wcol)
	for sx in [-1.0, 1.0]:   # gate pillars and arch
		var p := Node3D.new()
		PropsScript.box(p, Vector3(1.6, 6.0, 1.6), wcol.darkened(0.08), Vector3(0, 3.0, 0), "mud")
		_place(p, Vector2(sx * 3.9, -16))
	var arch := Node3D.new()
	PropsScript.box(arch, Vector3(9.6, 1.2, 1.7), wcol.darkened(0.1), Vector3(0, 5.8, 0), "mud")
	_place(arch, Vector2(0, -16))
	var palette := [Color(0.88, 0.52, 0.56), Color(0.45, 0.70, 0.82), Color(0.95, 0.80, 0.42), Color(0.52, 0.76, 0.52), Color(0.86, 0.60, 0.40), Color(0.95, 0.94, 0.88), Color(0.60, 0.50, 0.80)]
	var path: Array = cfg["path"]
	var idx := 0
	for i in range(2, path.size() - 1):   # houses along the lanes inside the walls
		var a: Vector2 = path[i]
		var b: Vector2 = path[i + 1]
		var seg := b - a
		var len := seg.length()
		var d := seg / len
		var nrm := Vector2(-d.y, d.x)
		var yaw := atan2(nrm.x, nrm.y)
		var t := 3.0
		while t < len - 2.0:
			for side in [-1.0, 1.0]:
				var sz := Vector3(_rng.randf_range(4.2, 5.6), _rng.randf_range(3.4, 4.4), _rng.randf_range(4.0, 5.2))
				var c: Vector2 = a + d * t + nrm * float(side) * (3.4 + sz.z / 2.0)
				if absf(c.x) < 20.0 and c.y < -20.0 and c.y > -126.0:
					var h := _box_building(sz, palette[idx % palette.size()], Color(0.25, 0.18, 0.5) if idx % 2 == 0 else Color(0.15, 0.4, 0.35))
					idx += 1
					_place(h, c, 0.0, yaw if side < 0 else yaw + PI)
					_blocked.append(Vector3(c.x, c.y, 4.0))
			t += 7.0
	for it in cfg["items"]:   # market stalls at each item
		var stall := Node3D.new()
		var cols := [Color(0.9, 0.3, 0.25), Color(0.25, 0.55, 0.85), Color(0.95, 0.75, 0.2)]
		PropsScript.box(stall, Vector3(2.2, 0.8, 1.0), Color(0.5, 0.36, 0.22), Vector3(0, 0.4, 0), "wood")
		for dx in [-1.0, 1.0]:
			PropsScript.cyl(stall, 0.05, 0.05, 2.2, Color(0.4, 0.28, 0.18), Vector3(dx, 1.1, -0.4), "wood")
			PropsScript.cyl(stall, 0.05, 0.05, 2.2, Color(0.4, 0.28, 0.18), Vector3(dx, 1.1, 0.4), "wood")
		for k in 5:
			PropsScript.box(stall, Vector3(0.5, 0.05, 1.5), cols[k % 3] if k % 2 == 0 else Color(0.95, 0.95, 0.9), Vector3(-1.0 + k * 0.5, 2.15 - k * 0.0, 0), "cloth", Vector3(0.25, 0, 0))
		for k in 6:
			PropsScript.sphere(stall, 0.15, [Color(0.85, 0.35, 0.12), Color(0.9, 0.75, 0.15), Color(0.4, 0.2, 0.1)][k % 3], Vector3(-0.8 + k * 0.32, 0.9, 0.1), "", Vector3(1, 0.7, 1))
		_place(stall, Vector2(it.x + 3.6, it.y), 0.0, -PI / 2.0 if it.x < 5 else PI / 2.0)
		_blocked.append(Vector3(it.x + 3.6, it.y, 2.0))
	_scatter(14, 6.0, func(xz: Vector2):   # scrub outside the walls
		_place(PropsScript.acacia(_rng.randf_range(0.7, 1.0), int(xz.x * 7 + xz.y)), xz, 0.0, _rng.randf() * TAU), 4.0, 38.0)
	var board := Node3D.new()
	PropsScript.box(board, Vector3(1.1, 0.1, 0.44), Color(0.45, 0.30, 0.17), Vector3(0, 0.32, 0), "wood")
	for i in 6:
		for r in 2:
			PropsScript.sphere(board, 0.045, Color(0.14, 0.09, 0.06), Vector3(-0.42 + i * 0.168, 0.375, -0.1 + r * 0.2), "", Vector3(1, 0.4, 1))
	for dx in [-0.45, 0.45]:
		PropsScript.box(board, Vector3(0.1, 0.3, 0.3), Color(0.38, 0.26, 0.15), Vector3(dx, 0.15, 0), "wood")
	var gp: Vector2 = cfg["dest"] + Vector2(4.5, -3.0)
	_place(board, gp, 0.0, 0.4)
	game_spot = _make_interactable(gp, 2.8, false)
	game_spot.interacted.connect(func(_w): _launch_game())


func _wall_seg(a: Vector2, b: Vector2, col: Color) -> void:
	var seg := b - a
	var len := seg.length()
	var mid := (a + b) / 2.0
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.2, 6.0, len)
	var body := PropsScript.body_with_shape(shape, Vector3(0, 2.5, 0))
	PropsScript.box(body, Vector3(1.2, 5.0, len), col, Vector3(0, 2.3, 0), "")
	var n := int(len / 2.2)
	for i in n:
		PropsScript.box(body, Vector3(1.4, 0.7, 1.0), col.darkened(0.1), Vector3(0, 5.1, -len / 2.0 + (i + 0.5) * len / n), "mud")
	_place(body, mid, 0.0, atan2(seg.x, seg.y))


func _props_tigray() -> void:
	_scatter(18, 16.0, func(xz: Vector2):
		var big: float = absf(xz.x)
		if big < 22.0:
			return
		_place(_tower(_rng.randf_range(2.8, 5.6), _rng.randf_range(16.0, 38.0), int(xz.y)), xz)
		_blocked.append(Vector3(xz.x, xz.y, 8.0)), -150.0, -8.0)
	for i in 5:   # stone village at the start (generic; no sacred buildings are modeled)
		var hp := Vector2(-14 + i * 7.5, 18 + (i % 2) * 9)
		if absf(hp.x) < 4.0:
			hp.x += 6.0
		var h := _box_building(Vector3(5.0, 3.2, 5.0), Color(0.72, 0.58, 0.44), Color(0.3, 0.2, 0.14), "stone")
		_place(h, hp, 0.0, _rng.randf_range(-0.25, 0.25))
		_blocked.append(Vector3(hp.x, hp.y, 5.0))
	_scatter(14, 5.0, func(xz: Vector2):   # euphorbia candelabra trees
		var e := Node3D.new()
		PropsScript.cyl(e, 0.18, 0.25, 1.8, Color(0.30, 0.46, 0.25), Vector3(0, 0.9, 0), "bark")
		for k in 6:
			var a := k * TAU / 6.0
			PropsScript.cyl(e, 0.12, 0.16, 1.9, Color(0.32, 0.50, 0.27), Vector3(cos(a) * 0.45, 2.4, sin(a) * 0.45), "bark", Vector3(sin(a) * 0.5, 0, -cos(a) * 0.5))
		_place(e, xz, 0.0, _rng.randf() * TAU))
	_scatter(40, 3.0, func(xz: Vector2):
		_place(_stone_boulder(_rng.randf_range(0.4, 1.4), Color(0.62, 0.44, 0.32)), xz, 0.1))
	_grass_field(1800 if Game.quality > 0 else 700, Color(0.55, 0.50, 0.25), Color(0.75, 0.62, 0.30), 2.5)
	var dr := Node3D.new()   # kebero drum (barrel drum) on a low stand
	PropsScript.cyl(dr, 0.42, 0.34, 1.0, Color(0.42, 0.28, 0.17), Vector3(0, 0.65, 0), "wood", Vector3(0, 0, PI / 2.0))
	for sx in [-1.0, 1.0]:
		PropsScript.cyl(dr, 0.43 if sx > 0 else 0.35, 0.43 if sx > 0 else 0.35, 0.05, Color(0.85, 0.78, 0.6), Vector3(sx * 0.5, 0.65, 0), "cloth", Vector3(0, 0, PI / 2.0))
	PropsScript.box(dr, Vector3(0.1, 0.4, 0.7), Color(0.3, 0.2, 0.12), Vector3(-0.3, 0.2, 0), "wood")
	PropsScript.box(dr, Vector3(0.1, 0.4, 0.7), Color(0.3, 0.2, 0.12), Vector3(0.3, 0.2, 0), "wood")
	var gp: Vector2 = cfg["dest"] + Vector2(4.0, 2.0)
	_place(dr, gp, 0.0, 0.4)
	game_spot = _make_interactable(gp, 3.0, false)
	game_spot.interacted.connect(func(_w): _launch_game())


func _props_oromia() -> void:
	_grass_field(6500 if Game.quality > 0 else 2500, Color(0.42, 0.46, 0.20), Color(0.70, 0.62, 0.30), 2.0)
	_scatter(30, 3.5, func(xz: Vector2):   # giant lobelia
		var lo := Node3D.new()
		var h := _rng.randf_range(2.5, 5.0)
		PropsScript.cyl(lo, 0.12, 0.2, h, Color(0.50, 0.58, 0.40), Vector3(0, h / 2.0, 0), "bark")
		for k in 12:
			var a := k * TAU / 12.0
			PropsScript.cyl(lo, 0.0, 0.1, 1.1, Color(0.46, 0.60, 0.42), Vector3(cos(a) * 0.4, 0.9, sin(a) * 0.4), "", Vector3(sin(a) * 0.9, 0, -cos(a) * 0.9))
		for k in 10:
			PropsScript.cyl(lo, 0.0, 0.07, 0.5, Color(0.58, 0.68, 0.52), Vector3(0, h - 1.2 + k * 0.12, 0), "", Vector3(0, k, 0.6))
		_place(lo, xz, 0.0, _rng.randf() * TAU))
	_scatter(45, 3.0, func(xz: Vector2):   # heather shrubs
		var sh := Node3D.new()
		for k in 5:
			PropsScript.sphere(sh, _rng.randf_range(0.3, 0.55), Color(0.28, 0.32, 0.18).lerp(Color(0.5, 0.28, 0.2), _rng.randf() * 0.6), Vector3(_rng.randf_range(-0.5, 0.5), 0.3, _rng.randf_range(-0.5, 0.5)), "grass", Vector3(1, 0.7, 1))
		_place(sh, xz))
	_scatter(16, 6.0, func(xz: Vector2):   # gnarled highland trees
		_place(PropsScript.acacia(_rng.randf_range(0.8, 1.2), int(xz.x * 3 + xz.y)), xz, 0.0, _rng.randf() * TAU))
	_scatter(45, 3.0, func(xz: Vector2):
		_place(_stone_boulder(_rng.randf_range(0.4, 1.5), Color(0.45, 0.42, 0.40)), xz, 0.1))
	for hp in [Vector2(-12, 24), Vector2(13, 26)]:
		_place(PropsScript.tukul(2.4), hp, 0.0, _rng.randf_range(-0.3, 0.3))
		_blocked.append(Vector3(hp.x, hp.y, 6.0))
	# camp at the destination: fire pit, stools, coffee set (the Buna game)
	var gp: Vector2 = cfg["dest"] + Vector2(3.5, 1.5)
	var camp := Node3D.new()
	for i in 8:
		var a := i * TAU / 8.0
		PropsScript.sphere(camp, 0.17, Color(0.4, 0.38, 0.36), Vector3(cos(a) * 0.6, 0.1, sin(a) * 0.6), "stone")
	for i in 3:
		PropsScript.cyl(camp, 0.07, 0.07, 0.9, Color(0.3, 0.2, 0.12), Vector3(0, 0.2, 0), "wood", Vector3(0.8, i * 2.0, 0))
	var fire := PropsScript.sphere(camp, 0.25, Color(1.0, 0.5, 0.1), Vector3(0, 0.3, 0), "", Vector3(1, 1.4, 1))
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(1.0, 0.5, 0.1)
	fm.emission_enabled = true
	fm.emission = Color(1.0, 0.45, 0.1)
	fm.emission_energy_multiplier = 2.5
	fire.material_override = fm
	for i in 3:
		var a := i * TAU / 3.0 + 0.3
		PropsScript.cyl(camp, 0.26, 0.22, 0.32, Color(0.40, 0.27, 0.16), Vector3(cos(a) * 1.6, 0.16, sin(a) * 1.6), "wood")
	var jb := PropsScript.jebena_set()
	jb.position = Vector3(1.0, 0, 0)
	camp.add_child(jb)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.6, 0.3)
	light.light_energy = 1.6
	light.omni_range = 9.0
	light.position = Vector3(0, 1.2, 0)
	camp.add_child(light)
	_place(camp, gp)
	game_spot = _make_interactable(gp, 3.2, false)
	game_spot.interacted.connect(func(_w): _launch_game())
	for wp in cfg["wildlife"]:
		var an = AnimalScript.new()
		an.build("wolf" if wp.x < 0 else "nyala", int(wp.x))
		_place(an, wp, 0.0, _rng.randf() * TAU)
		an.set_meta("home", an.position)
		_wild.append(an)
		_make_photo_target(wp, 1.4, an)


func _make_photo_target(xz: Vector2, height: float, follow: Node3D = null) -> void:
	var n := Node3D.new()
	n.set_meta("photographed", false)
	if follow != null:
		n.set_meta("follow", follow)
	var m := PropsScript.sphere(n, 0.28, Color(1.0, 0.95, 0.5), Vector3.ZERO)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.95, 0.5)
	mat.no_depth_test = true
	m.material_override = mat
	PropsScript.cyl(n, 0.32, 0.32, 0.04, Color(1, 1, 1), Vector3(0, 0, 0), "", Vector3(PI / 2.0, 0, 0)).material_override = mat
	n.position = _v3(xz, height)
	add_child(n)
	photo_targets.append(n)


# ============================================================ items and people
func _make_interactable(xz: Vector2, radius: float, enabled: bool = true):
	var n = InteractableScript.new()
	n.position = _v3(xz)
	n.radius = radius
	n.enabled = enabled
	add_child(n)
	return n


func _item_visual(n: Node3D, kind: String, idx: int) -> void:
	match kind:

		
		"postcard":
			var card_cols := [Color(0.89, 0.61, 0.32), Color(0.39, 0.63, 0.69), Color(0.78, 0.42, 0.32), Color(0.79, 0.69, 0.42)]
			PropsScript.box(n, Vector3(0.68, 0.82, 0.08), Color(0.92, 0.86, 0.72), Vector3(0, 0.8, 0), "paper")
			PropsScript.box(n, Vector3(0.48, 0.36, 0.03), card_cols[idx % card_cols.size()], Vector3(0, 0.86, 0.06), "cloth")
			PropsScript.label(n, Game.t(cfg["districts"][idx]["name_key"]), Vector3(0, 1.42, 0), 16, Color.WHITE)
		"salt":
			for i in 3:
				PropsScript.box(n, Vector3(0.6, 0.22, 0.38), Color(0.95, 0.93, 0.88), Vector3(0.04 * i, 0.12 + i * 0.22, 0), "stone", Vector3(0, i * 0.5, 0))
		"market":
			var cols := [Color(0.85, 0.3, 0.2), Color(0.3, 0.55, 0.85), Color(0.95, 0.75, 0.2), Color(0.55, 0.75, 0.4)]
			PropsScript.sphere(n, 0.3, cols[idx % 4], Vector3(0, 0.3, 0), "cloth", Vector3(1, 0.9, 0.9))
			PropsScript.cyl(n, 0.1, 0.18, 0.18, cols[idx % 4].darkened(0.2), Vector3(0, 0.62, 0), "cloth")
		"jar":
			PropsScript.sphere(n, 0.3, Color(0.72, 0.38, 0.22), Vector3(0, 0.32, 0), "mud", Vector3(1, 1.1, 1))
			PropsScript.cyl(n, 0.12, 0.2, 0.2, Color(0.68, 0.34, 0.2), Vector3(0, 0.7, 0), "mud")
			PropsScript.cyl(n, 0.16, 0.12, 0.05, Color(0.62, 0.3, 0.18), Vector3(0, 0.82, 0), "mud")
		_:
			for i in 7:
				var a := i * TAU / 7.0
				PropsScript.sphere(n, 0.07, Color(0.85, 0.12, 0.1), Vector3(cos(a) * 0.25, 0.35 + (i % 3) * 0.12, sin(a) * 0.25), "", Vector3(1, 0.8, 1))
				PropsScript.cyl(n, 0.0, 0.07, 0.4, Color(0.3, 0.5, 0.2), Vector3(cos(a) * 0.15, 0.25, sin(a) * 0.15), "", Vector3(sin(a) * 0.6, 0, -cos(a) * 0.6))


func _build_items() -> void:
	var idx := 0
	for xz in cfg["items"]:
		var n = _make_interactable(xz, 2.4)
		_item_visual(n, cfg["item_kind"], idx)
		var glow := MeshInstance3D.new()
		var gm := CylinderMesh.new()
		gm.top_radius = 0.2
		gm.bottom_radius = 0.2
		gm.height = 5.0
		glow.mesh = gm
		var gmat := StandardMaterial3D.new()
		gmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		gmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		gmat.albedo_color = Color(1.0, 0.85, 0.35, 0.25)
		gmat.cull_mode = BaseMaterial3D.CULL_DISABLED
		glow.material_override = gmat
		glow.position.y = 2.5
		glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(glow)
		n.set_meta("home", n.position)
		n.interacted.connect(_on_item.bind(n))
		n.set_meta("district_index", idx)
		grass_nodes.append(n)
		_blocked.append(Vector3(xz.x, xz.y, 1.2))
		idx += 1


func _make_npc(xz: Vector2, speaker: String, c: Dictionary, rot_y: float):
	var n = _make_interactable(xz, 3.3)
	n.rotation.y = rot_y
	var rig = CharScript.new()
	n.add_child(rig)
	rig.build(c)
	n.set_meta("rig", rig)
	n.set_meta("speaker", speaker + ".name")
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.4
	cap.height = 1.7
	cs.shape = cap
	cs.position.y = 0.85
	sb.add_child(cs)
	n.add_child(sb)
	PropsScript.label(n, Game.t(speaker + ".name"), Vector3(0, 2.05, 0), 44, Color(1, 0.95, 0.8)).billboard = BaseMaterial3D.BILLBOARD_ENABLED
	npcs.append(n)
	return n


func _build_npcs() -> void:
	var g: Dictionary = cfg["guide"]
	guide = _make_npc(g["pos"], g["speaker"], g["cfg"], PI)
	guide.interacted.connect(_on_guide)
	for def in cfg["npcs"]:
		var n = _make_npc(def["pos"], def["speaker"], def["cfg"], 0.5)
		var line: String = def["line"]
		var spk: String = def["speaker"] + ".name"
		n.interacted.connect(func(_w): start_dialogue([[spk, line]]))
		if def["speaker"] == "shop":
			n.set_meta("shop", true)


func _build_player() -> void:
	player = PlayerScript.new()
	player.position = _v3(cfg["path"][0], 0.3)
	_checkpoint = player.position
	add_child(player)
	player.prompt_changed.connect(func(t): hud.set_prompt(t))
	player.stepped.connect(_on_step)
	player.photo_requested.connect(_on_photo)
	player.hint_requested.connect(_on_hint)
	player.shout_requested.connect(_on_shout)
	player.emote_started.connect(_on_emote)


# ============================================================ state
func _guide_name() -> String:
	return Game.t(cfg["guide"]["speaker"] + ".name")


func _refresh_state() -> void:
	var gt: Dictionary = cfg["guide_texts"]
	var total: int = grass_nodes.size()
	match Game.stage:
		Game.Stage.START:
			hud.set_objective(Game.tf("obj.r_talk", [_guide_name()]))
		Game.Stage.COLLECT:
			hud.set_objective(Game.tf("obj.%s.collect" % rid, [_collected, total]))
		Game.Stage.TRAVEL:
			hud.set_objective(Game.t("obj.%s.cross" % rid))
		Game.Stage.GOAT:
			if cfg["game"] == "photo":
				hud.set_objective(Game.tf("obj.%s.game" % rid, [_photos, photo_targets.size()]))
			else:
				hud.set_objective(Game.t("obj.%s.game" % rid))
		Game.Stage.PHOTO:
			hud.set_objective(Game.t("obj.r_photo"))
		_:
			hud.set_objective(Game.t("obj.done"))
	var pr := Game.t("ui.prompt")
	guide.prompt_text = pr % Game.tf("prompt.r_talk", [_guide_name()])
	for n in grass_nodes:
		n.prompt_text = pr % Game.t("prompt.item_" + cfg["item_kind"])
	for n in npcs:
		if n != guide:
			n.prompt_text = pr % Game.tf("prompt.r_talk", [Game.t(n.get_meta("speaker"))])
	if game_spot:
		game_spot.enabled = Game.stage == Game.Stage.GOAT and cfg["game"] != "photo"
		game_spot.prompt_text = pr % Game.t("prompt.game_" + String(cfg["game"]))


func _target_position() -> Variant:
	var d: Vector2 = cfg["dest"]
	match Game.stage:
		Game.Stage.START:
			return guide.global_position
		Game.Stage.COLLECT:
			var best = null
			var best_d := INF
			for g in grass_nodes:
				if g.enabled and g.visible:
					var dd: float = g.global_position.distance_to(player.global_position)
					if dd < best_d:
						best_d = dd
						best = g.global_position
			return best
		Game.Stage.TRAVEL, Game.Stage.PHOTO:
			return Vector3(d.x, 0, d.y)
		Game.Stage.GOAT:
			if cfg["game"] == "photo":
				for t in photo_targets:
					if not t.get_meta("photographed"):
						return t.global_position
			elif game_spot:
				return game_spot.global_position
			return Vector3(d.x, 0, d.y)
	return null


func _process(delta: float) -> void:
	if get_tree().paused:
		return
	delta = minf(delta, 0.05)
	_time += delta
	_check_hazard(delta)
	_shout_cd = maxf(0.0, _shout_cd - delta)
	hud.set_shout_cd(1.0 - _shout_cd / 3.0)
	var tgt = _target_position()
	if tgt == null or _in_dialogue or hud.end_visible():
		hud.set_nav(false)
	else:
		var to: Vector3 = tgt - player.global_position
		to.y = 0.0
		var ang := 0.0
		if to.length() > 0.5:
			var yaw: float = player.get_yaw()
			ang = -Vector3(-sin(yaw), 0.0, -cos(yaw)).signed_angle_to(to.normalized(), Vector3.UP)
		hud.set_nav(true, ang, " %d m" % int(to.length()))
	_update_quest(delta)
	for neck in _camels:
		neck.rotation.x = sin(_time * 0.8 + neck.get_instance_id() % 7) * 0.12
	for an in _wild:
		var home: Vector3 = an.get_meta("home")
		var ph := _time * 0.2 + float(an.get_instance_id() % 10)
		var np := Vector3(home.x + cos(ph) * 4.0, 0, home.z + sin(ph * 1.3) * 4.0)
		np.y = _gy(np.x, np.z)
		an.rotation.y = lerp_angle(an.rotation.y, atan2(np.x - an.position.x, np.z - an.position.z), 2.0 * delta)
		an.position = an.position.lerp(np, 0.4 * delta)
		an.speed = 1.0
	for t in photo_targets:
		var f = (t.get_meta("follow") if t.has_meta("follow") else null)
		if f != null:
			t.global_position = f.global_position + Vector3(0, 1.6, 0)
		t.rotation.y += delta * 2.0
	var near: bool = guide.global_position.distance_to(player.global_position) < 10.0
	guide.get_meta("rig").look_pos = (player.global_position + Vector3(0, 1.6, 0)) if near else null
	if _in_dialogue:
		var talking: bool = hud.is_typing()
		for n in npcs:
			n.get_meta("rig").talking = talking and n.get_meta("speaker") == _cur_speaker


func _update_quest(delta: float) -> void:
	var d: Vector2 = cfg["dest"]
	var pp := Vector2(player.global_position.x, player.global_position.z)
	if Game.stage == Game.Stage.COLLECT and cfg.has("time_limit"):
		_timer -= delta
		hud.set_status(Game.tf("status.time", [maxi(0, int(_timer))]))
		if _timer <= 0.0:
			_timer = cfg["time_limit"]
			_collected = 0
			for g in grass_nodes:
				g.visible = true
				g.enabled = true
			hud.toast(Game.t("toast.time_up"), 4.0)
			Sfx.play("fail", -6.0)
			Game.notify_progress()
	elif cfg.has("time_limit"):
		hud.set_status("")
	if Game.stage >= Game.Stage.COLLECT and Game.stage <= Game.Stage.TRAVEL and not _bridge_hint and not _in_dialogue and pp.distance_to(_bridge_mid) < 20.0:
		_bridge_hint = true
		hud.subtitle(_guide_name(), Game.t(cfg["guide_texts"]["bridge"]), 7.0)
	if Game.stage == Game.Stage.TRAVEL and not _in_dialogue:
		if pp.distance_to(d) < 9.0:
			Game.set_stage(Game.Stage.GOAT)
			var lines := []
			for k in cfg["guide_texts"]["game_intro"]:
				lines.append([cfg["guide"]["speaker"] + ".name", k])
			start_dialogue(lines)


# ============================================================ interactions
func _on_guide(_who) -> void:
	var sp: String = cfg["guide"]["speaker"] + ".name"
	var gt: Dictionary = cfg["guide_texts"]
	match Game.stage:
		Game.Stage.START:
			var lines := []
			if Game.completed_regions.has(rid) and gt.has("revisit"):
				lines.append([sp, gt["revisit"]])
			else:
				for k in gt["intro"]:
					lines.append([sp, k])
			start_dialogue(lines, func():
				Game.add_passport_stamp("hello")
				Game.set_stage(Game.Stage.COLLECT)
				if cfg.has("time_limit"):
					_timer = cfg["time_limit"]
				if rid == "oromia" and not _raids_started:
					_raids_started = true
					raid.begin_story())
		Game.Stage.COLLECT:
			start_dialogue([[sp, "region.collect_reminder", [_collected, grass_nodes.size()]]])
		Game.Stage.TRAVEL:
			start_dialogue([[sp, "region.travel_reminder"]])
		Game.Stage.GOAT:
			start_dialogue([[sp, "region.game_reminder"]])
		_:
			start_dialogue([[sp, "region.chat"]])

func _on_item(_who, n) -> void:
	if not n.enabled:
		return
	n.enabled = false
	n.visible = false
	_collected += 1
	Sfx.play("pickup")
	if rid == "addis_ababa":
		var district_index: int = int(n.get_meta("district_index", -1))
		if district_index >= 0 and district_index < cfg["districts"].size():
			Game.add_passport_stamp(String(cfg["districts"][district_index]["stamp"]))
	hud.toast(Game.tf("toast.item", [Game.t("item." + cfg["item_kind"]), _collected, grass_nodes.size()]))
	if _collected >= grass_nodes.size():
		raid.stop()
		if rid != "addis_ababa":
			Game.add_passport_stamp("good_neighbor")
		var sp: String = cfg["guide"]["speaker"] + ".name"
		var lines := []
		for k in cfg["guide_texts"]["collected"]:
			lines.append([sp, k])
		Game.set_stage(Game.Stage.TRAVEL)
		start_dialogue(lines)
	else:
		Game.notify_progress()

func _launch_game() -> void:
	if _in_dialogue or _game_started:
		return
	var g: String = cfg["game"]
	if g == "photo":
		return
	_game_started = true
	var ov: Control
	match g:
		"gebeta":
			ov = GebetaScript.new()
			ov.setup(Game.t("shop.name"))
		"rhythm":
			ov = RhythmScript.new()
			ov.setup(String(cfg.get("rhythm_kind", "kebero")))
			guide.get_meta("rig").emote = "dance"
		_:
			ov = BunaScript.new()
			ov.setup()
	hud.add_child(ov)
	player.input_enabled = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	ov.finished.connect(func(res):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		player.input_enabled = true
		guide.get_meta("rig").emote = ""
		_game_started = false
		_game_finished(res))


func _game_finished(res: Dictionary) -> void:
	var ok: bool = res.get("won", res.get("completed", false))
	if cfg["game"] == "gebeta" and not ok:
		hud.toast(Game.t("toast.try_again"), 3.0)
		return
	if cfg["game"] != "gebeta" and not res.get("completed", false):
		hud.toast(Game.t("toast.try_again"), 3.0)
		return
	var stars: int = int(res.get("stars", 3))
	hud.toast(Game.tf("toast.game_stars", [stars]), 3.5)
	Sfx.play("success")
	var sp: String = cfg["guide"]["speaker"] + ".name"
	var lines := []
	for k in cfg["guide_texts"]["game_done"]:
		lines.append([sp, k])
	Game.set_stage(Game.Stage.PHOTO)
	start_dialogue(lines)


func _on_photo() -> void:
	if _taking_photo or _in_dialogue:
		return
	_taking_photo = true
	Sfx.play("shutter")
	hud.visible = false
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	hud.visible = true
	hud.flash()
	Game.photos += 1
	var photo_saved := false
	var base_stem := "abay_%s_%s_%03d" % [rid, Time.get_datetime_string_from_system().replace(":", "-"), Game.photos]
	var file_stem := base_stem
	var suffix := 1
	while FileAccess.file_exists("user://memories/%s.png" % file_stem):
		file_stem = "%s_%02d" % [base_stem, suffix]
		suffix += 1
	if img != null and not img.is_empty():
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://memories"))
		var image_path := "user://memories/%s.png" % file_stem
		if img.save_png(image_path) == OK:
			Game.add_passport_stamp("memory_maker")
			var postcard := {"game": "Abay: The Living Journey", "title": "Abay Memory", "region": rid, "moment": Game.objective_text(), "captured_at": Time.get_datetime_string_from_system(), "image": "%s.png" % file_stem, "passport_stamps": Game.passport_stamps}
			var record := FileAccess.open("user://memories/%s.json" % file_stem, FileAccess.WRITE)
			if record != null:
				record.store_string(JSON.stringify(postcard, "\t"))
			photo_saved = true
	if photo_saved:
		hud.toast(Game.tf("toast.photo", [Game.photos]))
	else:
		hud.toast(Game.t("toast.photo_failed"))
	var cam: Camera3D = player.get_camera()
	var fwd := -cam.global_transform.basis.z
	var hit := 0
	for t in photo_targets:
		if t.get_meta("photographed"):
			continue
		var to: Vector3 = t.global_position - cam.global_position
		if to.length() < 48.0 and fwd.angle_to(to) < 0.55:
			t.set_meta("photographed", true)
			t.visible = false
			hit += 1
	if hit > 0:
		Game.add_passport_stamp("viewpoint")
		_photos += hit
		hud.toast(Game.tf("toast.photo_target", [_photos, photo_targets.size()]), 3.0)
		Sfx.play("success", -6.0)
	else:
		hud.toast(Game.tf("toast.photo", [Game.photos]))
	_taking_photo = false
	if cfg["game"] == "photo" and Game.stage == Game.Stage.GOAT and _photos >= photo_targets.size():
		_game_finished({"completed": true, "stars": 3})
		return
	var d: Vector2 = cfg["dest"]
	if Game.stage == Game.Stage.PHOTO and Vector2(player.global_position.x - d.x, player.global_position.z - d.y).length() < 14.0:
		await get_tree().create_timer(1.2).timeout
		var sp: String = cfg["guide"]["speaker"] + ".name"
		var lines := []
		for k in cfg["guide_texts"]["final"]:
			lines.append([sp, k])
		start_dialogue(lines, _finish)
	else:
		Game.notify_progress()

func _finish() -> void:
	Game.mark_region_completed(rid)
	Game.set_stage(Game.Stage.DONE)
	player.input_enabled = false
	hud.set_end(Game.t("end.title"), Game.t("end.%s.body" % rid), false)
	hud.show_end(true)
	Sfx.play("success")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _on_emote(_kind: String) -> void:
	if is_instance_valid(guide) and guide.global_position.distance_to(player.global_position) <= 14.0:
		Game.add_passport_stamp("dance_break")

func _on_hint() -> void:
	if hud.end_visible():
		return
	_hint_count += 1
	var hint_key := "claude.r_hint_%d" % clampi(Game.stage, 0, 5)
	if _time - _last_hint_time < 14.0 or _hint_count % 3 == 0:
		var joke_keys := ["buddy.city_joke_1", "buddy.city_joke_2", "buddy.city_joke_3"]
		hint_key = joke_keys[(_hint_count / 3) % joke_keys.size()]
	_last_hint_time = _time
	hud.phone_message(Game.t(hint_key), 8.0)
	Sfx.play("phone_ping", -4.0)


func _on_shout() -> void:
	if _shout_cd > 0.0:
		return
	_shout_cd = 3.0
	Sfx.play("shout")
	raid.shout(player.global_position, 8.0)


func _on_step() -> void:
	var p: Vector3 = player.global_position
	Sfx.step("dirt" if terrain.dist_main(p.x, p.z) < 2.0 or rid == "afar" or rid == "harari" else "grass")


# ============================================================ dialogue (typewriter + voice)
func start_dialogue(lines: Array, done: Callable = Callable()) -> void:
	_lines = lines
	_line_i = 0
	_line_done = done
	_in_dialogue = true
	player.input_enabled = false
	Sfx.set_ducked(true)
	_show_line()


func _show_line() -> void:
	var line: Array = _lines[_line_i]
	_cur_speaker = line[0]
	var text := Game.t(line[1])
	if line.size() > 2:
		text = text % line[2]
	_cur_text = text
	hud.show_dialogue(Game.t(line[0]), text)
	Sfx.stop_voice()
	_voice_file = Sfx.play_voice(Game.language, line[1])


func _on_typed(i: int) -> void:
	if _voice_file or i % 2 != 0 or i >= _cur_text.length():
		return
	if _cur_text[i] != " ":
		Sfx.blip(_cur_speaker)


func _advance() -> void:
	if hud.is_typing():
		hud.finish_typing()
		return
	_line_i += 1
	if _line_i >= _lines.size():
		_end_dialogue()
	else:
		_show_line()


func _end_dialogue() -> void:
	_in_dialogue = false
	hud.hide_dialogue()
	Sfx.stop_voice()
	Sfx.set_ducked(false)
	for n in npcs:
		n.get_meta("rig").talking = false
	var cb := _line_done
	_line_done = Callable()
	if cb.is_valid():
		cb.call()
	await get_tree().process_frame
	if not _in_dialogue and not hud.end_visible() and not get_tree().paused:
		player.input_enabled = true


func _unhandled_input(event: InputEvent) -> void:
	if hud.end_visible():
		return
	if hud.passport_visible():
		if event.is_action_pressed("passport") or event.is_action_pressed("pause"):
			_close_passport()
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("passport"):
		if not _in_dialogue and not get_tree().paused:
			hud.set_passport_visible(true)
			get_tree().paused = true
			player.input_enabled = false
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("pause"):
		_toggle_pause()
		get_viewport().set_input_as_handled()
		return
	if get_tree().paused:
		return
	if _in_dialogue:
		var clicked: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
		if event.is_action_pressed("interact") or event.is_action_pressed("ui_accept") or clicked:
			_advance()
			get_viewport().set_input_as_handled()


func _close_passport() -> void:
	get_tree().paused = false
	hud.set_passport_visible(false)
	if not _in_dialogue and not hud.end_visible():
		player.input_enabled = true
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _toggle_pause() -> void:
	var now := not get_tree().paused
	get_tree().paused = now
	hud.show_pause(now)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if now else Input.MOUSE_MODE_CAPTURED
	if not now and not _in_dialogue:
		player.input_enabled = true


func _on_text_size() -> void:
	Game.set_text_scale(Game.TEXT_SCALE_NORMAL if Game.text_scale > 1.1 else Game.TEXT_SCALE_LARGE)
	hud.update_text_button()


func _go_menu() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")


func _play_again() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()
