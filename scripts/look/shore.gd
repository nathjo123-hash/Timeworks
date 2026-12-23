class_name Shore
extends RefCounted
## What lives along the water's edge and under it: reeds and bulrushes, lily pads, weed on the bottom, and little
## shoals of fish. Where they grow is worked out with the chunk on a worker thread; each kind is one draw.

const FLOATS := 16
const KINDS := ["reeds", "pads", "weed", "fish"]
const SEEN := {"reeds": 70.0, "pads": 60.0, "weed": 32.0, "fish": 30.0}

static var _meshes := {}


## {kind: a ready-made MultiMesh buffer} for one chunk.
static func plan(gen: WorldGen, c: Vector2i, size: float, n: int, step: float, hs: PackedFloat32Array) -> Dictionary:
	if Grass.density <= 0:
		return {}
	var out := {}
	for k in KINDS:
		out[k] = PackedFloat32Array()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(c) + 77
	var ox := c.x * size
	var oz := c.y * size
	for t in 900:
		var x := rng.randf() * size
		var z := rng.randf() * size
		var turn := rng.randf() * TAU
		var big := rng.randf_range(0.75, 1.3)
		var tint := rng.randf_range(0.85, 1.12)
		var h := Chunk.sample(hs, n, x / step, z / step) - WorldGen.SEA_LEVEL
		if h > 0.3 or h < -6.0:
			continue
		var wx := x + ox
		var wz := z + oz
		var warm: int = gen._biome_at(wx, wz, 5.0)
		if warm == WorldGen.Biome.TUNDRA:
			continue
		var lush := 0.5 if warm == WorldGen.Biome.SWAMP or gen._biome_at(wx, wz, 0.5) == WorldGen.Biome.SWAMP else 0.0
		var clump := sin(wx * 0.17 + sin(wz * 0.11) * 2.0) * sin(wz * 0.19 + 1.7) + lush
		if h > -0.45 and h < 0.22 and clump > 0.32 and warm != WorldGen.Biome.DESERT:
			_put(out["reeds"], Vector3(x, h - 0.05, z), turn, big, Color(tint, tint, tint))
		elif h > -1.5 and h < -0.28 and clump > 0.45 and t % 2 == 0:
			_put(out["pads"], Vector3(x, 0.0, z), turn, big, Color(tint, tint, tint, 1.0 if t % 3 == 0 else 0.0))
		elif h < -0.8 and clump > -0.15 and t % 2 == 1:
			_put(out["weed"], Vector3(x, h - 0.04, z), turn, big * minf(1.0, -h * 0.55), Color(tint, tint, tint * 0.9))
		if h < -1.1 and t % 29 == 0:
			# A shoal keeps together, all going round the same way.
			var sort := rng.randf()
			var pace := rng.randf_range(0.25, 0.55) * (1.0 if t % 2 == 0 else -1.0)
			var deep := rng.randf_range(h + 0.35, -0.4)
			for i in 6:
				_put(out["fish"], Vector3(x + rng.randf_range(-0.4, 0.4), deep + rng.randf_range(-0.12, 0.12), z + rng.randf_range(-0.4, 0.4)), 0.0, rng.randf_range(0.7, 1.2),
					Color(turn + i * 0.24, 1.0 + rng.randf() * 0.5, pace, sort))
	for k in KINDS:
		if (out[k] as PackedFloat32Array).is_empty():
			out.erase(k)
	return out


static func _put(b: PackedFloat32Array, at: Vector3, turn: float, big: float, c: Color) -> void:
	var cs := cos(turn) * big
	var sn := sin(turn) * big
	b.append_array([cs, 0.0, sn, at.x, 0.0, big, 0.0, at.y, -sn, 0.0, cs, at.z, c.r, c.g, c.b, c.a])


static func node(plants: Dictionary, size: float) -> Node3D:
	var root := Node3D.new()
	for k: String in plants:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = mesh(k)
		mm.instance_count = (plants[k] as PackedFloat32Array).size() / FLOATS
		mm.buffer = plants[k]
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = Shaders.material("fish" if k == "fish" else "shore")
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.custom_aabb = AABB(Vector3(-2, -7, -2), Vector3(size + 4, 10, size + 4))
		mi.visibility_range_end = float(SEEN[k]) + size * 0.7
		root.add_child(mi)
	return root


static func mesh(kind: String) -> ArrayMesh:
	if not _meshes.has(kind):
		_meshes[kind] = _build(kind)
	return _meshes[kind]


