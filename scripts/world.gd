extends Node3D
## Phase 3 world: "Evening Coffee at Wanza Hill" (FICTIONAL village, Amhara-highlands inspired).
## Quest: grass for Hana -> walk with Hana (Old Wanza, stream, fork, Shepherd's Rest) -> herd Biniam's goat
## -> gorge viewpoint -> group photo. Plus: football, selfies, Claude phone hints, signal bars, emotes.

const TerrainScript = preload("res://scripts/terrain.gd")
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
const BRIDGE_X := -4.0

# Dialogue lines: [speaker_key, text_key, optional format args]
const HANA_INTRO := [["hana.name", "hana.intro_1"], ["hana.name", "hana.intro_2"], ["hana.name", "hana.intro_3"], ["hana.name", "hana.intro_4"]]
const HANA_RETURN := [["hana.name", "hana.return_1"], ["hana.name", "hana.return_2"], ["hana.name", "hana.return_3"]]
const ALMAZ_CHAT := [["almaz.name", "almaz.1"], ["almaz.name", "almaz.2"], ["almaz.name", "almaz.3"]]
const GOAT_INTRO := [["biniam.name", "biniam.1"], ["biniam.name", "biniam.2"], ["hana.name", "hana.goat_1"], ["biniam.name", "biniam.3"]]
const GOAT_DONE := [["biniam.name", "biniam.done_1"], ["biniam.name", "biniam.done_2"], ["hana.name", "hana.done_goat"]]
const VIEW_STORY := [["narrator.name", "view.1"], ["narrator.name", "view.2"], ["hana.name", "hana.view_1"], ["hana.name", "hana.view_2"], ["narrator.name", "view.3"]]
const REST_STORY := [["hana.name", "hana.rest_1"], ["hana.name", "hana.rest_2"], ["hana.name", "hana.rest_3"]]
const LEAN_STORY := [["narrator.name", "lean.1"], ["narrator.name", "lean.2"]]

const PATH_POINTS := [
	Vector2(0, 44), Vector2(0, 14), Vector2(-5, -20), Vector2(-12, -52), Vector2(-10, -85),
	Vector2(-4, -112), Vector2(6, -140), Vector2(10, -165), Vector2(4, -195), Vector2(2, -215),
	Vector2(-2, -238), Vector2(0, -250),
]
const SIDE_PATH := [Vector2(10, -165), Vector2(-12, -160), Vector2(-26, -168)]
const GRASS_XZ := [Vector2(18, 10), Vector2(-20, 2), Vector2(14, -14)]
const LANDMARKS := [
	{"pos": Vector2(-14, -52), "radius": 14.0, "comment": "hana.lm_tree"},
	{"pos": Vector2(-4, -108), "radius": 12.0, "comment": "hana.lm_stream"},
	{"pos": Vector2(10, -162), "radius": 11.0, "comment": "hana.lm_fork"},
	{"pos": Vector2(8, -203), "radius": 11.0, "comment": ""},   # Shepherd's Rest -> goat quest
]
const VIEWPOINT := Vector2(0, -253)
const PEN_CENTER := Vector2(16, -203)
const TOWER_XZ := Vector2(-46, -62)
const BALL_START := Vector2(-11, 39)
const GOAL_XZ := Vector2(-23, 39)

var terrain
var player
var hana
var almaz
var biniam
var look_spot
var rest_spot
var lean_spot
var hud
var goat
var ball
var grass_nodes: Array = []

var _rng := RandomNumberGenerator.new()
var _time := 0.0
var _sheep: Array = []
var _tower_light
var _hana_following := false
var _follow_dir := Vector3(0, 0, -1)
var _hana_speed := 0.0
var _in_dialogue := false
var _lines: Array = []
var _line_i := 0
var _line_done := Callable()
var _cur_speaker := ""
var _cur_text := ""
var _voice_file := false
var _blocked_solid: Array = []   # Vector3(x, z, radius): no trees/boulders
var _blocked_all: Array = []     # Vector3(x, z, radius): nothing at all
var _hint_n := 0
var _hint_time := -100.0
var _bars := -1
var _react_cool := 0.0
var _taking_photo := false
var _ball_reset_t := -1.0
var _last_goal_t := -10.0
var _first_goal := true
var _goat_intro_started := false
var _grass_mat: ShaderMaterial
var fx
var raid
var shop_spot
var _beans: Array = []
var _shout_cd := 0.0
var _kick_cd := 0.0
var _raids_started := false
var _sack_nodes: Array = []
var gebeta_spot
var eskista_spot
var _checkpoint := Vector3(0, 1, 40)
var _cp_t := 0.0
var _respawn_cool := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = false
	Game.reset()
	_rng.seed = 20260

	terrain = TerrainScript.new()
	terrain.path_points = PATH_POINTS
	terrain.side_points = SIDE_PATH

	_build_environment()
	_build_terrain()
	_build_water()
	_build_village()
	_build_football()
	_build_infrastructure()
	_build_old_wanza()
	_build_fork_terraces_leanto()
	_build_shepherds_rest()
	_build_viewpoint()
	_build_vegetation()
	_build_grass_pickups()
	_build_npcs()
	_build_player()
	fx = FxScript.new()
	add_child(fx)
	fx.setup(player, Callable(self, "_gy"), Game.quality)
	hud = HudScript.new()
	add_child(hud)
	hud.resume_pressed.connect(_toggle_pause)
	hud.menu_pressed.connect(_go_menu)
	hud.again_pressed.connect(_play_again)
	hud.text_size_pressed.connect(_on_text_size_pressed)
	hud.typed.connect(_on_typed)
	hud.shop_buy.connect(_buy)
	hud.shop_closed.connect(_close_shop)
	hud.guard_pressed.connect(_start_guard_again)
	hud.passport_closed.connect(_close_passport)
	raid = RaidScript.new()
	add_child(raid)
	raid.setup(self)
	raid.victory.connect(_on_guard_victory)
	raid.defeat.connect(_on_guard_defeat)
	raid.status_changed.connect(func(t): hud.set_status(t))
	player.shout_requested.connect(_on_shout)
	player.kick_requested.connect(_on_kick)
	_build_beans()
	hud.set_beans(Game.beans)
	Game.stage_changed.connect(_refresh_state)
	Game.passport_changed.connect(func():
		if hud.passport_visible():
			hud.refresh_passport())
	_refresh_state()
	hud.set_help(Game.t("ui.controls_help"))
	hud.toast(Game.t("toast.place"))
	Sfx.start_world_audio()
	if Game.mode == "guard":
		_start_guard_mode()
	get_tree().create_timer(2.5).timeout.connect(func():
		hud.phone_message(Game.t("claude.welcome"), 9.0)
		Sfx.play("phone_ping", -4.0))


func _gy(x: float, z: float) -> float:
	return terrain.h(x, z)


func _v3(v: Vector2, y_off: float = 0.0) -> Vector3:
	return Vector3(v.x, _gy(v.x, v.y) + y_off, v.y)


# =====================================================================
# Environment, terrain, water
# =====================================================================
func _build_environment() -> void:
	var guard := Game.mode == "guard"
	EnvUtil.build(self, {
		"top": Color(0.16, 0.30, 0.62) if not guard else Color(0.10, 0.12, 0.30),
		"horizon": Color(0.93, 0.72, 0.52) if not guard else Color(0.95, 0.45, 0.28),
		"ground": Color(0.85, 0.66, 0.50), "cloud": 0.5,
		"sun_color": Color(1.0, 0.82, 0.58) if not guard else Color(1.0, 0.6, 0.4),
		"ambient": Color(0.52, 0.60, 0.78) if not guard else Color(0.40, 0.42, 0.65), "ambient_energy": 0.95,
		"fog": Color(0.86, 0.74, 0.64) if not guard else Color(0.62, 0.42, 0.42), "fog_density": 0.0011,
		"sun_rot": Vector3(-27, -38, 0) if not guard else Vector3(-12, -38, 0),
		"sun_light": Color(1.0, 0.80, 0.58) if not guard else Color(1.0, 0.58, 0.38), "sun_energy": 1.1})


