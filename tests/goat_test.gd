extends SceneTree
## A bot herds Boss into the pen using only movement (goat AI + collision). Must succeed WITHOUT the 150 s fallback.
##   godot --headless --path . --fixed-fps 60 -s tests/goat_test.gd
var _world
var _ticks := 0

func _initialize() -> void:
	_world = (load("res://scenes/world.tscn") as PackedScene).instantiate()
	root.add_child(_world)

func _physics_process(_delta: float) -> bool:
	_ticks += 1
	var g = root.get_node("Game")
	if _ticks == 2:
		g.set_stage(g.Stage.GOAT)
		_world.goat.herding_enabled = true
		_world.player.global_position = Vector3(30, _world._gy(30, -200) + 0.3, -200)
	var goat = _world.goat
	var p = _world.player
	if goat.is_penned:
		print("Goat penned after %.1f s sim (chase_time %.1f)" % [_ticks / 60.0, goat.chase_time])
		assert(goat.chase_time < 120.0, "only the fallback timer solved it")
		print("GOAT TEST PASSED")
		quit(0)
		return true
	if _ticks > 60 * 200:
		print("FAIL: goat not penned")
		quit(1)
		return true
	var gp: Vector3 = goat.global_position
	var pen := Vector3(_world.PEN_CENTER.x, gp.y, _world.PEN_CENTER.y)
	var to_pen := (pen - gp); to_pen.y = 0
	var behind := gp - to_pen.normalized() * 3.0
	var pp: Vector3 = p.global_position
	var aim := (gp if Vector2(pp.x - behind.x, pp.z - behind.z).length() < 2.5 else behind)
	var d: Vector3 = aim - pp
	d.y = 0
	p._yaw = atan2(-d.x, -d.z)
	Input.action_press("move_forward")
	if _world._in_dialogue:
		_world._advance_dialogue()
	return false
