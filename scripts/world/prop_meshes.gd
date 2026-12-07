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
const COPPER := Color(0.78, 0.46, 0.26)
const COPPER_GREEN := Color(0.3, 0.62, 0.5)
const TIN := Color(0.78, 0.8, 0.86)
const IRON_ORE := Color(0.62, 0.34, 0.24)
const COAL := Color(0.09, 0.09, 0.11)
const CLAY := Color(0.66, 0.44, 0.32)

## Collision radius and height for props that block the player; others have none.
const COLLIDERS := {
	"pine": [0.35, 3.0], "oak": [0.4, 3.0], "palm": [0.3, 3.0], "dead_tree": [0.3, 3.0],
	"cactus": [0.35, 2.0], "rock": [0.7, 1.0], "boulder": [1.4, 2.2], "ember_rock": [0.8, 1.2],
	"copper_rock": [0.7, 1.0], "tin_rock": [0.7, 1.0], "iron_rock": [0.7, 1.0], "coal_rock": [0.7, 1.0], "ruin": [0.6, 2.4],
}
const EMBER_ROCK := Color(0.24, 0.2, 0.2)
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


static func _build(type: String) -> Mesh:
	var b := _Builder.new()
	match type:
		"pine":
			b.add(_cyl(0.1, 0.26, 1.7, 6), Vector3(0, 0.85, 0), BARK)
			# Four stacked, slightly twisted tiers, darker below and lighter on top.
			for i in 4:
				var r := 1.65 - i * 0.36
				b.add(_cyl(0.0, r, 1.5 - i * 0.12, 8), Vector3(0, 1.55 + i * 0.72, 0),
						_tone(PINE, -0.12 + i * 0.07), Vector3(0, i * 0.4, 0))
		"oak":
			b.add(_cyl(0.18, 0.32, 2.1, 7), Vector3(0, 1.05, 0), BARK)
			b.add(_cyl(0.05, 0.1, 1.1, 5), Vector3(0.38, 2.0, 0.05), BARK, Vector3(0, 0, -0.8))
			b.add(_cyl(0.05, 0.09, 1.0, 5), Vector3(-0.3, 2.1, -0.2), BARK, Vector3(-0.5, 0, 0.7))
			# A lumpy canopy of blobs: shadowed underneath, sunlit on top.
			for c in [[Vector3(0, 2.85, 0), 1.25, 0.0], [Vector3(0.95, 2.5, 0.25), 0.85, -0.08],
					[Vector3(-0.85, 2.55, -0.35), 0.9, -0.06], [Vector3(0.2, 2.45, -0.95), 0.8, -0.1],
					[Vector3(-0.3, 2.5, 0.9), 0.82, -0.05], [Vector3(0.35, 3.55, 0.2), 0.8, 0.1],
					[Vector3(-0.45, 3.4, -0.25), 0.7, 0.07]]:
				b.add(_sphere(c[1], 7, 4), c[0], _tone(LEAF, c[2]), Vector3.ZERO, Vector3(1, 0.85, 1))
		"palm":
			# A gently curving, ringed trunk.
			# Each ring follows the curve x = 0.03 * (y / 0.74)^2 and tilts to match it.
			for i in 5:
				var lean := Vector3(0.03 * (i + 0.5) * (i + 0.5), 0, 0)
				var tilt := -atan(0.03 * (2 * i + 1) / 0.74)
				b.add(_cyl(0.13, 0.17, 0.84, 6), Vector3(0, 0.37 + i * 0.74, 0) + lean,
						_tone(BARK, 0.06 if i % 2 == 0 else -0.04), Vector3(0, 0, tilt))
			var top := Vector3(0.75, 3.75, 0)
			for k in 9:
				var a := k * TAU / 9.0 + 0.2
				var inner := Basis.from_euler(Vector3(0.05, a, 0))
				var outer := Basis.from_euler(Vector3(0.7, a, 0))
				var mid := top + inner * Vector3(0, 0, 0.75)
				var leaf := _tone(PALM, 0.06 if k % 2 == 0 else -0.06)
				b.add(_box(Vector3(0.62, 0.05, 1.5)), mid, leaf, Vector3(0.05, a, 0))
				b.add(_box(Vector3(0.4, 0.05, 1.2)), mid + inner * Vector3(0, 0, 0.7) + outer * Vector3(0, 0, 0.55), leaf.darkened(0.08), Vector3(0.7, a, 0))
			b.add(_cyl(0.0, 0.3, 0.6, 6), top + Vector3(0, 0.2, 0), _tone(PALM, 0.1))
			for k in 3:
				var a := k * TAU / 3.0
				b.add(_sphere(0.16, 5, 3), top + Vector3(cos(a) * 0.2, -0.2, sin(a) * 0.2), Color(0.38, 0.25, 0.12))
		"dead_tree":
			b.add(_cyl(0.08, 0.24, 2.8, 6), Vector3(0, 1.4, 0), DEAD)
			for br in [[Vector3(0.35, 2.0, 0), Vector3(0, 0, -0.8), 1.1], [Vector3(-0.3, 1.6, 0.1), Vector3(0.2, 0, 0.9), 0.9],
					[Vector3(0.1, 2.4, -0.3), Vector3(-0.8, 0, 0.1), 0.8], [Vector3(-0.15, 2.6, 0.25), Vector3(0.7, 0, 0.4), 0.7]]:
				b.add(_cyl(0.02, 0.07, br[2], 4), br[0], _tone(DEAD, -0.05), br[1])
		"cactus":
			b.add(_cyl(0.26, 0.3, 2.2, 8), Vector3(0, 1.1, 0), CACTUS)
			b.add(_sphere(0.26, 8, 3), Vector3(0, 2.2, 0), CACTUS)
			# Arms: a short sideways stub then an upright, each with a rounded tip.
			for arm in [[1, 1.0, 0.75], [-1, 0.75, 0.55]]:
				var s: float = arm[0]
				b.add(_cyl(0.14, 0.14, 0.45, 6), Vector3(0.38 * s, arm[1], 0), CACTUS, Vector3(0, 0, PI / 2.0))
				b.add(_cyl(0.14, 0.15, arm[2], 6), Vector3(0.6 * s, arm[1] + arm[2] / 2.0, 0), _tone(CACTUS, 0.04))
				b.add(_sphere(0.14, 6, 3), Vector3(0.6 * s, arm[1] + arm[2], 0), _tone(CACTUS, 0.04))
			b.add(_sphere(0.1, 5, 2), Vector3(0, 2.45, 0), Color(0.95, 0.45, 0.6))
		"berry_bush":
			_bush(b, _tone(LEAF, -0.1))
			for p in [Vector3(0.5, 0.65, 0.3), Vector3(0.42, 0.75, 0.42), Vector3(-0.4, 0.62, 0.42),
					Vector3(0.1, 1.0, -0.4), Vector3(0.0, 1.05, -0.3), Vector3(-0.55, 0.5, -0.3),
					Vector3(0.25, 1.1, 0.25), Vector3(-0.15, 0.85, 0.55)]:
				b.add(_sphere(0.09, 5, 3), p, BERRY)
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
			_bush(b, LEAF)
		"stump":
			b.add(_cyl(0.27, 0.33, 0.45, 7), Vector3(0, 0.22, 0), BARK)
			b.add(_cyl(0.24, 0.24, 0.02, 7), Vector3(0, 0.455, 0), Color(0.72, 0.56, 0.36))
			for k in 3:
				var a := k * TAU / 3.0 + 0.4
				b.add(_cyl(0.03, 0.09, 0.5, 4), Vector3(cos(a) * 0.32, 0.06, sin(a) * 0.32), BARK, Vector3(0, -a, 1.2))
		"copper_rock":
			_ore(b, COPPER, COPPER_GREEN)
		"tin_rock":
			_ore(b, TIN, Color(0.5, 0.56, 0.7))
		"iron_rock":
			_ore(b, IRON_ORE, Color(0.85, 0.5, 0.3))
		"coal_rock":
			_ore(b, COAL, Color(0.45, 0.5, 0.6))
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
	if SWAYS.has(type):
		var swaying := ArrayMesh.new()
		b.commit_into(swaying, foliage_material())
		return swaying
	return b.commit()


