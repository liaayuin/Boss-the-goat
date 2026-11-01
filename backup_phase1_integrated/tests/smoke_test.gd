extends SceneTree
## Headless smoke test:  godot --headless --path . -s tests/smoke_test.gd
## Loads the world, then walks the whole quest by calling the same handlers the player triggers.

var _frames := 0
var _world

func _initialize() -> void:
	var scene: PackedScene = load("res://scenes/world.tscn")
	_world = scene.instantiate()
	root.add_child(_world)

func _process(_delta: float) -> bool:
	_frames += 1
	var game = root.get_node("Game")
	if _frames == 3:
		assert(game.stage == game.Stage.START)
		_world._on_hana_interacted(null)
		assert(_world._in_dialogue)
		for i in 4:
			_world._advance_dialogue()
		assert(game.stage == game.Stage.COLLECT)
	if _frames == 6:
		for g in _world.grass_nodes:
			_world._on_grass_interacted(null, g)
		assert(game.stage == game.Stage.RETURN)
		_world._on_hana_interacted(null)
		for i in 3:
			_world._advance_dialogue()
	if _frames == 9:
		assert(game.stage == game.Stage.TRAVEL)
		_world._on_lookout(null)
		for i in 3:
			_world._advance_dialogue()
		assert(game.stage == game.Stage.DONE)
		assert(_world._end_panel.visible)
		print("SMOKE TEST PASSED")
		quit(0)
	return false
