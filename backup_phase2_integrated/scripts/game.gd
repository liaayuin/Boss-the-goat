extends Node
## Autoload "Game": shared quest state, string lookup, input map, UI helpers.
## Keep story text OUT of scripts: add keys to data/strings_<lang>.json instead.

signal stage_changed
signal text_scale_changed

enum Stage { START, COLLECT, RETURN, TRAVEL, DONE }

const GRASS_NEEDED := 3
const ROUTE_NAME_KEYS := ["lm.tree", "lm.stream", "lm.fork", "lm.rest", "lm.view"]
const LANGUAGES := {"en": "English"}  # "am" and "om" arrive in Phase 5 after fluent-speaker review
const TEXT_SCALE_NORMAL := 1.0
const TEXT_SCALE_LARGE := 1.35

var stage: int = Stage.START
var grass_collected: int = 0
var route_index: int = 0   # 0..3 = landmarks on the way, 4 = gorge viewpoint
var region: String = "amhara"
var regions: Array = []
var language: String = "en"
var text_scale: float = TEXT_SCALE_NORMAL
var _strings: Dictionary = {}


func _ready() -> void:
	_setup_input()
	load_language(language)
	load_regions()


# ---------- Quest state ----------
func reset() -> void:
	stage = Stage.START
	grass_collected = 0
	route_index = 0


func set_stage(new_stage: int) -> void:
	stage = new_stage
	stage_changed.emit()


func notify_progress() -> void:
	stage_changed.emit()


func objective_text() -> String:
	match stage:
		Stage.START:
			return t("obj.talk_hana")
		Stage.COLLECT:
			return tf("obj.collect", [grass_collected, GRASS_NEEDED])
		Stage.RETURN:
			return t("obj.return")
		Stage.TRAVEL:
			return tf("obj.travel", [t(ROUTE_NAME_KEYS[clampi(route_index, 0, ROUTE_NAME_KEYS.size() - 1)])])
		_:
			return t("obj.done")


func load_regions() -> void:
	var f := FileAccess.open("res://data/regions.json", FileAccess.READ)
	var parsed = JSON.parse_string(f.get_as_text())
	if parsed is Array:
		regions = parsed


# ---------- Strings ----------
func load_language(code: String) -> void:
	var path := "res://data/strings_%s.json" % code
	if not FileAccess.file_exists(path):
		path = "res://data/strings_en.json"
		code = "en"
	var f := FileAccess.open(path, FileAccess.READ)
	var parsed = JSON.parse_string(f.get_as_text())
	if parsed is Dictionary:
		_strings = parsed
		language = code
	else:
		push_error("Could not parse " + path)


func t(key: String) -> String:
	return str(_strings.get(key, key))


func tf(key: String, args: Array) -> String:
	return t(key) % args


# ---------- UI helpers ----------
func style_text(c: Control, base_size: int) -> void:
	c.set_meta("base_size", base_size)
	c.add_to_group("scalable_text")
	_apply_text_scale(c)


func set_text_scale(value: float) -> void:
	text_scale = value
	for n in get_tree().get_nodes_in_group("scalable_text"):
		_apply_text_scale(n)
	text_scale_changed.emit()


func _apply_text_scale(c: Control) -> void:
	var base: int = int(c.get_meta("base_size", 18))
	c.add_theme_font_size_override("font_size", int(round(base * text_scale)))


func make_panel_style(alpha: float = 0.8) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.09, 0.07, 0.05, alpha)
	sb.set_corner_radius_all(10)
	sb.set_content_margin_all(14)
	return sb


# ---------- Input (defined in code so the project file stays tiny) ----------
func _setup_input() -> void:
	_action("move_forward", [KEY_W, KEY_UP], [], [[JOY_AXIS_LEFT_Y, -1.0]])
	_action("move_back", [KEY_S, KEY_DOWN], [], [[JOY_AXIS_LEFT_Y, 1.0]])
	_action("move_left", [KEY_A, KEY_LEFT], [], [[JOY_AXIS_LEFT_X, -1.0]])
	_action("move_right", [KEY_D, KEY_RIGHT], [], [[JOY_AXIS_LEFT_X, 1.0]])
	_action("look_up", [], [], [[JOY_AXIS_RIGHT_Y, -1.0]])
	_action("look_down", [], [], [[JOY_AXIS_RIGHT_Y, 1.0]])
	_action("look_left", [], [], [[JOY_AXIS_RIGHT_X, -1.0]])
	_action("look_right", [], [], [[JOY_AXIS_RIGHT_X, 1.0]])
	_action("sprint", [KEY_SHIFT], [JOY_BUTTON_X], [])
	_action("interact", [KEY_E], [JOY_BUTTON_A], [])
	_action("pause", [KEY_ESCAPE], [JOY_BUTTON_START], [])


func _action(action_name: String, keys: Array, buttons: Array, axes: Array) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name, 0.2)
	for k in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = k
		InputMap.action_add_event(action_name, ev)
	for b in buttons:
		var jb := InputEventJoypadButton.new()
		jb.button_index = b
		InputMap.action_add_event(action_name, jb)
	for a in axes:
		var jm := InputEventJoypadMotion.new()
		jm.axis = a[0]
		jm.axis_value = a[1]
		InputMap.action_add_event(action_name, jm)
