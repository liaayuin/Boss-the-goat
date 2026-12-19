extends SceneTree
## Bot walks the path with REAL collision; handles the goat stop by teleporting the goat into the pen.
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
	var g = root.get_node("Game")
	var p = _world.player
	if _ticks % 600 == 0:
		print("t=%ds wp=%d stage=%d route=%d pos=%s dlg=%s" % [_ticks / 60, _i, g.stage, g.route_index, str(p.global_position), str(_world._in_dialogue)])
	if _ticks == 2:
		g.set_stage(g.Stage.TRAVEL)
	if _world._in_dialogue:
		Input.action_release("move_forward")
		_world._advance_dialogue()
		return false
	if g.stage == g.Stage.GOAT:
		var pc: Vector2 = _world.PEN_CENTER
		_world.goat.global_position = Vector3(pc.x, 0, pc.y)
		return false
	if _i >= _wp.size():
		Input.action_release("move_forward"); Input.action_release("sprint")
		print("Reached end of path in %.1f s (sim). route_index=%d stage=%d" % [_ticks / 60.0, g.route_index, g.stage])
		assert(g.route_index == 4, "landmarks were not all triggered")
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
	if _wp_ticks > 60 * 30:
		print("STUCK heading to waypoint %d at %s" % [_i, str(p.global_position)])
		quit(1)
		return true
	p._yaw = atan2(-to.x, -to.z)
	Input.action_press("move_forward")
	Input.action_press("sprint")
	return false
