extends RefCounted
## Gebeta (mancala-family board game) rules, simplified Kalah-style variant. Real Gebeta rules vary by region and
## family: this is a PROTOTYPE variant, to be checked with players (docs/regions.md).
## Board: pits 0-5 = player, 6 = player store, 7-12 = opponent (7 is opposite pit 5), 13 = opponent store.

var pits: Array = []
var turn := 0          # 0 = player, 1 = opponent
var over := false
var last_capture := 0
var last_extra := false


func _init() -> void:
	reset()


func reset() -> void:
	pits = []
	for i in 14:
		pits.append(0 if (i == 6 or i == 13) else 4)
	turn = 0
	over = false


func store_of(who: int) -> int:
	return 6 if who == 0 else 13


func range_of(who: int) -> Array:
	return [0, 5] if who == 0 else [7, 12]


func legal(pit: int, who: int) -> bool:
	var r := range_of(who)
	return not over and pit >= r[0] and pit <= r[1] and pits[pit] > 0


func legal_moves(who: int) -> Array:
	var out := []
	var r := range_of(who)
	for p in range(r[0], r[1] + 1):
		if pits[p] > 0:
			out.append(p)
	return out


## Plays pit for `who`. Returns false if illegal. Updates turn, over, last_capture, last_extra.
func play(pit: int, who: int) -> bool:
	if not legal(pit, who) or who != turn:
		return false
	last_capture = 0
	last_extra = false
	var seeds: int = pits[pit]
	pits[pit] = 0
	var idx := pit
	var skip := store_of(1 - who)
	while seeds > 0:
		idx = (idx + 1) % 14
		if idx == skip:
			continue
		pits[idx] += 1
		seeds -= 1
	var r := range_of(who)
	if idx == store_of(who):
		last_extra = true
	elif idx >= r[0] and idx <= r[1] and pits[idx] == 1 and pits[12 - idx] > 0:
		last_capture = pits[12 - idx] + 1
		pits[store_of(who)] += last_capture
		pits[idx] = 0
		pits[12 - idx] = 0
	_check_end()
	if not over and not last_extra:
		turn = 1 - who
	return true


func _check_end() -> void:
	var a := 0
	var b := 0
	for i in 6:
		a += pits[i]
		b += pits[7 + i]
	if a == 0 or b == 0:
		for i in 6:
			pits[6] += pits[i]
			pits[i] = 0
			pits[13] += pits[7 + i]
			pits[7 + i] = 0
		over = true


func winner() -> int:
	if pits[6] > pits[13]:
		return 0
	if pits[13] > pits[6]:
		return 1
	return -1


func total() -> int:
	var t := 0
	for v in pits:
		t += int(v)
	return t


## Simple greedy AI: prefers extra turns, then captures, then store gain.
func ai_choice(rng: RandomNumberGenerator) -> int:
	var best := -1
	var best_score := -INF
	for p in legal_moves(1):
		var sim = get_script().new()
		sim.pits = pits.duplicate()
		sim.turn = 1
		var before: int = sim.pits[13]
		sim.play(p, 1)
		var sc: float = (sim.pits[13] - before) * 2.0 + (100.0 if sim.last_extra else 0.0) + sim.last_capture * 5.0 + rng.randf() * 1.5
		if sc > best_score:
			best_score = sc
			best = p
	return best
