extends SceneTree
## Plays a whole region chapter through its handlers and checks water/acid hazard respawn (or completes the hazard-free Addis route).
##   godot --headless --path . --fixed-fps 60 -s tests/region_test.gd -- afar|harari|tigray|oromia|addis_ababa
var _w
var _n := 0
var _rid := "afar"
var _fell := false

func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		_rid = a
	root.get_node("Game").region = _rid
	_w = (load("res://scenes/region_world.tscn") as PackedScene).instantiate()
	root.add_child(_w)

func _adv() -> void:
	var guard := 0
	while _w._in_dialogue and guard < 80:
		_w._advance()
		guard += 1

func _tp(v: Vector2) -> void:
	_w.player.global_position = Vector3(v.x, _w._gy(v.x, v.y) + 0.4, v.y)
	_w.player.velocity = Vector3.ZERO

func _physics_process(_d: float) -> bool:
	_n += 1
	var g = root.get_node("Game")
	var S = g.Stage
	var cfg: Dictionary = _w.cfg
	match _n:
		5:
			assert(g.stage == S.START)
			_w._on_guide(null); _adv()
			assert(g.stage == S.COLLECT, "intro -> collect")
		8:
			for it in _w.grass_nodes:
				_w._on_item(null, it)
			_adv()
			assert(g.stage == S.TRAVEL, "all items -> travel")
		12:
			if cfg["hazards"].is_empty():
				print("hazard-free chapter: respawn check skipped")
				_fell = true
			else:
				# Stand in the hazard and expect a checkpoint respawn.
				var hz: Dictionary = cfg["hazards"][0]
				var spot := Vector2(0, 0)
				if hz["shape"] == "disc":
					spot = hz["c"]
				else:
					spot = Vector2(1.5, float(hz["z"]))
				if hz["type"] == "chasm":
					print("chasm region: steep walls block entry; hazard check skipped")
					_fell = true
				else:
					_w._checkpoint = Vector3(0, _w._gy(0, 30) + 0.4, 30)
					_w.player.global_position = Vector3(spot.x, _w.terrain.h(spot.x, spot.y) + 0.1, spot.y)
		16:
			if not _fell:
				var p: Vector3 = _w.player.global_position
				assert(p.z > 20.0, "player should be respawned at the checkpoint, got %s" % str(p))
				print("hazard respawn OK")
			_tp(cfg["dest"])
		20:
			assert(g.stage == S.GOAT, "arriving at destination starts the game stage, stage=%d" % g.stage)
			_adv()
			if cfg["game"] == "photo":
				for t in _w.photo_targets:
					t.set_meta("photographed", true)
				_w._photos = _w.photo_targets.size()
				_w._game_finished({"completed": true, "stars": 3})
			else:
				_w._game_finished({"won": true, "completed": true, "stars": 3})
			_adv()
		26:
			assert(g.stage == S.PHOTO, "after the game -> photo stage, stage=%d" % g.stage)
			_w._on_photo()
		60 * 4:
			_adv()
			print("final stage ", g.stage)
			assert(g.stage == S.DONE and _w.hud.end_visible(), "chapter should end")
			print("REGION TEST PASSED: ", _rid)
			quit(0)
			return true
	if _n > 60 * 40:
		print("FAIL timeout stage=", g.stage)
		quit(1)
		return true
	return false
