extends SceneTree

const RegionData = preload("res://scripts/region_data.gd")
const GameScript = preload("res://scripts/game.gd")

func _initialize() -> void:
	var cfg: Dictionary = RegionData.REGIONS["addis_ababa"]
	assert(cfg["districts"].size() == 6, "Addis must register six districts")
	assert(cfg["items"].size() == 6, "Each district must have one postcard")
	assert(cfg["game"] == "rhythm" and cfg["rhythm_kind"] == "city", "Addis uses an original city rhythm chart")
	for district in cfg["districts"]:
		assert(GameScript.PASSPORT_STAMP_KEYS.has(district["stamp"]), "Missing stamp: %s" % district["stamp"])
	assert(cfg["hazards"].is_empty(), "Addis route has no fabricated hazard zones")
	print("Addis catalog check passed")
	quit(0)