class_name Stones
extends RefCounted
## Rocks, boulders, ore and other stonework. Each stone starts as a ball that is cut flat by a dozen random planes,
## then roughened. The grain, cracks, moss and metal come from the "stone" shader, which works from where a stone
## stands in the world, so no two look the same though they share a mesh.
## COLOR: the stone's own colour. UV: which ore runs through it (see VEIN) and how much.
## UV2: how mossy its top is, and 1 where the surface is solid ore.

const VEIN := {"": 0, "copper": 1, "tin": 2, "iron": 3, "coal": 4, "ember": 5, "moon": 6, "flint": 7, "clay": 8}
const GREY := Color(0.66, 0.62, 0.56)
const TYPES := ["rock", "boulder", "flint", "copper_rock", "tin_rock", "iron_rock", "coal_rock", "ember_rock", "moon_rock", "clay_pit"]
## How many shapes the plain ones come in.
const SHAPES := {"rock": 4, "boulder": 4}

static var _balls := {}

var verts := PackedVector3Array()
var normals := PackedVector3Array()
var colours := PackedColorArray()
var uv := PackedVector2Array()
var uv2 := PackedVector2Array()
var index := PackedInt32Array()
var rng := RandomNumberGenerator.new()
var _noise := FastNoiseLite.new()
var _fine := 1.0        # how finely the balls are divided: less for far off


func _init(seed_: int, fine := 1.0) -> void:
	rng.seed = seed_
	_noise.seed = seed_
	_noise.frequency = 0.9
	_noise.fractal_octaves = 3
	_fine = fine


static func build(type: String, shape := 0, far := false) -> ArrayMesh:
	var s := Stones.new(hash(type) % 1000 + shape * 17, 0.5 if far else 1.0)
	match type:
		"rock":
			var wide: float = [1.0, 1.25, 0.82, 1.1][shape]
			var tall: float = [1.0, 0.72, 1.35, 0.9][shape]
			var moss: float = [0.35, 0.8, 1.0, 0.1][shape]
			s.stone(Vector3(0, 0.3 * tall, 0), Vector3(0.68 * wide, 0.5 * tall, 0.58 * wide), 5, GREY, moss)
			s.stone(Vector3(0.62 * wide, 0.13, 0.22), Vector3(0.32, 0.26, 0.3), 3, GREY.darkened(0.08), moss)
			if shape != 2:
				s.stone(Vector3(-0.5 * wide, 0.08, 0.4), Vector3(0.24, 0.18, 0.26), 3, GREY.lightened(0.06), 0.2)
		"boulder":
			var wide: float = [1.0, 1.25, 0.85, 1.1][shape]
			var tall: float = [1.0, 0.75, 1.4, 1.05][shape]
			var moss: float = [0.5, 1.0, 0.3, 0.8][shape]
			s.stone(Vector3(0, 0.85 * tall, 0), Vector3(1.4 * wide, 1.25 * tall, 1.2 * wide), 8, GREY, moss)
			s.stone(Vector3(1.15 * wide, 0.4, 0.55), Vector3(0.72, 0.65, 0.68), 5, GREY.darkened(0.06), moss)
			s.stone(Vector3(-1.0 * wide, 0.3, 0.75), Vector3(0.6, 0.48, 0.55), 4, GREY.lightened(0.05), moss)
			s.stone(Vector3(0.2, 0.12, 1.35 * wide), Vector3(0.36, 0.26, 0.32), 3, GREY, 0.1)
		"copper_rock", "tin_rock", "iron_rock", "coal_rock":
			var ore := type.trim_suffix("_rock")
			var body: Color = {"copper": GREY, "tin": GREY.lightened(0.12), "iron": Color(0.6, 0.5, 0.42), "coal": Color(0.45, 0.43, 0.41)}[ore]
			var main := s.stone(Vector3(0, 0.36, 0), Vector3(0.75, 0.62, 0.66), 6, body, 0.15, ore, 1.0)
			var side := s.stone(Vector3(0.62, 0.17, 0.3), Vector3(0.38, 0.33, 0.35), 4, body.darkened(0.07), 0.1, ore, 1.0)
			s.stone(Vector3(-0.55, 0.1, 0.42), Vector3(0.27, 0.22, 0.25), 3, body.lightened(0.05), 0.0, ore, 0.7)
			s.studs(main, ore, 15 if ore != "coal" else 11)
			s.studs(side, ore, 5)
		"ember_rock":
			var body := Color(0.24, 0.2, 0.2)
			var main := s.stone(Vector3(0, 0.42, 0), Vector3(0.8, 0.72, 0.72), 6, body, 0.0, "ember", 1.0)
			s.stone(Vector3(0.66, 0.2, 0.32), Vector3(0.42, 0.36, 0.38), 4, body, 0.0, "ember", 1.0)
			s.stone(Vector3(-0.6, 0.14, 0.4), Vector3(0.32, 0.28, 0.3), 3, body.lightened(0.05), 0.0, "ember", 1.0)
			s.studs(main, "ember", 9)
		"moon_rock":
			var body := Color(0.6, 0.6, 0.63)
			var main := s.stone(Vector3(0, 0.38, 0), Vector3(0.8, 0.62, 0.72), 6, body, 0.0, "moon", 0.5)
			s.stone(Vector3(0.6, 0.2, 0.28), Vector3(0.42, 0.38, 0.42), 4, body.darkened(0.08), 0.0, "moon", 0.5)
			s.stone(Vector3(-0.55, 0.15, -0.32), Vector3(0.4, 0.3, 0.38), 3, body, 0.0)
			s.studs(main, "moon", 7)
		"flint":
			for i in 6:
				var a := i * 2.4
				var r := 0.07 + 0.045 * i
				s.stone(Vector3(cos(a) * r, 0.05, sin(a) * r), Vector3(0.13 - i * 0.01, 0.055, 0.09 - i * 0.006), 2 if far else 3, Color(0.3, 0.29, 0.33) if i % 3 != 2 else Color(0.8, 0.77, 0.7), 0.0, "flint" if i % 3 != 2 else "", 1.0, 6)
		"clay_pit":
			s.stone(Vector3(0, 0.02, 0), Vector3(1.05, 0.26, 0.98), 6, Color(0.66, 0.44, 0.32), 0.0, "clay", 0.0, 24)
			for i in 6:
				var a := i * 1.3
				s.stone(Vector3(cos(a) * 0.5, 0.2, sin(a) * 0.45), Vector3(0.2, 0.13, 0.17), 3, Color(0.72, 0.5, 0.37).darkened(0.05 * (i % 3)), 0.0, "clay", 0.0, 18)
	return s.commit()


