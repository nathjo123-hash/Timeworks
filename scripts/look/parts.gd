class_name Parts
extends RefCounted
## Small pieces for building models: a smooth body from rings, a box, an empty joint.


static func loft(p: Node3D, rings: Array, c: Color, lengthways := false, sides := 14, kind := MeshKit.PLAIN, square := 2.1) -> MeshInstance3D:
	var m := MeshKit.add_loft(p, MeshKit.smooth(rings), c, Vector3.ZERO, lengthways, square, sides)
	m.set_meta("kind", kind)
	return m


static func box(p: Node3D, size: Vector3, at: Vector3, c: Color, glow := false, kind := MeshKit.PLAIN) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	m.mesh = b
	m.position = at
	m.material_override = Humanoid._material(c, glow)
	m.set_meta("kind", kind)
	p.add_child(m)
	return m


static func joint(p: Node3D, at: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = at
	p.add_child(n)
	return n


## A round post, dish or wheel. axis turns it: "y" standing, "x" like a wheel, "z" pointing forward.
static func tube(p: Node3D, r: float, long: float, at: Vector3, c: Color, axis := "y", top := -1.0, kind := MeshKit.PLAIN, glow := false) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var t := CylinderMesh.new()
	t.bottom_radius = r
	t.top_radius = r if top < 0.0 else top
	t.height = long
	t.radial_segments = 16
	t.rings = 1
	m.mesh = t
	m.position = at
	m.rotation = {"y": Vector3.ZERO, "x": Vector3(0, 0, PI / 2.0), "z": Vector3(PI / 2.0, 0, 0)}[axis]
	m.material_override = Humanoid._material(c, glow)
	m.set_meta("kind", kind)
	p.add_child(m)
	return m


## A boat's hull, open on top. stations run stern to bow: [z, half width at the rail, keel height, rail height].
## Returns the rail as two lists of points, to run a rubbing strake along.
static func hull(p: Node3D, stations: Array, c: Color, inside: Color, deck: float) -> Array:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := []
	var rails := [[], []]
	for s in stations:
		var w: float = s[1]
		var keel: float = s[2]
		var rail: float = s[3]
		var row := []
		for q in [[-1.0, 1.0], [-0.96, 0.62], [-0.78, 0.25], [-0.42, 0.06], [0.0, 0.0], [0.42, 0.06], [0.78, 0.25], [0.96, 0.62], [1.0, 1.0]]:
			row.append(Vector3(w * q[0], lerpf(keel, rail, q[1]), s[0]))
		rows.append(row)
		rails[0].append(row[0])
		rails[1].append(row[8])
	st.set_smooth_group(0)
	st.set_color(c)
	for i in rows.size() - 1:
		for k in 8:
			var a: Vector3 = rows[i][k]
			var b: Vector3 = rows[i][k + 1]
			var d: Vector3 = rows[i + 1][k]
			var e: Vector3 = rows[i + 1][k + 1]
			for v in [a, d, b, b, d, e]:
				st.add_vertex(v)
	st.set_smooth_group(-1)
	for k in 7:   # the stern, flat across
		for v in [rows[0][0], rows[0][k + 1], rows[0][k + 2]]:
			st.add_vertex(v)
	st.set_color(inside)
	for i in rows.size() - 1:   # the floor inside, and the inner sides
		var a: Vector3 = rows[i][0]
		var b: Vector3 = rows[i][8]
		var d: Vector3 = rows[i + 1][0]
		var e: Vector3 = rows[i + 1][8]
		var low := func(v: Vector3) -> Vector3: return Vector3(v.x * 0.88, deck, v.z)
		for v in [low.call(a), low.call(d), low.call(b), low.call(b), low.call(d), low.call(e)]:
			st.add_vertex(v)
		for v in [a, low.call(a), d, d, low.call(a), low.call(d), low.call(b), b, low.call(e), low.call(e), b, e]:
			st.add_vertex(v)
	st.generate_normals()
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.6
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.material_override = mat
	m.set_meta("kind", MeshKit.PLAIN)
	p.add_child(m)
	return rails


## A beam from one point to another.
static func beam(p: Node3D, a: Vector3, b: Vector3, thick: float, c: Color, glow := false, kind := MeshKit.PLAIN) -> MeshInstance3D:
	var m := box(p, Vector3(thick, thick, a.distance_to(b) + thick * 0.4), (a + b) * 0.5, c, glow, kind)
	var d := (b - a).normalized()
	m.basis = Basis.looking_at(d, Vector3.UP if absf(d.y) < 0.95 else Vector3.RIGHT)
	return m


static var _swept := {}


## A strap, lock of hair or finger: an oval drawn along a line of points. out (one, or one a point) is the way
## its thin side faces, sizes (one, or one a point) are half its width and half its thickness.
static func sweep(p: Node3D, points: Array, out, sizes, c: Color, sides := 6, square := 2.0, kind := MeshKit.PLAIN, glow := false) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.material_override = Humanoid._material(c, glow)
	m.set_meta("kind", kind)
	p.add_child(m)
	var key := hash([points, out, sizes, sides, square])
	if _swept.has(key):   # worked out once: people share the same locks of hair
		m.set_meta("loft", _swept[key])
		return m
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var idx := PackedInt32Array()
	var many := points.size()
	for i in many:
		var at: Vector3 = points[i]
		var t := ((points[mini(i + 1, many - 1)] as Vector3) - (points[maxi(i - 1, 0)] as Vector3)).normalized()
		var o: Vector3 = out[i] if out is Array else out
		o = (o - t * o.dot(t)).normalized()
		var b := t.cross(o)
		var s: Vector2 = sizes[i] if sizes is Array else sizes
		for k in sides:
			var a := TAU * (k + 0.5) / sides
			var x := signf(cos(a)) * pow(absf(cos(a)), 2.0 / square)
			var y := signf(sin(a)) * pow(absf(sin(a)), 2.0 / square)
			v.append(at + b * x * s.x + o * y * s.y)
			n.append((b * cos(a) / maxf(s.x, 0.001) + o * sin(a) / maxf(s.y, 0.001)).normalized())
	var tri := func(q: int, r: int, w: int) -> void:   # clockwise from outside
		if (v[r] - v[q]).cross(v[w] - v[q]).dot(n[q] + n[r] + n[w]) > 0.0:
			idx.append_array([q, w, r])
		else:
			idx.append_array([q, r, w])
	for i in many - 1:
		for k in sides:
			var a := i * sides + k
			var b := i * sides + (k + 1) % sides
			tri.call(a, b, a + sides)
			tri.call(b, b + sides, a + sides)
	for e in [0, many - 1]:
		var way: Vector3 = ((points[e] as Vector3) - (points[1 if e == 0 else many - 2] as Vector3)).normalized()
		var from := v.size()
		for k in sides:
			v.append(v[e * sides + k])
			n.append(way)
		for k in range(1, sides - 1):
			tri.call(from, from + k, from + k + 1)
	_swept[key] = [v, n, idx]
	m.set_meta("loft", _swept[key])
	return m


## The same line with a point eased in between each pair, so it bends smoothly.
static func curve(points: Array, steps := 2) -> Array:
	var got := []
	for i in points.size() - 1:
		for s in steps:
			got.append((points[i] as Vector3).cubic_interpolate(points[i + 1], points[maxi(i - 1, 0)], points[mini(i + 2, points.size() - 1)], float(s) / steps))
	got.append(points[-1])
	return got
