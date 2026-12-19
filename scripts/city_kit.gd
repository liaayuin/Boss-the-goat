extends RefCounted
## Small reusable procedural city dressing kit. It creates lightweight modular scenery;
## city-specific facts and cultural claims stay in data/cities.json for review.

const CITY_DATA_PATH := "res://data/cities.json"

static func load_cities() -> Array:
	if not FileAccess.file_exists(CITY_DATA_PATH):
		return []
	var file := FileAccess.open(CITY_DATA_PATH, FileAccess.READ)
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	return parsed if parsed is Array else []


static func build_street(parent: Node3D, city: Dictionary, seed: int = 1, length: int = 5) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var palette: Array = city.get("palette", ["#8a745d", "#d0b891", "#40555a"])
	for i in range(length):
		var z := float(i) * 14.0 - float(length - 1) * 7.0
		for side in [-1.0, 1.0]:
			var building := Node3D.new()
			building.position = Vector3(side * (9.0 + rng.randf_range(0, 2.0)), 0, z + rng.randf_range(-2, 2))
			parent.add_child(building)
			var height := rng.randf_range(4.0, 8.0)
			var width := rng.randf_range(5.0, 8.0)
			_add_box(building, Vector3(width, height, 5.5), Vector3(0, height / 2.0, 0), Color.from_string(String(palette[rng.randi_range(0, palette.size() - 1)]), Color.SANDY_BROWN))
			_add_box(building, Vector3(1.0, 1.25, 0.12), Vector3(0, 1.2, 2.82), Color(0.16, 0.27, 0.31))
			if i % 2 == 0:
				_add_sign(building, String(city.get("id", "city")).capitalize(), Vector3(0, height - 1.0, 2.9))


static func _add_box(parent: Node3D, size: Vector3, at: Vector3, color: Color) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = at
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	instance.material_override = material
	parent.add_child(instance)


static func _add_sign(parent: Node3D, title: String, at: Vector3) -> void:
	var board := Node3D.new()
	board.position = at
	parent.add_child(board)
	_add_box(board, Vector3(3.0, 0.8, 0.14), Vector3.ZERO, Color(0.1, 0.19, 0.22))
	var label := Label3D.new()
	label.text = title
	label.font_size = 32
	label.pixel_size = 0.008
	label.position.z = 0.09
	board.add_child(label)


static func make_pedestrian_multimesh(mesh: Mesh, transforms: Array[Transform3D]) -> MultiMeshInstance3D:
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = mesh
	multi.instance_count = transforms.size()
	for i in transforms.size():
		multi.set_instance_transform(i, transforms[i])
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = multi
	return instance
