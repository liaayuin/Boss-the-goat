extends SceneTree
## Headless quest test:  godot --headless --path . -s tests/smoke_test.gd
var _frames := 0
var _world
var _done_frame := -1

func _initialize() -> void:
	_world = (load("res://scenes/world.tscn") as PackedScene).instantiate()
	root.add_child(_world)

func _adv_all() -> void:
	var guard := 0
	while _world._in_dialogue and guard < 60:
		_world._advance_dialogue()
		guard += 1

func _process(_delta: float) -> bool:
	_frames += 1
	var g = root.get_node("Game")
	var S = g.Stage
	match _frames:
		3:
			assert(g.stage == S.START)
			_world._on_hana_interacted(null); _adv_all()
			assert(g.stage == S.COLLECT, "intro should start collection")
		6:
			for n in _world.grass_nodes: _world._on_grass_interacted(null, n)
			assert(g.stage == S.RETURN)
			_world._on_hana_interacted(null); _adv_all()
			assert(g.stage == S.TRAVEL and not _world.hana.enabled, "Hana should follow")
		8, 9, 10:
			var i: int = _frames - 8
			assert(g.route_index == i, "route index %d != %d" % [g.route_index, i])
			var p: Vector2 = _world.LANDMARKS[i]["pos"]
			_world.player.global_position = Vector3(p.x + 2, _world._gy(p.x, p.y) + 0.3, p.y)
		12:
			assert(g.route_index == 3)
			var p: Vector2 = _world.LANDMARKS[3]["pos"]
			_world.player.global_position = Vector3(p.x, _world._gy(p.x, p.y) + 0.3, p.y)
		14:
			assert(_world._in_dialogue, "goat intro dialogue should open at Shepherd's Rest")
			_adv_all()
			assert(g.stage == S.GOAT and _world.biniam.enabled)
		16:
			var pc: Vector2 = _world.PEN_CENTER
			_world.goat.global_position = Vector3(pc.x, 0, pc.y)
		18:
			assert(_world._in_dialogue, "goat done dialogue should open")
			_adv_all()
			assert(g.stage == S.TRAVEL and g.route_index == 4, "back to travel with viewpoint unlocked")
			assert(_world.look_spot.enabled)
		20:
			var v: Vector2 = _world.VIEWPOINT
			_world.player.global_position = Vector3(v.x, _world._gy(v.x, v.y) + 0.3, v.y)
		22:
			_world._on_lookout(null); _adv_all()
			assert(g.stage == S.PHOTO, "photo stage after view story")
		24:
			_world._on_photo_requested()
			_done_frame = _frames
	if _done_frame > 0 and _frames > _done_frame + 3:
		if g.stage == S.DONE and _world.hud.end_visible():
			assert(g.photos == 1)
			print("SMOKE TEST PASSED")
			quit(0)
		elif _frames > _done_frame + 600:
			print("FAIL: photo did not finish the journey, stage=", g.stage)
			quit(1)
	return false
