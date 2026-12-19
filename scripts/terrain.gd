extends RefCounted
## Procedural height-field for the FICTIONAL Wanza Hill area, inspired by the Amhara highlands:
## rolling meadows, a village platform, a stream, stepped terraces, and the deep Abay gorge to the north.
## North is -Z. Everything is deterministic (fixed noise seeds).

const GORGE_Z := -262.0
const STREAM_Z := -112.0
const WORLD_X := 300.0

var path_points: Array = []
var side_points: Array = []

var _low := FastNoiseLite.new()
var _det := FastNoiseLite.new()
var _fine := FastNoiseLite.new()
var _mtn := FastNoiseLite.new()
var _col := FastNoiseLite.new()


func _init() -> void:
	for n in [_low, _det, _fine, _mtn, _col]:
		n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_low.seed = 11
	_low.frequency = 0.006
	_det.seed = 23
	_det.frequency = 0.02
	_fine.seed = 37
	_fine.frequency = 0.09
	_mtn.seed = 51
	_mtn.frequency = 0.01
	_col.seed = 77
	_col.frequency = 0.03


# ---------------------------------------------------------------- geometry helpers
func stream_z(x: float) -> float:
	return STREAM_Z + 4.0 * sin(x * 0.05)


func stream_carve(x: float, z: float) -> float:
	# 2.4 m deep channel with walkable (about 43 degree) banks: step in and you get swept away; use the bridge
	return 2.4 * (1.0 - smoothstep(1.0, 3.8, absf(z - stream_z(x))))


func river_x(z: float) -> float:
	return 10.0 + 28.0 * sin(z * 0.011)


func _dist_poly(p: Vector2, pts: Array) -> float:
	var best := INF
	for i in pts.size() - 1:
		var cp := Geometry2D.get_closest_point_to_segment(p, pts[i], pts[i + 1])
		best = minf(best, p.distance_to(cp))
	return best


func dist_main(x: float, z: float) -> float:
	return _dist_poly(Vector2(x, z), path_points)


func dist_side(x: float, z: float) -> float:
	return _dist_poly(Vector2(x, z), side_points)


func flat_weight(x: float, z: float) -> float:
	var dp := minf(dist_main(x, z), dist_side(x, z) * 1.6)
	var f := 1.0 - smoothstep(3.0, 14.0, dp)
	f = maxf(f, 1.0 - smoothstep(2.0, 9.0, absf(z - stream_z(x))))
	f = maxf(f, 1.0 - smoothstep(22.0, 32.0, Vector2(x, z - 28.0).length()))
	f = maxf(f, 1.0 - smoothstep(7.0, 14.0, Vector2(x + 18.0, z + 52.0).length()))
	f = maxf(f, 1.0 - smoothstep(10.0, 20.0, Vector2(x - 14.0, z + 205.0).length()))
	f = maxf(f, 1.0 - smoothstep(4.0, 9.0, Vector2(x + 28.0, z + 171.0).length()))
	f = maxf(f, 1.0 - smoothstep(10.0, 18.0, Vector2(x, z + 253.0).length()))
	return f


func terrace_param(x: float, z: float) -> float:
	# 0 at the south edge of the terraced hillside, 5 at its top
	var t := clampf((-170.0 - z) / 35.0, 0.0, 1.0)
	var mx := 1.0 - smoothstep(-32.0, -22.0, x)
	return t * 5.0 * mx


func terrace_rise(x: float, z: float) -> float:
	var v := terrace_param(x, z)
	if v <= 0.0:
		return 0.0
	var fl := floorf(v)
	var s := fl + smoothstep(0.78, 1.0, v - fl)
	return s * smoothstep(4.0, 9.0, Vector2(x + 28.0, z + 171.0).length())


# ---------------------------------------------------------------- height
func low(x: float, z: float) -> float:
	return _low.get_noise_2d(x, z) * 3.0


func h(x: float, z: float) -> float:
	var f := flat_weight(x, z)
	var land := low(x, z)
	land += (_det.get_noise_2d(x, z) * 3.4 + _fine.get_noise_2d(x, z) * 0.45) * (1.0 - f)
	land += smoothstep(65.0, 230.0, absf(x)) * (30.0 + 35.0 * (_mtn.get_noise_2d(x, z) * 0.5 + 0.5))
	land += terrace_rise(x, z)
	# stream channel (wadeable); the footbridge keeps your feet dry
	var dz := absf(z - stream_z(x))
	land -= stream_carve(x, z)
	# the gorge
	var zz := GORGE_Z - z
	if zz > 0.0:
		var edge := _det.get_noise_2d(x * 0.7, 3.3) * 0.5 + 0.5
		var zp := maxf(0.0, zz - 5.0 * edge)
		var d := -85.0 * smoothstep(0.0, 40.0, zp) + 95.0 * smoothstep(300.0, 345.0, zp)
		var strata := _det.get_noise_2d(x * 0.25, zz * 0.25) * 5.0 * smoothstep(0.0, 12.0, zp) * (1.0 - smoothstep(40.0, 60.0, zp))
		var w := 1.0 - 0.8 * smoothstep(0.0, 40.0, zp) * (1.0 - smoothstep(300.0, 345.0, zp))
		land = land * w + d + strata
		var rm := smoothstep(40.0, 80.0, zp) * (1.0 - smoothstep(290.0, 310.0, zp))
		land -= 6.0 * (1.0 - smoothstep(4.0, 16.0, absf(x - river_x(z)))) * rm
	return land


