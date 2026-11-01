extends Node3D
## Phase 1 world: builds a small fictional hill village, a path north to a gorge viewpoint,
## one guide NPC (Hana), three grass pickups, HUD, dialogue, pause and end screens.
## Everything is placeholder geometry made in code. Replace with real assets in Phase 4.

const PlayerScript = preload("res://scripts/player.gd")
const InteractableScript = preload("res://scripts/interactable.gd")

# Dialogue lines: [speaker_key, text_key, optional format args]
const HANA_INTRO := [
	["hana.name", "hana.intro_1"],
	["hana.name", "hana.intro_2"],
	["hana.name", "hana.intro_3"],
	["hana.name", "hana.intro_4"],
]
const HANA_RETURN := [
	["hana.name", "hana.return_1"],
	["hana.name", "hana.return_2"],
	["hana.name", "hana.return_3"],
]
const VIEW_STORY := [
	["narrator.name", "view.1"],
	["narrator.name", "view.2"],
	["narrator.name", "view.3"],
]

const GROUND_HALF_X := 60.0
const GROUND_NORTH_Z := -50.0
const GROUND_SOUTH_Z := 50.0
const GRASS_POSITIONS := [Vector3(18, 0, 10), Vector3(-20, 0, 2), Vector3(14, 0, -14)]

var player
var hana
var look_spot
var grass_nodes: Array = []

var _rng := RandomNumberGenerator.new()
var _in_dialogue := false
var _dialogue_lines: Array = []
var _dialogue_index := 0
var _dialogue_done := Callable()
var _toast_time := 0.0

# UI references
var _objective_label: Label
var _nav_box: Control
var _arrow: Control
var _dist_label: Label
var _prompt_label: Label
var _toast_label: Label
var _dialogue_panel: PanelContainer
var _speaker_label: Label
var _text_label: Label
var _pause_panel: Control
var _text_btn: Button
var _end_panel: Control


func _ready() -> void:
	# This node keeps running while the tree is paused so it can handle the Esc key.
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = false
	Game.reset()
	_rng.seed = 20260

	_build_environment()
	_build_ground()
	_build_village()
	_build_trees_and_rocks()
	_build_path_cairns()
	_build_grass()
	_build_viewpoint()
	_build_hana()
	_build_player()
	_build_ui()

	Game.stage_changed.connect(_refresh_state)
	_refresh_state()
	_show_toast(Game.t("toast.place"))


# =====================================================================
# World building (placeholder geometry)
# =====================================================================
func _mat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.95
	return m


func _add_mesh(parent: Node, mesh: Mesh, color: Color, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _mat(color)
	mi.position = pos
	parent.add_child(mi)
	return mi


func _add_box_body(size: Vector3, pos: Vector3, color: Color, visible_mesh: bool = true) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = pos
	add_child(body)
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	body.add_child(cs)
	if visible_mesh:
		var bm := BoxMesh.new()
		bm.size = size
		_add_mesh(body, bm, color, Vector3.ZERO)
	return body


func _build_environment() -> void:
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.27, 0.5, 0.86)
	sky_mat.sky_horizon_color = Color(0.78, 0.86, 0.93)
	sky_mat.ground_horizon_color = Color(0.78, 0.86, 0.93)
	sky_mat.ground_bottom_color = Color(0.45, 0.5, 0.45)
	var sky := Sky.new()
	sky.sky_material = sky_mat
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.9
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color(0.8, 0.86, 0.91)
	env.fog_density = 0.004
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -35, 0)
	sun.light_color = Color(1.0, 0.95, 0.85)
	sun.light_energy = 1.1
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 70.0
	add_child(sun)


