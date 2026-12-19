extends Node
## Raid director: spawns monkey thieves.
##  - story mode: a few raids while you collect Hana's grass
##  - guard mode ("Evening Defense"): 5 waves defending 3 coffee sacks, boss King Grivet in wave 5

signal victory(stars: int)
signal defeat
signal status_changed(text: String)
signal wave_cleared(n: int)

const MonkeyScript = preload("res://scripts/monkey.gd")
const WAVES := [3, 5, 7, 9, 7]
const GUARD_CENTER := Vector2(0, 28)

var world
var mode := "story"
var active := false
var monkeys: Array = []
var sacks: Array = []
var wave := 0
var boss
var _story_left := 0
var _story_t := 0.0
var _phase := "idle"
var _queue := 0
var _spawn_t := 0.0
var _break_t := 0.0
var _first := true
var _rng := RandomNumberGenerator.new()


func setup(w) -> void:
	world = w
	_rng.seed = 424242


# ------------------------------------------------------------------ story raids
func begin_story() -> void:
	mode = "story"
	active = true
	_story_left = 3
	_story_t = 11.0


func stop() -> void:
	active = false
	for m in monkeys:
		if is_instance_valid(m):
			m._go_leave()


# ------------------------------------------------------------------ guard mode
func begin_guard(sack_nodes: Array) -> void:
	mode = "guard"
	active = true
	sacks = sack_nodes
	wave = 0
	_phase = "break"
	_break_t = 7.0
	_emit_status()


func sacks_left() -> int:
	var n := 0
	for s in sacks:
		if s.get_meta("alive", true):
			n += 1
	return n


func _emit_status() -> void:
	if mode == "guard":
		status_changed.emit(Game.tf("status.wave", [maxi(wave, 1), WAVES.size(), sacks_left(), sacks.size(), monkeys.size() + _queue]))


# ------------------------------------------------------------------ monkeys
func _claimed(t: Node3D) -> bool:
	return (t.get_meta("claimed_by") if t.has_meta("claimed_by") else null) != null


func provide_target(m) -> Node3D:
	var pool: Array = world.grass_nodes if mode == "story" else sacks
	var best: Node3D = null
	var best_d := INF
	for t in pool:
		if not t.visible or _claimed(t):
			continue
		if mode == "story" and not t.enabled:
			continue
		if mode == "guard" and not t.get_meta("alive", true):
			continue
		var d: float = t.global_position.distance_to(m.global_position)
		if d < best_d:
			best_d = d
			best = t
	if best:
		best.set_meta("claimed_by", m)
	return best


func _ring_point(center: Vector2, radius: float, ang: float) -> Vector3:
	var x := clampf(center.x + cos(ang) * radius, -66.0, 66.0)
	var z := clampf(center.y + sin(ang) * radius, -250.0, 52.0)
	return Vector3(x, world._gy(x, z), z)


func spawn_monkey(center: Vector2, radius: float, is_boss: bool = false):
	var ang := _rng.randf() * TAU
	var m = MonkeyScript.new()
	m.build(is_boss)
	m.height_fn = Callable(world, "_gy")
	m.target_provider = Callable(self, "provide_target")
	m.player_ref = world.player
	world.add_child(m)
	m.global_position = _ring_point(center, radius, ang)
	m.exit_point = _ring_point(center, radius + 14.0, ang + _rng.randf_range(-0.8, 0.8))
	m.grabbed.connect(_on_grabbed)
	m.dropped.connect(_on_dropped)
	m.escaped.connect(_on_escaped)
	m.left.connect(_on_left)
	m.hit_player.connect(_on_boss_hit)
	m.defeated.connect(_on_boss_defeated)
	monkeys.append(m)
	if is_boss:
		boss = m
		world.hud.set_boss(1.0, true)
	var s = get_node_or_null("/root/Sfx")
	if s:
		s.play_3d("monkey_chatter", m)
	return m


func _on_grabbed(m, t) -> void:
	t.visible = false
	if t.has_method("can_interact"):
		t.enabled = false
	if mode == "guard":
		t.set_meta("alive", false)
		world.hud.toast(Game.t("toast.sack_grabbed"), 2.5)
	else:
		world.hud.toast(Game.t("toast.bundle_grabbed"), 2.5)
	_emit_status()


func _on_dropped(m, t, pos: Vector3) -> void:
	t.set_meta("claimed_by", null)
	t.global_position = Vector3(pos.x, world._gy(pos.x, pos.z), pos.z)
	t.visible = true
	if mode == "guard":
		t.set_meta("alive", true)
	elif t.has_method("can_interact"):
		t.enabled = true
	world.spawn_beans(pos, 2 if not m.is_boss else 5)
	_emit_status()