func normal_y(x: float, z: float) -> float:
	var e := 1.0
	var dx := (h(x + e, z) - h(x - e, z)) / (2.0 * e)
	var dz := (h(x, z + e) - h(x, z - e)) / (2.0 * e)
	return 1.0 / sqrt(1.0 + dx * dx + dz * dz)


# ---------------------------------------------------------------- colors
func color_at(x: float, z: float, y: float, ny: float) -> Color:
	var n := _col.get_noise_2d(x, z) * 0.5 + 0.5
	var n2 := _fine.get_noise_2d(x * 1.7, z * 1.7) * 0.5 + 0.5
	var green := Color(0.30, 0.43, 0.17)
	var dry := Color(0.55, 0.50, 0.25)
	var c := green.lerp(dry, clampf(n * 1.3 - 0.25, 0.0, 1.0))
	c = c.darkened(0.1 * n2)

	# terraces: crop tiers alternate green and golden, with rocky risers
	var tp := terrace_param(x, z)
	if tp > 0.01:
		var tier := int(floorf(tp))
		var crop := Color(0.36, 0.48, 0.19) if tier % 2 == 0 else Color(0.62, 0.55, 0.26)
		var fr := tp - floorf(tp)
		var riser := smoothstep(0.7, 0.85, fr) * (1.0 - smoothstep(0.95, 1.0, fr))
		crop = crop.lerp(Color(0.42, 0.37, 0.30), riser)
		c = c.lerp(crop, 1.0 - smoothstep(-32.0, -22.0, x))

	# wet soil at the stream
	var wet := 1.0 - smoothstep(1.2, 4.2, absf(z - stream_z(x)))
	c = c.lerp(Color(0.24, 0.21, 0.15), wet * 0.7)

	# dirt: village yard, meeting tree, rest area, paths
	var yard := 1.0 - smoothstep(9.0, 15.0, Vector2(x, z - 28.0).length())
	c = c.lerp(Color(0.48, 0.40, 0.28), yard * 0.38 * (0.6 + 0.4 * n2))
	var tree_d := 1.0 - smoothstep(4.5, 7.0, Vector2(x + 18.0, z + 52.0).length())
	c = c.lerp(Color(0.52, 0.42, 0.30), tree_d * 0.7)
	var rest_d := 1.0 - smoothstep(5.0, 9.0, Vector2(x - 14.0, z + 205.0).length())
	c = c.lerp(Color(0.50, 0.40, 0.28), rest_d * 0.45)
	var pm := 1.0 - smoothstep(1.5, 2.5, dist_main(x, z))
	var ps := 1.0 - smoothstep(0.9, 1.6, dist_side(x, z))
	var dirt := Color(0.55, 0.44, 0.31).lerp(Color(0.62, 0.50, 0.36), n2)
	c = c.lerp(dirt, maxf(pm, ps))

	# rock on steep slopes (gorge walls, terrace risers, mountain sides) with strata banding
	var rockiness := 1.0 - smoothstep(0.62, 0.86, ny)
	if rockiness > 0.0:
		var band := 0.5 + 0.5 * sin(y * 0.55 + n * 2.0)
		var rock := Color(0.40, 0.30, 0.23).lerp(Color(0.60, 0.43, 0.30), band)
		c = c.lerp(rock, rockiness)
	# gorge floor greener, mountains slightly bluish with height
	if y < -40.0:
		c = c.lerp(Color(0.22, 0.36, 0.18), 0.5 * (1.0 - rockiness))
	if y > 18.0:
		c = c.lerp(Color(0.34, 0.40, 0.28), clampf((y - 18.0) / 40.0, 0.0, 0.5))
	return c


# ---------------------------------------------------------------- mesh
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
	var z := -700.0
	while z < -330.0:
		a.append(z)
		z += 10.0
	while z < -262.0:
		a.append(z)
		z += 4.0
	for i in 231:
		a.append(-262.0 + i * 1.4)
	a.append(70.0)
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