func _build_terrain() -> void:
	var mesh: ArrayMesh = terrain.build_mesh()
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.albedo_texture = PropsScript.texture("grass")
	if PropsScript.normal_texture("grass") != null:
		m.normal_enabled = true
		m.normal_texture = PropsScript.normal_texture("grass")
		m.normal_scale = 0.7
	m.roughness = 1.0
	mi.material_override = m
	add_child(mi)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = mesh.create_trimesh_shape()
	body.add_child(cs)
	add_child(body)
	# invisible walls keep the player on the playable plateau (never in the gorge)
	_wall(Vector3(150, 10, 1), Vector3(0, 3, -266.8))
	_wall(Vector3(150, 10, 1), Vector3(0, 3, 56))
	_wall(Vector3(1, 10, 330), Vector3(71, 3, -105))
	_wall(Vector3(1, 10, 330), Vector3(-71, 3, -105))


func _wall(size: Vector3, pos: Vector3) -> void:
	var b := StaticBody3D.new()
	b.position = pos
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	b.add_child(cs)
	add_child(b)


func _build_water() -> void:
	var pts := []
	var x := -70.0
	while x <= 70.0:
		var zs: float = terrain.stream_z(x)
		pts.append(Vector3(x, terrain.h(x, zs + 5.0) - 0.55, zs))
		x += 2.0
	EnvUtil.ribbon(self, pts, 2.9, EnvUtil.water_material(Color(0.34, 0.56, 0.56, 0.8), Color(0.10, 0.28, 0.32, 0.95)))
	var rp := []
	var z := -290.0
	while z >= -700.0:
		rp.append(Vector3(terrain.river_x(z), -83.0, z))
		z -= 8.0
	EnvUtil.ribbon(self, rp, 14.0, EnvUtil.water_material(Color(0.36, 0.52, 0.50, 0.9), Color(0.12, 0.26, 0.28, 0.98), 0.0, 0.25, 0.4))
	# the stream murmurs where it crosses the path; the bridge is the only safe way over
	var bz: float = terrain.stream_z(BRIDGE_X)
	var snd := Node3D.new()
	snd.position = Vector3(BRIDGE_X, terrain.h(BRIDGE_X, bz + 5.0) - 0.5, bz)
	add_child(snd)
	Sfx.make_loop_3d("stream", snd, 2.0, 70.0)
	var by: float = terrain.h(BRIDGE_X, bz + 5.0) + 0.04
	EnvUtil.deck(self, Vector2(BRIDGE_X, bz - 4.3), Vector2(BRIDGE_X, bz + 4.3), by, "bridge", 3.4)


# =====================================================================
# Place helpers
# =====================================================================
func _place(node: Node3D, xz: Vector2, y_off: float = 0.0, rot_y: float = 0.0) -> Node3D:
	node.position = _v3(xz, y_off)
	node.rotation.y = rot_y
	add_child(node)
	return node


func _block(xz: Vector2, r: float, all: bool = false) -> void:
	_blocked_solid.append(Vector3(xz.x, xz.y, r))
	if all:
		_blocked_all.append(Vector3(xz.x, xz.y, r))


func _make_interactable(xz: Vector2, radius: float, enabled: bool = true):
	var n = InteractableScript.new()
	n.position = _v3(xz)
	n.radius = radius
	n.enabled = enabled
	add_child(n)
	return n


# =====================================================================
# Village, football, infrastructure (the modern touches)
# =====================================================================
func _build_village() -> void:
	var houses := [[Vector2(-9, 30), 2.6], [Vector2(10, 33), 2.4], [Vector2(-13, 21), 2.2], [Vector2(11, 22), 2.8]]
	for h in houses:
		_place(PropsScript.tukul(h[1]), h[0], 0.0, _rng.randf_range(-0.4, 0.4))
		_block(h[0], h[1] + 3.0, true)
	# a modern corrugated-iron house with a solar panel and TV dish
	_place(PropsScript.tin_house(5.0, 3.6), Vector2(-9, 10), 0.0, 0.15)
	_block(Vector2(-9, 10), 5.0, true)
	# roadside kiosk + motorbike
	_place(PropsScript.kiosk(), Vector2(6, 38), 0.0, -PI / 2.0)
	_block(Vector2(6, 38), 4.0, true)
	shop_spot = _make_interactable(Vector2(4.0, 38), 2.8)
	shop_spot.interacted.connect(func(_w): _open_shop())
	_place(PropsScript.motorbike(), Vector2(8.5, 33.5), 0.0, 0.5)
	_block(Vector2(8.5, 33.5), 2.0, true)
	# woven stick fences around two compounds
	var f1 := PropsScript.fence_ring(6.8, 46, PI / 2.0 - 0.4, PI / 2.0 + 0.4)
	_place(f1, Vector2(11, 22))
	var f2 := PropsScript.fence_ring(5.6, 40, PI / 2.0 - 0.4, PI / 2.0 + 0.4)
	_place(f2, Vector2(-9, 30))
	# stools
	for i in 3:
		var a := i * TAU / 3.0 + 0.4
		var stool := Node3D.new()
		PropsScript.cyl(stool, 0.26, 0.22, 0.32, Color(0.40, 0.27, 0.16), Vector3(0, 0.16, 0), "wood")
		_place(stool, Vector2(5.5 + cos(a) * 1.1, 28 + sin(a) * 1.1))
	_block(Vector2(5.5, 28), 2.5, true)
	_place(PropsScript.jebena_set(), Vector2(5.5, 28))
	var board := Node3D.new()
	PropsScript.box(board, Vector3(1.1, 0.1, 0.44), Color(0.45, 0.30, 0.17), Vector3(0, 0.32, 0), "wood")
	for i in 6:
		for r in 2:
			PropsScript.sphere(board, 0.045, Color(0.14, 0.09, 0.06), Vector3(-0.42 + i * 0.168, 0.375, -0.1 + r * 0.2), "", Vector3(1, 0.4, 1))
	for dx in [-0.45, 0.45]:
		PropsScript.box(board, Vector3(0.1, 0.3, 0.3), Color(0.38, 0.26, 0.15), Vector3(dx, 0.15, 0), "wood")
	_place(board, Vector2(7.6, 31.0), 0.0, 0.4)
	gebeta_spot = _make_interactable(Vector2(7.6, 31.0), 2.6)
	gebeta_spot.interacted.connect(func(_w): _open_gebeta())
	_block(Vector2(0, 28), 4.0)


func _build_football() -> void:
	var goal := PropsScript.goalpost()
	_place(goal, GOAL_XZ, 0.0, 0.0)
	_block(GOAL_XZ, 5.0, true)
	var area := Area3D.new()
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(1.6, 2.0, 3.8)
	cs.shape = sh
	area.add_child(cs)
	area.position = _v3(GOAL_XZ + Vector2(-0.6, 0), 1.0)
	add_child(area)
	area.body_entered.connect(_on_goal_body)

	ball = RigidBody3D.new()
	ball.add_to_group("ball")
	ball.mass = 0.43
	ball.continuous_cd = true
	ball.contact_monitor = true
	ball.max_contacts_reported = 4
	ball.linear_damp = 0.45
	ball.angular_damp = 0.7
	var pm := PhysicsMaterial.new()
	pm.bounce = 0.55
	pm.friction = 0.7
	ball.physics_material_override = pm
	var bcs := CollisionShape3D.new()
	var bsh := SphereShape3D.new()
	bsh.radius = 0.22
	bcs.shape = bsh
	ball.add_child(bcs)
	PropsScript.sphere(ball, 0.22, Color(0.96, 0.96, 0.94), Vector3.ZERO)
	for k in 6:
		var a := k * TAU / 6.0
		PropsScript.sphere(ball, 0.07, Color(0.08, 0.08, 0.1), Vector3(cos(a), (k % 2) * 0.8 - 0.4, sin(a)).normalized() * 0.2)
	ball.position = _v3(BALL_START, 0.5)
	add_child(ball)
	ball.body_entered.connect(_on_ball_hit)