## UV.x is what it is to the shader (0 reed, 1 pad, 2 weed, 3 a pad's flower) and UV.y how far up it is.
static func _build(kind: String) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	match kind:
		"reeds":
			for i in 13:
				var a := i * 2.4
				var r := 0.22 * sqrt((i + 0.5) / 13.0)
				var tall := rng.randf_range(0.8, 1.45)
				var out := Vector3(cos(a), 0, sin(a))
				_ribbon(st, [out * r, out * (r + 0.04) + Vector3(0, tall * 0.55, 0), out * (r + 0.13) + Vector3(0, tall * 0.88, 0), out * (r + 0.26) + Vector3(0, tall, 0)], 0.022, a + 0.7, Color(0.2, 0.34, 0.12), Color(0.52, 0.66, 0.26), 0.0)
			for i in 3:
				var a := i * 2.1 + 0.4
				var foot := Vector3(cos(a), 0, sin(a)) * 0.1
				var tip := foot * 1.7 + Vector3(0, 1.32 + i * 0.13, 0)
				_ribbon(st, [foot, foot.lerp(tip, 0.6), tip + Vector3(0, 0.14, 0)], 0.008, a, Color(0.3, 0.4, 0.16), Color(0.5, 0.5, 0.24), 0.0)
				_post(st, tip - Vector3(0, 0.22, 0), tip, 0.034, Color(0.36, 0.2, 0.1))
		"pads":
			for i in 4:
				var a := i * 1.75
				var r: float = [0.3, 0.24, 0.27, 0.17][i]
				var mid := Vector3(cos(a), 0, sin(a)) * (0.36 if i > 0 else 0.1) + Vector3(0, 0.015 + 0.004 * i, 0)
				var green := Color(0.24, 0.46, 0.17).lerp(Color(0.42, 0.52, 0.18), rng.randf() * 0.6)
				var turn := rng.randf() * TAU
				for k in 12:      # round, with a slice missing
					var b := turn + 0.22 + (TAU - 0.44) * k / 12.0
					var e := turn + 0.22 + (TAU - 0.44) * (k + 1) / 12.0
					var p := mid + Vector3(cos(b) * r, 0.012, sin(b) * r)
					var q := mid + Vector3(cos(e) * r, 0.012, sin(e) * r)
					_tri(st, [mid, p, q], [green.darkened(0.2), green.lightened(0.06 * (k % 2)), green], Vector3.UP, 1.0, [0, 1, 1])
			for ring in 2:
				for k in 7:
					var a := TAU * k / 7.0 + ring * 0.45
					var out := Vector3(cos(a), 0, sin(a))
					var side := Vector3(-out.z, 0, out.x) * 0.034
					var up := Vector3(0.1, 0.05, 0.1)
					var pink := Color(0.98, 0.78, 0.86) if ring == 0 else Color(1.0, 0.92, 0.95)
					var long := 0.13 if ring == 0 else 0.085
					var high := 0.07 if ring == 0 else 0.12
					_tri(st, [up, up + out * long * 0.55 + side + Vector3(0, high * 0.5, 0), up + out * long + Vector3(0, high, 0)], [Color(0.95, 0.85, 0.5), pink, pink], Vector3.UP, 3.0, [0, 1, 1])
					_tri(st, [up, up + out * long + Vector3(0, high, 0), up + out * long * 0.55 - side + Vector3(0, high * 0.5, 0)], [Color(0.95, 0.85, 0.5), pink, pink], Vector3.UP, 3.0, [0, 1, 1])
		"weed":
			for i in 6:
				var a := i * 2.4
				var out := Vector3(cos(a), 0, sin(a))
				var tall := rng.randf_range(0.6, 1.25)
				var pts := []
				for k in 6:
					pts.append(out * 0.09 + Vector3(sin(k * 1.4 + i) * 0.05, tall * k / 5.0, cos(k * 1.1 + i) * 0.05))
				_ribbon(st, pts, 0.045, a, Color(0.1, 0.24, 0.12), Color(0.34, 0.5, 0.2), 2.0)
		"fish":
			_fish(st)
	return st.commit()


