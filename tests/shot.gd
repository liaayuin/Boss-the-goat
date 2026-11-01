extends SceneTree
## Screenshot helper (needs a display, e.g. xvfb): godot --path . -s tests/shot.gd -- scene=res://scenes/world.tscn out=/tmp/a.png x=0 y=1 z=40 yaw=0 pitch=-0.2 stage=0 frames=40
var _args := {}
var _n := 0
var _node
func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv = a.split("=")
		if kv.size() == 2: _args[kv[0]] = kv[1]
	_node = (load(_args.get("scene", "res://scenes/world.tscn")) as PackedScene).instantiate()
	root.add_child(_node)
func _process(_d: float) -> bool:
	_n += 1
	if _n == 3 and _node.get("player") != null:
		var p = _node.player
		p.global_position = Vector3(float(_args.get("x", 0)), float(_args.get("y", 1)), float(_args.get("z", 40)))
		if _args.has("dist"): p._arm.spring_length = float(_args["dist"])
		p._yaw = float(_args.get("yaw", 0)); p._pitch = float(_args.get("pitch", -0.2))
		if _args.has("stage"):
			var g = root.get_node("Game"); g.set_stage(int(_args["stage"]))
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		if _args.get("monkeys", "0") != "0":
			var w = _node
			w.raid.active = true
			for i in int(_args["monkeys"]):
				var m = w.raid.spawn_monkey(Vector2(p.global_position.x + 6.0, p.global_position.z - 3.0 * i), 4.0 + i * 3.0, i == 0 and _args.get("boss", "0") == "1")
				m.state = m.S.STUNNED if i == 1 else m.S.SEEK
				m._timer = 5.0
				if i == 1: m._stars.visible = true
				if _args.get("place", "0") == "1":
					var aim = Vector3(-sin(p._yaw), 0, -cos(p._yaw))
					m.global_position = p.global_position + aim * (3.2 + i * 1.5) + Vector3(i * 0.9, 0, 0)
					m.rotation.y = p._yaw + PI
					m._heading = m.rotation.y
					m.state = m.S.STUNNED
					m._timer = 99.0
					m._stars.visible = (i == 1)
		if _args.get("noshadow", "0") == "1":
			for c in _node.get_children():
				if c is DirectionalLight3D: c.shadow_enabled = false
		if _args.get("noclouds", "0") == "1":
			for c in _node.get_children():
				if c is Node3D and c.position.y > 100.0: c.visible = false
	if _n == int(_args.get("frames", 40)):
		var img = root.get_viewport().get_texture().get_image()
		img.save_png(_args.get("out", "/tmp/shot.png"))
		print("saved ", _args.get("out", "/tmp/shot.png"), " ", img.get_size())
		quit(0)
	return false
