extends SceneTree
## Monkey thief: steals a bundle, a bonk drops it, a shout scares a second monkey, escaped loot respawns.
##   godot --headless --path . --fixed-fps 60 -s tests/monkey_test.gd
var _w
var _n := 0
var _m1
var _m2
var _stage := 0

func _initialize() -> void:
	_w = (load("res://scenes/world.tscn") as PackedScene).instantiate()
	root.add_child(_w)

func _physics_process(_d: float) -> bool:
	_n += 1
	var g = root.get_node("Game")
	if _n == 3:
		g.set_stage(g.Stage.COLLECT)
		_w.raid.active = true
		_w.raid.mode = "story"
		_w.raid._story_left = 0
		var target = _w.grass_nodes[0]
		_m1 = _w.raid.spawn_monkey(Vector2(target.global_position.x, target.global_position.z), 20.0)
	if _stage == 0 and _m1 != null and is_instance_valid(_m1) and _m1.loot != null:
		var t = _m1.loot
		assert(not t.visible, "grabbed bundle must disappear")
		_m1.bonk()
		_stage = 1
	elif _stage == 1 and _m1.loot == null:
		for gn in _w.grass_nodes:
			assert(gn.visible and gn.enabled, "dropped bundle must come back")
		print("bonk dropped the loot, bundle restored")
		_w.player.global_position = Vector3(30, 0, 0)
		_m2 = _w.raid.spawn_monkey(Vector2(30, 0), 6.0)
		_stage = 2
	elif _stage == 2 and is_instance_valid(_m2):
		_w.raid.shout(_m2.global_position, 50.0)
		if _m2.state == _m2.S.LEAVE or _m2.state == _m2.S.FLEE:
			print("shout scared the monkey")
			_stage = 3
	elif _stage == 3:
		print("MONKEY TEST PASSED")
		quit(0)
		return true
	if _n > 60 * 60:
		print("FAIL stage ", _stage)
		quit(1)
		return true
	return false
