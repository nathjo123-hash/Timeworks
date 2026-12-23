class_name Grass
extends RefCounted
## Grass tufts and wild flowers around you. Where they grow is worked out with the chunk, on a worker thread;
## each chunk near you draws them all in one go. They are only for show.

const PER_CHUNK := {"low": 0, "medium": 2116, "high": 3364}
const FLOWERS := 0.018
const FLOWER_PATCH := 0.3   # in a flower meadow
const FLOATS := 16      # 3 x 4 transform and a colour for each tuft
const CELLS := 2        # a chunk's grass is drawn in 2 x 2 squares, so those behind you cost nothing
const NEAR := 17.0      # beyond this only the main blades of a tuft are drawn (the shader has faded the rest)

static var density := 2116
static var _meshes := {}


## The tufts of one chunk as a ready-made MultiMesh buffer. n x n heights and colours, step metres apart.
static func build(c: Vector2i, size: float, n: int, step: float, heights: PackedFloat32Array,
		normals: PackedVector3Array, colours: PackedColorArray) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	if density <= 0:
		return out
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(c)
	out.resize(density * FLOATS)
	var blooms := PackedFloat32Array()        # flowers go at the end, after the grass of every square
	var k := 0
	var ox := c.x * size
	var oz := c.y * size
	var side := size / CELLS
	var across := int(sqrt(float(density) / (CELLS * CELLS)))     # one tuft somewhere in each small square, so it lies evenly
	for t in across * across * CELLS * CELLS:
		var cell := t / (across * across)
		var x := (cell % CELLS + (t % across + rng.randf()) / across) * side
		var z := (cell / CELLS + ((t / across) % across + rng.randf()) / across) * side
		var turn := rng.randf() * TAU
		var tall := rng.randf_range(0.7, 1.25)
		var bloom := rng.randf()
		var i := mini(int(x / step), n - 2)
		var j := mini(int(z / step), n - 2)
		var fx := x / step - i
		var fz := z / step - j
		var a := j * n + i
		var col := colours[a + (1 if fx > 0.5 else 0) + (n if fz > 0.5 else 0)]
		if col.g < maxf(col.r, col.b) + 0.05 or normals[a].y < 0.82:
			continue
		var h := lerpf(lerpf(heights[a], heights[a + 1], fx), lerpf(heights[a + n], heights[a + n + 1], fx), fz)
		if h < WorldGen.SEA_LEVEL + 0.7:
			continue
		# Long grass gathers in drifts, thinner turf lies between them, and flowers grow in patches.
		var drift := sin((x + ox) * 0.21 + sin((z + oz) * 0.13) * 2.1) * sin((z + oz) * 0.17 + 1.3)
		tall *= 1.12 + 0.42 * drift
		if drift < -0.7 and t % 4 == 0:
			continue
		var patch := sin((x + ox) * 0.071 + 2.0) * sin((z + oz) * 0.083 + sin((x + ox) * 0.05) * 1.7)
		var flowers := FLOWER_PATCH * smoothstep(0.55, 0.85, patch) + FLOWERS
		var wide := lerpf(1.0, tall, 0.5)
		var cs := cos(turn)
		var sn := sin(turn)
		var o := k * FLOATS
		out[o] = cs * wide
		out[o + 2] = sn * wide
		out[o + 3] = x
		out[o + 5] = tall
		out[o + 7] = h - 0.03
		out[o + 8] = -sn * wide
		out[o + 10] = cs * wide
		out[o + 11] = z
		out[o + 12] = col.r
		out[o + 13] = col.g
		out[o + 14] = col.b
		out[o + 15] = 1.0
		k += 1
		if bloom < flowers:
			blooms.append_array(out.slice(o, o + FLOATS))
			blooms[-1] = 0.9 * bloom / flowers
	out.resize(k * FLOATS)
	out.append_array(blooms)
	return out


## The same tufts without the ones inside any of these areas (x, z in the chunk's own metres).
static func without(buf: PackedFloat32Array, areas: Array) -> PackedFloat32Array:
	if areas.is_empty():
		return buf
	var out := PackedFloat32Array()
	for k in buf.size() / FLOATS:
		var o := k * FLOATS
		var p := Vector2(buf[o + 3], buf[o + 11])
		var covered := false
		for r in areas:
			if (r as Rect2).has_point(p):
				covered = true
				break
		if not covered:
			out.append_array(buf.slice(o, o + FLOATS))
	return out


## Everything in the buffer, ready to add to a chunk of this size.
static func node(buf: PackedFloat32Array, size := 32.0) -> Node3D:
	var root := Node3D.new()
	var from := 0
	var total := buf.size() / FLOATS
	for cell in CELLS * CELLS + 1:
		# The buffer runs square by square, so look for where this one ends.
		var lo := from
		var hi := total
		while lo < hi:
			var mid := (lo + hi) / 2
			if _square(buf, mid, size) > cell:
				hi = mid
			else:
				lo = mid + 1
		if lo > from:
			var part := buf.slice(from * FLOATS, lo * FLOATS)
			if cell == CELLS * CELLS:
				_add(root, part, "flowers", 0.0, 58.0)
			else:
				var reach := NEAR + size / CELLS * 0.75
				_add(root, part, "near", 0.0, reach)
				_add(root, part, "far", reach, 0.0)
		from = lo
	return root


