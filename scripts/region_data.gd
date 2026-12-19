extends RefCounted
## Data for the four additional chapters. All places and people are FICTIONAL, inspired by the real regions.
## Every cultural detail is a PLACEHOLDER awaiting local reviewers (see docs/regions.md and docs/cultural_research_log.md).
## Coordinates: x, z (north is -z). Start is near z = +34, the destination far north.

const REGIONS := {
	"afar": {
		"title_key": "region.afar.name",
		"north_z": -170.0, "south_z": 40.0,
		"path": [Vector2(0, 36), Vector2(0, 10), Vector2(8, -30), Vector2(5, -58), Vector2(2, -80), Vector2(0, -102), Vector2(-8, -128), Vector2(-4, -150)],
		"hazards": [
			{"shape": "disc", "c": Vector2(4, -82), "r": 12.0, "depth": 2.2, "type": "acid", "color": Color(0.80, 0.78, 0.15)},
			{"shape": "disc", "c": Vector2(-24, -98), "r": 7.0, "depth": 1.8, "type": "acid", "color": Color(0.90, 0.45, 0.10)},
			{"shape": "disc", "c": Vector2(26, -112), "r": 8.0, "depth": 1.8, "type": "acid", "color": Color(0.40, 0.75, 0.30)},
			{"shape": "disc", "c": Vector2(-20, -50), "r": 6.0, "depth": 1.6, "type": "water", "color": Color(0.20, 0.65, 0.65)},
		],
		"zones": [Vector3(0, 32, 18), Vector3(-4, -148, 14)],
		"mounds": [Vector4(-34, -125, 16, 5.0), Vector4(30, -138, 18, 6.5), Vector4(-12, -150, 11, 3.5)],
		"bridges": [{"a": Vector2(4, -67), "b": Vector2(1, -97), "kind": "boardwalk"}],
		"sky": {"top": Color(0.28, 0.46, 0.80), "horizon": Color(0.98, 0.84, 0.66), "ground": Color(0.8, 0.72, 0.6), "cloud": 0.18, "fog": Color(0.90, 0.78, 0.62), "fog_density": 0.0020, "ambient_energy": 0.5},
		"sun": {"rot": Vector3(-40, -30, 0), "color": Color(1.0, 0.88, 0.72), "energy": 0.85},
		"guide": {"speaker": "hawa", "pos": Vector2(3, 28), "cfg": {"skin": 3, "hair": "scarf", "outfit": "shawl", "top": Color(0.85, 0.35, 0.25), "trim": Color(0.96, 0.82, 0.2), "shoes": Color(0.5, 0.35, 0.2), "phone": true, "hair_color": Color(0.05, 0.03, 0.02)}},
		"npcs": [{"speaker": "ali", "pos": Vector2(-7, 25), "line": "afar.ali", "cfg": {"skin": 3, "hair": "cap", "outfit": "jacket", "top": Color(0.86, 0.84, 0.72), "bottom": Color(0.35, 0.3, 0.25), "shoes": Color(0.4, 0.3, 0.2), "build": "m"}}],
		"items": [Vector2(11, -8), Vector2(-9, -36), Vector2(13, -50)], "item_kind": "salt",
		"dest": Vector2(-4, -148),
		"game": "photo", "photo_targets": [Vector2(-34, -120), Vector2(30, -134), Vector2(-24, -98)],
		"guide_texts": {"intro": ["afar.1", "afar.2", "afar.3"], "collected": ["afar.4"], "bridge": "afar.5", "game_intro": ["afar.6"], "game_done": ["afar.7"], "final": ["afar.8"]},
	},
	"harari": {
		"title_key": "region.harari.name",
		"north_z": -150.0, "south_z": 40.0,
		"path": [Vector2(0, 36), Vector2(0, 6), Vector2(0, -22), Vector2(0, -34), Vector2(-9, -50), Vector2(-9, -70), Vector2(7, -86), Vector2(7, -104), Vector2(0, -122)],
		"hazards": [
			{"shape": "band", "z": 0.0, "w": 5.0, "depth": 2.2, "type": "water", "color": Color(0.45, 0.35, 0.22)},
		],
		"zones": [Vector3(0, 32, 14), Vector3(0, -75, 62), Vector3(0, -122, 12)],
		"mounds": [],
		"bridges": [{"a": Vector2(0, 6.6), "b": Vector2(0, -6.6), "kind": "bridge"}],
		"sky": {"top": Color(0.22, 0.45, 0.82), "horizon": Color(0.95, 0.80, 0.62), "ground": Color(0.7, 0.6, 0.5), "cloud": 0.3, "fog": Color(0.90, 0.78, 0.65), "fog_density": 0.0013},
		"sun": {"rot": Vector3(-38, -35, 0), "color": Color(1.0, 0.88, 0.7), "energy": 1.2},
		"guide": {"speaker": "nuriya", "pos": Vector2(3, 28), "cfg": {"skin": 2, "hair": "scarf", "outfit": "dress", "top": Color(0.72, 0.18, 0.45), "trim": Color(0.95, 0.75, 0.15), "shoes": Color(0.9, 0.9, 0.9), "phone": true}},
		"npcs": [{"speaker": "shop", "pos": Vector2(5, -112), "line": "harari.shop", "cfg": {"skin": 1, "hair": "cap", "outfit": "jacket", "top": Color(0.9, 0.9, 0.85), "bottom": Color(0.3, 0.45, 0.6), "shoes": Color(0.3, 0.2, 0.15), "build": "m"}}],
		"items": [Vector2(4, -42), Vector2(-12, -60), Vector2(10, -84), Vector2(10, -100)], "item_kind": "market",
		"dest": Vector2(0, -122),
		"time_limit": 150.0,
		"game": "gebeta",
		"guide_texts": {"intro": ["harari.1", "harari.2", "harari.3"], "collected": ["harari.4"], "bridge": "harari.5", "game_intro": ["harari.6"], "game_done": ["harari.7"], "final": ["harari.8"]},
	},
	"tigray": {
		"title_key": "region.tigray.name",
		"north_z": -170.0, "south_z": 40.0,
		"path": [Vector2(0, 36), Vector2(0, 10), Vector2(6, -20), Vector2(0, -48), Vector2(0, -88), Vector2(-6, -110), Vector2(2, -130), Vector2(0, -150)],
		"hazards": [
			{"shape": "band", "z": -68.0, "w": 16.0, "depth": 18.0, "type": "chasm", "color": Color(0.3, 0.2, 0.15)},
		],
		"zones": [Vector3(0, 32, 16), Vector3(0, -148, 14), Vector3(0, -48, 10), Vector3(0, -88, 10)],
		"mounds": [],
		"bridges": [{"a": Vector2(0, -56), "b": Vector2(0, -80), "kind": "rope"}],
		"sky": {"top": Color(0.20, 0.40, 0.78), "horizon": Color(0.96, 0.78, 0.58), "ground": Color(0.7, 0.55, 0.45), "cloud": 0.38, "fog": Color(0.88, 0.74, 0.62), "fog_density": 0.0011},
		"sun": {"rot": Vector3(-34, -40, 0), "color": Color(1.0, 0.86, 0.66), "energy": 1.2},
		"guide": {"speaker": "meaza", "pos": Vector2(3, 28), "cfg": {"skin": 2, "hair": "braids", "outfit": "shawl", "top": Color(0.96, 0.95, 0.9), "trim": Color(0.62, 0.15, 0.15), "shoes": Color(0.5, 0.35, 0.25), "phone": true}},
		"npcs": [],
		"items": [Vector2(9, -4), Vector2(-9, -28), Vector2(8, -44)], "item_kind": "jar",
		"dest": Vector2(0, -148),
		"game": "rhythm",
		"guide_texts": {"intro": ["tigray.1", "tigray.2", "tigray.3"], "collected": ["tigray.4"], "bridge": "tigray.5", "game_intro": ["tigray.6"], "game_done": ["tigray.7"], "final": ["tigray.8"]},
	},
	"oromia": {
		"title_key": "region.oromia.name",
		"north_z": -170.0, "south_z": 40.0,
		"path": [Vector2(0, 36), Vector2(0, 8), Vector2(-6, -25), Vector2(-4, -52), Vector2(0, -70), Vector2(4, -96), Vector2(10, -125), Vector2(6, -150)],
		"hazards": [
			{"shape": "band", "z": -70.0, "w": 6.0, "depth": 2.4, "type": "water", "color": Color(0.35, 0.5, 0.5)},
			{"shape": "disc", "c": Vector2(-36, -40), "r": 17.0, "depth": 3.0, "type": "water", "color": Color(0.25, 0.5, 0.6)},
			{"shape": "disc", "c": Vector2(34, -120), "r": 13.0, "depth": 3.0, "type": "water", "color": Color(0.25, 0.5, 0.6)},
		],
		"zones": [Vector3(0, 32, 16), Vector3(6, -150, 14)],
		"mounds": [],
		"bridges": [{"a": Vector2(0, -77.5), "b": Vector2(0, -62.5), "kind": "bridge"}],
		"sky": {"top": Color(0.18, 0.36, 0.72), "horizon": Color(0.90, 0.82, 0.72), "ground": Color(0.5, 0.5, 0.45), "cloud": 0.55, "fog": Color(0.78, 0.80, 0.82), "fog_density": 0.0016},
		"sun": {"rot": Vector3(-42, -30, 0), "color": Color(1.0, 0.92, 0.82), "energy": 1.05},
		"guide": {"speaker": "lalise", "pos": Vector2(3, 28), "cfg": {"skin": 2, "hair": "braids", "outfit": "dress", "top": Color(0.18, 0.45, 0.35), "trim": Color(0.92, 0.55, 0.12), "shoes": Color(0.9, 0.9, 0.9), "phone": true}},
		"npcs": [],
		"items": [Vector2(10, -10), Vector2(-12, -30), Vector2(8, -52)], "item_kind": "cherry",
		"dest": Vector2(6, -150),
		"game": "buna", "wildlife": [Vector2(-26, -100), Vector2(26, -96)],
		"guide_texts": {"intro": ["oromia.1", "oromia.2", "oromia.3"], "collected": ["oromia.4"], "bridge": "oromia.5", "game_intro": ["oromia.6"], "game_done": ["oromia.7"], "final": ["oromia.8"]},
	},
	"addis_ababa": {
		"title_key": "region.addis_ababa.name",
		"north_z": -194.0, "south_z": 52.0,
		"path": [Vector2(0, 42), Vector2(0, 18), Vector2(-5, -8), Vector2(-3, -30), Vector2(6, -54), Vector2(2, -78), Vector2(-7, -102), Vector2(-4, -126), Vector2(5, -150), Vector2(0, -174), Vector2(0, -188)],
		"hazards": [],
		"zones": [Vector3(0, 38, 20), Vector3(-8, -4, 20), Vector3(0, -30, 20), Vector3(0, -58, 20), Vector3(0, -86, 20), Vector3(-4, -116, 20), Vector3(0, -146, 20), Vector3(0, -184, 18)],
		"mounds": [], "bridges": [],
		"sky": {"top": Color(0.22, 0.38, 0.68), "horizon": Color(0.94, 0.66, 0.46), "ground": Color(0.55, 0.49, 0.42), "cloud": 0.32, "fog": Color(0.78, 0.68, 0.62), "fog_density": 0.0013, "ambient_energy": 0.95},
		"sun": {"rot": Vector3(-30, -36, 0), "color": Color(1.0, 0.82, 0.62), "energy": 1.1},
		"guide": {"speaker": "addis_guide", "pos": Vector2(0, 32), "cfg": {"skin": 2, "hair": "short", "outfit": "jacket", "top": Color(0.22, 0.42, 0.62), "bottom": Color(0.18, 0.2, 0.26), "trim": Color(0.92, 0.72, 0.22), "shoes": Color(0.18, 0.16, 0.14), "phone": true, "build": "f"}},
		"npcs": [],
		"districts": [
			{"id": "entoto", "name_key": "addis.district.entoto", "stamp": "addis_entoto", "pos": Vector2(-8, -4)},
			{"id": "meskel", "name_key": "addis.district.meskel", "stamp": "addis_meskel", "pos": Vector2(0, -30)},
			{"id": "piazza", "name_key": "addis.district.piazza", "stamp": "addis_piazza", "pos": Vector2(0, -58)},
			{"id": "merkato", "name_key": "addis.district.merkato", "stamp": "addis_merkato", "pos": Vector2(0, -86)},
			{"id": "museum", "name_key": "addis.district.museum", "stamp": "addis_museum", "pos": Vector2(-4, -116)},
			{"id": "cafe", "name_key": "addis.district.cafe", "stamp": "addis_cafe", "pos": Vector2(0, -146)}
		],
		"items": [Vector2(-5, -2), Vector2(3, -28), Vector2(-3, -56), Vector2(4, -84), Vector2(-7, -114), Vector2(4, -144)],
		"item_kind": "postcard", "dest": Vector2(0, -184), "game": "rhythm", "rhythm_kind": "city",
		"guide_texts": {"intro": ["addis.intro_1", "addis.intro_2"], "revisit": "addis.revisit", "collected": ["addis.collected"], "bridge": "addis.bridge_hint", "game_intro": ["addis.game_intro"], "game_done": ["addis.game_done"], "final": ["addis.final"]}
	},
}