func _build_ground() -> void:
	var depth := GROUND_SOUTH_Z - GROUND_NORTH_Z
	var cz := (GROUND_SOUTH_Z + GROUND_NORTH_Z) / 2.0
	_add_box_body(Vector3(GROUND_HALF_X * 2.0, 1.0, depth), Vector3(0, -0.5, cz), Color(0.42, 0.53, 0.24))

	# Dirt path from the village (south) to the viewpoint (north)
	var path_len := 86.0
	var path := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(3.6, 0.06, path_len)
	path.mesh = pm
	path.material_override = _mat(Color(0.62, 0.5, 0.35))
	path.position = Vector3(0, 0.03, 44.0 - path_len / 2.0)
	add_child(path)

	# The gorge: a far-below haze plane and distant ridges beyond the viewpoint edge
	var gorge := MeshInstance3D.new()
	var gm := BoxMesh.new()
	gm.size = Vector3(500, 1, 300)
	gorge.mesh = gm
	gorge.material_override = _mat(Color(0.35, 0.45, 0.4))
	gorge.position = Vector3(0, -45, -200)
	add_child(gorge)
	var ridge_colors := [Color(0.5, 0.58, 0.55), Color(0.58, 0.65, 0.66), Color(0.66, 0.73, 0.76)]
	for i in 3:
		var ridge := MeshInstance3D.new()
		var rm := BoxMesh.new()
		rm.size = Vector3(220, 38 + i * 6, 40)
		ridge.mesh = rm
		ridge.material_override = _mat(ridge_colors[i])
		ridge.position = Vector3(-30 + i * 40, -26 + i * 3, -130 - i * 70)
		add_child(ridge)
	# River ribbon far below
	var river := MeshInstance3D.new()
	var rv := BoxMesh.new()
	rv.size = Vector3(14, 0.4, 260)
	river.mesh = rv
	var river_mat := _mat(Color(0.35, 0.62, 0.78))
	river_mat.roughness = 0.2
	river.material_override = river_mat
	river.position = Vector3(6, -44, -190)
	add_child(river)

	# Invisible walls so the player can't leave the playable space
	_add_box_body(Vector3(GROUND_HALF_X * 2.0, 8, 1), Vector3(0, 4, GROUND_NORTH_Z - 0.5 - 1.5), Color.WHITE, false)
	_add_box_body(Vector3(GROUND_HALF_X * 2.0, 8, 1), Vector3(0, 4, GROUND_SOUTH_Z + 0.5), Color.WHITE, false)
	_add_box_body(Vector3(1, 8, depth + 4), Vector3(GROUND_HALF_X + 0.5, 4, cz), Color.WHITE, false)
	_add_box_body(Vector3(1, 8, depth + 4), Vector3(-GROUND_HALF_X - 0.5, 4, cz), Color.WHITE, false)


func _build_village() -> void:
	# Round thatched-roof houses (placeholder; final architecture needs regional research + review)
	_build_tukul(Vector3(-9, 0, 30), 2.6)
	_build_tukul(Vector3(10, 0, 33), 2.4)
	_build_tukul(Vector3(-13, 0, 21), 2.2)
	_build_tukul(Vector3(11, 0, 22), 2.8)  # Hana's family home
	# Three stools in front of Hana's home (simple placeholder props)
	for i in 3:
		var a := i * TAU / 3.0 + 0.4
		var stool := CylinderMesh.new()
		stool.top_radius = 0.28
		stool.bottom_radius = 0.24
		stool.height = 0.32
		_add_mesh(self, stool, Color(0.4, 0.27, 0.16), Vector3(5.5 + cos(a) * 1.1, 0.16, 28 + sin(a) * 1.1))


func _build_tukul(pos: Vector3, radius: float) -> void:
	var wall_h := 2.2
	var roof_h := 2.4
	var body := StaticBody3D.new()
	body.position = pos
	add_child(body)
	var cs := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = wall_h + roof_h * 0.5
	cs.shape = shape
	cs.position.y = shape.height / 2.0
	body.add_child(cs)
	var wall := CylinderMesh.new()
	wall.top_radius = radius
	wall.bottom_radius = radius
	wall.height = wall_h
	_add_mesh(body, wall, Color(0.6, 0.44, 0.3), Vector3(0, wall_h / 2.0, 0))
	var roof := CylinderMesh.new()
	roof.top_radius = 0.05
	roof.bottom_radius = radius + 0.6
	roof.height = roof_h
	_add_mesh(body, roof, Color(0.74, 0.62, 0.32), Vector3(0, wall_h + roof_h / 2.0, 0))
	var door := BoxMesh.new()
	door.size = Vector3(0.9, 1.6, 0.12)
	_add_mesh(body, door, Color(0.2, 0.13, 0.09), Vector3(0, 0.8, radius))