## A ball of 20 f f triangles, and the same one each time.
static func _ball(f: int) -> Array:
	if _balls.has(f):
		return _balls[f]
	var g := (1.0 + sqrt(5.0)) * 0.5
	var c := [Vector3(-1, g, 0), Vector3(1, g, 0), Vector3(-1, -g, 0), Vector3(1, -g, 0), Vector3(0, -1, g), Vector3(0, 1, g), Vector3(0, -1, -g), Vector3(0, 1, -g), Vector3(g, 0, -1), Vector3(g, 0, 1), Vector3(-g, 0, -1), Vector3(-g, 0, 1)]
	var faces := [[0, 11, 5], [0, 5, 1], [0, 1, 7], [0, 7, 10], [0, 10, 11], [1, 5, 9], [5, 11, 4], [11, 10, 2], [10, 7, 6], [7, 1, 8], [3, 9, 4], [3, 4, 2], [3, 2, 6], [3, 6, 8], [3, 8, 9], [4, 9, 5], [2, 4, 11], [6, 2, 10], [8, 6, 7], [9, 8, 1]]
	var v := PackedVector3Array()
	var idx := PackedInt32Array()
	var seen := {}
	for t in faces:
		var at := func(i: int, j: int) -> int:
			var p: Vector3 = (c[t[0]] * float(f - i - j) + c[t[1]] * float(i) + c[t[2]] * float(j)).normalized()
			var key := Vector3i((p * 4096.0).round())
			if not seen.has(key):
				seen[key] = v.size()
				v.append(p)
			return seen[key]
		for i in f:
			for j in f - i:
				idx.append_array([at.call(i, j), at.call(i, j + 1), at.call(i + 1, j)])
				if i + j < f - 1:
					idx.append_array([at.call(i + 1, j), at.call(i, j + 1), at.call(i + 1, j + 1)])
	_balls[f] = [v, idx]
	return _balls[f]