static func get_region_data(region_id: String) -> Dictionary:
	if REGIONS.has(region_id):
		return REGIONS[region_id]
	var cities_file := FileAccess.open("res://data/cities.json", FileAccess.READ)
	if cities_file == null:
		return {}
	var cities: Variant = JSON.parse_string(cities_file.get_as_text())
	if not (cities is Array):
		return {}
	for city in cities:
		if city.get("id", "") != region_id:
			continue
		var base: Dictionary = REGIONS["addis_ababa"].duplicate(true)
		base["title_key"] = String(city["name_key"])
		base["city_id"] = region_id
		base["sky"] = base["sky"].duplicate(true)
		base["sky"]["top"] = Color.from_string(String(city["palette"][0]), Color(0.3, 0.4, 0.55))
		base["sky"]["horizon"] = Color.from_string(String(city["palette"][1]), Color(0.8, 0.65, 0.48))
		base["sky"]["ground"] = Color.from_string(String(city["palette"][2]), Color(0.45, 0.42, 0.35))
		base["districts"] = []
		base["items"] = []
		base["zones"] = [Vector3(0, 38, 20)]
		for i in city["districts"].size():
			var district: Dictionary = city["districts"][i]
			var pos := Vector2(float((i % 2) * 8 - 4), -float(i + 1) * 35.0)
			base["districts"].append({"id": district["id"], "name_key": "city.%s.district.%s" % [region_id, district["id"]], "stamp": district["stamp"], "pos": pos})
			base["items"].append(pos)
			base["zones"].append(Vector3(pos.x, pos.y, 20))
		base["path"] = [Vector2(0, 42), Vector2(0, 18), Vector2(-4, -18), Vector2(4, -50), Vector2(0, -88), Vector2(0, -126), Vector2(0, -160)]
		base["north_z"] = -166.0
		base["dest"] = Vector2(0, -158)
		base["guide_texts"] = {"intro": ["city.%s.intro" % region_id], "revisit": "city.%s.revisit" % region_id, "collected": ["city.%s.collected" % region_id], "bridge": "city.generic.bridge", "game_intro": ["city.%s.activity" % region_id], "game_done": ["city.generic.done"], "final": ["city.%s.final" % region_id]}
		base["game"] = "rhythm"
		base["rhythm_kind"] = "city"
		base["item_kind"] = "postcard"
		return base
	return {}
