class_name PropMeshes
extends RefCounted
## Builds one flat-shaded, vertex-coloured low-poly mesh per prop type and caches it.

const GRASS := Color(0.5, 0.68, 0.3)
const WHEAT := Color(0.86, 0.74, 0.36)
const WATER := Color(0.78, 0.9, 1.0)
const CLAY := Color(0.66, 0.44, 0.32)

## Collision radius and height for props that block the player; others have none.
const COLLIDERS := {
	"pine": [0.35, 3.0], "oak": [0.4, 3.0], "palm": [0.3, 3.0], "dead_tree": [0.3, 3.0],
	"cactus": [0.35, 2.0], "rock": [0.7, 1.0], "boulder": [1.4, 2.2], "ember_rock": [0.8, 1.2],
	"copper_rock": [0.7, 1.0], "tin_rock": [0.7, 1.0], "iron_rock": [0.7, 1.0], "coal_rock": [0.7, 1.0], "ruin": [0.6, 2.4],
}
const EMBER := Color(1.0, 0.5, 0.12)

static var _cache := {}
static var _material: StandardMaterial3D
static var _glow: StandardMaterial3D
static var _rift: StandardMaterial3D

## Plants that sway in the wind; everything else stays still.
const SWAYS := ["pine", "oak", "palm", "dead_tree", "bush", "berry_bush"]

const RIFT := Color(0.7, 0.35, 1.0)


static func material() -> StandardMaterial3D:
	if _material == null:
		_material = StandardMaterial3D.new()
		_material.vertex_color_use_as_albedo = true
		_material.vertex_color_is_srgb = true
		_material.roughness = 0.95
	return _material


## Vertex-coloured and glowing, for ember crystals.
static func glow_material() -> StandardMaterial3D:
	if _glow == null:
		_glow = StandardMaterial3D.new()
		_glow.vertex_color_use_as_albedo = true
		_glow.vertex_color_is_srgb = true
		_glow.emission_enabled = true
		_glow.emission = EMBER
		_glow.emission_energy_multiplier = 1.6
	return _glow


## Swaying, leafy greens, for trees and bushes.
static func foliage_material() -> ShaderMaterial:
	return Shaders.material("foliage")


## Loose leaves standing out from the crown, so trees near you have a leafy edge instead of a smooth one:
## [how many, how big].
const LEAVES := {"oak": [520, 0.27], "bush": [130, 0.17], "berry_bush": [150, 0.17], "pine": [170, 0.22]}


static func _leaves(entry: Array, n: int, size: float) -> Array:
	var src := MeshPack.unpack(entry)
	var v: PackedVector3Array = src[Mesh.ARRAY_VERTEX]
	var nn: PackedVector3Array = src[Mesh.ARRAY_NORMAL]
	var cc: PackedColorArray = src[Mesh.ARRAY_COLOR]
	var idx: PackedInt32Array = src[Mesh.ARRAY_INDEX] if src[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
	# Green faces only, picked by area so leaves spread evenly.
	var faces := PackedInt32Array()
	var sums := PackedFloat32Array()
	var total := 0.0
	for t in idx.size() / 3:
		var a := idx[t * 3]
		if cc[a].g < cc[a].r + 0.05:
			continue
		total += (v[idx[t * 3 + 1]] - v[a]).cross(v[idx[t * 3 + 2]] - v[a]).length()
		faces.append(t)
		sums.append(total)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var ov := PackedVector3Array()
	var on := PackedVector3Array()
	var oc := PackedColorArray()
	for i in n:
		var t := faces[mini(sums.bsearch(rng.randf() * total), faces.size() - 1)]
		var a := idx[t * 3]
		var b := idx[t * 3 + 1]
		var c := idx[t * 3 + 2]
		var u := rng.randf()
		var w := rng.randf()
		if u + w > 1.0:
			u = 1.0 - u
			w = 1.0 - w
		var p := v[a] + (v[b] - v[a]) * u + (v[c] - v[a]) * w
		var out := (nn[a] + nn[b] + nn[c]).normalized()
		var along := out.cross(Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1))).normalized()
		var s := size * rng.randf_range(0.7, 1.3)
		var tip := p + (out * 0.62 + along * 0.55 + Vector3(0, -0.12, 0)) * s
		var half := out.cross(along) * s * 0.34
		var root := p - out * s * 0.12
		var tone := rng.randf_range(-0.12, 0.22)
		var col := _tone(cc[a], tone)
		for q in [root - half, tip, root + half]:
			ov.append(q)
			on.append((out + along * 0.25).normalized())
			oc.append(col)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = ov
	arr[Mesh.ARRAY_NORMAL] = on
	arr[Mesh.ARRAY_COLOR] = oc
	return arr


