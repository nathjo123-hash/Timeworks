class_name MeshKit
extends RefCounted
## Turns models made of many simple boxes and cylinders into one good-looking mesh: edges are bevelled so
## they catch the light, each part keeps its paint, gets a material pattern (planks, brick, stone, metal...)
## and may glow. One mesh means one draw call instead of dozens, which matters most on a phone.

enum {PLAIN, WOOD, BRICK, STONE, METAL, THATCH, PLASTER, FUR, CLOTH, ROCK, HAIR, WINDOW}

## Paint colours that mean a material. A part matches when its hue and strength are close to one of these.
static var _paints := [
	[Color(0.55, 0.38, 0.22), WOOD], [Color(0.45, 0.3, 0.17), WOOD], [Color(0.5, 0.33, 0.18), WOOD],
	[Color(0.48, 0.3, 0.16), WOOD], [Color(0.24, 0.16, 0.1), WOOD], [Color(0.2, 0.13, 0.08), WOOD],
	[Color(0.63, 0.49, 0.31), WOOD], [Color(0.66, 0.36, 0.26), BRICK], [Color(0.55, 0.3, 0.24), BRICK],
	[Color(0.55, 0.55, 0.57), STONE], [Color(0.45, 0.45, 0.48), STONE], [Color(0.5, 0.49, 0.47), STONE],
	[Color(0.52, 0.56, 0.62), METAL], [Color(0.25, 0.27, 0.3), METAL], [Color(0.3, 0.32, 0.36), METAL],
	[Color(0.3, 0.45, 0.6), METAL], [Color(0.35, 0.36, 0.4), METAL], [Color(0.3, 0.3, 0.34), METAL],
	[Color(0.2, 0.21, 0.24), METAL], [Color(0.8, 0.58, 0.25), METAL], [Color(0.82, 0.68, 0.36), THATCH],
	[Color(0.7, 0.7, 0.68), PLASTER], [Color(0.56, 0.42, 0.28), PLASTER], [Color(0.6, 0.47, 0.33), PLASTER],
	[Color(0.7, 0.2, 0.15), PLASTER], [Color(0.92, 0.9, 0.85), PLASTER],
]
static var _box_cache := {}


static func kind_of(c: Color) -> int:
	var top := maxf(c.r, maxf(c.g, c.b))
	if top < 0.02:
		return PLAIN
	var hue := Vector3(c.r, c.g, c.b) / top
	var best := PLAIN
	var best_d := 0.06
	for p in _paints:
		var q: Color = p[0]
		var qt := maxf(q.r, maxf(q.g, q.b))
		var ratio := top / qt
		if ratio < 0.55 or ratio > 1.35:
			continue
		var d := hue.distance_to(Vector3(q.r, q.g, q.b) / qt) + absf(1.0 - ratio) * 0.05
		if d < best_d:
			best_d = d
			best = p[1]
	return best


