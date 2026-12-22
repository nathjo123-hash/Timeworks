class_name MeshPack
extends RefCounted
## Unpacks models kept as text (Models* files), so the game needs no model files or importing.
## Bytes: scale (float), vertex count, index count (u16 each), then positions as 16-bit steps of the scale,
## normals as signed bytes, colours, and indices. Index count 0 means a flat-shaded model: just triangles
## with one colour each.

static var _cache := {}


static func unpack(entry: Array) -> Array:
	var raw := Marshalls.base64_to_raw(entry[1]).decompress(entry[0], FileAccess.COMPRESSION_DEFLATE)
	var scale := raw.decode_float(0) / 32767.0
	var count := raw.decode_u16(4)
	var indices := raw.decode_u16(6)
	var v := PackedVector3Array()
	v.resize(count)
	var n := PackedVector3Array()
	n.resize(count)
	var c := PackedColorArray()
	c.resize(count)
	var at := 8
	for i in count:
		v[i] = Vector3(raw.decode_s16(at), raw.decode_s16(at + 2), raw.decode_s16(at + 4)) * scale
		at += 6
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	if indices == 0:
		for t in count / 3:
			var k := t * 3
			var f := (v[k + 2] - v[k]).cross(v[k + 1] - v[k]).normalized()
			if f == Vector3.ZERO:   # a sliver too thin to face anywhere
				f = Vector3.UP
			var col := Color8(raw[at], raw[at + 1], raw[at + 2])
			at += 3
			for j in 3:
				n[k + j] = f
				c[k + j] = col
	else:
		for i in count:
			n[i] = Vector3(raw.decode_s8(at), raw.decode_s8(at + 1), raw.decode_s8(at + 2)).normalized()
			if n[i] == Vector3.ZERO:
				n[i] = Vector3.UP
			at += 3
		for i in count:
			c[i] = Color8(raw[at], raw[at + 1], raw[at + 2])
			at += 3
		var idx := PackedInt32Array()
		idx.resize(indices)
		for i in indices:
			idx[i] = raw.decode_u16(at)
			at += 2
		arr[Mesh.ARRAY_INDEX] = idx
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_COLOR] = c
	return arr


## A model as a surface added to mesh, with this material.
static func into(mesh: ArrayMesh, entry: Array, mat: Material) -> void:
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, unpack(entry))
	mesh.surface_set_material(mesh.get_surface_count() - 1, mat)


## What each paint number in a machine model means: colour, material pattern (MeshKit), glow.
const PAINTS := [
	[Color(0.23, 0.25, 0.29), 4, 0.0],    # dark metal
	[Color(0.56, 0.6, 0.66), 4, 0.0],     # steel
	[Color(0.07, 0.07, 0.08), 0, 0.0],    # black
	[Color(0.93, 0.7, 0.16), 0, 0.0],     # yellow
	[Color(0.72, 0.17, 0.12), 0, 0.0],    # red
	[Color(0.92, 0.92, 0.9), 0, 0.0],     # white
	[Color(0.2, 0.42, 0.62), 4, 0.0],     # blue
	[Color(0.82, 0.47, 0.24), 0, 0.0],    # copper
	[Color(0.85, 0.66, 0.28), 0, 0.0],    # brass
	[Color(0.66, 0.34, 0.24), 2, 0.0],    # brick
	[Color(0.52, 0.27, 0.2), 2, 0.0],     # dark brick
	[Color(0.58, 0.57, 0.56), 3, 0.0],    # stone
	[Color(0.45, 0.45, 0.46), 3, 0.0],    # dark stone
	[Color(0.5, 0.34, 0.19), 1, 0.0],     # wood
	[Color(0.62, 0.46, 0.31), 0, 0.0],    # hide
	[Color(0.7, 0.7, 0.68), 6, 0.0],      # concrete
	[Color(0.1, 0.2, 0.3), 0, 0.12],      # dark glass
	[Color(0.3, 0.95, 0.45), 0, 1.2],     # green light
	[Color(0.35, 0.8, 1.0), 0, 0.9],      # blue light
	[Color(0.85, 0.28, 0.06), 0, 0.45],   # embers
	[Color(1.0, 0.85, 0.5), 0, 0.9],      # lit window
]

static var _painted := {}


## A machine model, ready to show: one mesh, one draw call, shared by every copy.
static func painted(name: String, entry: Array) -> MeshInstance3D:
	if not _painted.has(name):
		var raw := Marshalls.base64_to_raw(entry[1]).decompress(entry[0], FileAccess.COMPRESSION_DEFLATE)
		var scale := raw.decode_float(0) / 32767.0
		var count := raw.decode_u16(4)
		var indices := raw.decode_u16(6)
		var v := PackedVector3Array()
		var n := PackedVector3Array()
		var c := PackedColorArray()
		var k := PackedVector2Array()
		var idx := PackedInt32Array()
		var normals := 8 + count * 6
		var paints := normals + count * 3
		for i in count:
			var p := 8 + i * 6
			v.append(Vector3(raw.decode_s16(p), raw.decode_s16(p + 2), raw.decode_s16(p + 4)) * scale)
			var q := normals + i * 3
			n.append(Vector3(raw.decode_s8(q), raw.decode_s8(q + 1), raw.decode_s8(q + 2)).normalized())
			var paint: Array = PAINTS[raw[paints + i]]
			c.append(paint[0])
			k.append(Vector2(paint[1], paint[2]))
		for i in indices:
			idx.append(raw.decode_u16(paints + count + i * 2))
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = n
		arr[Mesh.ARRAY_COLOR] = c
		arr[Mesh.ARRAY_TEX_UV2] = k
		arr[Mesh.ARRAY_INDEX] = idx
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		_painted[name] = mesh
	var mi := MeshInstance3D.new()
	mi.name = "Model"
	mi.mesh = _painted[name]
	mi.material_override = Shaders.material("surface")
	return mi