## Glowing purple, for time rifts.
static func rift_material() -> StandardMaterial3D:
	if _rift == null:
		_rift = StandardMaterial3D.new()
		_rift.vertex_color_use_as_albedo = true
		_rift.vertex_color_is_srgb = true
		_rift.emission_enabled = true
		_rift.emission = RIFT
		_rift.emission_energy_multiplier = 2.2
		_rift.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _rift


static func get_mesh(type: String) -> Mesh:
	if not _cache.has(type):
		_cache[type] = _build(type)
	return _cache[type]


## The simple version of a prop for chunks further off (or the full one when it has none).
static func far_mesh(type: String) -> Mesh:
	if not ModelsFar.MODELS.has(type):
		return get_mesh(type)
	var key := type + "~"
	if not _cache.has(key):
		var m := ArrayMesh.new()
		MeshPack.into(m, ModelsFar.MODELS[type], foliage_material() if SWAYS.has(type) else material())
		_cache[key] = m
	return _cache[key]


static func _build(type: String) -> Mesh:
	var made = ModelsPlants.MODELS.get(type, ModelsRocks.MODELS.get(type))
	if made != null:
		var m := ArrayMesh.new()
		if LEAVES.has(type):
			# One surface, so a chunk's trees are still one draw call.
			m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _joined(MeshPack.unpack(made), _leaves(made, LEAVES[type][0], LEAVES[type][1])))
			m.surface_set_material(0, foliage_material())
		else:
			MeshPack.into(m, made, foliage_material() if SWAYS.has(type) else material())
		if ModelsGlow.MODELS.has(type):
			MeshPack.into(m, ModelsGlow.MODELS[type], glow_material())
		return m
	var b := _Builder.new()
	match type:
		"fiber":
			for p in [Vector3(0, 0, 0), Vector3(0.15, 0, 0.1), Vector3(-0.12, 0, 0.12)]:
				b.add(_cyl(0.0, 0.07, 0.9, 4), p + Vector3(0, 0.45, 0), GRASS)
		"wild_wheat":
			for p in [Vector3(0, 0, 0), Vector3(0.15, 0, 0.1), Vector3(-0.12, 0, 0.12), Vector3(0.05, 0, -0.15)]:
				b.add(_cyl(0.0, 0.05, 1.0, 4), p + Vector3(0, 0.5, 0), WHEAT)
		"ruin":
			var ruin_stone := Color(0.52, 0.5, 0.5)
			b.add(_cyl(0.55, 0.65, 0.3, 6), Vector3(0, 0.15, 0), ruin_stone.darkened(0.1))
			b.add(_cyl(0.4, 0.45, 2.0, 6), Vector3(0, 1.2, 0), ruin_stone)
			b.add(_cyl(0.48, 0.4, 0.2, 6), Vector3(0, 2.3, 0), ruin_stone.darkened(0.1), Vector3(0.12, 0, 0.1))
			b.add(_sphere(0.35, 4, 2), Vector3(0.7, 0.2, 0.3), ruin_stone.darkened(0.2))
			var ruin_mesh := b.commit()
			var runes := _Builder.new()
			for k in 3:
				runes.add(_cyl(0.07, 0.07, 0.04, 4), Vector3(0, 0.8 + k * 0.45, 0.43), Color(0.65, 0.4, 1.0), Vector3(PI / 2.0, 0, k * 0.8))
			runes.commit_into(ruin_mesh, rift_material())
			return ruin_mesh
		"clay_pit":
			b.add(_sphere(0.8, 7, 3), Vector3(0, 0.05, 0), CLAY, Vector3.ZERO, Vector3(1.2, 0.35, 1.2))
			b.add(_sphere(0.45, 6, 3), Vector3(0.2, 0.12, -0.15), _tone(CLAY, -0.1), Vector3.ZERO, Vector3(1.0, 0.3, 1.0))
			b.add(_cyl(0.6, 0.6, 0.03, 8), Vector3(-0.1, 0.17, 0.1), _tone(CLAY, 0.18))
		"rift":
			# A standing ring of light with a darker core: a tear in time.
			b.add(_torus(2.2, 2.6), Vector3(0, 2.6, 0), RIFT, Vector3(PI / 2.0, 0, 0))
			b.add(_sphere(0.5, 6, 3), Vector3(0, 2.6, 0), RIFT.darkened(0.2))
			var mesh := ArrayMesh.new()
			b.commit_into(mesh, rift_material())
			var base := _Builder.new()
			for k in 5:
				var a := k * TAU / 5.0
				base.add(_cyl(0.0, 0.35, 1.2, 4), Vector3(cos(a) * 2.4, 0.5, sin(a) * 2.4), Color(0.2, 0.15, 0.25), Vector3(0.0, 0.0, 0.3))
			base.commit_into(mesh, material())
			return mesh
		"fishing_spot":
			b.add(_torus(0.6, 0.75), Vector3.ZERO, WATER)
			b.add(_torus(1.0, 1.1), Vector3.ZERO, WATER)
		_:
			b.add(_box(Vector3(0.5, 0.5, 0.5)), Vector3(0, 0.25, 0), Color.MAGENTA)
	if SWAYS.has(type):
		var swaying := ArrayMesh.new()
		b.commit_into(swaying, foliage_material())
		return swaying
	return b.commit()


