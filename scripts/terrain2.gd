extends RefCounted
## Generic region terrain for Afar (Danakil/Dallol), Harari (Harar Jugol), Tigray and Oromia (Bale).
## All FICTIONAL layouts inspired by the real landscapes. Hazards (deep water, acid pools, ravine) are carved into the
## height field: only the bridge / boardwalk decks (built by region_world) cross them safely.

const WORLD_X := 300.0

var id := "afar"
var path_points: Array = []
var hazards: Array = []     # {"shape":"band"|"disc","z","w","c":Vector2,"r","depth","type","color"}
var zones: Array = []       # Vector3(x, z, radius): forced smooth ground
var mounds: Array = []      # Vector4(x, z, radius, height): colorful hills (Dallol)
var north_z := -170.0
var south_z := 40.0
var prm := {}

var _low := FastNoiseLite.new()
var _det := FastNoiseLite.new()
var _fine := FastNoiseLite.new()
var _col := FastNoiseLite.new()
var _ridge := FastNoiseLite.new()


func setup(region_id: String) -> void:
	id = region_id
	for n in [_low, _det, _fine, _col, _ridge]:
		n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	var seed_base := region_id.hash() % 1000
	_low.seed = seed_base + 1
	_low.frequency = 0.006
	_det.seed = seed_base + 2
	_det.frequency = 0.022
	_fine.seed = seed_base + 3
	_fine.frequency = 0.1
	_col.seed = seed_base + 4
	_col.frequency = 0.03
	_ridge.seed = seed_base + 5
	_ridge.frequency = 0.05
	_ridge.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	match id:
		"afar":
			prm = {"low": 0.8, "det": 0.5, "side": 30.0}
		"harari":
			prm = {"low": 1.0, "det": 0.9, "side": 26.0}
		"tigray":
			prm = {"low": 2.0, "det": 1.8, "side": 55.0}
		_:
			prm = {"low": 4.0, "det": 2.6, "side": 38.0}   # oromia


func _dist_poly(p: Vector2, pts: Array) -> float:
	var best := INF
	for i in pts.size() - 1:
		var cp := Geometry2D.get_closest_point_to_segment(p, pts[i], pts[i + 1])
		best = minf(best, p.distance_to(cp))
	return best


func dist_main(x: float, z: float) -> float:
	return _dist_poly(Vector2(x, z), path_points)


func low(x: float, z: float) -> float:
	return _low.get_noise_2d(x, z) * float(prm["low"])


func flat_weight(x: float, z: float) -> float:
	var f := 1.0 - smoothstep(3.0, 12.0, dist_main(x, z))
	for zn in zones:
		f = maxf(f, 1.0 - smoothstep(zn.z, zn.z + 9.0, Vector2(x - zn.x, z - zn.y).length()))
	for hz in hazards:
		if hz["shape"] == "band":
			f = maxf(f, 1.0 - smoothstep(float(hz["w"]) * 0.5 + 3.0, float(hz["w"]) * 0.5 + 10.0, absf(z - float(hz["z"]))))
		else:
			var c: Vector2 = hz["c"]
			f = maxf(f, 1.0 - smoothstep(float(hz["r"]) + 2.0, float(hz["r"]) + 9.0, Vector2(x - c.x, z - c.y).length()))
	return f


func rim(x: float, z: float) -> float:
	var f := flat_weight(x, z)
	var land := low(x, z)
	var det := _det.get_noise_2d(x, z) * float(prm["det"]) + _fine.get_noise_2d(x, z) * float(prm["det"]) * 0.15
	if id == "afar":
		det += absf(_ridge.get_noise_2d(x * 1.5, z * 1.5)) * 0.45   # salt-crust polygon ridges
	land += det * (1.0 - f)
	land += smoothstep(62.0, 190.0, absf(x)) * float(prm["side"]) * (0.7 + 0.6 * (_det.get_noise_2d(x * 0.4, z * 0.4) * 0.5 + 0.5))
	for m in mounds:
		land += m.w * (1.0 - smoothstep(m.z * 0.15, m.z, Vector2(x - m.x, z - m.y).length()))
	return land


