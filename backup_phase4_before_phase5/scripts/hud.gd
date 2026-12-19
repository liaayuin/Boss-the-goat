extends CanvasLayer
## All 2D UI: objective + arrow, prompts, toasts, subtitles, typewriter dialogue, phone (Abay Buddy) messages,
## signal bars, photo flash, pause + end screens. World script drives it through the methods below.

signal resume_pressed
signal menu_pressed
signal again_pressed
signal text_size_pressed
signal guard_pressed
signal passport_closed
signal shop_buy(id: String)
signal shop_closed
signal typed(char_index: int)     # emitted as dialogue text types out (for voice blips)

var _objective: Label
var _nav_box: HBoxContainer
var _arrow: Control
var _dist: Label
var _prompt: Label
var _toast: Label
var _toast_t := 0.0
var _sub: PanelContainer
var _sub_speaker: Label
var _sub_text: Label
var _sub_t := 0.0
var _dlg: PanelContainer
var _dlg_speaker: Label
var _dlg_text: Label
var _dlg_hint: Label
var _typing := false
var _type_pos := 0.0
var _type_last := -1
var _phone: PanelContainer
var _phone_text: Label
var _phone_t := 0.0
var _bars := 0
var _bars_ctl: Control
var _flash: ColorRect
var _pause: Control
var _end: Control
var _text_btn: Button
var _help: Label
var _status: Label
var _beans: Label
var _boss: ProgressBar
var _shout: ProgressBar
var _shop: Control
var _shop_box: VBoxContainer
var _passport: Control
var _passport_count: Label
var _passport_text: Label
var _end_title: Label
var _end_body: Label
var _end_guard: Button


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 5
	_build()


# ---------------------------------------------------------------- building
func _label(text: String = "", size: int = 20, color: Color = Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_color_override("font_color", color)
	Game.style_text(l, size)
	return l


func _outlined(l: Label) -> void:
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 8)


func _bottom(c: Control, l: float, r: float, top: float, bottom: float) -> void:
	c.anchor_left = l
	c.anchor_right = r
	c.anchor_top = 1.0
	c.anchor_bottom = 1.0
	c.offset_left = 0
	c.offset_right = 0
	c.offset_top = top
	c.offset_bottom = bottom
	c.grow_vertical = Control.GROW_DIRECTION_BEGIN