func _on_escaped(m, t) -> void:
	if mode == "guard":
		t.set_meta("claimed_by", null)
		world.hud.toast(Game.t("toast.sack_lost"), 3.0)
		Sfx.play("fail", -6.0)
		_emit_status()
		if sacks_left() == 0 and active:
			_end_guard(false)
	else:
		world.hud.toast(Game.t("toast.bundle_lost"), 3.0)
		var home: Vector3 = t.get_meta("home", t.global_position)
		var tree: SceneTree = world.get_tree()
		tree.create_timer(9.0).timeout.connect(func():
			if is_instance_valid(t) and Game.stage == Game.Stage.COLLECT:
				t.set_meta("claimed_by", null)
				t.global_position = home
				t.visible = true
				t.enabled = true)


func _on_left(m) -> void:
	monkeys.erase(m)
	if m == boss:
		boss = null
		world.hud.set_boss(0.0, false)
	_emit_status()


func _on_boss_hit(m) -> void:
	var dir: Vector3 = (world.player.global_position - m.global_position)
	dir.y = 0.0
	world.player.knockback(dir.normalized(), 9.0)
	world.hud.toast(Game.t("toast.oof"), 1.5)
	Sfx.play("bonk", -3.0, 0.7)


func _on_boss_defeated(m) -> void:
	world.hud.toast(Game.t("toast.boss_down"), 3.0)
	world.spawn_beans(m.global_position, 10)
	Sfx.play("success")


# ------------------------------------------------------------------ player abilities
func shout(pos: Vector3, radius: float) -> void:
	for m in monkeys:
		if is_instance_valid(m):
			m.scare(pos, radius)


func nearest_monkey(from: Vector3):
	var best = null
	var best_d := INF
	for m in monkeys:
		if is_instance_valid(m):
			var d: float = m.global_position.distance_to(from)
			if d < best_d:
				best_d = d
				best = m
	return best


# ------------------------------------------------------------------ loop
func _process(delta: float) -> void:
	if not active or get_tree().paused:
		return
	delta = minf(delta, 0.05)
	# football bonks
	var ball = world.ball
	if ball and ball.linear_velocity.length() > 3.5:
		for m in monkeys:
			if not is_instance_valid(m) or m.state == m.S.DEAD:
				continue
			var chest: Vector3 = m.global_position + Vector3(0, 0.55 * m.scale.y, 0)
			if ball.global_position.distance_to(chest) < 0.8 * m.scale.x + 0.3:
				if m.bonk():
					ball.linear_velocity *= -0.35
					if boss != null and m == boss:
						world.hud.set_boss(float(m.hp) / 4.0, true)
	if mode == "story":
		_process_story(delta)
	else:
		_process_guard(delta)


func _process_story(delta: float) -> void:
	if Game.stage != Game.Stage.COLLECT:
		if monkeys.size() > 0 and Game.stage > Game.Stage.COLLECT:
			stop()
		return
	if _story_left <= 0:
		return
	_story_t -= delta
	if _story_t <= 0.0:
		_story_t = 20.0
		_story_left -= 1
		var count := 1 if _story_left == 2 else 2
		var focus: Vector2 = Vector2(world.player.global_position.x, world.player.global_position.z)
		for i in count:
			spawn_monkey(focus, 42.0)
		if _first:
			_first = false
			world.hud.toast(Game.t("toast.raid"), 4.0)
			world.hud.subtitle(Game.t("hana.name"), Game.t("hana.raid"), 6.0)
			world.hud.phone_message(Game.t("claude.raid"), 8.0)
			Sfx.play("phone_ping", -4.0)


func _process_guard(delta: float) -> void:
	match _phase:
		"break":
			_break_t -= delta
			if _break_t <= 0.0:
				wave += 1
				_queue = WAVES[wave - 1]
				_spawn_t = 0.5
				_phase = "spawning"
				world.hud.toast(Game.tf("toast.wave", [wave]), 2.5)
				Sfx.play("gong")
				_emit_status()
		"spawning":
			_spawn_t -= delta
			if _spawn_t <= 0.0 and _queue > 0:
				var boss_now: bool = wave == WAVES.size() and _queue == WAVES[wave - 1]
				spawn_monkey(GUARD_CENTER, 50.0, boss_now)
				_queue -= 1
				_spawn_t = 1.3
				_emit_status()
			if _queue <= 0:
				_phase = "fighting"
		"fighting":
			if monkeys.is_empty():
				wave_cleared.emit(wave)
				if wave >= WAVES.size():
					_end_guard(true)
				else:
					_phase = "break"
					_break_t = 15.0
					world.hud.toast(Game.t("toast.wave_clear"), 4.0)
					Sfx.play("success", -4.0)
					_emit_status()


func _end_guard(won: bool) -> void:
	active = false
	_phase = "done"
	for m in monkeys:
		if is_instance_valid(m):
			m._go_leave()
	if won:
		victory.emit(sacks_left())
	else:
		defeat.emit()