func carve(x: float, z: float) -> float:
	var c := 0.0
	for hz in hazards:
		var d := float(hz["depth"])
		if hz["shape"] == "band":
			var e := 3.4 if hz["type"] != "chasm" else 1.4
			c = maxf(c, d * (1.0 - smoothstep(float(hz["w"]) * 0.5, float(hz["w"]) * 0.5 + e, absf(z - float(hz["z"])))))
		else:
			var cc: Vector2 = hz["c"]
			var r := float(hz["r"])
			c = maxf(c, d * (1.0 - smoothstep(r * 0.7, r, Vector2(x - cc.x, z - cc.y).length())))
	return c


func h(x: float, z: float) -> float:
	return rim(x, z) - carve(x, z)


## Which hazard (type string) is the player standing in? y = the player's feet height.
func hazard_at(x: float, z: float, y: float) -> String:
	for hz in hazards:
		if hz["type"] == "chasm":
			continue
		var inside := false
		if hz["shape"] == "band":
			inside = absf(z - float(hz["z"])) < float(hz["w"]) * 0.5 + 2.0
		else:
			var c: Vector2 = hz["c"]
			inside = Vector2(x - c.x, z - c.y).length() < float(hz["r"])
		if inside and y < rim(x, z) - 0.85:
			return hz["type"]
	return ""


func hazard_distance(x: float, z: float) -> float:
	var best := INF
	for hz in hazards:
		if hz["shape"] == "band":
			best = minf(best, absf(z - float(hz["z"])) - float(hz["w"]) * 0.5)
		else:
			var c: Vector2 = hz["c"]
			best = minf(best, Vector2(x - c.x, z - c.y).length() - float(hz["r"]))
	return best


func normal_y(x: float, z: float) -> float:
	var e := 1.0
	var dx := (h(x + e, z) - h(x - e, z)) / (2.0 * e)
	var dz := (h(x, z + e) - h(x, z - e)) / (2.0 * e)
	return 1.0 / sqrt(1.0 + dx * dx + dz * dz)


func color_at(x: float, z: float, y: float, ny: float) -> Color:
	var n := _col.get_noise_2d(x, z) * 0.5 + 0.5
	var n2 := _fine.get_noise_2d(x * 1.7, z * 1.7) * 0.5 + 0.5
	var c: Color
	var rock := Color(0.45, 0.38, 0.32)
	match id:
		"afar":
			c = Color(0.70, 0.67, 0.60).lerp(Color(0.58, 0.54, 0.47), n)
			c = c.lerp(Color(0.80, 0.76, 0.68), clampf(absf(_ridge.get_noise_2d(x * 1.5, z * 1.5)) * 1.3, 0.0, 1.0) * 0.45)
			rock = Color(0.17, 0.15, 0.14).lerp(Color(0.30, 0.22, 0.17), n)
			for m in mounds:
				var k := 1.0 - smoothstep(m.z * 0.2, m.z * 1.05, Vector2(x - m.x, z - m.y).length())
				if k > 0.0:
					var bands := 0.5 + 0.5 * sin(y * 2.2 + n * 3.0)
					var mc := Color(0.92, 0.78, 0.16).lerp(Color(0.85, 0.42, 0.1), bands).lerp(Color(0.45, 0.62, 0.22), n2 * 0.6)
					c = c.lerp(mc, k)
		"harari":
			c = Color(0.72, 0.60, 0.44).lerp(Color(0.62, 0.52, 0.38), n)
			c = c.lerp(Color(0.46, 0.50, 0.28), smoothstep(0.55, 0.9, n2) * 0.3)
		"tigray":
			c = Color(0.62, 0.42, 0.30).lerp(Color(0.54, 0.46, 0.28), n)
			c = c.lerp(Color(0.40, 0.50, 0.24), smoothstep(0.6, 0.9, n2) * 0.55)
			rock = Color(0.70, 0.46, 0.32).lerp(Color(0.80, 0.60, 0.42), 0.5 + 0.5 * sin(y * 0.9 + n * 2.0))
		_:
			c = Color(0.46, 0.46, 0.24).lerp(Color(0.60, 0.54, 0.30), n)
			c = c.lerp(Color(0.30, 0.42, 0.20), smoothstep(0.5, 0.85, n2) * 0.7)
			c = c.lerp(Color(0.56, 0.30, 0.22), smoothstep(0.78, 0.95, _det.get_noise_2d(x * 2.0, z * 2.0) * 0.5 + 0.5) * 0.4)
			rock = Color(0.42, 0.40, 0.38)
	var pm := 1.0 - smoothstep(1.4, 2.4, dist_main(x, z))
	c = c.lerp(c.darkened(0.18).lerp(Color(0.6, 0.5, 0.38), 0.3), pm * 0.8)
	for hz in hazards:
		var edge := 0.0
		if hz["shape"] == "band":
			edge = 1.0 - smoothstep(float(hz["w"]) * 0.5, float(hz["w"]) * 0.5 + 4.0, absf(z - float(hz["z"])))
		else:
			var cc: Vector2 = hz["c"]
			edge = 1.0 - smoothstep(float(hz["r"]) * 0.6, float(hz["r"]) + 2.5, Vector2(x - cc.x, z - cc.y).length())
		if edge > 0.0:
			var wet: Color = Color(0.25, 0.22, 0.17)
			if hz["type"] == "acid":
				wet = (hz["color"] as Color).darkened(0.35)
			elif hz["type"] == "chasm":
				wet = rock.darkened(0.2)
			c = c.lerp(wet, edge * 0.8)
	var rockiness := 1.0 - smoothstep(0.6, 0.85, ny)
	c = c.lerp(rock, rockiness)
	return c