func _on_ball_hit(body: Node) -> void:
	if body == player and ball.linear_velocity.length() > 1.0:
		Sfx.play("kick", -4.0, randf_range(0.9, 1.1))


func _on_goal_body(body: Node) -> void:
	if not body.is_in_group("ball") or _time - _last_goal_t < 3.0:
		return
	_last_goal_t = _time
	Game.goals += 1
	Game.add_passport_stamp("football_legend")
	hud.toast(Game.tf("toast.goal", [Game.goals]), 3.0)
	Sfx.play("cheer")
	if _first_goal:
		_first_goal = false
		hud.phone_message(Game.t("claude.goal"), 5.0)
		if hana.global_position.distance_to(player.global_position) < 15.0:
			hud.subtitle(Game.t("hana.name"), Game.t("hana.react_goal"), 5.0)
	_ball_reset_t = 4.0


func _build_infrastructure() -> void:
	# power poles along the first part of the path: electricity has reached the village, but not the gorge
	var poles := []
	for z in [40.0, 8.0, -28.0, -64.0, -98.0]:
		var p := PropsScript.power_pole(7.0)
		_place(p, Vector2(-4.8, z))
		poles.append(p)
	for i in poles.size() - 1:
		for dx in [-0.65, 0.0, 0.65]:
			var a: Vector3 = poles[i].global_position + Vector3(dx, 6.65, 0)
			var b: Vector3 = poles[i + 1].global_position + Vector3(dx, 6.65, 0)
			PropsScript.wire(self, a, b)
	var tower := PropsScript.signal_tower(26.0)
	_place(tower, TOWER_XZ)
	_tower_light = tower.get_node("BlinkLight")
	_block(TOWER_XZ, 6.0, true)


# =====================================================================
# Landmarks along the route
# =====================================================================
func _build_old_wanza() -> void:
	var t := PropsScript.acacia(3.0, 4242)
	_place(t, Vector2(-18, -52))
	_block(Vector2(-18, -52), 9.0, true)
	var mat := Node3D.new()
	PropsScript.cyl(mat, 1.7, 1.7, 0.05, Color(0.78, 0.35, 0.2), Vector3(0, 0.03, 0), "cloth")
	PropsScript.cyl(mat, 1.2, 1.2, 0.06, Color(0.95, 0.85, 0.4), Vector3(0, 0.035, 0), "cloth")
	_place(mat, Vector2(-14.0, -50.0))
	eskista_spot = _make_interactable(Vector2(-14.0, -50.0), 3.0, false)
	eskista_spot.interacted.connect(func(_w): _open_eskista())
	for i in 6:
		var a := 0.5 + i * 0.85
		var s := PropsScript.boulder(_rng, 0.5)
		s.scale = Vector3(1.0, 0.55, 0.7)
		_place(s, Vector2(-18 + cos(a) * 4.0, -52 + sin(a) * 4.0), 0.1, a)


func _build_fork_terraces_leanto() -> void:
	var sp := PropsScript.signpost(Game.t("sign.terraces"), Game.t("sign.gorge"))
	_place(sp, Vector2(7, -160))
	_block(Vector2(7, -160), 1.5, true)
	# farmer's lean-to at the end of the side trail (invented environmental storytelling)
	var lp := Vector2(-28, -171)
	var lean := Node3D.new()
	for dx in [-1.3, 1.3]:
		PropsScript.box(lean, Vector3(0.15, 2.0, 0.15), Color(0.40, 0.28, 0.18), Vector3(dx, 1.0, 0), "wood")
	PropsScript.box(lean, Vector3(3.2, 0.12, 2.4), Color(0.72, 0.60, 0.32), Vector3(0, 2.0, 0), "thatch", Vector3(0.15, 0, 0))
	PropsScript.box(lean, Vector3(2.8, 1.6, 0.12), Color(0.62, 0.45, 0.32), Vector3(0, 0.8, -1.0), "mud")
	PropsScript.cyl(lean, 0.12, 0.2, 0.45, Color(0.45, 0.3, 0.2), Vector3(0.7, 0.23, -0.5), "mud")
	PropsScript.box(lean, Vector3(0.06, 1.3, 0.06), Color(0.40, 0.28, 0.18), Vector3(-0.6, 0.65, -0.85), "wood", Vector3(-0.2, 0, 0))
	_place(lean, lp)
	_block(lp, 4.0, true)
	lean_spot = _make_interactable(lp + Vector2(0, 1.0), 3.4, false)
	lean_spot.interacted.connect(func(_w): start_dialogue(LEAN_STORY))


func _build_shepherds_rest() -> void:
	_place(PropsScript.tukul(1.9), Vector2(21, -211))
	_block(Vector2(21, -211), 5.5, true)
	var bench := Node3D.new()
	PropsScript.box(bench, Vector3(2.4, 0.15, 0.7), Color(0.52, 0.40, 0.28), Vector3(0, 0.42, 0), "wood")
	for dx in [-0.9, 0.9]:
		PropsScript.box(bench, Vector3(0.15, 0.4, 0.55), Color(0.45, 0.34, 0.24), Vector3(dx, 0.2, 0), "wood")
	_place(bench, Vector2(9, -205), 0.0, PI / 2.0)
	_block(Vector2(9, -205), 2.0, true)
	for i in 12:  # low stone pen (visual; the goat counts as "in" when inside the ring)
		if i == 3:
			continue
		var a := i * TAU / 12.0
		var s := PropsScript.boulder(_rng, 0.55)
		s.scale = Vector3(1.4, 0.7, 0.8)
		_place(s, PEN_CENTER + Vector2(cos(a), sin(a)) * 4.6, 0.15, -a + PI / 2.0)
	_block(PEN_CENTER, 8.0, true)
	for i in 3:  # a few sheep in the pen
		var sheep := AnimalScript.new()
		sheep.build("sheep", 20 + i)
		_place(sheep, PEN_CENTER + Vector2(_rng.randf_range(-2.2, 2.2), _rng.randf_range(-2.2, 2.2)), 0.0, _rng.randf() * TAU)
		_sheep.append(sheep)
	# Boss the goat (herding AI)
	goat = AnimalScript.new()
	goat.build("goat", 5)
	goat.height_fn = Callable(self, "_gy")
	goat.pen_center = Vector3(PEN_CENTER.x, 0.0, PEN_CENTER.y)
	goat.pen_radius = 3.4
	goat.bounds = Rect2(10, -236, 56, 56)
	_place(goat, Vector2(44, -212), 0.0, PI)
	goat.penned.connect(_on_goat_penned)
	_blocked_solid.append(Vector3(38, -208, 34))  # keep the goat meadow free of trees and rocks
	rest_spot = _make_interactable(Vector2(9, -205), 3.4, false)
	rest_spot.interacted.connect(func(_w): start_dialogue(REST_STORY))


func _build_viewpoint() -> void:
	for i in 13:
		var s := PropsScript.boulder(_rng, 0.6)
		s.scale = Vector3(1.4, 0.6, 0.8)
		_place(s, Vector2(-9.0 + i * 1.5, -264.6), 0.1, _rng.randf() * TAU)
	var sign := Node3D.new()
	PropsScript.cyl(sign, 0.1, 0.12, 2.2, Color(0.40, 0.28, 0.18), Vector3(0, 1.1, 0), "wood")
	PropsScript.box(sign, Vector3(1.4, 0.5, 0.1), Color(0.52, 0.38, 0.24), Vector3(0, 1.95, 0), "wood")
	_place(sign, Vector2(3.6, -252))
	_block(VIEWPOINT, 12.0, true)
	look_spot = _make_interactable(VIEWPOINT, 8.0, false)
	look_spot.interacted.connect(_on_lookout)


