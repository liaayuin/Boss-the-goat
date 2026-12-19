extends Node
## Autoload "Game": shared quest state, string lookup, input map, UI helpers.
## Keep story text OUT of scripts: add keys to data/strings_<lang>.json instead.

signal stage_changed
signal text_scale_changed
signal passport_changed
signal chapter_completion_changed

const PASSPORT_STAMP_KEYS := ["hello", "good_neighbor", "old_wanza", "stream", "fork", "shepherd_rest", "goat_whisperer", "viewpoint", "memory_maker", "football_legend", "dance_break", "addis_entoto", "addis_meskel", "addis_piazza", "addis_merkato", "addis_museum", "addis_cafe"]

enum Stage { START, COLLECT, RETURN, TRAVEL, GOAT, PHOTO, DONE, GUARD }

const GRASS_NEEDED := 3
const ROUTE_NAME_KEYS := ["lm.tree", "lm.stream", "lm.fork", "lm.rest", "lm.view"]
const LANGUAGES := {"en": "English", "am": "አማርኛ", "om": "Afaan Oromoo"}  # Draft translations; see docs/localization.md
const TEXT_SCALE_NORMAL := 1.0
const TEXT_SCALE_LARGE := 1.35

var stage: int = Stage.START
var grass_collected: int = 0
var route_index: int = 0   # 0..3 = landmarks on the way, 4 = gorge viewpoint
var region: String = "amhara"
var goals: int = 0
var quality: int = 1   # 0 low, 1 medium, 2 high (grass density, particles)
var mode: String = "story"   # "story" or "guard"
var beans: int = 0
var upgrades := {"shout": 0, "boots": 0, "ball": 0}
var photos: int = 0
var passport_stamps: Array[String] = []
var completed_regions: Array[String] = []
var player_look := {"skin": 2, "hair": 0, "jacket": 0}
const HAIR_STYLES := ["short", "afro", "braids", "bun", "cap"]
const JACKET_COLORS := [Color(0.20, 0.42, 0.62), Color(0.75, 0.25, 0.18), Color(0.22, 0.50, 0.30), Color(0.92, 0.72, 0.15)]
var regions: Array = []
var language: String = "en"
var text_scale: float = TEXT_SCALE_NORMAL
var _strings: Dictionary = {}
var ui_font: Font


func _ready() -> void:
	_setup_font()
	_setup_input()
	load_language(language)
	load_regions()
	_load_passport()


# ---------- Quest state ----------
func reset() -> void:
	stage = Stage.START
	grass_collected = 0
	route_index = 0
	goals = 0
	beans = 0
	upgrades = {"shout": 0, "boots": 0, "ball": 0}
	photos = 0


func add_passport_stamp(stamp_id: String) -> void:
	if not PASSPORT_STAMP_KEYS.has(stamp_id) or passport_stamps.has(stamp_id):
		return
	passport_stamps.append(stamp_id)
	_save_progress()
	passport_changed.emit()


func mark_region_completed(region_id: String) -> void:
	if completed_regions.has(region_id):
		return
	completed_regions.append(region_id)
	_save_progress()
	chapter_completion_changed.emit()


func _save_progress() -> void:
	var cfg := ConfigFile.new()
	cfg.load("user://abay_passport.cfg")
	cfg.set_value("passport", "stamps", passport_stamps)
	cfg.set_value("progress", "completed_regions", completed_regions)
	var err := cfg.save("user://abay_passport.cfg")
	if err != OK:
		push_warning("Could not save Journey Passport progress.")


func _load_passport() -> void:
	var cfg := ConfigFile.new()
	if cfg.load("user://abay_passport.cfg") != OK:
		return
	var saved: Variant = cfg.get_value("passport", "stamps", [])
	if saved is Array:
		for stamp_id in saved:
			if stamp_id is String and PASSPORT_STAMP_KEYS.has(stamp_id) and not passport_stamps.has(stamp_id):
				passport_stamps.append(stamp_id)
	var completed: Variant = cfg.get_value("progress", "completed_regions", [])
	if completed is Array:
		for region_id in completed:
			if region_id is String and not completed_regions.has(region_id):
				completed_regions.append(region_id)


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
		Stage.GUARD:
			return t("obj.guard")
		Stage.GOAT:
			return t("obj.goat")
		Stage.PHOTO:
			return t("obj.photo")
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
func _setup_font() -> void:
	# Noto Sans Ethiopic supplies Ge'ez glyphs while preserving the current UI font.
	var eth: Font = load("res://assets/fonts/NotoSansEthiopic.ttf")
	if eth != null:
		var fv := FontVariation.new()
		fv.base_font = ThemeDB.fallback_font
		fv.fallbacks = [eth]
		ui_font = fv
		ThemeDB.fallback_font = fv


func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	var parsed = JSON.parse_string(f.get_as_text())
	return parsed if parsed is Dictionary else {}


## English remains the fallback when a draft translation has no matching key.
func load_language(code: String) -> void:
	_strings = _read_json("res://data/strings_en.json")
	language = "en"
	if code != "en":
		var tr := _read_json("res://data/strings_%s.json" % code)
		if not tr.is_empty():
			_strings.merge(tr, true)
			language = code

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
	_action("emote_wave", [KEY_Q], [JOY_BUTTON_Y], [])
	_action("emote_dance", [KEY_R], [JOY_BUTTON_B], [])
	_action("photo", [KEY_F], [JOY_BUTTON_RIGHT_SHOULDER], [])
	_action("passport", [KEY_J], [], [])
	_action("hint", [KEY_H], [JOY_BUTTON_LEFT_SHOULDER], [])
	_action("shout", [KEY_SPACE], [JOY_BUTTON_RIGHT_STICK], [])
	_action("kick", [KEY_V], [JOY_BUTTON_LEFT_STICK], [])
	var mb := InputEventMouseButton.new()
	mb.button_index = MOUSE_BUTTON_LEFT
	InputMap.action_add_event("kick", mb)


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

