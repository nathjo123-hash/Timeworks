class_name PropMeshes
extends RefCounted
## Builds one flat-shaded, vertex-coloured low-poly mesh per prop type and caches it.

const BARK := Color(0.42, 0.28, 0.17)
const PINE := Color(0.18, 0.4, 0.22)
const LEAF := Color(0.3, 0.55, 0.22)
const PALM := Color(0.36, 0.62, 0.25)
const DEAD := Color(0.45, 0.4, 0.35)
const CACTUS := Color(0.35, 0.58, 0.3)
const ROCK := Color(0.55, 0.55, 0.57)
const FLINT := Color(0.3, 0.32, 0.36)
const GRASS := Color(0.5, 0.68, 0.3)
const WHEAT := Color(0.86, 0.74, 0.36)
const BERRY := Color(0.75, 0.12, 0.2)
const WATER := Color(0.78, 0.9, 1.0)

## Collision radius and height for props that block the player; others have none.
const COLLIDERS := {
	"pine": [0.35, 3.0], "oak": [0.4, 3.0], "palm": [0.3, 3.0], "dead_tree": [0.3, 3.0],
	"cactus": [0.35, 2.0], "rock": [0.7, 1.0], "boulder": [1.4, 2.2], "ember_rock": [0.8, 1.2],
}
const EMBER_ROCK := Color(0.24, 0.2, 0.2)
const EMBER := Color(1.0, 0.5, 0.12)

static var _cache := {}
static var _material: StandardMaterial3D
static var _glow: StandardMaterial3D
static var _rift: StandardMaterial3D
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


static func _build(type: String) -> Mesh:
	var b := _Builder.new()
	match type:
		"pine":
			b.add(_cyl(0.18, 0.24, 1.4, 6), Vector3(0, 0.7, 0), BARK)
			b.add(_cyl(0.0, 1.5, 2.2, 7), Vector3(0, 2.2, 0), PINE)
			b.add(_cyl(0.0, 1.1, 1.8, 7), Vector3(0, 3.3, 0), PINE)
		"oak":
			b.add(_cyl(0.22, 0.3, 1.8, 6), Vector3(0, 0.9, 0), BARK)
			b.add(_sphere(1.5, 6, 3), Vector3(0, 2.8, 0), LEAF)
			b.add(_sphere(0.9, 5, 3), Vector3(0.9, 2.4, 0.3), LEAF)
		"palm":
			b.add(_cyl(0.14, 0.2, 3.6, 5), Vector3(0, 1.8, 0), BARK)
			b.add(_cyl(1.8, 0.2, 0.4, 6), Vector3(0, 3.7, 0), PALM)
		"dead_tree":
			b.add(_cyl(0.12, 0.22, 2.6, 5), Vector3(0, 1.3, 0), DEAD)
			b.add(_box(Vector3(0.12, 1.0, 0.12)), Vector3(0.35, 2.0, 0), DEAD, Vector3(0, 0, -0.8))
			b.add(_box(Vector3(0.1, 0.8, 0.1)), Vector3(-0.3, 1.6, 0.1), DEAD, Vector3(0.2, 0, 0.9))
		"cactus":
			b.add(_cyl(0.28, 0.3, 2.2, 6), Vector3(0, 1.1, 0), CACTUS)
			b.add(_cyl(0.16, 0.18, 0.8, 6), Vector3(0.45, 1.4, 0), CACTUS)
			b.add(_cyl(0.16, 0.18, 0.6, 6), Vector3(-0.42, 1.0, 0), CACTUS)
		"berry_bush":
			b.add(_sphere(0.7, 6, 3), Vector3(0, 0.55, 0), LEAF)
			for p in [Vector3(0.45, 0.8, 0.3), Vector3(-0.35, 0.7, 0.4), Vector3(0.1, 1.0, -0.45), Vector3(-0.3, 0.5, -0.4)]:
				b.add(_sphere(0.11, 4, 2), p, BERRY)
		"rock":
			b.add(_sphere(0.7, 5, 3), Vector3(0, 0.25, 0), ROCK, Vector3.ZERO, Vector3(1.2, 0.75, 1.0))
		"boulder":
			b.add(_sphere(1.4, 6, 3), Vector3(0, 0.6, 0), ROCK, Vector3.ZERO, Vector3(1.1, 0.8, 1.0))
		"stick":
			b.add(_box(Vector3(0.07, 0.07, 0.9)), Vector3(0, 0.05, 0), BARK)
			b.add(_box(Vector3(0.06, 0.06, 0.6)), Vector3(0.1, 0.06, 0.1), BARK, Vector3(0, 0.6, 0))
		"flint":
			b.add(_sphere(0.18, 4, 2), Vector3(0, 0.06, 0), FLINT)
			b.add(_sphere(0.12, 4, 2), Vector3(0.2, 0.04, 0.1), FLINT)
		"fiber":
			for p in [Vector3(0, 0, 0), Vector3(0.15, 0, 0.1), Vector3(-0.12, 0, 0.12)]:
				b.add(_cyl(0.0, 0.07, 0.9, 4), p + Vector3(0, 0.45, 0), GRASS)
		"wild_wheat":
			for p in [Vector3(0, 0, 0), Vector3(0.15, 0, 0.1), Vector3(-0.12, 0, 0.12), Vector3(0.05, 0, -0.15)]:
				b.add(_cyl(0.0, 0.05, 1.0, 4), p + Vector3(0, 0.5, 0), WHEAT)
		"bush":
			b.add(_sphere(0.7, 6, 3), Vector3(0, 0.55, 0), LEAF)
		"stump":
			b.add(_cyl(0.26, 0.32, 0.45, 6), Vector3(0, 0.22, 0), BARK)
		"ember_rock":
			b.add(_sphere(0.85, 5, 3), Vector3(0, 0.3, 0), EMBER_ROCK, Vector3.ZERO, Vector3(1.2, 0.8, 1.0))
			var mesh := b.commit()
			var glow := _Builder.new()
			glow.add(_cyl(0.0, 0.24, 1.2, 4), Vector3(-0.05, 1.2, 0.0), EMBER, Vector3(0.1, 0, -0.1))
			glow.add(_cyl(0.0, 0.2, 1.0, 4), Vector3(0.35, 1.05, 0.15), EMBER, Vector3(0.35, 0, -0.45))
			glow.add(_cyl(0.0, 0.18, 0.9, 4), Vector3(-0.4, 1.0, 0.25), EMBER, Vector3(-0.4, 0, 0.4))
			glow.add(_cyl(0.0, 0.16, 0.8, 4), Vector3(0.1, 1.0, -0.4), EMBER, Vector3(0.5, 0, 0.1))
			glow.add(_cyl(0.0, 0.14, 0.7, 4), Vector3(0.75, 0.55, -0.1), EMBER, Vector3(0.0, 0, -1.1))
			glow.commit_into(mesh, glow_material())
			return mesh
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
	return b.commit()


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