# =====================================================================
# Vegetation scatter (trees, boulders, grass tufts, Meskel-season flowers)
# =====================================================================
func _scatter_ok(x: float, z: float, path_clear: float, solid: bool) -> bool:
	if terrain.dist_main(x, z) < path_clear or terrain.dist_side(x, z) < path_clear * 0.7:
		return false
	if absf(z - terrain.stream_z(x)) < 3.4:
		return false
	if terrain.normal_y(x, z) < 0.83:
		return false
	if terrain.terrace_param(x, z) > 0.0 and absf(x) > 22.0:
		return false
	for b in _blocked_all:
		if Vector2(x - b.x, z - b.y).length() < b.z:
			return false
	if solid:
		for b in _blocked_solid:
			if Vector2(x - b.x, z - b.y).length() < b.z:
				return false
	return true


func _build_vegetation() -> void:
	var trees := 0
	var tries := 0
	while trees < 70 and tries < 3000:
		tries += 1
		var x := _rng.randf_range(-66, 66)
		var z := _rng.randf_range(-246, 14)
		if not _scatter_ok(x, z, 6.5, true):
			continue
		var cluster: float = (terrain._col.get_noise_2d(x * 2.0, z * 2.0) + 1.0) * 0.5
		var t
		if cluster > 0.55:
			t = PropsScript.eucalyptus(_rng.randf_range(11.0, 17.0), tries)
		else:
			t = PropsScript.acacia(_rng.randf_range(0.8, 1.25), tries)
		_place(t, Vector2(x, z), 0.0, _rng.randf() * TAU)
		trees += 1
	# eucalyptus stand behind the village
	for i in 14:
		var x := _rng.randf_range(-40, 40)
		var z := _rng.randf_range(44, 52)
		if _scatter_ok(x, z, 6.0, true):
			_place(PropsScript.eucalyptus(_rng.randf_range(12.0, 17.0), 100 + i), Vector2(x, z), 0.0, _rng.randf() * TAU)
	var rocks := 0
	tries = 0
	while rocks < 70 and tries < 1500:
		tries += 1
		var x := _rng.randf_range(-68, 68)
		var z := _rng.randf_range(-258, 50)
		if terrain.dist_main(x, z) < 2.4 or absf(z - terrain.stream_z(x)) < 2.4:
			continue
		var skip := false
		for b in _blocked_all:
			if Vector2(x - b.x, z - b.y).length() < b.z:
				skip = true
		if skip:
			continue
		_place(PropsScript.boulder(_rng, _rng.randf_range(0.3, 1.1)), Vector2(x, z), 0.05)
		rocks += 1
	_build_grass_field()
	_scatter_multimesh(_flower_mesh(), 1500, 3.0, false, true)


func _grass_blade_mesh() -> ArrayMesh:
	# 7 tapered, bent blades per tuft; UV.y = 0 at the base and 1 at the tip (shader uses it for color)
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
		var tris := [[p0l, 0.0], [p0r, 0.0], [p1r, 0.5], [p0l, 0.0], [p1r, 0.5], [p1l, 0.5], [p1l, 0.5], [p1r, 0.5], [p2, 1.0]]
		for v in tris:
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(0.5, v[1]))
			st.add_vertex(v[0])
	return st.commit()


func _build_grass_field() -> void:
	var total: int = [4500, 11000, 20000][clampi(Game.quality, 0, 2)]
	var mesh := _grass_blade_mesh()
	_grass_mat = ShaderMaterial.new()
	_grass_mat.shader = load("res://shaders/grass.gdshader")
	var cells := {}
	var tries := 0
	var placed := 0
	while placed < total and tries < total * 3:
		tries += 1
		var x := _rng.randf_range(-68, 68)
		var z := _rng.randf_range(-258, 52)
		if not _scatter_ok(x, z, 1.8, false):
			continue
		var key := Vector2i(floori(x / 32.0), floori(z / 32.0))
		if not cells.has(key):
			cells[key] = []
		var sc := _rng.randf_range(0.8, 1.7)
		var n: float = (terrain._col.get_noise_2d(x, z) + 1.0) * 0.5
		var col := Color(0.30, 0.46, 0.16).lerp(Color(0.72, 0.62, 0.30), clampf(n * 1.25 - 0.1, 0.0, 1.0))
		cells[key].append([Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(sc, sc, sc)), Vector3(x, _gy(x, z) - 0.02, z)), col])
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
		mi.material_override = _grass_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = 85.0
		mi.visibility_range_end_margin = 12.0
		mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		add_child(mi)


func _grass_tuft_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 6:
		var a := i * PI / 6.0 + 0.3
		var d := Vector3(cos(a), 0, sin(a)) * 0.06
		var lean := Vector3(sin(a * 3.0), 0, cos(a * 5.0)) * 0.09
		var h := 0.22 + 0.1 * (i % 2)
		var tri := [[-d, Color(0.55, 0.62, 0.35)], [d, Color(0.55, 0.62, 0.35)], [lean + Vector3(0, h, 0), Color(1, 1, 1)]]
		for v in tri:
			st.set_normal(Vector3.UP)
			st.set_color(v[1])
			st.add_vertex(v[0])
		for k in [0, 2, 1]:  # reversed winding so the back side is lit like the front
			st.set_normal(Vector3.UP)
			st.set_color(tri[k][1])
			st.add_vertex(tri[k][0])
	return st.commit()


func _flower_mesh() -> ArrayMesh:
	# yellow daisy-like flowers (Meskel-season "Adey Abeba" is a yellow daisy: UNVERIFIED, check with reviewers)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var green := Color(0.28, 0.45, 0.18)
	for v in [Vector3(-0.015, 0, 0), Vector3(0.015, 0, 0), Vector3(0, 0.34, 0), Vector3(-0.015, 0, 0), Vector3(0, 0.34, 0), Vector3(0.015, 0, 0)]:
		st.set_normal(Vector3.UP)
		st.set_color(green)
		st.add_vertex(v)
	var c := Vector3(0, 0.36, 0)
	for k in 8:
		var a0 := k * TAU / 8.0
		var a1 := (k + 1) * TAU / 8.0
		var p0 := c + Vector3(cos(a0) * 0.07, sin(a0) * 0.07, 0)
		var p1 := c + Vector3(cos(a1) * 0.07, sin(a1) * 0.07, 0)
		for pair in [[c, Color(0.45, 0.28, 0.05)], [p0, Color(1.0, 0.82, 0.12)], [p1, Color(1.0, 0.82, 0.12)], [c, Color(0.45, 0.28, 0.05)], [p1, Color(1.0, 0.82, 0.12)], [p0, Color(1.0, 0.82, 0.12)]]:
			st.set_normal(Vector3(0, 0.6, 0.8))
			st.set_color(pair[1])
			st.add_vertex(pair[0])
	return st.commit()