func _build_trees_and_rocks() -> void:
	var placed := 0
	var tries := 0
	while placed < 45 and tries < 800:
		tries += 1
		var p := Vector3(_rng.randf_range(-56, 56), 0, _rng.randf_range(-44, 14))
		if absf(p.x) < 6.0:
			continue
		var too_close := false
		for g in GRASS_POSITIONS:
			if p.distance_to(g) < 6.0:
				too_close = true
		if too_close:
			continue
		_build_tree(p)
		placed += 1
	for i in 30:
		var r := Vector3(_rng.randf_range(-56, 56), 0.12, _rng.randf_range(-46, 40))
		if absf(r.x) < 3.0:
			continue
		var rock := SphereMesh.new()
		rock.radius = _rng.randf_range(0.3, 0.7)
		rock.height = rock.radius * 1.2
		_add_mesh(self, rock, Color(0.52, 0.5, 0.46), r)


func _build_tree(pos: Vector3) -> void:
	# Flat-topped acacia-style placeholder
	var body := StaticBody3D.new()
	body.position = pos
	add_child(body)
	var cs := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 0.35
	shape.height = 3.2
	cs.shape = shape
	cs.position.y = 1.6
	body.add_child(cs)
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.2
	trunk.bottom_radius = 0.34
	trunk.height = 3.2
	_add_mesh(body, trunk, Color(0.36, 0.26, 0.17), Vector3(0, 1.6, 0))
	var canopy := SphereMesh.new()
	canopy.radius = _rng.randf_range(1.8, 2.6)
	canopy.height = canopy.radius * 0.8
	var g := _rng.randf_range(-0.06, 0.06)
	_add_mesh(body, canopy, Color(0.25 + g, 0.43 + g, 0.2), Vector3(0, 3.5, 0))


func _build_path_cairns() -> void:
	# Little stone stacks along the path = navigation breadcrumbs toward the north
	for z in [8.0, -4.0, -16.0, -28.0, -40.0]:
		for i in 3:
			var s := SphereMesh.new()
			s.radius = 0.38 - i * 0.09
			s.height = s.radius * 1.3
			_add_mesh(self, s, Color(0.55, 0.53, 0.5), Vector3(2.8 + i * 0.03, 0.12 + i * 0.22, z))


func _build_grass() -> void:
	for pos in GRASS_POSITIONS:
		var n = InteractableScript.new()
		n.position = pos
		n.radius = 2.4
		add_child(n)
		for i in 9:
			var blade := CylinderMesh.new()
			blade.top_radius = 0.0
			blade.bottom_radius = 0.06
			blade.height = 1.0
			var a := i * TAU / 9.0
			var mi := _add_mesh(n, blade, Color(0.55, 0.7, 0.24), Vector3(cos(a) * 0.25, 0.5, sin(a) * 0.25))
			mi.rotation = Vector3(sin(a) * 0.3, 0, -cos(a) * 0.3)
		# Soft golden column so the pickup is easy to spot from a distance
		var glow := MeshInstance3D.new()
		var gm := CylinderMesh.new()
		gm.top_radius = 0.2
		gm.bottom_radius = 0.2
		gm.height = 5.0
		glow.mesh = gm
		var glow_mat := StandardMaterial3D.new()
		glow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		glow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		glow_mat.albedo_color = Color(1.0, 0.85, 0.35, 0.25)
		glow_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		glow.material_override = glow_mat
		glow.position.y = 2.5
		n.add_child(glow)
		n.interacted.connect(_on_grass_interacted.bind(n))
		grass_nodes.append(n)


func _build_viewpoint() -> void:
	# Low stone ledge along the cliff edge + a wooden marker post
	for i in 9:
		var s := BoxMesh.new()
		s.size = Vector3(1.4, 0.5 + (i % 3) * 0.15, 0.8)
		_add_mesh(self, s, Color(0.5, 0.48, 0.44), Vector3(-6.0 + i * 1.5, 0.3, -48.6))
	var post := BoxMesh.new()
	post.size = Vector3(0.25, 2.2, 0.25)
	_add_mesh(self, post, Color(0.4, 0.28, 0.18), Vector3(2.4, 1.1, -45.5))
	var board := BoxMesh.new()
	board.size = Vector3(1.2, 0.5, 0.1)
	_add_mesh(self, board, Color(0.52, 0.38, 0.24), Vector3(2.4, 1.9, -45.5))

	look_spot = InteractableScript.new()
	look_spot.position = Vector3(0, 0, -46.5)
	look_spot.radius = 6.0
	look_spot.enabled = false
	add_child(look_spot)
	look_spot.interacted.connect(_on_lookout)


