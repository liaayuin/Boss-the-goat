extends Control
## Gebeta board overlay: you (bottom row) against Ayat Almaz / a shopkeeper (top row).

signal finished(result: Dictionary)

const LogicScript = preload("res://scripts/gebeta_logic.gd")

var logic
var opp_name := ""
var _btn: Array = []
var _status: Label
var _quip: Label
var _store_you: Label
var _store_opp: Label
var _rng := RandomNumberGenerator.new()
var _busy := false
var _quips := ["gebeta.quip_1", "gebeta.quip_2", "gebeta.quip_3", "gebeta.quip_4"]


func setup(opp_display_name: String) -> void:
	opp_name = opp_display_name
	_rng.randomize()
	logic = LogicScript.new()
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", Game.make_panel_style(0.96))
	center.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	panel.add_child(v)
	var title := _label(Game.t("gebeta.title"), 30, Color(0.96, 0.78, 0.35))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	_status = _label("", 20, Color(1, 0.95, 0.8))
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var rules := _label(Game.t("gebeta.rules"), 15, Color(0.88, 0.84, 0.75))
	rules.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rules.custom_minimum_size.x = 560
	v.add_child(rules)
	v.add_child(_status)
	var board := HBoxContainer.new()
	board.add_theme_constant_override("separation", 10)
	v.add_child(board)
	_store_opp = _store_label()
	board.add_child(_store_opp)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 10)
	board.add_child(rows)
	var top := HBoxContainer.new()
	var bottom := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	bottom.add_theme_constant_override("separation", 8)
	rows.add_child(top)
	rows.add_child(bottom)
	_btn.resize(14)
	for i in 6:   # opponent row shown right-to-left so 7 is above 5
		var b := _pit(12 - i)
		top.add_child(b)
	for i in 6:
		var b := _pit(i)
		bottom.add_child(b)
	_store_you = _store_label()
	board.add_child(_store_you)
	_quip = _label("", 18, Color(0.85, 0.9, 1.0))
	_quip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_quip.custom_minimum_size.x = 560
	v.add_child(_quip)
	var close := Button.new()
	close.text = Game.t("gebeta.close")
	Game.style_text(close, 18)
	close.pressed.connect(func(): _finish(false))
	v.add_child(close)
	_refresh()


func _label(t: String, size: int, col: Color) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_color_override("font_color", col)
	Game.style_text(l, size)
	return l


func _store_label() -> Label:
	var l := _label("0", 30, Color(1, 0.85, 0.5))
	l.custom_minimum_size = Vector2(70, 130)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.35, 0.22, 0.12)
	sb.set_corner_radius_all(35)
	l.add_theme_stylebox_override("normal", sb)
	return l


func _pit(i: int) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(72, 72)
	Game.style_text(b, 24)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.45, 0.30, 0.17)
	sb.set_corner_radius_all(36)
	b.add_theme_stylebox_override("normal", sb)
	var hov := sb.duplicate()
	hov.bg_color = Color(0.62, 0.42, 0.22)
	b.add_theme_stylebox_override("hover", hov)
	b.add_theme_stylebox_override("disabled", sb)
	b.pressed.connect(func(): _on_pit(i))
	_btn[i] = b
	return b


func _refresh() -> void:
	for i in 14:
		if i == 6 or i == 13:
			continue
		var b: Button = _btn[i]
		b.text = str(logic.pits[i])
		b.disabled = not (i <= 5 and logic.turn == 0 and logic.legal(i, 0) and not _busy)
	_store_you.text = str(logic.pits[6])
	_store_opp.text = str(logic.pits[13])
	if logic.over:
		var w: int = logic.winner()
		_status.text = Game.t("gebeta.win") if w == 0 else (Game.t("gebeta.lose") if w == 1 else Game.t("gebeta.draw"))
	else:
		_status.text = Game.t("gebeta.your_turn") if logic.turn == 0 else Game.tf("gebeta.their_turn", [opp_name])


func _on_pit(i: int) -> void:
	if _busy or logic.turn != 0 or not logic.play(i, 0):
		return
	Sfx.play("ui_click", -4.0)
	_after_move(0)


func _after_move(who: int) -> void:
	if logic.last_capture > 0:
		_quip.text = Game.tf("gebeta.capture", [logic.last_capture]) if who == 0 else Game.tf("gebeta.quip_cap", [opp_name, logic.last_capture])
		Sfx.play("pickup", -3.0)
	elif logic.last_extra:
		_quip.text = Game.t("gebeta.extra")
	else:
		_quip.text = Game.t(_quips[_rng.randi() % _quips.size()])
	_refresh()
	if logic.over:
		get_tree().create_timer(1.6).timeout.connect(func(): _finish(logic.winner() == 0))
		return
	if logic.turn == 1:
		_busy = true
		_refresh()
		get_tree().create_timer(0.9).timeout.connect(_opp_move)


func _opp_move() -> void:
	if not is_inside_tree() or logic.over:
		return
	var p: int = logic.ai_choice(_rng)
	if p >= 0:
		logic.play(p, 1)
	_busy = false
	_after_move(1)


func _finish(won: bool) -> void:
	finished.emit({"won": won, "score": logic.pits[6]})
	queue_free()
