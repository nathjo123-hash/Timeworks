class_name Grass
extends RefCounted
## Grass tufts and wild flowers around you. Where they grow is worked out with the chunk, on a worker thread;
## each chunk near you draws them all in one go. They are only for show.

const PER_CHUNK := {"low": 0, "medium": 900, "high": 1600}
const FLOWERS := 0.015
const FLOWER_PATCH := 0.3   # in a flower meadow
const FLOATS := 16      # 3 x 4 transform and a colour for each tuft

static var density := 900
static var _mesh: ArrayMesh


## The tufts of one chunk as a ready-made MultiMesh buffer. n x n heights and colours, step metres apart.
static func build(c: Vector2i, size: float, n: int, step: float, heights: PackedFloat32Array,
		normals: PackedVector3Array, colours: PackedColorArray) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	if density <= 0:
		return out
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(c)
	out.resize(density * FLOATS)
	var k := 0
	var ox := c.x * size
	var oz := c.y * size
	for t in density:
		# Tufts come in loose clumps of three.
		var x := rng.randf() * size
		var z := rng.randf() * size
		var turn := rng.randf() * TAU
		var tall := rng.randf_range(0.65, 1.3)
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
		# Long grass gathers in drifts, and flowers grow in patches.
		var drift := sin((x + ox) * 0.21 + sin((z + oz) * 0.13) * 2.1) * sin((z + oz) * 0.17 + 1.3)
		tall *= 1.0 + 0.45 * drift
		if drift < -0.45 and t % 2 == 0:
			continue
		var patch := sin((x + ox) * 0.071 + 2.0) * sin((z + oz) * 0.083 + sin((x + ox) * 0.05) * 1.7)
		var flowers := FLOWER_PATCH * smoothstep(0.55, 0.85, patch) + FLOWERS
		var cs := cos(turn) * tall
		var sn := sin(turn) * tall
		var o := k * FLOATS
		out[o] = cs
		out[o + 2] = sn
		out[o + 3] = x
		out[o + 5] = tall
		out[o + 7] = h - 0.03
		out[o + 8] = -sn
		out[o + 10] = cs
		out[o + 11] = z
		out[o + 12] = col.r
		out[o + 13] = col.g
		out[o + 14] = col.b
		out[o + 15] = 1.0 if bloom > flowers else (0.2 if bloom < flowers * 0.4 else (0.5 if bloom < flowers * 0.7 else 0.8))
		k += 1
	out.resize(k * FLOATS)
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


static func node(buf: PackedFloat32Array) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh()
	mm.instance_count = buf.size() / FLOATS
	mm.buffer = buf
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = Shaders.material("grass")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## Six bent blades, and a little flower head.
static func mesh() -> ArrayMesh:
	if _mesh == null:
		var v := PackedVector3Array()
		var uv := PackedVector2Array()
		for b in 6:
			var a := b * 2.4
			var dir := Vector3(cos(a), 0, sin(a))
			var side := Vector3(-dir.z, 0, dir.x) * 0.055
			var foot := dir * (0.03 + 0.035 * b)
			var h: float = [0.58, 0.42, 0.5, 0.32, 0.45, 0.36][b]
			v.append_array([foot - side, foot + side, foot + dir * 0.12 + Vector3(0, h, 0)])
			uv.append_array([Vector2(0, 0), Vector2(0, 0), Vector2(0, 1)])
		for q in 2:
			var s := Vector3(0.055, 0, 0) if q == 0 else Vector3(0, 0, 0.055)
			var c := Vector3(0.02, 0.6, 0.02)
			v.append_array([c - s, c + Vector3(0, 0.055, 0), c + s, c - s, c + s, c - Vector3(0, 0.055, 0)])
			for i in 6:
				uv.append(Vector2(1, 1))
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_TEX_UV] = uv
		_mesh = ArrayMesh.new()
		_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return _mesh
