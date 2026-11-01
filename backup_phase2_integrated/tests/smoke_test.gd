extends SceneTree
## Headless quest test:  godot --headless --path . -s tests/smoke_test.gd
var _frames := 0
var _world

func _initialize() -> void:
	_world = (load("res://scenes/world.tscn") as PackedScene).instantiate()
	root.add_child(_world)

func _process(_delta: float) -> bool:
	_frames += 1
	var g = root.get_node("Game")
	if _frames == 3:
		assert(g.stage == g.Stage.START)
		_world._on_hana_interacted(null)
		for i in 4: _world._advance_dialogue()
		assert(g.stage == g.Stage.COLLECT)
	if _frames == 6:
		for n in _world.grass_nodes: _world._on_grass_interacted(null, n)
		assert(g.stage == g.Stage.RETURN)
		_world._on_hana_interacted(null)
		for i in 3: _world._advance_dialogue()
		assert(g.stage == g.Stage.TRAVEL)
		assert(not _world.hana.enabled, "Hana should be following, not interactable")
	if _frames >= 8 and _frames < 12:
		# teleport next to each landmark in order; each must advance the route by one
		var i: int = _frames - 8
		var lm: Dictionary = _world.LANDMARKS[i]
		assert(g.route_index == i, "route index should be %d, got %d" % [i, g.route_index])
		_world.player.global_position = lm["pos"] + Vector3(2, 0.2, 0)
	if _frames == 13:
		assert(g.route_index == 4)
		assert(_world.look_spot.enabled and _world.rest_spot.enabled and _world.lean_spot.enabled)
		_world._on_lookout(null)
		for i in 5: _world._advance_dialogue()
		assert(g.stage == g.Stage.DONE and _world._end_panel.visible)
		print("SMOKE TEST PASSED")
		quit(0)
	return false