func _axis_x() -> PackedFloat32Array:
	var a := PackedFloat32Array()
	var x := -WORLD_X
	while x < -70.0:
		a.append(x)
		x += 10.0
	for i in 101:
		a.append(-70.0 + i * 1.4)
	x = 80.0
	while x <= WORLD_X + 0.1:
		a.append(x)
		x += 10.0
	return a


func _axis_z() -> PackedFloat32Array:
	var a := PackedFloat32Array()
	var z := north_z - 300.0
	while z < north_z - 30.0:
		a.append(z)
		z += 10.0
	var fine_n := north_z - 30.0
	var steps := int(ceil((south_z + 20.0 - fine_n) / 1.5))
	for i in steps + 1:
		a.append(fine_n + i * 1.5)
	a.append(south_z + 60.0)
	return a


func build_mesh() -> ArrayMesh:
	var xs := _axis_x()
	var zs := _axis_z()
	var nx := xs.size()
	var nz := zs.size()
	var hs := PackedFloat32Array()
	hs.resize(nx * nz)
	for j in nz:
		for i in nx:
			hs[j * nx + i] = h(xs[i], zs[j])
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var uvs := PackedVector2Array()
	verts.resize(nx * nz)
	normals.resize(nx * nz)
	colors.resize(nx * nz)
	uvs.resize(nx * nz)
	for j in nz:
		var jm := maxi(j - 1, 0)
		var jp := mini(j + 1, nz - 1)
		for i in nx:
			var im := maxi(i - 1, 0)
			var ip := mini(i + 1, nx - 1)
			var dhdx := (hs[j * nx + ip] - hs[j * nx + im]) / (xs[ip] - xs[im])
			var dhdz := (hs[jp * nx + i] - hs[jm * nx + i]) / (zs[jp] - zs[jm])
			var nrm := Vector3(-dhdx, 1.0, -dhdz).normalized()
			var k := j * nx + i
			verts[k] = Vector3(xs[i], hs[k], zs[j])
			normals[k] = nrm
			colors[k] = color_at(xs[i], zs[j], hs[k], nrm.y)
			uvs[k] = Vector2(xs[i], zs[j]) * 0.12
	var idx := PackedInt32Array()
	idx.resize((nx - 1) * (nz - 1) * 6)
	var p := 0
	for j in nz - 1:
		for i in nx - 1:
			var a := j * nx + i
			var b := a + 1
			var c := a + nx
			var d := c + 1
			idx[p] = a
			idx[p + 1] = b
			idx[p + 2] = c
			idx[p + 3] = b
			idx[p + 4] = d
			idx[p + 5] = c
			p += 6
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