func _build() -> void:
	# objective + arrow (top-left)
	var op := PanelContainer.new()
	op.add_theme_stylebox_override("panel", Game.make_panel_style(0.62))
	op.position = Vector2(14, 14)
	add_child(op)
	var ob := VBoxContainer.new()
	op.add_child(ob)
	_objective = _label("", 20)
	_objective.custom_minimum_size.x = 280
	_objective.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ob.add_child(_objective)
	_nav_box = HBoxContainer.new()
	ob.add_child(_nav_box)
	_arrow = Control.new()
	_arrow.custom_minimum_size = Vector2(34, 34)
	_arrow.pivot_offset = Vector2(17, 17)
	_arrow.draw.connect(func(): _arrow.draw_colored_polygon(PackedVector2Array([Vector2(17, 2), Vector2(31, 31), Vector2(17, 23), Vector2(3, 31)]), Color(1.0, 0.82, 0.35)))
	_nav_box.add_child(_arrow)
	_dist = _label("", 18)
	_nav_box.add_child(_dist)
	_help = _label("", 14, Color(0.85, 0.85, 0.8))
	ob.add_child(_help)

	# signal bars (top-right)
	_bars_ctl = Control.new()
	_bars_ctl.custom_minimum_size = Vector2(40, 28)
	_bars_ctl.anchor_left = 1.0
	_bars_ctl.anchor_right = 1.0
	_bars_ctl.offset_left = -60
	_bars_ctl.offset_right = -16
	_bars_ctl.offset_top = 16
	_bars_ctl.offset_bottom = 44
	_bars_ctl.draw.connect(_draw_bars)
	add_child(_bars_ctl)

	# phone / Abay Buddy messages (top-right under bars)
	_phone = PanelContainer.new()
	var sb := Game.make_panel_style(0.9)
	sb.bg_color = Color(0.1, 0.12, 0.2, 0.92)
	sb.set_corner_radius_all(16)
	_phone.add_theme_stylebox_override("panel", sb)
	_phone.anchor_left = 1.0
	_phone.anchor_right = 1.0
	_phone.offset_left = -380
	_phone.offset_right = -14
	_phone.offset_top = 54
	_phone.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_phone.visible = false
	add_child(_phone)
	var pv := VBoxContainer.new()
	_phone.add_child(pv)
	pv.add_child(_label(Game.t("claude.app"), 14, Color(0.95, 0.65, 0.45)))
	_phone_text = _label("", 18, Color(0.93, 0.95, 1.0))
	_phone_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_phone_text.custom_minimum_size.x = 330
	pv.add_child(_phone_text)

	# prompt + toast
	_prompt = _label("", 24)
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_outlined(_prompt)
	_bottom(_prompt, 0.0, 1.0, -150, -100)
	_prompt.visible = false
	add_child(_prompt)
	_toast = _label("", 26)
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_outlined(_toast)
	_toast.anchor_right = 1.0
	_toast.offset_top = 80
	_toast.visible = false
	add_child(_toast)

	# subtitles (non-blocking)
	_sub = PanelContainer.new()
	_sub.add_theme_stylebox_override("panel", Game.make_panel_style(0.8))
	_bottom(_sub, 0.15, 0.85, -170, -40)
	_sub.visible = false
	add_child(_sub)
	var sv := VBoxContainer.new()
	_sub.add_child(sv)
	_sub_speaker = _label("", 20, Color(1.0, 0.82, 0.45))
	sv.add_child(_sub_speaker)
	_sub_text = _label("", 20)
	_sub_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sv.add_child(_sub_text)

	# dialogue
	_dlg = PanelContainer.new()
	_dlg.add_theme_stylebox_override("panel", Game.make_panel_style(0.9))
	_bottom(_dlg, 0.12, 0.88, -200, -28)
	_dlg.visible = false
	add_child(_dlg)
	var dv := VBoxContainer.new()
	dv.add_theme_constant_override("separation", 8)
	_dlg.add_child(dv)
	_dlg_speaker = _label("", 22, Color(1.0, 0.82, 0.45))
	dv.add_child(_dlg_speaker)
	_dlg_text = _label("", 22)
	_dlg_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dv.add_child(_dlg_text)
	_dlg_hint = _label(Game.t("ui.continue"), 16, Color(0.75, 0.75, 0.7))
	_dlg_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	dv.add_child(_dlg_hint)

	# photo flash
	_flash = ColorRect.new()
	_flash.color = Color(1, 1, 1, 0)
	_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_flash)

	_pause = _overlay()
	var pb := _overlay_box(_pause)
	pb.add_child(_centered(Game.t("ui.paused"), 34))
	pb.add_child(_button(Game.t("ui.resume"), 22, func(): resume_pressed.emit()))
	_text_btn = _button("", 20, func(): text_size_pressed.emit())
	pb.add_child(_text_btn)
	pb.add_child(_slider(Game.t("ui.music"), Sfx.music_volume, func(v): Sfx.set_music_volume(v)))
	pb.add_child(_slider(Game.t("ui.sound"), Sfx.sfx_volume, func(v): Sfx.set_sfx_volume(v)))
	pb.add_child(_button(Game.t("ui.main_menu"), 20, func(): menu_pressed.emit()))
	pb.add_child(_label(Game.t("ui.controls_help"), 14, Color(0.8, 0.8, 0.75)))
	update_text_button()

	_end = _overlay()
	var eb := _overlay_box(_end)
	eb.custom_minimum_size = Vector2(560, 0)
	_end_title = _centered(Game.t("end.title"), 36)
	eb.add_child(_end_title)
	_end_body = _label(Game.t("end.body"), 18)
	_end_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	eb.add_child(_end_body)
	_end_guard = _button(Game.t("menu.guard"), 22, func(): guard_pressed.emit())
	eb.add_child(_end_guard)
	eb.add_child(_button(Game.t("ui.play_again"), 22, func(): again_pressed.emit()))
	eb.add_child(_button(Game.t("ui.main_menu"), 20, func(): menu_pressed.emit()))
	eb.add_child(_button(Game.t("menu.quit"), 20, func(): get_tree().quit()))

	# status / beans / boss bar / shout cooldown
	_status = _label("", 22, Color(1.0, 0.92, 0.7))
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_outlined(_status)
	_status.anchor_right = 1.0
	_status.offset_top = 14
	add_child(_status)
	_beans = _label("", 20, Color(1.0, 0.7, 0.55))
	_beans.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_outlined(_beans)
	_beans.anchor_right = 1.0
	_beans.offset_top = 46
	add_child(_beans)
	_boss = ProgressBar.new()
	_boss.min_value = 0.0
	_boss.max_value = 1.0
	_boss.show_percentage = false
	_boss.custom_minimum_size = Vector2(360, 18)
	_boss.anchor_left = 0.5
	_boss.anchor_right = 0.5
	_boss.offset_left = -180
	_boss.offset_right = 180
	_boss.offset_top = 78
	_boss.offset_bottom = 96
	_boss.visible = false
	add_child(_boss)
	_shout = ProgressBar.new()
	_shout.min_value = 0.0
	_shout.max_value = 1.0
	_shout.value = 1.0
	_shout.show_percentage = false
	_shout.custom_minimum_size = Vector2(150, 14)
	_shout.anchor_top = 1.0
	_shout.anchor_bottom = 1.0
	_shout.offset_left = 16
	_shout.offset_right = 166
	_shout.offset_top = -34
	_shout.offset_bottom = -20
	add_child(_shout)
	var sl := _label(Game.t("hud.shout"), 14, Color(0.9, 0.9, 0.85))
	sl.anchor_top = 1.0
	sl.anchor_bottom = 1.0
	sl.offset_left = 16
	sl.offset_top = -58
	sl.offset_bottom = -36
	add_child(sl)

	_shop = _overlay()
	_shop_box = _overlay_box(_shop)
	_shop_box.custom_minimum_size = Vector2(520, 0)

	_passport = _overlay()
	var passport_box := _overlay_box(_passport)
	passport_box.custom_minimum_size = Vector2(560, 0)
	passport_box.add_child(_centered(Game.t("passport.title"), 30))
	_passport_count = _label("", 18, Color(1.0, 0.82, 0.45))
	_passport_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	passport_box.add_child(_passport_count)
	_passport_text = _label("", 17)
	_passport_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_passport_text.custom_minimum_size.x = 500
	passport_box.add_child(_passport_text)
	passport_box.add_child(_label(Game.t("passport.help"), 14, Color(0.8, 0.8, 0.75)))
	passport_box.add_child(_button(Game.t("passport.close"), 20, func(): passport_closed.emit()))
	refresh_passport()