func _build_hana() -> void:
	hana = InteractableScript.new()
	hana.position = Vector3(5.0, 0, 30.5)
	hana.radius = 3.4
	hana.rotation.y = PI
	add_child(hana)
	var body := CapsuleMesh.new()
	body.radius = 0.3
	body.height = 1.6
	_add_mesh(hana, body, Color(0.92, 0.89, 0.8), Vector3(0, 0.8, 0))
	var sash := BoxMesh.new()
	sash.size = Vector3(0.64, 0.12, 0.64)
	_add_mesh(hana, sash, Color(0.75, 0.25, 0.2), Vector3(0, 1.1, 0))
	var head := SphereMesh.new()
	head.radius = 0.18
	head.height = 0.36
	_add_mesh(hana, head, Color(0.4, 0.26, 0.18), Vector3(0, 1.55, 0))
	var nose := BoxMesh.new()
	nose.size = Vector3(0.08, 0.08, 0.12)
	_add_mesh(hana, nose, Color(0.3, 0.2, 0.14), Vector3(0, 1.53, 0.18))
	var label := Label3D.new()
	label.text = Game.t("hana.name")
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.pixel_size = 0.005
	label.font_size = 56
	label.outline_size = 14
	label.position = Vector3(0, 2.0, 0)
	hana.add_child(label)
	# Solid so the player can't walk through her
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.4
	cap.height = 1.7
	cs.shape = cap
	cs.position.y = 0.85
	sb.add_child(cs)
	hana.add_child(sb)
	hana.interacted.connect(_on_hana_interacted)


func _build_player() -> void:
	player = PlayerScript.new()
	player.position = Vector3(0, 0.2, 40)
	add_child(player)
	player.prompt_changed.connect(_on_prompt_changed)


# =====================================================================
# UI (all built in code)
# =====================================================================
func _build_ui() -> void:
	var ui := CanvasLayer.new()
	add_child(ui)

	# Objective + direction arrow (top-left)
	var obj_panel := PanelContainer.new()
	obj_panel.add_theme_stylebox_override("panel", Game.make_panel_style(0.65))
	obj_panel.position = Vector2(16, 16)
	ui.add_child(obj_panel)
	var obj_box := VBoxContainer.new()
	obj_panel.add_child(obj_box)
	_objective_label = Label.new()
	Game.style_text(_objective_label, 20)
	obj_box.add_child(_objective_label)
	_nav_box = HBoxContainer.new()
	obj_box.add_child(_nav_box)
	_arrow = Control.new()
	_arrow.custom_minimum_size = Vector2(36, 36)
	_arrow.pivot_offset = Vector2(18, 18)
	_arrow.draw.connect(_draw_arrow)
	_nav_box.add_child(_arrow)
	_dist_label = Label.new()
	Game.style_text(_dist_label, 18)
	_nav_box.add_child(_dist_label)

	# Interaction prompt (bottom center)
	_prompt_label = Label.new()
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_prompt_label.add_theme_constant_override("outline_size", 8)
	Game.style_text(_prompt_label, 24)
	_bottom_strip(_prompt_label, -150, -100)
	_prompt_label.visible = false
	ui.add_child(_prompt_label)

	# Toast (top center)
	_toast_label = Label.new()
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_toast_label.add_theme_constant_override("outline_size", 8)
	Game.style_text(_toast_label, 26)
	_toast_label.anchor_right = 1.0
	_toast_label.offset_top = 70
	_toast_label.visible = false
	ui.add_child(_toast_label)

	# Dialogue panel (bottom)
	_dialogue_panel = PanelContainer.new()
	_dialogue_panel.add_theme_stylebox_override("panel", Game.make_panel_style(0.88))
	_dialogue_panel.anchor_left = 0.12
	_dialogue_panel.anchor_right = 0.88
	_dialogue_panel.anchor_top = 1.0
	_dialogue_panel.anchor_bottom = 1.0
	_dialogue_panel.offset_top = -190
	_dialogue_panel.offset_bottom = -28
	_dialogue_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_dialogue_panel.visible = false
	ui.add_child(_dialogue_panel)
	var dbox := VBoxContainer.new()
	dbox.add_theme_constant_override("separation", 8)
	_dialogue_panel.add_child(dbox)
	_speaker_label = Label.new()
	_speaker_label.add_theme_color_override("font_color", Color(1.0, 0.82, 0.45))
	Game.style_text(_speaker_label, 22)
	dbox.add_child(_speaker_label)
	_text_label = Label.new()
	_text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	Game.style_text(_text_label, 22)
	dbox.add_child(_text_label)
	var hint := Label.new()
	hint.text = Game.t("ui.continue")
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint.add_theme_color_override("font_color", Color(0.75, 0.75, 0.7))
	Game.style_text(hint, 16)
	dbox.add_child(hint)

	_pause_panel = _build_overlay(ui)
	var pbox := _overlay_box(_pause_panel)
	pbox.add_child(_centered_label(Game.t("ui.paused"), 34))
	var resume := _button(Game.t("ui.resume"), 22, _toggle_pause)
	pbox.add_child(resume)
	_text_btn = _button("", 20, _on_text_size_pressed)
	pbox.add_child(_text_btn)
	pbox.add_child(_button(Game.t("ui.main_menu"), 20, _go_menu))
	_update_text_btn()

	_end_panel = _build_overlay(ui)
	var ebox := _overlay_box(_end_panel)
	ebox.custom_minimum_size = Vector2(560, 0)
	ebox.add_child(_centered_label(Game.t("end.title"), 36))
	var body := Label.new()
	body.text = Game.t("end.body")
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	Game.style_text(body, 18)
	ebox.add_child(body)
	ebox.add_child(_button(Game.t("ui.play_again"), 22, _play_again))
	ebox.add_child(_button(Game.t("ui.main_menu"), 20, _go_menu))
	ebox.add_child(_button(Game.t("menu.quit"), 20, func(): get_tree().quit()))


