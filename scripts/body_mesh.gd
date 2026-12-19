extends RefCounted
## Smooth procedural body parts: lofted tubes (torso, limbs, clothing) and a sculpted head (displaced sphere with
## nose, brow ridge, cheekbones, lips, chin painted with vertex colors).
# A profile is an Array of Vector3(rx, y, rz) rings.

static func resample(prof: Array, per_seg: int = 4) -> Array:
	var out := []
	var n := prof.size()
	if n < 2:
		return prof
	for i in n - 1:
		var p0: Vector3 = prof[maxi(i - 1, 0)]
		var p1: Vector3 = prof[i]
		var p2: Vector3 = prof[i + 1]
		var p3: Vector3 = prof[mini(i + 2, n - 1)]
		for k in per_seg:
			out.append(p1.cubic_interpolate(p2, p0, p3, float(k) / per_seg))
	out.append(prof[n - 1])
	return out


static func offset(prof: Array, d: float) -> Array:
	var out := []
	for p in prof:
		out.append(Vector3(p.x + d, p.y, p.z + d))
	return out


static func slice(prof: Array, y_min: float, y_max: float) -> Array:
	var out := []
	for p in prof:
		if p.y >= y_min and p.y <= y_max:
			out.append(p)
	return out


static func tube(prof: Array, segs: int, col: Color, cfn: Callable = Callable(), center_x: float = 0.0) -> ArrayMesh:
	if prof.size() < 2:
		return ArrayMesh.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := prof.size()
	var v := []
	var c := []
	for i in n:
		var p: Vector3 = prof[i]
		for j in segs:
			var a := TAU * j / segs
			v.append(Vector3(cos(a) * p.x + center_x, p.y, sin(a) * p.z))
			c.append(cfn.call(p.y, a) if cfn.is_valid() else col)
	var flip := false   # Godot front faces are clockwise: choose the winding whose face points outward
	var a0: Vector3 = v[0]
	var b0: Vector3 = v[1]
	var c0: Vector3 = v[segs]
	if (b0 - a0).cross(c0 - a0).dot(Vector3(a0.x - center_x, 0, a0.z)) > 0.0:
		flip = true
	for i in n - 1:
		for j in segs:
			var j2 := (j + 1) % segs
			var q := [i * segs + j, i * segs + j2, (i + 1) * segs + j, (i + 1) * segs + j2]
			for t in [[q[0], q[1], q[2]], [q[1], q[3], q[2]]]:
				var order: Array = [t[0], t[2], t[1]] if flip else t
				for idx in order:
					st.set_color(c[idx])
					st.add_vertex(v[idx])
	for cap in [0, n - 1]:
		var center := Vector3(center_x, prof[cap].y, 0)
		for j in segs:
			var j2 := (j + 1) % segs
			var a_i: int = cap * segs + j
			var b_i: int = cap * segs + j2
			var tri := [center, v[a_i], v[b_i]] if (cap == 0) != flip else [center, v[b_i], v[a_i]]
			var cidx := [a_i, a_i, b_i]
			for k in 3:
				st.set_color(c[cidx[k]])
				st.add_vertex(tri[k])
	st.generate_normals()
	return st.commit()


static func _g(p: Vector3, c: Vector3, r: Vector3) -> float:
	var d := Vector3((p.x - c.x) / r.x, (p.y - c.y) / r.y, (p.z - c.z) / r.z)
	return exp(-d.length_squared())