## Two sets of mesh arrays as one. The second has no indices.
static func _joined(a: Array, b: Array) -> Array:
	var n: int = a[Mesh.ARRAY_VERTEX].size()
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(n))
	for i in b[Mesh.ARRAY_VERTEX].size():
		idx.append(n + i)
	for k in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR]:
		var both = a[k]
		both.append_array(b[k])
		a[k] = both
	a[Mesh.ARRAY_INDEX] = idx
	return a


## A colour made a little lighter (k > 0) or darker (k < 0).
static func _tone(c: Color, k: float) -> Color:
	return c.lightened(k) if k > 0.0 else c.darkened(-k)


static func _cyl(top: float, bottom: float, h: float, segs: int) -> PrimitiveMesh:
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = h
	c.radial_segments = segs
	c.rings = 1
	return c


static func _sphere(r: float, segs: int, rings: int) -> PrimitiveMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = segs
	s.rings = rings
	return s


static func _box(size: Vector3) -> PrimitiveMesh:
	var b := BoxMesh.new()
	b.size = size
	return b


static func _torus(inner: float, outer: float) -> PrimitiveMesh:
	var t := TorusMesh.new()
	t.inner_radius = inner
	t.outer_radius = outer
	t.rings = 12
	t.ring_segments = 3
	return t


## Collects triangles from primitive meshes into one flat-shaded coloured mesh.
class _Builder:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()

	func add(m: PrimitiveMesh, offset: Vector3, colour: Color, rot := Vector3.ZERO, scale := Vector3.ONE) -> void:
		var arrays := m.get_mesh_arrays()
		var src: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var basis := Basis.from_euler(rot).scaled(scale)
		var xf := Transform3D(basis, offset)
		var order := idx if idx.size() > 0 else PackedInt32Array(range(src.size()))
		var k := 0
		while k + 2 < order.size():
			var a: Vector3 = xf * src[order[k]]
			var b: Vector3 = xf * src[order[k + 1]]
			var c: Vector3 = xf * src[order[k + 2]]
			var n := (b - a).cross(c - a)
			if n.length_squared() > 0.0:
				n = n.normalized()
				# Godot meshes wind clockwise; keep that order and its normal.
				for v in [a, b, c]:
					verts.append(v)
					normals.append(-n)
					colors.append(colour)
			k += 3

	func commit() -> ArrayMesh:
		var mesh := ArrayMesh.new()
		commit_into(mesh, PropMeshes.material())
		return mesh

	## Adds these triangles to a mesh as a new surface with its own material.
	func commit_into(mesh: ArrayMesh, mat: Material) -> void:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_COLOR] = colors
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_material(mesh.get_surface_count() - 1, mat)
