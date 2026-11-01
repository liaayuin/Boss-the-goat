extends SceneTree
## Bot walks the path with REAL collision to prove the route is completable and nothing blocks it.
##   godot --headless --path . --fixed-fps 60 -s tests/route_walk_test.gd
var _world
var _wp: Array = []
var _i := 1
var _ticks := 0
var _wp_ticks := 0

func _initialize() -> void:
	_world = (load("res://scenes/world.tscn") as PackedScene).instantiate()
	root.add_child(_world)
	_wp = _world.PATH_POINTS

func _physics_process(_delta: float) -> bool:
	_ticks += 1
	_wp_ticks += 1
	if _ticks == 2:
		var g0 = root.get_node("Game")
		g0.set_stage(g0.Stage.TRAVEL)   # skip the grass quest; test movement only
	var p = _world.player
	if _i >= _wp.size():
		Input.action_release("move_forward"); Input.action_release("sprint")
		var g = root.get_node("Game")
		print("Reached end of path in %.1f s (sim). route_index=%d" % [_ticks / 60.0, g.route_index])
		assert(g.route_index == 4, "landmarks were not all triggered")
		var d = Vector2(p.global_position.x - _world.VIEWPOINT_POS.x, p.global_position.z - _world.VIEWPOINT_POS.z).length()
		assert(d < _world.look_spot.radius, "not within lookout range, dist %.1f" % d)
		print("ROUTE WALK PASSED")
		quit(0)
		return true
	var target := Vector3(_wp[_i].x, 0, _wp[_i].y)
	var to: Vector3 = target - p.global_position
	to.y = 0
	if to.length() < 1.5:
		_i += 1
		_wp_ticks = 0
		return false
	if _wp_ticks > 60 * 25:
		print("STUCK heading to waypoint %d at %s" % [_i, str(p.global_position)])
		quit(1)
		return true
	p._yaw = atan2(-to.x, -to.z)
	Input.action_press("move_forward")
	Input.action_press("sprint")
	return false
