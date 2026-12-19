extends SceneTree

func _initialize() -> void:
	var file := FileAccess.open("res://data/cities.json", FileAccess.READ)
	assert(file != null, "cities.json must exist")
	var cities: Variant = JSON.parse_string(file.get_as_text())
	assert(cities is Array and cities.size() == 9, "Expected nine city concepts")
	var ids := {}
	var verbs := {}
	for city in cities:
		assert(city is Dictionary)
		assert(not ids.has(city.id), "Duplicate city id: %s" % city.id)
		assert(city.districts.size() >= 3 and city.districts.size() <= 4)
		assert(city.signature_verb != "" and not verbs.has(city.signature_verb), "City verbs must be unique")
		assert(city.palette.size() >= 3)
		assert(city.architecture_style != "" and city.music_mode != "")
		assert(city.review_questions.size() >= 1)
		assert(city.greeting.review_status == "draft")
		for district in city.districts:
			assert(district.has("stamp") and district.has("memory"))
			assert(district.learn.review_status in ["draft", "reviewed", "approved"])
			assert(district.learn.has("source"))
			assert(FileAccess.file_exists("res://data/strings_en.json"))
		ids[city.id] = true
		verbs[city.signature_verb] = true
	print("CITY CATALOG CHECK PASSED: %d city concepts" % cities.size())
	quit()
