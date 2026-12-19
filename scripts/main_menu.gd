extends Control
## Main menu (two columns so it fits 1280x720 and smaller): title + region + start on the left,
## "You in the game" appearance picker + language + controls on the right.

const WORLD_SCENE := "res://scenes/world.tscn"
const REGION_SCENE := "res://scenes/region_world.tscn"

var _region_opt: OptionButton
var _region_info: Label
var _start_btn: Button
var _guard_btn: Button


func _label(text: String, size: int, color: Color, wrap: bool = true, min_w: float = 0.0) -> Label:
	var l := Label.new()
	l.text = text
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = min_w if min_w > 0.0 else 100.0
	l.add_theme_color_override("font_color", color)
	Game.style_text(l, size)
	return l


func _ready() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Sfx.stop_world_audio()

	var bg := ColorRect.new()
	bg.color = Color(0.15, 0.11, 0.08)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	# Original dawn palette built with native UI nodes for a crisp responsive menu.
	var gradient := Gradient.new()
	gradient.set_color(0, Color("17253a"))
	gradient.add_point(0.52, Color("59445a"))
	gradient.set_color(1, Color("d28a58"))
	var gradient_texture := GradientTexture2D.new()
	gradient_texture.gradient = gradient
	gradient_texture.fill_from = Vector2(0.5, 0.0)
	gradient_texture.fill_to = Vector2(0.5, 1.0)
	var sky := TextureRect.new()
	sky.texture = gradient_texture
	sky.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sky.stretch_mode = TextureRect.STRETCH_SCALE
	sky.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sky)
	var horizon := ColorRect.new()
	horizon.color = Color(0.13, 0.20, 0.19, 0.48)
	horizon.anchor_top = 0.79
	horizon.anchor_bottom = 1.0
	horizon.anchor_right = 1.0
	horizon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(horizon)
	var sun := Panel.new()
	sun.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	sun.position = Vector2(-190, -230)
	sun.size = Vector2(88, 88)
	sun.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sun_style := StyleBoxFlat.new()
	sun_style.bg_color = Color(1.0, 0.76, 0.42, 0.88)
	sun_style.set_corner_radius_all(44)
	sun.add_theme_stylebox_override("panel", sun_style)
	add_child(sun)

	var scroll := ScrollContainer.new()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 28)
	scroll.add_child(margin)
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 40)
	cols.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_child(cols)

	# ---- left column
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 12)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.custom_minimum_size.x = 520
	cols.add_child(left)
	left.add_child(_label(Game.t("menu.title"), 42, Color(0.96, 0.78, 0.35), true, 500))
	left.add_child(_label(Game.t("menu.subtitle"), 18, Color(0.8, 0.75, 0.65)))
	left.add_child(_label(Game.t("menu.region") + ":", 17, Color(0.9, 0.9, 0.85)))
	_region_opt = OptionButton.new()
	for r in Game.regions:
		_region_opt.add_item(Game.t("region.%s.name" % r["id"]))
	Game.style_text(_region_opt, 17)
	_region_opt.item_selected.connect(_on_region_selected)
	left.add_child(_region_opt)
	_region_info = _label("", 15, Color(0.85, 0.85, 0.8))
	left.add_child(_region_info)
	_start_btn = Button.new()
	_start_btn.text = Game.t("menu.start")
	Game.style_text(_start_btn, 24)
	_start_btn.pressed.connect(_on_start)
	left.add_child(_start_btn)
	var guard := Button.new()
	guard.text = Game.t("menu.guard")
	Game.style_text(guard, 20)
	guard.pressed.connect(func():
		Game.mode = "guard"
		Sfx.play("ui_confirm")
		get_tree().change_scene_to_file(WORLD_SCENE))
	left.add_child(guard)
	_guard_btn = guard
	var quit := Button.new()
	quit.text = Game.t("menu.quit")
	Game.style_text(quit, 18)
	quit.pressed.connect(func(): get_tree().quit())
	left.add_child(quit)

	# ---- right column
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 10)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.custom_minimum_size.x = 380
	cols.add_child(right)
	right.add_child(_label(Game.t("menu.you"), 20, Color(0.96, 0.78, 0.35)))
	right.add_child(_picker(Game.t("menu.skin"), ["1", "2", "3", "4", "5"], "skin"))
	right.add_child(_picker(Game.t("menu.hair"), [Game.t("hair.short"), Game.t("hair.afro"), Game.t("hair.braids"), Game.t("hair.bun"), Game.t("hair.cap")], "hair"))
	right.add_child(_picker(Game.t("menu.jacket"), [Game.t("color.blue"), Game.t("color.red"), Game.t("color.green"), Game.t("color.yellow")], "jacket"))

	var q_row := HBoxContainer.new()
	q_row.add_child(_label(Game.t("menu.quality") + ":", 16, Color(0.9, 0.9, 0.85), false))
	var q_opt := OptionButton.new()
	for k in ["quality.low", "quality.med", "quality.high"]:
		q_opt.add_item(Game.t(k))
	q_opt.select(Game.quality)
	q_opt.item_selected.connect(func(i): Game.quality = i)
	Game.style_text(q_opt, 15)
	q_row.add_child(q_opt)
	right.add_child(q_row)
	var lang_row := HBoxContainer.new()
	lang_row.add_child(_label(Game.t("menu.language") + ":", 16, Color(0.9, 0.9, 0.85), false))
	var opt := OptionButton.new()
	var codes: Array = Game.LANGUAGES.keys()
	for code in codes:
		opt.add_item(Game.LANGUAGES[code])
	opt.select(codes.find(Game.language))
	opt.item_selected.connect(func(i):
		Game.load_language(codes[i])
		get_tree().reload_current_scene())
	Game.style_text(opt, 15)
	lang_row.add_child(opt)
	right.add_child(lang_row)
	right.add_child(_label(Game.t("menu.controls"), 14, Color(0.85, 0.85, 0.8)))
	right.add_child(_label(Game.t("menu.fiction"), 13, Color(0.7, 0.68, 0.6)))

	_on_region_selected(0)
	_start_btn.grab_focus()


func _picker(title: String, options: Array, key: String) -> Control:
	var row := HBoxContainer.new()
	var l := _label(title, 16, Color(0.9, 0.9, 0.85), false)
	l.custom_minimum_size.x = 110
	row.add_child(l)
	var opt := OptionButton.new()
	for o in options:
		opt.add_item(o)
	opt.select(int(Game.player_look[key]))
	opt.item_selected.connect(func(i): Game.player_look[key] = i)
	Game.style_text(opt, 16)
	opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(opt)
	return row


func _on_region_selected(index: int) -> void:
	var r: Dictionary = Game.regions[index]
	Game.region = r["id"]
	var status := Game.t("region.status.playable") if r["playable"] else Game.t("region.status.planned")
	if Game.completed_regions.has(String(r["id"])):
		status += " · " + Game.t("region.status.completed")
	_region_info.text = Game.t("region.%s.summary" % r["id"]) + "\n[" + status + "]"
	_start_btn.disabled = not r["playable"]
	_guard_btn.visible = r["id"] == "amhara"


func _on_start() -> void:
	Game.mode = "story"
	Sfx.play("ui_confirm")
	get_tree().change_scene_to_file(WORLD_SCENE if Game.region == "amhara" else REGION_SCENE)