## A box with its edges cut back and smoothed. The big faces stay flat.
static func box_arrays(size: Vector3, bevel: float) -> Array:
	var key := "%.3f:%.3f:%.3f:%.3f" % [size.x, size.y, size.z, bevel]
	if _box_cache.has(key):
		return _box_cache[key]
	var h := size * 0.5
	var r := minf(bevel, minf(h.x, minf(h.y, h.z)) * 0.98)
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var idx := PackedInt32Array()
	# Each corner of the box has three points, one on each face that meets there.
	for sx in [-1, 1]:
		for sy in [-1, 1]:
			for sz in [-1, 1]:
				var s := Vector3(sx, sy, sz)
				var inner := s * (h - Vector3(r, r, r))
				for a in 3:
					var p := inner
					p[a] = s[a] * h[a]
					var nn := Vector3.ZERO
					nn[a] = s[a]
					v.append(p)
					n.append(nn)
	var at := func(s: Vector3, a: int) -> int:
		return ((4 if s.x > 0 else 0) + (2 if s.y > 0 else 0) + (1 if s.z > 0 else 0)) * 3 + a
	var tri := func(a: int, b: int, c: int) -> void:
		# Godot faces are clockwise seen from outside.
		if (v[b] - v[a]).cross(v[c] - v[a]).dot(n[a] + n[b] + n[c]) > 0.0:
			idx.append_array([a, c, b])
		else:
			idx.append_array([a, b, c])
	for a in 3:
		var b := (a + 1) % 3
		var c := (a + 2) % 3
		for s in [-1, 1]:   # the six faces
			var q := []
			for k in [[-1, -1], [1, -1], [1, 1], [-1, 1]]:
				var p := Vector3.ZERO
				p[a] = s
				p[b] = k[0]
				p[c] = k[1]
				q.append(at.call(p, a))
			tri.call(q[0], q[1], q[2])
			tri.call(q[0], q[2], q[3])
		if r > 0.0005:
			for sb in [-1, 1]:   # the twelve edges running along axis a
				for sc in [-1, 1]:
					var lo := Vector3.ZERO
					lo[a] = -1
					lo[b] = sb
					lo[c] = sc
					var hi := lo
					hi[a] = 1
					tri.call(at.call(lo, b), at.call(hi, b), at.call(hi, c))
					tri.call(at.call(lo, b), at.call(hi, c), at.call(lo, c))
	if r > 0.0005:
		for k in 8:
			tri.call(k * 3, k * 3 + 1, k * 3 + 2)
	var out := [v, n, idx]
	_box_cache[key] = out
	return out


## Vertices, normals and indices of a part's mesh, with boxes bevelled and round things rounder.
static func arrays_of(mesh: Mesh, soft: float, most: float) -> Array:
	if mesh is BoxMesh:
		var s := (mesh as BoxMesh).size
		return box_arrays(s, minf(minf(s.x, minf(s.y, s.z)) * soft, most))
	if mesh is CylinderMesh and (mesh as CylinderMesh).radial_segments == 8 and maxf(mesh.top_radius, mesh.bottom_radius) > 0.2:
		var c: CylinderMesh = mesh.duplicate()
		c.radial_segments = 14
		mesh = c
	var a := (mesh as PrimitiveMesh).get_mesh_arrays()
	return [a[Mesh.ARRAY_VERTEX], a[Mesh.ARRAY_NORMAL], a[Mesh.ARRAY_INDEX]]


## Fills in a ring between each pair so a part curves instead of bending (a Catmull-Rom spline).
static var _smoothed := {}


static func smooth(rings: Array) -> Array:
	if rings.size() < 4:
		return rings
	var key := hash(rings)
	if _smoothed.has(key):
		return _smoothed[key]
	var out := []
	for i in rings.size() - 1:
		out.append(rings[i])
		var a: Array = rings[maxi(i - 1, 0)]
		var b: Array = rings[i]
		var c: Array = rings[i + 1]
		var d: Array = rings[mini(i + 2, rings.size() - 1)]
		var mid := []
		for k in 4:
			var p := [a, b, c, d].map(func(r: Array) -> float: return float(r[k]) if r.size() > k else 0.0)
			var v: float = (-p[0] + 9.0 * p[1] + 9.0 * p[2] - p[3]) / 16.0
			mid.append(clampf(v, minf(p[1], p[2]) - absf(p[1] - p[2]) * 0.15, maxf(p[1], p[2]) + absf(p[1] - p[2]) * 0.15) if k > 0 else (p[1] + p[2]) * 0.5)
		out.append(mid)
	out.append(rings[-1])
	_smoothed[key] = out
	return out


static var _blob: QuadMesh