## A small fish facing -z: a slim body, a forked tail, and fins. UV.x is how far back along it a corner is,
## UV.y how pale. The colour is left white: the instance uses it to say how each fish swims.
static func _fish(st: SurfaceTool) -> void:
	var rings := [[-0.16, 0.004, 0.006], [-0.13, 0.018, 0.026], [-0.07, 0.029, 0.047], [0.0, 0.028, 0.05], [0.08, 0.017, 0.033], [0.14, 0.007, 0.014]]
	var at := func(i: int, k: int) -> Vector3:
		var a := TAU * k / 8.0
		return Vector3(sin(a) * float(rings[i][1]), cos(a) * float(rings[i][2]), rings[i][0])
	for i in rings.size() - 1:
		for k in 8:
			var p := [at.call(i, k), at.call(i, k + 1), at.call(i + 1, k + 1), at.call(i + 1, k)]
			for q in [[0, 1, 2], [0, 2, 3]]:
				for j in q:
					var v: Vector3 = p[j]
					var n := Vector3(v.x * 3.0, v.y, 0).normalized()
					st.set_color(Color.WHITE)
					st.set_normal(n)
					st.set_uv(Vector2((v.z + 0.16) / 0.42, 1.0 - smoothstep(-0.2, 0.7, n.y)))
					st.add_vertex(v)
	for f in [[Vector3(0, 0.0, 0.13), Vector3(0, 0.065, 0.24), Vector3(0, 0.01, 0.19)], [Vector3(0, 0.0, 0.13), Vector3(0, 0.0, 0.19), Vector3(0, -0.065, 0.24)],
			[Vector3(0, 0.045, -0.05), Vector3(0, 0.09, 0.03), Vector3(0, 0.04, 0.05)], [Vector3(0.02, -0.02, -0.07), Vector3(0.065, -0.045, -0.01), Vector3(0.02, -0.03, -0.02)], [Vector3(-0.02, -0.02, -0.07), Vector3(-0.02, -0.03, -0.02), Vector3(-0.065, -0.045, -0.01)]]:
		for order in [[0, 1, 2], [0, 2, 1]]:
			for j in order:
				var v: Vector3 = f[j]
				st.set_color(Color.WHITE)
				st.set_normal(Vector3.UP)
				st.set_uv(Vector2((v.z + 0.16) / 0.42, 0.25))
				st.add_vertex(v)


static func _ribbon(st: SurfaceTool, pts: Array, wide: float, face: float, low: Color, high: Color, what: float) -> void:
	var side := Vector3(cos(face), 0, sin(face)) * wide
	var last := pts.size() - 1
	for i in last:
		var u := float(i) / last
		var w := float(i + 1) / last
		var a := side * (1.0 - u * u)
		var b := side * (1.0 - w * w)
		var ca := low.lerp(high, u)
		var cb := low.lerp(high, w)
		_tri(st, [pts[i] - a, pts[i] + a, pts[i + 1] + b], [ca, ca, cb], Vector3.UP, what, [u, u, w])
		if i < last - 1:
			_tri(st, [pts[i] - a, pts[i + 1] + b, pts[i + 1] - b], [ca, cb, cb], Vector3.UP, what, [u, w, w])


static func _post(st: SurfaceTool, a: Vector3, b: Vector3, r: float, c: Color) -> void:
	for k in 6:
		var p := Vector3(cos(TAU * k / 6.0), 0, sin(TAU * k / 6.0)) * r
		var q := Vector3(cos(TAU * (k + 1) / 6.0), 0, sin(TAU * (k + 1) / 6.0)) * r
		var n := (p + q).normalized() + Vector3(0, 0.5, 0)
		_tri(st, [a + p, a + q, b + q], [c.darkened(0.2), c.darkened(0.2), c], n, 0.0, [0.8, 0.8, 0.95])
		_tri(st, [a + p, b + q, b + p], [c.darkened(0.2), c, c], n, 0.0, [0.8, 0.95, 0.95])
		_tri(st, [b + p, b + q, b + Vector3(0, r, 0)], [c, c, c.lightened(0.1)], Vector3.UP, 0.0, [0.95, 0.95, 0.95])


static func _tri(st: SurfaceTool, p: Array, c: Array, n: Vector3, what: float, up: Array) -> void:
	for k in 3:
		st.set_color(c[k])
		st.set_normal(n.normalized())
		st.set_uv(Vector2(what, up[k]))
		st.add_vertex(p[k])


## Where the fish are biting: rings spreading on the water, and now and then one jumps.
static func fishing_spot() -> ArrayMesh:
	var m := ArrayMesh.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(3.4, 3.4)
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, plane.get_mesh_arrays())
	m.surface_set_material(0, Shaders.material("ripples"))
	var one := mesh("fish").surface_get_arrays(0)
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	for k in 2:
		v.append_array(one[Mesh.ARRAY_VERTEX])
		n.append_array(one[Mesh.ARRAY_NORMAL])
		for q: Vector2 in one[Mesh.ARRAY_TEX_UV]:
			c.append(Color(0.35, 0.42, 0.45).lerp(Color(0.95, 0.95, 0.9), q.y))
			uv.append(Vector2(q.x, float(k)))
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_COLOR] = c
	a[Mesh.ARRAY_TEX_UV] = uv
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	m.surface_set_material(1, Shaders.material("leap"))
	return m
