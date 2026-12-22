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
static var _foliage: ShaderMaterial

## Plants that sway in the wind; everything else stays still.
const SWAYS := ["pine", "oak", "palm", "dead_tree", "bush", "berry_bush"]

## Bends a plant more the higher up it goes, each one out of step with its
## neighbours, and gives each one a slightly different shade of green.
const FOLIAGE_SHADER := """
shader_type spatial;
uniform float sway = 0.012;
varying vec3 col;

void vertex() {
	vec3 origin = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float h = max(VERTEX.y, 0.0);
	float t = TIME * 1.4 + origin.x * 0.31 + origin.z * 0.23;
	float bend = sway * h * (h + 1.5);
	VERTEX.x += sin(t) * bend;
	VERTEX.z += sin(t * 0.73 + 1.7) * bend * 0.6;
	col = pow(COLOR.rgb, vec3(2.2));
	if (COLOR.g > COLOR.r + 0.05) {
		float n = fract(sin(dot(origin.xz, vec2(12.9898, 78.233))) * 43758.5453);
		col *= mix(vec3(0.85, 0.95, 0.9), vec3(1.25, 1.12, 0.75), n);
	}
}

void fragment() {
	ALBEDO = col;
	ROUGHNESS = 0.92;
}
"""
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


## Vertex-coloured and swaying in the wind, for trees and bushes.
static func foliage_material() -> ShaderMaterial:
	if _foliage == null:
		var sh := Shader.new()
		sh.code = FOLIAGE_SHADER
		_foliage = ShaderMaterial.new()
		_foliage.shader = sh
	return _foliage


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