## A soft dark patch for the ground under a person or animal, so feet look planted.
static func shade(width: float) -> MeshInstance3D:
	if _blob == null:
		_blob = QuadMesh.new()
		_blob.orientation = PlaneMesh.FACE_Y
		var sh := Shader.new()
		sh.code = """shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled;
void fragment() {
	ALBEDO = vec3(0.01, 0.015, 0.03);
	ALPHA = smoothstep(0.5, 0.08, length(UV - 0.5)) * 0.42;
}"""
		var m := ShaderMaterial.new()
		m.shader = sh
		_blob.material = m
	var mi := MeshInstance3D.new()
	mi.name = "Shade"
	mi.mesh = _blob
	mi.scale = Vector3(width, 1.0, width)
	mi.position.y = 0.04
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


static var _lofts := {}
static var _shifted := {}


## A smooth body part drawn through a list of cross-sections, like a row of hoops with skin over them.
## Each ring is [along, half width, half depth, shift] (shift moves it forwards or up). along runs up y, or
## along z when lengthways is true. square > 2 makes the rings boxier. Gives [vertices, normals, indices].
## Worked out once per shape: a whole city of people shares the same few.
static func loft(rings: Array, lengthways := false, square := 2.3, sides := 10) -> Array:
	var key := hash([rings, lengthways, square, sides])
	if not _lofts.has(key):
		_lofts[key] = _loft(rings, lengthways, square, sides)
	return _lofts[key]


static func _loft(rings: Array, lengthways: bool, square: float, sides: int) -> Array:
	var v := PackedVector3Array()
	var idx := PackedInt32Array()
	for r in rings:
		for k in sides:
			var a := TAU * (k + 0.5) / sides
			var c := cos(a)
			var s := sin(a)
			var x: float = signf(c) * pow(absf(c), 2.0 / square) * r[1]
			var d: float = signf(s) * pow(absf(s), 2.0 / square) * r[2] + (r[3] if r.size() > 3 else 0.0)
			v.append(Vector3(x, d, r[0]) if lengthways else Vector3(x, r[0], d))
	for e in [0, rings.size() - 1]:   # close both ends
		var mid := Vector3.ZERO
		for k in sides:
			mid += v[e * sides + k]
		v.append(mid / sides)
	var tris := []
	for i in rings.size() - 1:
		for k in sides:
			var a := i * sides + k
			var b := i * sides + (k + 1) % sides
			tris.append([a, b, a + sides])
			tris.append([b, b + sides, a + sides])
	var end := rings.size() * sides
	for k in sides:
		tris.append([end, (k + 1) % sides, k])
		tris.append([end + 1, end - sides + k, end - sides + (k + 1) % sides])
	# Wind every triangle to face away from the middle line, then average for smooth shading.
	var flip := false
	# Judged where the shape runs furthest along, as hems and collars turn back on themselves.
	var at := 0
	for i in rings.size() - 1:
		if absf(rings[i + 1][0] - rings[i][0]) > absf(rings[at + 1][0] - rings[at][0]):
			at = i
	var mid_ring := Vector3.ZERO
	for k in sides:
		mid_ring += v[at * sides + k] / sides
	var t0: Array = tris[at * 2 * sides]
	if tris.size() > 2 * sides and (v[t0[1]] - v[t0[0]]).cross(v[t0[2]] - v[t0[0]]).dot(v[t0[0]] - mid_ring) > 0.0:
		flip = true
	var n := PackedVector3Array()
	n.resize(v.size())
	for t in tris:
		var a: int = t[0]
		var b: int = t[2] if flip else t[1]
		var c: int = t[1] if flip else t[2]
		idx.append_array([a, b, c])
		var f := (v[c] - v[a]).cross(v[b] - v[a])
		n[a] += f
		n[b] += f
		n[c] += f
	for i in n.size():
		n[i] = n[i].normalized()
	return [v, n, idx]


