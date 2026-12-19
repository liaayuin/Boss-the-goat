extends Control
## Rhythm mini-game used for the Eskista-style dance-off (Amhara) and the Kebero drum (Tigray).
## Three lanes (Left / Up / Right or A / W / D). Notes fall to the line; hit them on the beat.
## Cultural note: placeholders, a living tradition. Reviewers must approve the presentation, music and moves.

signal finished(result: Dictionary)
signal judged(kind: String)

const BPM := 112.0
const FALL := 1.7
const GOOD := 0.18
const PERFECT := 0.085

var kind := "eskista"
var _notes: Array = []       # {t, lane, done}
var _t := -2.0
var _score := 0
var _combo := 0
var _best := 0
var _perfect := 0
var _good := 0
var _miss := 0
var _msg := ""
var _msg_t := 0.0
var _flash := [0.0, 0.0, 0.0]
var _player: AudioStreamPlayer
var _ended := false
var _lane_buttons: Array[Button] = []
var _x0 := 0.0
const LANE_W := 90.0


func setup(game_kind: String) -> void:
	kind = game_kind
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var controls := HBoxContainer.new()
	controls.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	controls.position = Vector2(-156, -82)
	controls.add_theme_constant_override("separation", 12)
	add_child(controls)
	for lane in 3:
		var button := Button.new()
		button.text = ["←", "↑", "→"][lane]
		button.custom_minimum_size = Vector2(92, 58)
		button.focus_mode = Control.FOCUS_ALL
		Game.style_text(button, 28)
		button.pressed.connect(_hit_lane.bind(lane))
		_lane_buttons.append(button)
		controls.add_child(button)
	var beat := 60.0 / BPM
	var pattern := [[0, 0], [1, 1], [1.5, 2], [2, 0], [3, 1], [3.5, 2]]
	var lanes := 0
	for bar in 16:
		for p in pattern:
			var lane: int = (int(p[1]) + (bar / 4)) % 3
			_notes.append({"t": (bar * 4.0 + float(p[0])) * beat + 1.0, "lane": lane, "done": false})
			lanes += 1
	var snd = Sfx._looped("rhythm_beat")
	if snd:
		_player = AudioStreamPlayer.new()
		_player.stream = snd
		_player.volume_db = -4.0
		add_child(_player)
		Sfx.set_ducked(true)
		get_tree().create_timer(2.0).timeout.connect(func():
			if is_instance_valid(_player):
				_player.play())


func _unhandled_key_input(event: InputEvent) -> void:
	if _ended or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var lane := -1
	match event.keycode:
		KEY_LEFT, KEY_A:
			lane = 0
		KEY_UP, KEY_W:
			lane = 1
		KEY_RIGHT, KEY_D:
			lane = 2
		KEY_ESCAPE:
			_end(false)
			return
	if lane < 0:
		return
	get_viewport().set_input_as_handled()
	_hit_lane(lane)

func _unhandled_input(event: InputEvent) -> void:
	if _ended or not (event is InputEventJoypadButton) or not event.pressed:
		return
	var lane := -1
	match event.button_index:
		JOY_BUTTON_DPAD_LEFT: lane = 0
		JOY_BUTTON_DPAD_UP: lane = 1
		JOY_BUTTON_DPAD_RIGHT: lane = 2
	if lane >= 0:
		get_viewport().set_input_as_handled()
		_hit_lane(lane)

func _hit_lane(lane: int) -> void:
	if _ended:
		return
	_flash[lane] = 0.2
	var t_hit := _t - _audio_offset()
	var best := -1
	var best_d := GOOD
	for i in _notes.size():
		var n: Dictionary = _notes[i]
		if n["done"] or n["lane"] != lane:
			continue
		var d := absf(float(n["t"]) - t_hit)
		if d < best_d:
			best_d = d
			best = i
	if best < 0:
		_register("miss")
		return
	_notes[best]["done"] = true
	_register("perfect" if best_d < PERFECT else "good")