## A grey rock studded with chunks of ore.
static func _ore(b: _Builder, ore: Color, fleck: Color) -> void:
	b.add(_sphere(0.7, 5, 3), Vector3(0, 0.25, 0), ROCK.darkened(0.15), Vector3.ZERO, Vector3(1.2, 0.8, 1.0))
	for p in [Vector3(0.45, 0.45, 0.2), Vector3(-0.3, 0.55, 0.3), Vector3(0.1, 0.65, -0.3), Vector3(-0.5, 0.3, -0.2)]:
		b.add(_sphere(0.2, 4, 2), p, ore, Vector3(0.4, p.x * 3.0, 0.2))
	b.add(_sphere(0.1, 4, 2), Vector3(0.0, 0.75, 0.15), fleck)


## A colour made a little lighter (k > 0) or darker (k < 0).
static func _tone(c: Color, k: float) -> Color:
	return c.lightened(k) if k > 0.0 else c.darkened(-k)


## A rounded clump of leafy blobs about 1.4 m across.
static func _bush(b: _Builder, leaf: Color) -> void:
	for c in [[Vector3(0, 0.5, 0), 0.62, 0.0], [Vector3(0.45, 0.4, 0.2), 0.45, -0.06],
			[Vector3(-0.4, 0.42, -0.15), 0.48, -0.04], [Vector3(0.05, 0.42, 0.45), 0.42, -0.08],
			[Vector3(0.05, 0.82, -0.1), 0.42, 0.08]]:
		b.add(_sphere(c[1], 7, 4), c[0], _tone(leaf, c[2]), Vector3.ZERO, Vector3(1, 0.9, 1))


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