func _overlay() -> Control:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.visible = false
	add_child(dim)
	return dim


func _overlay_box(ov: Control) -> VBoxContainer:
	var c := CenterContainer.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ov.add_child(c)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Game.make_panel_style(0.95))
	c.add_child(p)
	var b := VBoxContainer.new()
	b.custom_minimum_size = Vector2(380, 0)
	b.add_theme_constant_override("separation", 10)
	p.add_child(b)
	return b


func _centered(text: String, size: int) -> Label:
	var l := _label(text, size, Color(0.96, 0.78, 0.35))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


func _button(text: String, size: int, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	Game.style_text(b, size)
	b.pressed.connect(cb)
	return b


func _slider(text: String, value: float, cb: Callable) -> Control:
	var row := HBoxContainer.new()
	var l := _label(text, 18)
	l.custom_minimum_size.x = 110
	row.add_child(l)
	var s := HSlider.new()
	s.min_value = 0.0
	s.max_value = 1.0
	s.step = 0.05
	s.value = value
	s.custom_minimum_size = Vector2(200, 24)
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.value_changed.connect(cb)
	row.add_child(s)
	return row


func _draw_bars() -> void:
	for i in 4:
		var h := 6.0 + i * 5.0
		var col := Color(1, 1, 1, 0.95) if i < _bars else Color(1, 1, 1, 0.25)
		_bars_ctl.draw_rect(Rect2(4 + i * 9.0, 28.0 - h, 6.0, h), col)
	if _bars == 0:
		_bars_ctl.draw_line(Vector2(2, 2), Vector2(40, 28), Color(1, 0.3, 0.25), 2.0)


# ---------------------------------------------------------------- API
func set_objective(text: String) -> void:
	_objective.text = text


func set_help(text: String) -> void:
	_help.text = text


func set_nav(show: bool, angle: float = 0.0, dist_text: String = "") -> void:
	_nav_box.visible = show
	_arrow.rotation = angle
	_dist.text = dist_text


func set_prompt(text: String) -> void:
	_prompt.text = text
	_prompt.visible = text != "" and not _dlg.visible


func toast(text: String, secs: float = 3.0) -> void:
	_toast.text = text
	_toast.visible = true
	_toast_t = secs


func subtitle(speaker: String, text: String, secs: float = 7.0) -> void:
	_sub_speaker.text = speaker
	_sub_speaker.visible = speaker != ""
	_sub_text.text = text
	_sub.visible = not _dlg.visible
	_sub_t = secs


func phone_message(text: String, secs: float = 7.0) -> void:
	_phone_text.text = text
	_phone.visible = true
	_phone_t = secs


func set_bars(n: int) -> void:
	if n != _bars:
		_bars = n
		_bars_ctl.queue_redraw()


func flash() -> void:
	_flash.color = Color(1, 1, 1, 0.9)
	var tw := create_tween()
	tw.tween_property(_flash, "color:a", 0.0, 0.55)


# dialogue with typewriter -----------------------------------------------------
func show_dialogue(speaker: String, text: String) -> void:
	_sub.visible = false
	_dlg.visible = true
	_prompt.visible = false
	_dlg_speaker.text = speaker
	_dlg_speaker.visible = speaker != ""
	_dlg_text.text = text
	_dlg_text.visible_characters = 0
	_type_pos = 0.0
	_type_last = -1
	_typing = true


func is_typing() -> bool:
	return _typing


func finish_typing() -> void:
	_dlg_text.visible_characters = -1
	_typing = false


func hide_dialogue() -> void:
	_dlg.visible = false
	_typing = false


func dialogue_visible() -> bool:
	return _dlg.visible


func show_pause(on: bool) -> void:
	_pause.visible = on


func show_end(on: bool) -> void:
	_end.visible = on


func end_visible() -> bool:
	return _end.visible


func update_text_button() -> void:
	_text_btn.text = Game.t("ui.text_large") if Game.text_scale > 1.1 else Game.t("ui.text_normal")


func _process(delta: float) -> void:
	if _toast_t > 0.0:
		_toast_t -= delta
		if _toast_t <= 0.0:
			_toast.visible = false
	if _sub_t > 0.0:
		_sub_t -= delta
		if _sub_t <= 0.0 or _dlg.visible:
			_sub.visible = false
			_sub_t = 0.0
	if _phone_t > 0.0:
		_phone_t -= delta
		if _phone_t <= 0.0:
			_phone.visible = false
	if _typing:
		_type_pos += delta * 55.0
		var n := int(_type_pos)
		var total := _dlg_text.get_total_character_count()
		if n >= total:
			finish_typing()
		else:
			_dlg_text.visible_characters = n
			if n != _type_last:
				_type_last = n
				typed.emit(n)


# ---------------------------------------------------------------- extras: status, beans, boss, shout, shop, end
func set_status(text: String) -> void:
	_status.text = text


func set_beans(n: int) -> void:
	_beans.text = Game.tf("hud.beans", [n])


func set_boss(frac: float, show: bool) -> void:
	_boss.visible = show
	_boss.value = frac


func set_shout_cd(ready_frac: float) -> void:
	_shout.value = ready_frac


func set_end(title: String, body: String, show_guard: bool) -> void:
	_end_title.text = title
	_end_body.text = body
	_end_guard.visible = show_guard


func set_passport_visible(on: bool) -> void:
	_passport.visible = on
	if on:
		refresh_passport()


func passport_visible() -> bool:
	return _passport.visible


func refresh_passport() -> void:
	var rows := PackedStringArray()
	for stamp_id in Game.PASSPORT_STAMP_KEYS:
		var earned := Game.passport_stamps.has(stamp_id)
		var mark := "[x]" if earned else "[ ]"
		rows.append("%s  %s" % [mark, Game.t("passport.stamp." + stamp_id)])
	_passport_count.text = Game.tf("passport.progress", [Game.passport_stamps.size(), Game.PASSPORT_STAMP_KEYS.size()])
	_passport_text.text = "\n".join(rows)


func shop_visible() -> bool:
	return _shop.visible


func show_shop(items: Array, beans: int) -> void:
	for c in _shop_box.get_children():
		c.queue_free()
	_shop_box.add_child(_centered(Game.t("shop.title"), 30))
	_shop_box.add_child(_label(Game.tf("hud.beans", [beans]), 20, Color(1.0, 0.7, 0.55)))
	for it in items:
		var row := HBoxContainer.new()
		var info := _label("%s  (%d/%d)\n%s" % [it["name"], it["level"], it["max"], it["desc"]], 16)
		info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info.custom_minimum_size.x = 340
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info)
		var b := Button.new()
		b.text = Game.t("shop.max") if it["level"] >= it["max"] else Game.tf("shop.buy", [it["cost"]])
		b.disabled = it["level"] >= it["max"] or it["cost"] > beans
		Game.style_text(b, 18)
		var id: String = it["id"]
		b.pressed.connect(func(): shop_buy.emit(id))
		row.add_child(b)
		_shop_box.add_child(row)
	_shop_box.add_child(_button(Game.t("shop.close"), 20, func(): shop_closed.emit()))
	_shop.visible = true


func hide_shop() -> void:
	_shop.visible = false