func _audio_offset() -> float:
	return 0.0


func _register(k: String) -> void:
	match k:
		"perfect":
			_score += 100 + _combo * 2
			_combo += 1
			_perfect += 1
			Sfx.play("pickup", -8.0, 1.2)
		"good":
			_score += 50 + _combo
			_combo += 1
			_good += 1
			Sfx.play("pickup", -10.0)
		_:
			_combo = 0
			_miss += 1
	_best = maxi(_best, _combo)
	_msg = Game.t("rhythm." + k)
	_msg_t = 0.6
	judged.emit(k)


func _process(delta: float) -> void:
	if _ended:
		return
	_t += minf(delta, 0.05)
	_msg_t -= delta
	for i in 3:
		_flash[i] = maxf(0.0, _flash[i] - delta)
	for n in _notes:
		if not n["done"] and _t - float(n["t"]) > GOOD:
			n["done"] = true
			_register("miss")
	var last: float = _notes[_notes.size() - 1]["t"]
	if _t > last + 1.5:
		_end(true)
	queue_redraw()


func _end(completed: bool) -> void:
	if _ended:
		return
	_ended = true
	if _player:
		_player.stop()
	Sfx.set_ducked(false)
	var total := _notes.size()
	var acc := float(_perfect * 2 + _good) / float(total * 2)
	var stars := 3 if acc > 0.8 else (2 if acc > 0.55 else (1 if completed else 0))
	finished.emit({"score": _score, "combo": _best, "stars": stars, "completed": completed})
	queue_free()


func _draw() -> void:
	var sz := get_viewport_rect().size
	var w := LANE_W * 3.0
	_x0 = (sz.x - w) * 0.5
	var top := 90.0
	var line_y := sz.y - 205.0
	draw_rect(Rect2(_x0 - 14, top - 10, w + 28, line_y - top + 90), Color(0.07, 0.05, 0.04, 0.82))
	var cols := [Color(0.95, 0.45, 0.3), Color(0.98, 0.82, 0.25), Color(0.4, 0.8, 0.45)]
	for i in 3:
		var x := _x0 + i * LANE_W
		draw_rect(Rect2(x + 2, top, LANE_W - 4, line_y - top + 60), Color(1, 1, 1, 0.04 + _flash[i]))
		draw_circle(Vector2(x + LANE_W * 0.5, line_y), 30.0, Color(cols[i].r, cols[i].g, cols[i].b, 0.35 + _flash[i] * 2.0))
	for n in _notes:
		if n["done"]:
			continue
		var dt := float(n["t"]) - _t
		if dt > FALL or dt < -GOOD:
			continue
		var y := line_y - (dt / FALL) * (line_y - top)
		var x2 := _x0 + int(n["lane"]) * LANE_W + LANE_W * 0.5
		draw_circle(Vector2(x2, y), 24.0, cols[int(n["lane"])])
		draw_circle(Vector2(x2, y), 12.0, Color(1, 1, 1, 0.5))
	var f := ThemeDB.fallback_font
	var title := Game.t("rhythm.title_" + kind)
	draw_string(f, Vector2(_x0, top - 24), title, HORIZONTAL_ALIGNMENT_LEFT, w, 22, Color(0.96, 0.78, 0.35))
	draw_string(f, Vector2(_x0, line_y + 80), Game.tf("rhythm.score", [_score, _combo]), HORIZONTAL_ALIGNMENT_LEFT, w, 22, Color.WHITE)
	draw_string(f, Vector2(_x0, line_y + 106), Game.t("rhythm.help"), HORIZONTAL_ALIGNMENT_LEFT, w, 16, Color(0.85, 0.85, 0.8))
	if _msg_t > 0.0:
		draw_string(f, Vector2(_x0, line_y - 70), _msg, HORIZONTAL_ALIGNMENT_CENTER, w, 34, Color(1, 0.95, 0.5, clampf(_msg_t * 2.0, 0.0, 1.0)))
