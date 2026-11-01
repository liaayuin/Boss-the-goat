extends SceneTree
## Evening Defense: a bot bonks every monkey; all 5 waves incl. the boss must end in victory (or defeat if arg 'lose').
##   godot --headless --path . --fixed-fps 60 -s tests/guard_test.gd -- win|lose
var _w
var _n := 0
var _done := false
var _lose := false
var _won := false
var _lost := false

func _initialize() -> void:
	_lose = "lose" in OS.get_cmdline_user_args()
	root.get_node("Game").mode = "guard"
	_w = (load("res://scenes/world.tscn") as PackedScene).instantiate()
	root.add_child(_w)

func _physics_process(_d: float) -> bool:
	_n += 1
	var g = root.get_node("Game")
	if _n == 3:
		assert(g.stage == g.Stage.GUARD, "guard mode should start in GUARD stage")
		assert(_w.raid.sacks.size() == 3)
		_w.raid.victory.connect(func(s): _won = true)
		_w.raid.defeat.connect(func(): _lost = true)
		_w.hud.set_end("", "", false)
	var r = _w.raid
	if r._phase == "break":
		r._break_t = minf(r._break_t, 0.2)
	if not _lose and _n % 36 == 0:
		for m in r.monkeys.duplicate():
			if is_instance_valid(m):
				m.bonk()
	if _lose and r._phase == "fighting":
		pass
	if _won and not _lose:
		assert(r.wave == 5)
		print("GUARD WIN PASSED after %.0f s sim, wave %d, sacks %d" % [_n / 60.0, r.wave, r.sacks_left()])
		quit(0)
		return true
	if _lost and _lose:
		print("GUARD LOSE PASSED after %.0f s sim" % [_n / 60.0])
		quit(0)
		return true
	if _n > 60 * 400:
		for m in r.monkeys:
			if is_instance_valid(m):
				print("  monkey state=", m.state, " boss=", m.is_boss, " pos=", m.global_position, " loot=", m.loot != null, " hp=", m.hp)
		print("FAIL guard test timeout wave=%d phase=%s monkeys=%d won=%s lost=%s" % [r.wave, r._phase, r.monkeys.size(), str(_won), str(_lost)])
		quit(1)
		return true
	return false