## Puts a loft on a node, ready to be baked in with the rest of the model. under paints its underside.
static func add_loft(parent: Node3D, rings: Array, colour: Color, pos := Vector3.ZERO, lengthways := false,
		square := 2.3, sides := 10, under = null) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.position = pos
	m.material_override = Humanoid._material(colour, false)
	var a := loft(rings, lengthways, square, sides).duplicate()
	if under != null:
		var col := PackedColorArray()
		for q: Vector3 in a[1]:
			col.append(colour.lerp(under, smoothstep(0.25, 0.75, -q.y)))
		a.append(col)
	m.set_meta("loft", a)
	parent.add_child(m)
	return m


## The same indices moved up by from. Models are put together in the same order every time, so these repeat.
static func _shift(idx: PackedInt32Array, from: int) -> PackedInt32Array:
	if from == 0:
		return idx
	var key := hash([idx.size(), hash(idx), from])
	if not _shifted.has(key):
		var out := idx.duplicate()
		for i in out.size():
			out[i] += from
		_shifted[key] = out
	return _shifted[key]


static func _can_merge(n: Node) -> bool:
	if not (n is MeshInstance3D) or n.get_child_count() > 0 or not n.visible:
		return false
	if not (n.has_meta("loft") or n.mesh is PrimitiveMesh):
		return false
	# Parts with a name of their own get looked up later (lamps, flames), so they stay separate.
	var nm := String(n.name)
	if nm != "" and not nm.contains("MeshInstance3D"):
		return false
	var m := (n as MeshInstance3D).material_override as StandardMaterial3D
	return m != null and m.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED


## Merges each node's loose parts into one mesh, all the way down the tree. soft is how much of a part's
## thickness its bevel takes, most is the widest bevel in metres; patterns turns material patterns on.
static func bake(root: Node3D, soft := 0.2, most := 0.05, patterns := true) -> void:
	for c in root.get_children():
		if c is Node3D and not (c is MeshInstance3D) and not (c is CollisionObject3D) and not (c is Light3D):
			bake(c, soft, most, patterns)
	var parts := root.get_children().filter(_can_merge)
	if parts.is_empty():
		return
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var col := PackedColorArray()
	var kind := PackedVector2Array()
	var idx := PackedInt32Array()
	var shadow := false
	for p: MeshInstance3D in parts:
		var lofted := p.has_meta("loft")
		var a: Array = p.get_meta("loft") if lofted else arrays_of(p.mesh, soft, most)
		var m := p.material_override as StandardMaterial3D
		var c := m.albedo_color
		var glow := m.emission_energy_multiplier if m.emission_enabled else 0.0
		var k := PLAIN
		if p.has_meta("kind"):
			k = int(p.get_meta("kind"))
		elif patterns and glow == 0.0 and not lofted:
			var size := p.mesh.get_aabb().size
			if maxf(size.x, maxf(size.y, size.z)) > 0.45:
				k = kind_of(c)
			# Thin warm yellow panes are lit windows.
			if minf(size.x, size.z) < 0.12 and c.r > 0.9 and c.g > 0.75 and c.b < 0.6:
				glow = 0.9
		var from := v.size()
		var xf := p.transform
		var count := (a[0] as PackedVector3Array).size()
		v.append_array(xf * (a[0] as PackedVector3Array))
		if xf.basis.is_equal_approx(Basis.IDENTITY):
			n.append_array(a[1])
		else:
			var nb := xf.basis.inverse().transposed()
			for q: Vector3 in a[1]:
				n.append((nb * q).normalized())
		idx.append_array(_shift(a[2], from))
		if a.size() > 3:
			col.append_array(a[3])
		else:
			var paint := PackedColorArray()
			paint.resize(count)
			paint.fill(c)
			col.append_array(paint)
		var made := PackedVector2Array()
		made.resize(count)
		made.fill(Vector2(k, glow))
		kind.append_array(made)
		if p.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			shadow = true
		root.remove_child(p)
		p.free()
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_COLOR] = col
	arr[Mesh.ARRAY_TEX_UV2] = kind
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var out := MeshInstance3D.new()
	out.name = "Baked"
	out.mesh = mesh
	out.material_override = Shaders.material("surface")
	if not shadow:
		out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(out)