static func _square(buf: PackedFloat32Array, k: int, size: float) -> int:
	var o := k * FLOATS
	if buf[o + 15] < 0.95:
		return CELLS * CELLS
	return mini(int(buf[o + 3] / size * CELLS), CELLS - 1) + mini(int(buf[o + 11] / size * CELLS), CELLS - 1) * CELLS


static func _add(root: Node3D, buf: PackedFloat32Array, kind: String, begin: float, end: float) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh(kind)
	mm.instance_count = buf.size() / FLOATS
	mm.buffer = buf
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = Shaders.material("grass")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_begin = begin
	mi.visibility_range_end = end
	root.add_child(mi)


## A tuft: curved blades fanning out from its middle. "far" has only the first few of them; "flowers" is three
## blooms on stalks. What the numbers on each corner mean is set out beside the shader.
static func mesh(kind := "near") -> ArrayMesh:
	if _meshes.has(kind):
		return _meshes[kind]
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var idx := PackedInt32Array()
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	if kind == "flowers":
		for b in 3:
			var a := b * 2.2 + 0.4
			var top := Vector3(cos(a) * 0.13, [0.42, 0.33, 0.37][b], sin(a) * 0.13)
			_blade(v, n, uv, uv2, idx, top * Vector3(0.4, 0, 0.4), top * Vector3(0.75, 0.55, 0.75), top, 0.006, 0.0, 0.5, a)
			var out := (Vector3(cos(a), 0, sin(a)) * 0.35 + Vector3.UP).normalized()      # it looks up and outwards
			var x := out.cross(Vector3.FORWARD).normalized()
			var z := out.cross(x)
			for p in 5:
				var from := v.size()
				var q := TAU * p / 5.0
				for c in [[0.0, 0.0, 0.35], [-0.5, 0.75, 0.85], [0.0, 1.0, 1.0], [0.5, 0.75, 0.85]]:
					var an: float = q + float(c[0])
					v.append(top + (x * cos(an) + z * sin(an)) * 0.05 * float(c[1]) + out * 0.016 * float(c[1]))
					n.append(Vector3.UP)
					uv.append(Vector2(0.75, 0.9))
					uv2.append(Vector2(0.0, c[2]))
				idx.append_array([from, from + 1, from + 2, from, from + 2, from + 3])
			var mid := v.size()
			for p in 5:
				v.append(top + (x * cos(TAU * p / 5.0) + z * sin(TAU * p / 5.0)) * 0.016 + out * 0.012)
				n.append(Vector3.UP)
				uv.append(Vector2(1.0, 0.9))
				uv2.append(Vector2.ZERO)
			idx.append_array([mid, mid + 1, mid + 2, mid, mid + 2, mid + 3, mid, mid + 3, mid + 4])
	else:
		for b in (7 if kind == "far" else 16):
			var a := b * 2.4 + rng.randf() * 0.5
			var r := 0.37 * sqrt((b + 0.5) / 16.0) if b >= 7 else 0.33 * sqrt((b * 2.2 + 0.5) / 16.0)
			var foot := Vector3(cos(a) * r, 0.0, sin(a) * r)
			var lean := Vector3(cos(a + rng.randf_range(-0.9, 0.9)), 0.0, sin(a + rng.randf_range(-0.9, 0.9))) * rng.randf_range(0.06, 0.2)
			var h := rng.randf_range(0.2, 0.36) if b >= 7 else rng.randf_range(0.27, 0.42)
			_blade(v, n, uv, uv2, idx, foot, foot + lean * 0.35 + Vector3(0, h * 0.62, 0), foot + lean + Vector3(0, h, 0), 0.02, 0.0155, 0.0 if b < 7 else 0.25, rng.randf() * TAU, kind == "far")
		if kind == "near":      # some send up a stalk of seed
			for b in 2:
				var a := b * 2.9 + 1.0
				var top := Vector3(cos(a) * 0.14, 0.5 - b * 0.08, sin(a) * 0.16)
				_blade(v, n, uv, uv2, idx, top * 0.1 * Vector3(1, 0, 1), top * Vector3(0.6, 0.72, 0.6), top, 0.003, 0.008, 0.5, a)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	arr[Mesh.ARRAY_INDEX] = idx
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	_meshes[kind] = made
	return made


static func _blade(v: PackedVector3Array, n: PackedVector3Array, uv: PackedVector2Array, uv2: PackedVector2Array, idx: PackedInt32Array,
		foot: Vector3, bend: Vector3, tip: Vector3, low: float, mid: float, kind: float, face: float, plain := false) -> void:
	var from := v.size()
	var side := Vector3(cos(face), 0.0, sin(face))
	var own := fposmod(face * 1.7, 1.0)
	if plain:         # too far off to see it curve
		v.append_array([foot, foot, tip])
		n.append_array([side, -side, side])
		uv.append_array([Vector2(kind, 0), Vector2(kind, 0), Vector2(kind, 1)])
		uv2.append_array([Vector2(low * 1.25, own), Vector2(low * 1.25, own), Vector2(0, own)])
		idx.append_array([from, from + 1, from + 2])
		return
	v.append_array([foot, foot, bend, bend, tip])
	n.append_array([side, -side, side, -side, side])
	uv.append_array([Vector2(kind, 0), Vector2(kind, 0), Vector2(kind, 0.6), Vector2(kind, 0.6), Vector2(kind, 1)])
	uv2.append_array([Vector2(low, own), Vector2(low, own), Vector2(mid, own), Vector2(mid, own), Vector2(0, own)])
	idx.append_array([from, from + 1, from + 2, from + 1, from + 3, from + 2, from + 2, from + 3, from + 4])
