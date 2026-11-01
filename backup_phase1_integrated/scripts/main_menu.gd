extends Control
## Simple code-built main menu: start, language (English only for now), quit.

const WORLD_SCENE := "res://scenes/world.tscn"


func _ready() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var bg := ColorRect.new()
	bg.color = Color(0.15, 0.11, 0.08)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(560, 0)
	box.add_theme_constant_override("separation", 14)
	center.add_child(box)

	var title := _label(Game.t("menu.title"), 46, Color(0.96, 0.78, 0.35))
	box.add_child(title)
	box.add_child(_label(Game.t("menu.subtitle"), 20, Color(0.8, 0.75, 0.65)))
	box.add_child(Control.new())

	var start := Button.new()
	start.text = Game.t("menu.start")
	Game.style_text(start, 24)
	start.pressed.connect(_on_start)
	box.add_child(start)

	var lang_row := HBoxContainer.new()
	lang_row.add_child(_label(Game.t("menu.language") + ":  ", 18, Color(0.9, 0.9, 0.85)))
	var opt := OptionButton.new()
	for code in Game.LANGUAGES:
		opt.add_item(Game.LANGUAGES[code])
	opt.add_item("Amharic (coming soon)")
	opt.add_item("Afaan Oromo (coming soon)")
	opt.set_item_disabled(1, true)
	opt.set_item_disabled(2, true)
	Game.style_text(opt, 18)
	lang_row.add_child(opt)
	box.add_child(lang_row)

	var quit := Button.new()
	quit.text = Game.t("menu.quit")
	Game.style_text(quit, 20)
	quit.pressed.connect(func(): get_tree().quit())
	box.add_child(quit)

	box.add_child(Control.new())
	box.add_child(_label(Game.t("menu.controls"), 16, Color(0.85, 0.85, 0.8)))
	box.add_child(_label(Game.t("menu.fiction"), 15, Color(0.7, 0.68, 0.6)))
	start.grab_focus()


func _label(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_color_override("font_color", color)
	Game.style_text(l, size)
	return l


func _on_start() -> void:
	get_tree().change_scene_to_file(WORLD_SCENE)