## Adds one stone. Returns what studs() needs to find its surface.
func stone(at: Vector3, size: Vector3, f: int, c: Color, moss := 0.0, ore := "", much := 0.0, cuts := 13, turn := Vector3.ZERO, solid := 0.0) -> Dictionary:
	var planes := []
	for i in cuts:
		var d := Vector3(rng.randfn(), rng.randfn() * 0.8 + 0.1, rng.randfn()).normalized()
		planes.append([d, rng.randf_range(0.7, 0.93)])
	var shape := {"at": at, "size": size, "planes": planes, "basis": Basis.from_euler(turn), "off": rng.randf() * 50.0}
	var ball := _ball(maxi(2 if f > 2 else 1, roundi(f * _fine)))
	var from := verts.size()
	var src: PackedVector3Array = ball[0]
	for d in src:
		verts.append(surface(shape, d))
	var n := PackedVector3Array()
	n.resize(src.size())
	var idx: PackedInt32Array = ball[1]
	for t in range(0, idx.size(), 3):
		var a := idx[t]
		var b := idx[t + 1]
		var e := idx[t + 2]
		var face := (verts[from + e] - verts[from + a]).cross(verts[from + b] - verts[from + a])
		if face.dot(verts[from + a] - at) < 0.0:
			face = -face
			index.append_array([from + a, from + e, from + b])
		else:
			index.append_array([from + a, from + b, from + e])
		n[a] += face
		n[b] += face
		n[e] += face
	for i in src.size():
		normals.append(n[i].normalized())
		colours.append(c)
		uv.append(Vector2(VEIN[ore], much))
		uv2.append(Vector2(moss, solid))
	return shape


## Where the surface of a stone is, out from its middle along d.
func surface(shape: Dictionary, d: Vector3) -> Vector3:
	var r := 1.0
	for p in shape["planes"]:
		var facing: float = d.dot(p[0])
		if facing > 0.05:
			r = minf(r, float(p[1]) / facing)
	var off: float = shape["off"]
	r *= 1.0 + 0.09 * _noise.get_noise_3d(d.x + off, d.y, d.z) + 0.05 * _noise.get_noise_3d(d.x * 3.0 + off, d.y * 3.0, d.z * 3.0)
	return shape["at"] + shape["basis"] * (d * r * (shape["size"] as Vector3))


## Lumps and crystals of ore standing out of the upper half of a stone, gathered in a few places.
func studs(shape: Dictionary, ore: String, count: int) -> void:
	var heart: Array[Vector3] = []
	for i in 3:
		var a := i * 2.1 + rng.randf()
		heart.append(Vector3(cos(a), rng.randf_range(0.25, 0.9), sin(a)).normalized())
	for i in count:
		var d := (heart[i % 3] + Vector3(rng.randfn(), rng.randfn() * 0.7, rng.randfn()) * 0.24).normalized()
		d.y = maxf(d.y, 0.05)
		var p := surface(shape, d)
		var out: Vector3 = (p - (shape["at"] as Vector3)).normalized()
		var big := rng.randf_range(0.06, 0.12)
		match ore:
			"copper":
				stone(p, Vector3(big * 1.15, big, big * 1.05), 2, Color(0.86, 0.46, 0.25), 0.0, ore, 1.0, 5, Vector3.ZERO, 1.0)
			"iron":
				stone(p, Vector3(big * 1.4, big * 0.75, big * 1.1), 2, Color(0.55, 0.27, 0.17), 0.0, ore, 1.0, 7, Vector3(rng.randf(), rng.randf() * 3.0, 0), 1.0)
			"coal":
				stone(p - out * 0.02, Vector3(big * 1.5, big * 0.9, big * 1.3), 2, Color(0.17, 0.17, 0.19), 0.0, ore, 1.0, 9, Vector3(0, rng.randf() * 3.0, 0), 1.0)
			_:
				var tall: float = {"tin": 0.17, "ember": 0.36, "moon": 0.34}[ore] * rng.randf_range(0.6, 1.15)
				var c: Color = {"tin": Color(0.84, 0.87, 0.92), "ember": Color(1.0, 0.5, 0.14), "moon": Color(0.72, 0.84, 1.0)}[ore]
				crystal(p - out * 0.04, (out + Vector3(rng.randfn(), rng.randfn(), rng.randfn()) * 0.22).normalized(), tall, tall * 0.2, c, ore)