func _scatter_multimesh(mesh: ArrayMesh, count: int, path_clear: float, tint: bool, tilt: bool) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = tint
	mm.mesh = mesh
	var xfs := []
	var cols := []
	var tries := 0
	while xfs.size() < count and tries < count * 4:
		tries += 1
		var x := _rng.randf_range(-68, 68)
		var z := _rng.randf_range(-258, 52)
		if not _scatter_ok(x, z, path_clear, false):
			continue
		var s := _rng.randf_range(0.8, 1.6)
		var b := Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(s, s, s))
		xfs.append(Transform3D(b, Vector3(x, _gy(x, z) - 0.02, z)))
		if tint:
			var n: float = (terrain._col.get_noise_2d(x, z) + 1.0) * 0.5
			cols.append(Color(0.30, 0.45, 0.16).lerp(Color(0.68, 0.60, 0.30), n))
	mm.instance_count = xfs.size()
	for i in xfs.size():
		mm.set_instance_transform(i, xfs[i])
		if tint:
			mm.set_instance_color(i, cols[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 1.0
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


# =====================================================================
# Quest objects, NPCs, player
# =====================================================================
func _build_grass_pickups() -> void:
	for xz in GRASS_XZ:
		var n = _make_interactable(xz, 2.4)
		for i in 10:
			var blade := CylinderMesh.new()
			blade.top_radius = 0.0
			blade.bottom_radius = 0.05
			blade.height = 1.0
			blade.radial_segments = 5
			var a := i * TAU / 10.0
			var mi := PropsScript.add(n, blade, Color(0.60, 0.72, 0.26), Vector3(cos(a) * 0.28, 0.5, sin(a) * 0.28))
			mi.rotation = Vector3(sin(a) * 0.35, 0, -cos(a) * 0.35)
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
		n.interacted.connect(_on_grass_interacted.bind(n))
		grass_nodes.append(n)
		_blocked_all.append(Vector3(xz.x, xz.y, 1.0))
		_blocked_solid.append(Vector3(xz.x, xz.y, 6.0))


func _make_npc(xz: Vector2, radius: float, cfg: Dictionary, rot_y: float, name_key: String):
	var n = _make_interactable(xz, radius)
	n.rotation.y = rot_y
	var rig = CharScript.new()
	n.add_child(rig)
	rig.build(cfg)
	n.set_meta("rig", rig)
	var sb := StaticBody3D.new()
	sb.name = "Body"
	var cs := CollisionShape3D.new()
	cs.name = "Shape"
	var cap := CapsuleShape3D.new()
	cap.radius = 0.4
	cap.height = 1.7
	cs.shape = cap
	cs.position.y = 0.85
	sb.add_child(cs)
	n.add_child(sb)
	PropsScript.label(n, Game.t(name_key), Vector3(0, 2.05, 0), 44, Color(1, 0.95, 0.8)).billboard = BaseMaterial3D.BILLBOARD_ENABLED
	return n


func _build_npcs() -> void:
	hana = _make_npc(Vector2(3.5, 31.5), 3.4, {
		"skin": 2, "hair": "braids", "outfit": "shawl", "top": Color(0.96, 0.95, 0.9), "trim": Color(0.82, 0.55, 0.12),
		"shoes": Color(0.95, 0.95, 0.95), "phone": true, "hair_color": Color(0.05, 0.03, 0.02)}, PI, "hana.name")
	hana.interacted.connect(_on_hana_interacted)
	almaz = _make_npc(Vector2(8.2, 26.6), 3.2, {
		"skin": 3, "hair": "scarf", "outfit": "shawl", "top": Color(0.93, 0.90, 0.82), "trim": Color(0.30, 0.45, 0.25),
		"shoes": Color(0.3, 0.2, 0.15), "elder": true, "scale": 0.94}, PI * 0.8, "almaz.name")
	almaz.interacted.connect(func(_w): start_dialogue(ALMAZ_CHAT))
	biniam = _make_npc(Vector2(12.5, -196.5), 3.4, {
		"skin": 3, "hair": "short", "outfit": "jersey", "top": Color(0.15, 0.35, 0.75), "bottom": Color(0.95, 0.95, 0.95),
		"stripes": [Color(0.15, 0.35, 0.75), Color(1, 1, 1), Color(0.15, 0.35, 0.75)], "shoes": Color(0.25, 0.2, 0.15),
		"phone": true, "scale": 0.94}, -PI * 0.6, "biniam.name")
	biniam.interacted.connect(func(_w): start_dialogue([["biniam.name", "biniam.remind"]]))
	biniam.enabled = false
	biniam.visible = true


func _build_player() -> void:
	player = PlayerScript.new()
	player.position = _v3(Vector2(0, 40), 0.3)
	add_child(player)
	player.prompt_changed.connect(func(t): hud.set_prompt(t))
	player.stepped.connect(_on_step)
	player.photo_requested.connect(_on_photo_requested)
	player.hint_requested.connect(_on_hint)
	player.emote_started.connect(_on_emote)


# =====================================================================
# State -> UI / world
# =====================================================================
func _refresh_state() -> void:
	hud.set_objective(Game.objective_text())
	var traveling: bool = Game.stage == Game.Stage.TRAVEL
	_hana_following = Game.stage >= Game.Stage.TRAVEL and Game.stage != Game.Stage.GUARD and Game.stage != Game.Stage.DONE
	if Game.stage == Game.Stage.COLLECT and not _raids_started and Game.mode == "story":
		_raids_started = true
		raid.begin_story()
	hana.enabled = not _hana_following
	hana.get_node("Body/Shape").set_deferred("disabled", _hana_following)
	biniam.enabled = Game.stage == Game.Stage.GOAT
	look_spot.enabled = traveling and Game.route_index >= 4
	rest_spot.enabled = traveling and Game.route_index >= 4
	lean_spot.enabled = Game.stage >= Game.Stage.TRAVEL and Game.stage <= Game.Stage.PHOTO
	hana.enabled = hana.enabled and Game.stage != Game.Stage.GUARD
	var pr := Game.t("ui.prompt")
	shop_spot.prompt_text = pr % Game.t("prompt.shop")
	gebeta_spot.prompt_text = pr % Game.t("prompt.gebeta")
	eskista_spot.prompt_text = pr % Game.t("prompt.eskista")
	eskista_spot.enabled = Game.stage >= Game.Stage.TRAVEL and Game.stage <= Game.Stage.PHOTO
	look_spot.prompt_text = pr % Game.t("prompt.lookout")
	rest_spot.prompt_text = pr % Game.t("prompt.bench")
	lean_spot.prompt_text = pr % Game.t("prompt.leanto")
	hana.prompt_text = pr % (Game.t("prompt.give") if Game.stage == Game.Stage.RETURN else Game.t("prompt.talk"))
	almaz.prompt_text = pr % Game.t("prompt.chat")
	biniam.prompt_text = pr % Game.t("prompt.talk").replace("Hana", "Biniam")
	for g in grass_nodes:
		g.prompt_text = pr % Game.t("prompt.grass")


func _target_position() -> Variant:
	match Game.stage:
		Game.Stage.START, Game.Stage.RETURN:
			return hana.global_position
		Game.Stage.COLLECT:
			var best = null
			var best_d := INF
			for g in grass_nodes:
				if not g.enabled:
					continue
				var d: float = g.global_position.distance_to(player.global_position)
				if d < best_d:
					best_d = d
					best = g.global_position
			return best
		Game.Stage.TRAVEL:
			if Game.route_index < LANDMARKS.size():
				var p: Vector2 = LANDMARKS[Game.route_index]["pos"]
				return Vector3(p.x, 0, p.y)
			return Vector3(VIEWPOINT.x, 0, VIEWPOINT.y)
		Game.Stage.GOAT:
			return goat.global_position
		Game.Stage.PHOTO:
			return Vector3(VIEWPOINT.x, 0, VIEWPOINT.y)
		Game.Stage.GUARD:
			var nm = raid.nearest_monkey(player.global_position)
			if nm != null:
				return nm.global_position
			return Vector3(5.5, 0, 28)
	return null


func _process(delta: float) -> void:
	if get_tree().paused:
		return
	delta = minf(delta, 0.05)  # keeps smoothing stable on slow frames
	_time += delta

	var tgt = _target_position()
	if tgt == null or _in_dialogue or hud.end_visible():
		hud.set_nav(false)
	else:
		var to: Vector3 = tgt - player.global_position
		to.y = 0.0
		var ang := 0.0
		if to.length() > 0.5:
			var yaw: float = player.get_yaw()
			var fwd := Vector3(-sin(yaw), 0.0, -cos(yaw))
			ang = -fwd.signed_angle_to(to.normalized(), Vector3.UP)
		hud.set_nav(true, ang, " %d m" % int(to.length()))

	_update_wind()
	_check_hazard(delta)
	_update_abilities(delta)
	_update_beans()
	_check_landmarks()
	_update_hana(delta)
	_update_characters_look()
	_update_signal()
	if Game.stage == Game.Stage.GOAT or (goat.is_penned and Game.stage > Game.Stage.GOAT):
		goat.think(delta, player.global_position)
	for i in _sheep.size():
		_sheep[i].scale.y = 1.0 + 0.02 * sin(_time * 2.0 + i)
	if _tower_light:
		_tower_light.visible = int(_time * 1.2) % 2 == 0
	_react_cool = maxf(0.0, _react_cool - delta)
	if _ball_reset_t > 0.0:
		_ball_reset_t -= delta
		if _ball_reset_t <= 0.0:
			_reset_ball()
	if ball.global_position.y < _gy(ball.global_position.x, ball.global_position.z) - 4.0 or ball.global_position.distance_to(player.global_position) > 160.0:
		_reset_ball()
	if _in_dialogue:
		var talking: bool = hud.is_typing()
		for npc in [hana, almaz, biniam]:
			npc.get_meta("rig").talking = talking and _speaker_node() == npc


func _update_wind() -> void:
	var gust := 0.9 + 0.45 * sin(_time * 0.35) + 0.25 * sin(_time * 0.97)
	if _grass_mat:
		_grass_mat.set_shader_parameter("gust", gust)
		_grass_mat.set_shader_parameter("push_a", player.global_position)
		_grass_mat.set_shader_parameter("push_b", hana.global_position)
	for m in PropsScript.leaf_materials:
		m.set_shader_parameter("gust", gust)


func _reset_ball() -> void:
	ball.linear_velocity = Vector3.ZERO
	ball.angular_velocity = Vector3.ZERO
	ball.global_position = _v3(BALL_START, 0.5)
	_ball_reset_t = -1.0


func _speaker_node():
	match _cur_speaker:
		"hana.name":
			return hana
		"almaz.name":
			return almaz
		"biniam.name":
			return biniam
	return null


func _check_landmarks() -> void:
	if _in_dialogue or Game.stage != Game.Stage.TRAVEL or Game.route_index >= LANDMARKS.size():
		return
	var lm: Dictionary = LANDMARKS[Game.route_index]
	var p: Vector2 = lm["pos"]
	var d := Vector2(player.global_position.x - p.x, player.global_position.z - p.y).length()
	if d < lm["radius"]:
		var stamp_ids := ["old_wanza", "stream", "fork", "shepherd_rest"]
		Game.add_passport_stamp(stamp_ids[Game.route_index])
		if Game.route_index == 3:
			_start_goat_quest()
			return
		hud.subtitle(Game.t("hana.name"), Game.t(lm["comment"]))
		Game.route_index += 1
		Game.notify_progress()

func _update_hana(delta: float) -> void:
	var rig = hana.get_meta("rig")
	var ppos: Vector3 = player.global_position
	if _hana_following:
		var vel := Vector3(player.velocity.x, 0.0, player.velocity.z)
		if vel.length() > 0.5:
			_follow_dir = vel.normalized()
		var right := Vector3(-_follow_dir.z, 0.0, _follow_dir.x)
		var target := ppos - _follow_dir * 2.4 + right * 1.4
		var to: Vector3 = target - hana.global_position
		to.y = 0.0
		var dist: float = to.length()
		_hana_speed = 0.0
		if dist > 30.0:
			hana.global_position = Vector3(target.x, _gy(target.x, target.z), target.z)
		elif dist > 0.15:
			_hana_speed = clampf(dist * 2.5, 0.0, 8.0)
			var step := to.normalized() * minf(_hana_speed * delta, dist)
			var np: Vector3 = hana.global_position + step
			np.y = _gy(np.x, np.z)
			hana.global_position = np
			hana.rotation.y = lerp_angle(hana.rotation.y, atan2(to.x, to.z), 8.0 * delta)
		else:
			var face: Vector3 = ppos - hana.global_position
			hana.rotation.y = lerp_angle(hana.rotation.y, atan2(face.x, face.z), 4.0 * delta)
	else:
		_hana_speed = 0.0
	rig.speed = _hana_speed


func _update_characters_look() -> void:
	var head: Vector3 = player.global_position + Vector3(0, 1.6, 0)
	for npc in [hana, almaz, biniam]:
		var rig = npc.get_meta("rig")
		var near: bool = npc.global_position.distance_to(player.global_position) < 10.0
		rig.look_pos = head if near else null
		if near and not (npc == hana and _hana_following) and npc != biniam:
			var d: Vector3 = player.global_position - npc.global_position
			npc.rotation.y = lerp_angle(npc.rotation.y, atan2(d.x, d.z), 3.0 * get_process_delta_time())
		if npc == biniam and near and Game.stage == Game.Stage.GOAT:
			var d2: Vector3 = goat.global_position - npc.global_position
			npc.rotation.y = lerp_angle(npc.rotation.y, atan2(d2.x, d2.z), 3.0 * get_process_delta_time())


func _update_signal() -> void:
	var p: Vector3 = player.global_position
	var d := Vector2(p.x - TOWER_XZ.x, p.z - TOWER_XZ.y).length()
	var bars := 4 if d < 60.0 else (3 if d < 120.0 else (2 if d < 180.0 else (1 if d < 240.0 else 0)))
	if p.z < -232.0:
		bars = 0
	if bars != _bars:
		var was := _bars
		_bars = bars
		hud.set_bars(bars)
		if bars == 0 and was > 0 and p.z < -232.0:
			hud.phone_message(Game.t("claude.nosignal"), 5.0)


# =====================================================================
# Interactions and quest flow
# =====================================================================
func _on_grass_interacted(_who, g) -> void:
	if not g.enabled:
		return
	g.enabled = false
	g.visible = false
	Game.grass_collected += 1
	Sfx.play("pickup")
	if Game.grass_collected >= Game.GRASS_NEEDED:
		hud.toast(Game.t("toast.grass_done"))
		Game.set_stage(Game.Stage.RETURN)
	else:
		hud.toast(Game.tf("toast.grass", [Game.grass_collected, Game.GRASS_NEEDED]))
		Game.notify_progress()


func _on_hana_interacted(_who) -> void:
	match Game.stage:
		Game.Stage.START:
			start_dialogue(HANA_INTRO, func():
				Game.add_passport_stamp("hello")
				Game.set_stage(Game.Stage.COLLECT))
		Game.Stage.COLLECT:
			start_dialogue([["hana.name", "hana.collect_reminder", [Game.grass_collected, Game.GRASS_NEEDED]]])
		Game.Stage.RETURN:
			start_dialogue(HANA_RETURN, func():
				Game.add_passport_stamp("good_neighbor")
				Game.set_stage(Game.Stage.TRAVEL))


func _start_goat_quest() -> void:
	if _goat_intro_started:
		return
	_goat_intro_started = true
	goat.herding_enabled = true
	start_dialogue(GOAT_INTRO, func():
		Game.set_stage(Game.Stage.GOAT)
		hud.phone_message(Game.t("claude.hint_goat"), 8.0)
		Sfx.play("phone_ping", -4.0))


func _on_goat_penned() -> void:
	hud.toast(Game.t("toast.pen"))
	Sfx.play("success")
	if Game.stage == Game.Stage.GOAT:
		start_dialogue(GOAT_DONE, func():
			Game.add_passport_stamp("goat_whisperer")
			Game.route_index = 4
			Game.set_stage(Game.Stage.TRAVEL))


func _on_lookout(_who) -> void:
	if Game.stage != Game.Stage.TRAVEL or Game.route_index < 4:
		return
	Game.add_passport_stamp("viewpoint")
	start_dialogue(VIEW_STORY, func(): Game.set_stage(Game.Stage.PHOTO))


func _on_photo_requested() -> void:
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
	if img != null and not img.is_empty():
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://memories"))
		var base_stem := "abay_memory_%s_%03d" % [Time.get_datetime_string_from_system().replace(":", "-"), Game.photos]
		var file_stem := base_stem
		var suffix := 1
		while FileAccess.file_exists("user://memories/%s.png" % file_stem):
			file_stem = "%s_%02d" % [base_stem, suffix]
			suffix += 1
		var image_path := "user://memories/%s.png" % file_stem
		if img.save_png(image_path) == OK:
			Game.add_passport_stamp("memory_maker")
			var postcard := {
				"game": "Abay: The Living Journey",
				"title": "Abay Memory",
				"region": Game.region,
				"moment": Game.objective_text(),
				"captured_at": Time.get_datetime_string_from_system(),
				"image": "%s.png" % file_stem,
				"passport_stamps": Game.passport_stamps
			}
			var record := FileAccess.open("user://memories/%s.json" % file_stem, FileAccess.WRITE)
			if record != null:
				record.store_string(JSON.stringify(postcard, "\t"))
			photo_saved = true
	if photo_saved:
		hud.toast(Game.tf("toast.photo", [Game.photos]))
	else:
		hud.toast(Game.t("toast.photo_failed"))
	var at_view := Vector2(player.global_position.x - VIEWPOINT.x, player.global_position.z - VIEWPOINT.y).length() < 12.0
	_taking_photo = false
	if Game.stage == Game.Stage.PHOTO and at_view:
		await get_tree().create_timer(1.3).timeout
		_finish_journey()


func _finish_journey() -> void:
	Game.mark_region_completed("amhara")
	Game.set_stage(Game.Stage.DONE)
	player.input_enabled = false
	hud.set_end(Game.t("end.title"), Game.t("end.body"), true)
	hud.show_end(true)
	hud.phone_message(Game.t("claude.hint_done"), 6.0)
	Sfx.play("success")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _on_hint() -> void:
	if hud.end_visible():
		return
	var keys := {
		Game.Stage.START: "claude.hint_start", Game.Stage.COLLECT: "claude.hint_collect", Game.Stage.RETURN: "claude.hint_return",
		Game.Stage.TRAVEL: "claude.hint_travel", Game.Stage.GOAT: "claude.hint_goat", Game.Stage.PHOTO: "claude.hint_photo",
		Game.Stage.DONE: "claude.hint_done", Game.Stage.GUARD: "claude.hint_guard"}
	var key: String = keys[Game.stage]
	if _time - _hint_time < 12.0:
		_hint_n += 1
		key = ["claude.joke_1", "claude.joke_2", "claude.joke_3"][_hint_n % 3]
	_hint_time = _time
	hud.phone_message(Game.t(key), 8.0)
	Sfx.play("phone_ping", -4.0)


func _on_emote(kind: String) -> void:
	if _react_cool > 0.0 or hana.global_position.distance_to(player.global_position) > 14.0:
		return
	_react_cool = 20.0
	Game.add_passport_stamp("dance_break")
	hud.subtitle(Game.t("hana.name"), Game.t("hana.react_wave" if kind == "wave" else "hana.react_dance"), 5.0)


func _on_step() -> void:
	var p: Vector3 = player.global_position
	if absf(p.z - terrain.stream_z(p.x)) < 1.6 and terrain.dist_main(p.x, p.z) > 2.0:
		Sfx.play("splash", -8.0, randf_range(0.9, 1.2))
	elif terrain.dist_main(p.x, p.z) < 1.9 or terrain.dist_side(p.x, p.z) < 1.2:
		Sfx.step("dirt")
	else:
		Sfx.step("grass")


# =====================================================================
# Dialogue (typewriter + voice blips)
# =====================================================================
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


func _advance_dialogue() -> void:
	if hud.is_typing():
		hud.finish_typing()
		return
	_line_i += 1
	if _line_i >= _lines.size():
		_end_dialogue()
	else:
		_show_line()
		Sfx.play("ui_click", -10.0)


func _end_dialogue() -> void:
	_in_dialogue = false
	hud.hide_dialogue()
	Sfx.stop_voice()
	Sfx.set_ducked(false)
	for npc in [hana, almaz, biniam]:
		npc.get_meta("rig").talking = false
	var cb := _line_done
	_line_done = Callable()
	if cb.is_valid():
		cb.call()
	await get_tree().process_frame
	if not _in_dialogue and not hud.end_visible() and not get_tree().paused:
		player.input_enabled = true


# =====================================================================
# Input, pause, navigation
# =====================================================================
func _unhandled_input(event: InputEvent) -> void:
	if hud.end_visible():
		return
	if hud.shop_visible():
		if event.is_action_pressed("pause"):
			_close_shop()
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
			_advance_dialogue()
			get_viewport().set_input_as_handled()


func _close_passport() -> void:
	get_tree().paused = false
	hud.set_passport_visible(false)
	if not _in_dialogue and not hud.end_visible():
		player.input_enabled = true
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _toggle_pause() -> void:
	var now_paused := not get_tree().paused
	get_tree().paused = now_paused
	hud.show_pause(now_paused)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if now_paused else Input.MOUSE_MODE_CAPTURED
	if not now_paused and not _in_dialogue:
		player.input_enabled = true


func _on_text_size_pressed() -> void:
	Game.set_text_scale(Game.TEXT_SCALE_NORMAL if Game.text_scale > 1.1 else Game.TEXT_SCALE_LARGE)
	hud.update_text_button()


func _go_menu() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")


func _play_again() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()


# =====================================================================
# Abilities: shout + kick
# =====================================================================
func _shout_params() -> Vector2:
	var lvl: int = Game.upgrades["shout"]
	return Vector2(6.0 + 2.5 * lvl, maxf(1.6, 3.0 - 0.4 * lvl))   # radius, cooldown


func _update_abilities(delta: float) -> void:
	_shout_cd = maxf(0.0, _shout_cd - delta)
	_kick_cd = maxf(0.0, _kick_cd - delta)
	hud.set_shout_cd(1.0 - _shout_cd / _shout_params().y)
	player.run_speed = 7.5 + 0.9 * Game.upgrades["boots"]


func _on_shout() -> void:
	if _shout_cd > 0.0:
		return
	var prm := _shout_params()
	_shout_cd = prm.y
	Sfx.play("shout", 0.0, randf_range(0.95, 1.1))
	raid.shout(player.global_position, prm.x)
	var ring := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 1.0
	cm.bottom_radius = 1.0
	cm.height = 0.06
	cm.radial_segments = 32
	ring.mesh = cm
	var mm := StandardMaterial3D.new()
	mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mm.albedo_color = Color(1.0, 0.9, 0.5, 0.35)
	ring.material_override = mm
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring)
	ring.global_position = player.global_position + Vector3(0, 0.2, 0)
	ring.scale = Vector3(0.3, 1, 0.3)
	var tw := create_tween()
	tw.tween_property(ring, "scale", Vector3(prm.x, 1, prm.x), 0.35)
	tw.parallel().tween_property(mm, "albedo_color:a", 0.0, 0.35)
	tw.tween_callback(ring.queue_free)


func _on_kick() -> void:
	if _kick_cd > 0.0:
		return
	_kick_cd = 0.4
	var aim: Vector3 = player.aim_dir()
	var d: float = ball.global_position.distance_to(player.global_position)
	if d > 3.4:   # no ball nearby: summon it (funny, and avoids walking back for it)
		ball.linear_velocity = Vector3.ZERO
		ball.angular_velocity = Vector3.ZERO
		ball.global_position = player.global_position + aim * 1.3 + Vector3(0, 0.6, 0)
		hud.phone_message(Game.t("claude.ball"), 4.0)
		Sfx.play("whoosh", -4.0)
		return
	var power: float = 8.0 + 2.5 * float(Game.upgrades["ball"])
	ball.linear_velocity = Vector3.ZERO
	ball.apply_central_impulse((aim + Vector3(0, 0.22, 0)).normalized() * power * ball.mass * 1.6)
	Sfx.play("kick", -2.0)


# =====================================================================
# Coffee beans (collectibles + currency) and the kiosk shop
# =====================================================================
func _make_bean(pos: Vector3) -> Node3D:
	var n := Node3D.new()
	PropsScript.sphere(n, 0.075, Color(0.78, 0.12, 0.10), Vector3(0, 0.0, 0), "", Vector3(1.0, 0.8, 0.9))
	var g := PropsScript.sphere(n, 0.16, Color(1.0, 0.75, 0.3, 0.25), Vector3.ZERO)
	var gm := StandardMaterial3D.new()
	gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gm.albedo_color = Color(1.0, 0.75, 0.3, 0.3)
	g.material_override = gm
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.set_meta("base", pos)
	n.position = pos
	add_child(n)
	return n


func spawn_beans(pos: Vector3, count: int) -> void:
	for i in count:
		if _beans.size() > 90:
			break
		var o := Vector3(_rng.randf_range(-1.2, 1.2), 0.0, _rng.randf_range(-1.2, 1.2))
		var p := pos + o
		_beans.append(_make_bean(Vector3(p.x, _gy(p.x, p.z) + 0.5, p.z)))


func _build_beans() -> void:
	if Game.mode == "guard":
		return
	var along := 0.0
	var next_at := 14.0
	for i in PATH_POINTS.size() - 1:
		var a: Vector2 = PATH_POINTS[i]
		var b: Vector2 = PATH_POINTS[i + 1]
		var seg_len := a.distance_to(b)
		var d := (b - a) / seg_len
		var nrm := Vector2(-d.y, d.x)
		while next_at < along + seg_len:
			var q := a + d * (next_at - along) + nrm * _rng.randf_range(-4.5, 4.5)
			if absf(q.y - terrain.stream_z(q.x)) > 3.0:
				_beans.append(_make_bean(Vector3(q.x, _gy(q.x, q.y) + 0.5, q.y)))
			next_at += _rng.randf_range(9.0, 15.0)
		along += seg_len


func _update_beans() -> void:
	var pp: Vector3 = player.global_position
	for i in range(_beans.size() - 1, -1, -1):
		var b: Node3D = _beans[i]
		var base: Vector3 = b.get_meta("base")
		b.position.y = base.y + sin(_time * 3.0 + base.x) * 0.08
		b.rotation.y += 0.03
		if Vector2(pp.x - base.x, pp.z - base.z).length() < 1.7:
			Game.beans += 1
			hud.set_beans(Game.beans)
			Sfx.play("bean", -4.0, randf_range(0.95, 1.15))
			b.queue_free()
			_beans.remove_at(i)


func _shop_items() -> Array:
	var costs := {"shout": [5, 9, 14], "boots": [5, 9, 14], "ball": [6, 10, 16]}
	var out := []
	for id in ["shout", "boots", "ball"]:
		var lvl: int = Game.upgrades[id]
		out.append({"id": id, "name": Game.t("shop.%s.name" % id), "desc": Game.t("shop.%s.desc" % id), "level": lvl, "max": 3, "cost": costs[id][mini(lvl, 2)]})
	return out


func _open_shop() -> void:
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	hud.show_shop(_shop_items(), Game.beans)
	Sfx.play("ui_confirm")


func _close_shop() -> void:
	hud.hide_shop()
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if not _in_dialogue:
		player.input_enabled = true


func _buy(id: String) -> void:
	for it in _shop_items():
		if it["id"] == id and it["level"] < it["max"] and Game.beans >= it["cost"]:
			Game.beans -= it["cost"]
			Game.upgrades[id] += 1
			hud.set_beans(Game.beans)
			Sfx.play("success", -6.0)
	hud.show_shop(_shop_items(), Game.beans)


# =====================================================================
# Evening Defense (guard mode)
# =====================================================================
func _build_sack(xz: Vector2) -> Node3D:
	var n := Node3D.new()
	PropsScript.sphere(n, 0.34, Color(0.62, 0.50, 0.32), Vector3(0, 0.3, 0), "cloth", Vector3(1.0, 0.95, 0.8))
	PropsScript.cyl(n, 0.1, 0.2, 0.2, Color(0.58, 0.46, 0.30), Vector3(0, 0.66, 0), "cloth")
	PropsScript.cyl(n, 0.13, 0.13, 0.04, Color(0.45, 0.30, 0.18), Vector3(0, 0.58, 0))
	PropsScript.label(n, Game.t("sack.label"), Vector3(0, 0.35, 0.3), 30, Color(0.2, 0.1, 0.05))
	_place(n, xz)
	n.set_meta("alive", true)
	n.set_meta("home", n.position)
	return n


func _start_guard_mode() -> void:
	hana.set_meta("rig", hana.get_meta("rig"))
	for xz in [Vector2(3.6, 26.0), Vector2(7.0, 30.4), Vector2(8.6, 25.8)]:
		_sack_nodes.append(_build_sack(xz))
	player.global_position = _v3(Vector2(5.0, 33.5), 0.3)
	Game.set_stage(Game.Stage.GUARD)
	hud.phone_message(Game.t("claude.guard_intro"), 10.0)
	Sfx.play("phone_ping", -4.0)
	raid.begin_guard(_sack_nodes)
	for g in grass_nodes:
		g.visible = false
		g.enabled = false


func _on_guard_victory(stars: int) -> void:
	player.input_enabled = false
	hud.set_end(Game.t("end.guard_win_title"), Game.tf("end.guard_win", [stars]), false)
	hud.show_end(true)
	Sfx.play("success")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _on_guard_defeat() -> void:
	player.input_enabled = false
	hud.set_end(Game.t("end.guard_lose_title"), Game.t("end.guard_lose"), false)
	hud.show_end(true)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _start_guard_again() -> void:
	Game.mode = "guard"
	get_tree().paused = false
	get_tree().reload_current_scene()


# =====================================================================
# Water hazard: the stream is deep. Cross by the bridge or you are swept away.
# =====================================================================
func _check_hazard(delta: float) -> void:
	_respawn_cool = maxf(0.0, _respawn_cool - delta)
	_cp_t -= delta
	var p: Vector3 = player.global_position
	var zs: float = terrain.stream_z(p.x)
	var dz := absf(p.z - zs)
	var rim: float = terrain.h(p.x, p.z) + terrain.stream_carve(p.x, p.z)
	if dz < 3.0 and p.y < rim - 0.9 and _respawn_cool <= 0.0:
		_respawn_cool = 1.5
		hud.toast(Game.t("toast.swept"), 3.0)
		hud.flash()
		Sfx.play("splash", 0.0)
		player.global_position = _checkpoint + Vector3(0, 0.4, 0)
		player.velocity = Vector3.ZERO
		return
	if _cp_t <= 0.0 and player.is_on_floor() and (dz > 6.0 or p.y > rim - 0.15):
		_cp_t = 0.3
		_checkpoint = p


# =====================================================================
# Traditional games
# =====================================================================
func _start_overlay(ov: Control, on_done: Callable) -> void:
	if _in_dialogue:
		ov.queue_free()
		return
	hud.add_child(ov)
	player.input_enabled = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	ov.finished.connect(func(res):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		player.input_enabled = true
		on_done.call(res))


func _open_gebeta() -> void:
	var gb = GebetaScript.new()
	gb.setup(Game.t("almaz.name"))
	_start_overlay(gb, func(res):
		var n := 6 if res["won"] else 2
		Game.beans += n
		hud.set_beans(Game.beans)
		hud.toast(Game.tf("toast.game_beans", [n]), 3.0)
		Sfx.play("bean"))


func _open_eskista() -> void:
	var r = RhythmScript.new()
	r.setup("eskista")
	hana.get_meta("rig").emote = "dance"
	player.rig.emote = "dance"
	_start_overlay(r, func(res):
		hana.get_meta("rig").emote = ""
		player.rig.emote = ""
		var n: int = int(res["stars"]) * 3
		Game.beans += n
		hud.set_beans(Game.beans)
		hud.toast(Game.tf("toast.dance_result", [res["score"], n]), 4.0)
		hud.subtitle(Game.t("hana.name"), Game.t("hana.eskista_" + ("good" if res["stars"] >= 2 else "meh")), 5.0))
