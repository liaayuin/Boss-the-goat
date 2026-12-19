extends SceneTree
## Gebeta rules: seed conservation, legal moves, random playouts always finish, AI beats random most of the time.
##   godot --headless --path . -s tests/gebeta_test.gd
func _init() -> void:
	var L = load("res://scripts/gebeta_logic.gd")
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var ai_wins := 0
	var games := 60
	for g in games:
		var b = L.new()
		assert(b.total() == 48)
		var guard := 0
		while not b.over and guard < 500:
			guard += 1
			if b.turn == 0:
				var mv: Array = b.legal_moves(0)
				assert(mv.size() > 0)
				assert(b.play(mv[rng.randi() % mv.size()], 0))
			else:
				var p: int = b.ai_choice(rng)
				assert(p >= 0 and b.play(p, 1))
			assert(b.total() == 48, "seeds must be conserved")
		assert(b.over, "game must finish")
		if b.winner() == 1:
			ai_wins += 1
	print("AI won %d of %d against a random player" % [ai_wins, games])
	assert(ai_wins > games * 0.6)
	print("GEBETA TEST PASSED")
	quit(0)