## Sculpted head, origin = head center, +Z = face, roughly 18 x 22 x 20 cm.
static func head(skin: Color, lip: Color, female: bool, age: float = 0.0) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lat := 44
	var lon := 56
	var verts := []
	var cols := []
	for i in lat + 1:
		var th := PI * i / lat
		for j in lon:
			var ph := TAU * j / lon
			var d := Vector3(sin(th) * sin(ph), cos(th), sin(th) * cos(ph))
			var rx := 0.086 if female else 0.092
			var p := Vector3(d.x * rx, d.y * 0.109, d.z * 0.102)
			var low := smoothstep(-0.05, -0.95, d.y)
			p.x *= 1.0 - 0.15 * low
			p.z *= 1.0 - 0.1 * low
			p.y -= 0.01 * low
			if d.y > 0.35 and d.z > 0.0:
				p.z -= 0.012 * smoothstep(0.35, 0.95, d.y)
			var fz := maxf(d.z, 0.0)
			var disp := 0.0
			disp += 0.024 * _g(p, Vector3(0, -0.006, 0.1), Vector3(0.010, 0.030, 0.022)) * fz
			disp += 0.013 * _g(p, Vector3(0, -0.034, 0.098), Vector3(0.015, 0.012, 0.018)) * fz
			for s in [-1.0, 1.0]:
				disp += 0.009 * _g(p, Vector3(s * 0.017, -0.036, 0.09), Vector3(0.010, 0.010, 0.014)) * fz
				disp -= 0.007 * _g(p, Vector3(s * 0.034, 0.022, 0.094), Vector3(0.017, 0.012, 0.02)) * fz
				disp += 0.009 * _g(p, Vector3(s * 0.058, -0.012, 0.07), Vector3(0.022, 0.020, 0.03)) * fz
				disp += 0.006 * _g(p, Vector3(s * 0.03, 0.044, 0.094), Vector3(0.03, 0.008, 0.02)) * fz
				disp += 0.004 * _g(p, Vector3(s * 0.032, -0.062, 0.088), Vector3(0.025, 0.015, 0.02)) * fz
			disp += 0.008 * _g(p, Vector3(0, -0.054, 0.098), Vector3(0.022, 0.006, 0.014)) * fz
			disp += 0.010 * _g(p, Vector3(0, -0.071, 0.096), Vector3(0.024, 0.008, 0.016)) * fz
			disp -= 0.005 * _g(p, Vector3(0, -0.0625, 0.098), Vector3(0.020, 0.0028, 0.012)) * fz
			disp += 0.011 * _g(p, Vector3(0, -0.102, 0.075), Vector3(0.022, 0.016, 0.03)) * fz
			disp -= 0.004 * _g(p, Vector3(0, -0.030, 0.095), Vector3(0.020, 0.008, 0.015)) * fz
			p += d.normalized() * disp
			var col := skin
			var lipw: float = clampf(_g(p, Vector3(0, -0.054, 0.1), Vector3(0.019, 0.006, 0.02)) + _g(p, Vector3(0, -0.071, 0.1), Vector3(0.021, 0.008, 0.02)), 0.0, 1.0) * fz
			col = col.lerp(lip, lipw * 0.85)
			col = col.lerp(skin.lightened(0.07), 0.5 * _g(p, Vector3(0, -0.01, 0.1), Vector3(0.012, 0.04, 0.03)))
			col = col.lerp(Color(0.62, 0.3, 0.25), 0.16 * _g(p, Vector3(0, -0.034, 0.108), Vector3(0.014, 0.01, 0.014)))
			for s in [-1.0, 1.0]:
				col = col.lerp(Color(0.72, 0.35, 0.3), 0.10 * _g(p, Vector3(s * 0.055, -0.035, 0.08), Vector3(0.026, 0.024, 0.03)) * fz)
				col = col.lerp(skin.darkened(0.14), 0.5 * _g(p, Vector3(s * 0.034, 0.002, 0.092), Vector3(0.017, 0.007, 0.02)) * fz)
			if age > 0.0:
				col = col.lerp(skin.darkened(0.16), age * 0.4 * _g(p, Vector3(0, 0.07, 0.094), Vector3(0.05, 0.006, 0.02)) * fz)
			verts.append(p)
			cols.append(col)
	for i in lat:
		for j in lon:
			var j2 := (j + 1) % lon
			var q := [i * lon + j, i * lon + j2, (i + 1) * lon + j, (i + 1) * lon + j2]
			for t in [[q[0], q[1], q[2]], [q[1], q[3], q[2]]]:
				for idx in t:
					st.set_color(cols[idx])
					st.add_vertex(verts[idx])
	st.generate_normals()
	return st.commit()
