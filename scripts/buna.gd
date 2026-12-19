extends Control
## Buna (coffee ceremony) mini-game: 1) roast the beans (shake the pan with Left/Right, keep the heat in the golden zone),
## 2) pour three cups (steer with Left/Right, hold Space to pour). Placeholder; the real ceremony has many regional details
## that cultural reviewers must guide (docs/regions.md).

signal finished(result: Dictionary)

var _phase := "roast"
var _heat := 0.2
var _zone_time := 0.0
var _last_dir := 0
var _burnt := 0
var _t := 0.0
var _jx := 0.0      # jebena x (pixels from center)
var _drift := 0.0
var _cup := 0
var _fill := [0.0, 0.0, 0.0]
var _spill := 0.0
var _pouring := false
var _msg := ""
var _ended := false
var _shake := 0.0
const ZONE_LO := 0.42
const ZONE_HI := 0.68
const NEED := 7.0


func setup() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _unhandled_key_input(event: InputEvent) -> void:
	if _ended or not (event is InputEventKey):
		return
	if event.keycode == KEY_ESCAPE and event.pressed:
		_end(false)
		return
	if _phase == "roast" and event.pressed and not event.echo:
		var d := 0
		if event.keycode in [KEY_LEFT, KEY_A]:
			d = -1
		elif event.keycode in [KEY_RIGHT, KEY_D]:
			d = 1
		if d != 0:
			get_viewport().set_input_as_handled()
			if d != _last_dir:
				_heat = maxf(0.0, _heat - 0.07)
				_shake = 0.15
				Sfx.play("step_dirt_1", -10.0, 1.6)
			_last_dir = d
	if _phase == "pour" and event.keycode == KEY_SPACE:
		_pouring = event.pressed
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if _ended:
		return
	delta = minf(delta, 0.05)
	_t += delta
	_shake = maxf(0.0, _shake - delta)
	if _phase == "roast":
		_heat += 0.10 * delta
		if _heat > 1.0:
			_heat = 0.55
			_burnt += 1
			_msg = Game.t("buna.burnt")
			Sfx.play("fail", -8.0)
		if _heat >= ZONE_LO and _heat <= ZONE_HI:
			_zone_time += delta
		if _zone_time >= NEED:
			_phase = "pour"
			_msg = Game.t("buna.roasted")
			Sfx.play("success", -6.0)
	else:
		var dir := Input.get_axis("move_left", "move_right")
		_jx = clampf(_jx + dir * 220.0 * delta, -180.0, 180.0)
		_drift += (randf() - 0.5) * 380.0 * delta
		_drift = clampf(_drift, -26.0, 26.0)
		if _pouring:
			var cup_x := (_cup - 1) * 120.0
			var sx := _jx + _drift
			if absf(sx - cup_x) < 24.0:
				_fill[_cup] += 0.4 * delta
				if _fill[_cup] >= 1.0:
					_fill[_cup] = 1.0
					_cup += 1
					Sfx.play("pickup", -4.0)
					if _cup >= 3:
						_end(true)
						return
			else:
				_spill += 0.25 * delta
	queue_redraw()


func _end(completed: bool) -> void:
	if _ended:
		return
	_ended = true
	var stars := 0
	if completed:
		stars = 3 - mini(2, _burnt + int(_spill / 0.8))
	finished.emit({"stars": stars, "completed": completed, "burnt": _burnt, "spill": _spill})
	queue_free()


func _draw() -> void:
	var sz := get_viewport_rect().size
	var cx := sz.x * 0.5
	var cy := sz.y * 0.5
	draw_rect(Rect2(cx - 330, cy - 230, 660, 440), Color(0.08, 0.05, 0.04, 0.86))
	var f := ThemeDB.fallback_font
	draw_string(f, Vector2(cx - 310, cy - 195), Game.t("buna.title"), HORIZONTAL_ALIGNMENT_LEFT, 600, 26, Color(0.96, 0.78, 0.35))
	if _phase == "roast":
		draw_string(f, Vector2(cx - 310, cy - 165), Game.t("buna.roast_help"), HORIZONTAL_ALIGNMENT_LEFT, 620, 17, Color(0.9, 0.9, 0.85))
		var pan := Vector2(cx - 120 + sin(_t * 60.0) * 6.0 * (_shake / 0.15), cy + 10)
		draw_circle(pan, 90, Color(0.12, 0.12, 0.13))
		draw_circle(pan, 76, Color(0.2, 0.19, 0.18))
		for i in 18:
			var a := i * 2.4 + _t * (0.3 + _heat)
			draw_circle(pan + Vector2(cos(a), sin(a)) * (14 + (i % 5) * 11), 6, Color(0.55 - _heat * 0.3, 0.42 - _heat * 0.28, 0.2, 1.0))
		var bx := cx + 120
		draw_rect(Rect2(bx, cy - 90, 34, 200), Color(0.2, 0.2, 0.2))
		draw_rect(Rect2(bx, cy + 110 - 200 * ZONE_HI, 34, 200 * (ZONE_HI - ZONE_LO)), Color(0.95, 0.8, 0.25, 0.55))
		draw_rect(Rect2(bx - 4, cy + 110 - 200 * _heat - 3, 42, 6), Color(1, 0.3, 0.2))
		draw_rect(Rect2(cx - 310, cy + 150, 620.0 * clampf(_zone_time / NEED, 0, 1), 12), Color(0.5, 0.8, 0.35))
	else:
		draw_string(f, Vector2(cx - 310, cy - 165), Game.t("buna.pour_help"), HORIZONTAL_ALIGNMENT_LEFT, 620, 17, Color(0.9, 0.9, 0.85))
		for i in 3:
			var x := cx + (i - 1) * 120.0
			draw_rect(Rect2(x - 22, cy + 70, 44, 56), Color(0.92, 0.9, 0.84))
			draw_rect(Rect2(x - 18, cy + 122 - 48 * _fill[i], 36, 48 * _fill[i]), Color(0.28, 0.14, 0.07))
		var jx := cx + _jx
		draw_circle(Vector2(jx, cy - 60), 42, Color(0.1, 0.08, 0.07))
		draw_rect(Rect2(jx - 8, cy - 130, 16, 60), Color(0.1, 0.08, 0.07))
		if _pouring:
			var sx := cx + _jx + _drift
			draw_rect(Rect2(sx - 3, cy - 40, 6, 112), Color(0.3, 0.16, 0.08))
		draw_rect(Rect2(cx - 310, cy + 150, 620.0 * clampf(_spill / 0.8, 0, 1), 8), Color(0.9, 0.3, 0.2))
	if _msg != "":
		draw_string(f, Vector2(cx - 310, cy + 195), _msg, HORIZONTAL_ALIGNMENT_LEFT, 620, 18, Color(1, 0.9, 0.5))