## A six-sided crystal with a point.
func crystal(at: Vector3, way: Vector3, tall: float, wide: float, c: Color, ore: String) -> void:
	var side := way.cross(Vector3.RIGHT if absf(way.x) < 0.8 else Vector3.UP).normalized()
	var other := way.cross(side)
	var ring := func(k: int, h: float, r: float) -> Vector3:
		var a := TAU * k / 6.0
		return at + way * h + (side * cos(a) + other * sin(a)) * r
	for k in 6:
		_flat([ring.call(k, 0.0, wide), ring.call(k + 1, 0.0, wide), ring.call(k + 1, tall * 0.74, wide * 0.92), ring.call(k, tall * 0.74, wide * 0.92)], at + way * tall * 0.4, c, ore)
		_flat([ring.call(k, tall * 0.74, wide * 0.92), ring.call(k + 1, tall * 0.74, wide * 0.92), at + way * tall], at + way * tall * 0.4, c.lightened(0.15), ore)


func _flat(p: Array, middle: Vector3, c: Color, ore: String) -> void:
	var from := verts.size()
	var n: Vector3 = ((p[2] as Vector3) - p[0]).cross((p[1] as Vector3) - p[0]).normalized()
	var turned := n.dot((p[0] as Vector3) - middle) < 0.0
	for q: Vector3 in p:
		verts.append(q)
		normals.append(-n if turned else n)
		colours.append(c)
		uv.append(Vector2(VEIN[ore], 1.0))
		uv2.append(Vector2(0.0, 1.0))
	for k in range(1, p.size() - 1):
		index.append_array([from, from + k + 1, from + k] if turned else [from, from + k, from + k + 1])


## A drum of a column: rings of [height, radius], fluted, leaning as told.
func drum(xf: Transform3D, rings: Array, flutes: int, c: Color, moss := 0.3) -> void:
	var from := verts.size()
	var around := flutes * 2 if _fine > 0.7 else flutes
	for i in rings.size():
		for k in around:
			var a := TAU * k / around
			var r: float = rings[i][1] * (1.0 - (0.09 if k % 2 == 1 and flutes > 6 else 0.0)) * (1.0 + 0.04 * _noise.get_noise_3d(cos(a) * 2.0, float(rings[i][0]) * 2.0, sin(a) * 2.0))
			verts.append(xf * Vector3(cos(a) * r, rings[i][0], sin(a) * r))
			normals.append((xf.basis * Vector3(cos(a), 0.0, sin(a))).normalized())
			colours.append(c)
			uv.append(Vector2.ZERO)
			uv2.append(Vector2(moss, 0.0))
	for i in rings.size() - 1:
		for k in around:
			var a := from + i * around + k
			var b := from + i * around + (k + 1) % around
			index.append_array([a, a + around, b, b, a + around, b + around])
	for end in [0, rings.size() - 1]:
		var up: Vector3 = (xf.basis * (Vector3.UP if end > 0 else Vector3.DOWN)).normalized()
		var mid := verts.size()
		verts.append(xf * Vector3(0, rings[end][0], 0))
		for k in around:
			verts.append(verts[from + int(end) * around + k])
		for k in around + 1:
			normals.append(up)
			colours.append(c.lightened(0.04))
			uv.append(Vector2.ZERO)
			uv2.append(Vector2(moss, 0.0))
		for k in around:
			var a := mid + 1 + k
			var b := mid + 1 + (k + 1) % around
			index.append_array([mid, b, a] if end == 0 else [mid, a, b])


func commit() -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = verts
	a[Mesh.ARRAY_NORMAL] = normals
	a[Mesh.ARRAY_COLOR] = colours
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_TEX_UV2] = uv2
	a[Mesh.ARRAY_INDEX] = index
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	m.surface_set_material(0, Shaders.material("stone"))
	return m