func _build_overlay(ui: CanvasLayer) -> Control:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.visible = false
	ui.add_child(dim)
	return dim


func _overlay_box(overlay: Control) -> VBoxContainer:
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", Game.make_panel_style(0.95))
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(360, 0)
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)
	return box


func _centered_label(text: String, size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_color_override("font_color", Color(0.96, 0.78, 0.35))
	Game.style_text(l, size)
	return l


func _button(text: String, size: int, callback: Callable) -> Button:
	var b := Button.new()
	b.text = text
	Game.style_text(b, size)
	b.pressed.connect(callback)
	return b


func _bottom_strip(c: Control, top_off: float, bottom_off: float) -> void:
	c.anchor_left = 0.0
	c.anchor_right = 1.0
	c.anchor_top = 1.0
	c.anchor_bottom = 1.0
	c.offset_left = 0.0
	c.offset_right = 0.0
	c.offset_top = top_off
	c.offset_bottom = bottom_off


func _draw_arrow() -> void:
	_arrow.draw_colored_polygon(
		PackedVector2Array([Vector2(18, 3), Vector2(32, 32), Vector2(18, 25), Vector2(4, 32)]),
		Color(1.0, 0.82, 0.35))


# =====================================================================
# State -> UI / world
# =====================================================================
func _refresh_state() -> void:
	_objective_label.text = Game.objective_text()
	look_spot.enabled = Game.stage == Game.Stage.TRAVEL
	look_spot.prompt_text = Game.t("ui.prompt") % Game.t("prompt.lookout")
	match Game.stage:
		Game.Stage.RETURN:
			hana.prompt_text = Game.t("ui.prompt") % Game.t("prompt.give")
		_:
			hana.prompt_text = Game.t("ui.prompt") % Game.t("prompt.talk")
	for g in grass_nodes:
		g.prompt_text = Game.t("ui.prompt") % Game.t("prompt.grass")


func _on_prompt_changed(text: String) -> void:
	_prompt_label.text = text
	_prompt_label.visible = text != "" and not _in_dialogue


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
			return look_spot.global_position
	return null


func _process(delta: float) -> void:
	if get_tree().paused:
		return
	if _toast_time > 0.0:
		_toast_time -= delta
		if _toast_time <= 0.0:
			_toast_label.visible = false

	var tgt = _target_position()
	if tgt == null or _in_dialogue or _end_panel.visible:
		_nav_box.visible = false
	else:
		var to: Vector3 = tgt - player.global_position
		to.y = 0.0
		_dist_label.text = " %d m" % int(to.length())
		if to.length() > 0.5:
			var yaw: float = player.get_yaw()
			var fwd := Vector3(-sin(yaw), 0.0, -cos(yaw))
			_arrow.rotation = -fwd.signed_angle_to(to.normalized(), Vector3.UP)
		_nav_box.visible = true

	# Hana turns to face the player when nearby
	var d: Vector3 = player.global_position - hana.global_position
	d.y = 0.0
	if d.length() < 7.0 and d.length() > 0.1:
		hana.rotation.y = lerp_angle(hana.rotation.y, atan2(d.x, d.z), 5.0 * delta)


func _show_toast(text: String) -> void:
	_toast_label.text = text
	_toast_label.visible = true
	_toast_time = 3.0


# =====================================================================
# Interactions
# =====================================================================
func _on_grass_interacted(_who, g) -> void:
	if not g.enabled:
		return
	g.enabled = false
	g.visible = false
	Game.grass_collected += 1
	if Game.grass_collected >= Game.GRASS_NEEDED:
		_show_toast(Game.t("toast.grass_done"))
		Game.set_stage(Game.Stage.RETURN)
	else:
		_show_toast(Game.tf("toast.grass", [Game.grass_collected, Game.GRASS_NEEDED]))
		Game.notify_progress()


func _on_hana_interacted(_who) -> void:
	match Game.stage:
		Game.Stage.START:
			start_dialogue(HANA_INTRO, func(): Game.set_stage(Game.Stage.COLLECT))
		Game.Stage.COLLECT:
			start_dialogue([["hana.name", "hana.collect_reminder", [Game.grass_collected, Game.GRASS_NEEDED]]])
		Game.Stage.RETURN:
			start_dialogue(HANA_RETURN, func(): Game.set_stage(Game.Stage.TRAVEL))
		Game.Stage.TRAVEL:
			start_dialogue([["hana.name", "hana.travel_reminder"]])


func _on_lookout(_who) -> void:
	if Game.stage != Game.Stage.TRAVEL:
		return
	start_dialogue(VIEW_STORY, _finish_journey)


func _finish_journey() -> void:
	Game.set_stage(Game.Stage.DONE)
	player.input_enabled = false
	_end_panel.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


# =====================================================================
# Dialogue
# =====================================================================
func start_dialogue(lines: Array, done: Callable = Callable()) -> void:
	_dialogue_lines = lines
	_dialogue_index = 0
	_dialogue_done = done
	_in_dialogue = true
	player.input_enabled = false
	_prompt_label.visible = false
	_dialogue_panel.visible = true
	_show_line()


func _show_line() -> void:
	var line: Array = _dialogue_lines[_dialogue_index]
	_speaker_label.text = Game.t(line[0])
	_speaker_label.visible = _speaker_label.text != ""
	var text := Game.t(line[1])
	if line.size() > 2:
		text = text % line[2]
	_text_label.text = text


func _advance_dialogue() -> void:
	_dialogue_index += 1
	if _dialogue_index >= _dialogue_lines.size():
		_end_dialogue()
	else:
		_show_line()


func _end_dialogue() -> void:
	_in_dialogue = false
	_dialogue_panel.visible = false
	var cb := _dialogue_done
	_dialogue_done = Callable()
	if cb.is_valid():
		cb.call()
	# Wait one frame so the same key press can't immediately re-trigger an interaction
	await get_tree().process_frame
	if not _in_dialogue and not _end_panel.visible and not get_tree().paused:
		player.input_enabled = true


# =====================================================================
# Input, pause, navigation
# =====================================================================
func _unhandled_input(event: InputEvent) -> void:
	if _end_panel.visible:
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


func _toggle_pause() -> void:
	var now_paused := not get_tree().paused
	get_tree().paused = now_paused
	_pause_panel.visible = now_paused
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if now_paused else Input.MOUSE_MODE_CAPTURED
	if not now_paused and not _in_dialogue:
		player.input_enabled = true


func _on_text_size_pressed() -> void:
	if Game.text_scale > 1.1:
		Game.set_text_scale(Game.TEXT_SCALE_NORMAL)
	else:
		Game.set_text_scale(Game.TEXT_SCALE_LARGE)
	_update_text_btn()


func _update_text_btn() -> void:
	_text_btn.text = Game.t("ui.text_large") if Game.text_scale > 1.1 else Game.t("ui.text_normal")


func _go_menu() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")


func _play_again() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()
