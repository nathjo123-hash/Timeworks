class_name PropMeshes
extends RefCounted
## Builds one flat-shaded, vertex-coloured low-poly mesh per prop type and caches it.


## Collision radius and height for props that block the player; others have none.
const COLLIDERS := {
	"pine": [0.35, 3.0], "oak": [0.4, 3.0], "palm": [0.3, 3.0], "dead_tree": [0.3, 3.0],
	"cactus": [0.35, 2.0], "rock": [0.7, 1.0], "boulder": [1.4, 2.2], "ember_rock": [0.8, 1.2],
	"copper_rock": [0.7, 1.0], "tin_rock": [0.7, 1.0], "iron_rock": [0.7, 1.0], "coal_rock": [0.7, 1.0], "ruin": [0.6, 2.4],
	"cave_mouth": [1.9, 3.4], "cave_crystal": [0.6, 1.4], "treasure": [0.55, 0.8], "treasure_open": [0.55, 0.8], "moon_rock": [0.75, 1.2],
}

static var _cache := {}
static var _rift: StandardMaterial3D

## Plants that sway in the wind; everything else stays still.
const SWAYS := ["pine", "oak", "palm", "dead_tree", "bush", "berry_bush"]

const RIFT := Color(0.7, 0.35, 1.0)


static func material() -> Material:
	return Shaders.material("surface")


## Swaying, leafy greens, for trees and bushes.
static func foliage_material() -> ShaderMaterial:
	return Shaders.material("foliage")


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


## Which shape prop number id of this type has: always the same one.
static func variant(type: String, id: int, at: Vector3) -> String:
	if Trees.KINDS.has(type):
		# Trees of a kind keep together: a stretch of land has one main species, sometimes with a few of another.
		var n: int = Trees.KINDS[type].size()
		var here := absi(hash(Vector3i(floori(at.x / 32.0), floori(at.z / 32.0), hash(type))))
		# Half the stretches are all one kind: each extra species in sight is another draw.
		var mixed := here % 2 == 1 and absi(hash(Vector2i(int(at.x * 10.0), int(at.z * 10.0)))) % 4 == 0
		var sp := (here / 2) % n if not mixed else (here / 14) % n
		return type if sp == 0 else "%s@%d" % [type, sp]
	if not Stones.SHAPES.has(type):
		return type
	var k: int = absi(hash(Vector2i(int(at.x * 10.0), int(at.z * 10.0)))) % int(Stones.SHAPES[type])
	return type if k == 0 else "%s@%d" % [type, k]


static func _leaf_material(type: String) -> ShaderMaterial:
	return Shaders.material("evergreen" if type in ["pine", "palm"] else "foliage")


## The simple version of a prop for chunks further off (or the full one when it has none).
static func far_mesh(type: String) -> Mesh:
	var kind := type.get_slice("@", 0)
	if Trees.KINDS.has(kind):
		if not _cache.has(type + "~"):
			_cache[type + "~"] = _tree(kind, int(type.get_slice("@", 1)) if type.contains("@") else 0, true)
		return _cache[type + "~"]
	if Stones.TYPES.has(kind):
		if not _cache.has(kind + "~"):
			_cache[kind + "~"] = Stones.build(kind, 0, true)
		return _cache[kind + "~"]
	if type.contains("@"):   # far off, one shape is much like another
		return far_mesh(type.get_slice("@", 0))
	if not ModelsFar.MODELS.has(type):
		return get_mesh(type)
	var key := type + "~"
	if not _cache.has(key):
		var m := ArrayMesh.new()
		MeshPack.into(m, ModelsFar.MODELS[type], material())
		_cache[key] = m
	return _cache[key]


static func _tree(kind: String, species: int, far: bool) -> Mesh:
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, Trees.grow(kind, species, far))
	m.surface_set_material(0, _leaf_material(kind))
	return m


static func _build(type: String) -> Mesh:
	var kind := type.get_slice("@", 0)
	if Trees.KINDS.has(kind):
		return _tree(kind, int(type.get_slice("@", 1)) if type.contains("@") else 0, false)
	if Stones.TYPES.has(kind):
		return Stones.build(kind, int(type.get_slice("@", 1)) if type.contains("@") else 0)
	if type in ["fiber", "wild_wheat"]:
		var stems := Stems.build(type)
		stems.surface_set_material(0, Shaders.material("surface"))
		return stems
	var made = ModelsPlants.MODELS.get(type)
	if made != null:
		var m := ArrayMesh.new()
		MeshPack.into(m, made, material())
		return m
	var b := _Builder.new()
	match type:
		"ruin":
			var pale := Color(0.66, 0.63, 0.58)
			var rs := Stones.new(31)
			rs.drum(Transform3D(Basis.IDENTITY, Vector3.ZERO), [[-0.1, 0.68], [0.16, 0.68], [0.18, 0.6], [0.32, 0.58]], 6, pale.darkened(0.08), 0.8)
			rs.drum(Transform3D(Basis.IDENTITY, Vector3.ZERO), [[0.3, 0.47], [0.38, 0.43], [1.0, 0.42], [1.62, 0.41], [1.66, 0.39]], 12, pale, 0.4)
			rs.drum(Transform3D(Basis.from_euler(Vector3(0.05, 0.4, -0.04)), Vector3(0.03, 1.66, 0.0)), [[0.0, 0.4], [0.3, 0.4], [0.58, 0.39], [0.74, 0.36]], 12, pale.lightened(0.04), 1.0)
			rs.drum(Transform3D(Basis.from_euler(Vector3(PI / 2.0 - 0.06, 0.7, 0.0)), Vector3(0.55, 0.3, 0.75)), [[0.0, 0.39], [0.5, 0.4], [0.92, 0.38]], 12, pale.darkened(0.05), 0.7)
			rs.stone(Vector3(-0.75, 0.1, 0.35), Vector3(0.28, 0.2, 0.24), 3, pale.darkened(0.1), 0.6)
			rs.stone(Vector3(-0.5, 0.06, -0.7), Vector3(0.2, 0.14, 0.18), 3, pale, 0.3)
			var ruin_mesh := rs.commit()
			var runes := _Builder.new()
			for k in 3:
				runes.add(_cyl(0.07, 0.07, 0.04, 4), Vector3(0, 0.8 + k * 0.45, 0.43), Color(0.65, 0.4, 1.0), Vector3(PI / 2.0, 0, k * 0.8))
			runes.commit_into(ruin_mesh, rift_material())
			return ruin_mesh
		"waterfall":
			# Five metres high; the prop's scale makes it fit the drop. Water runs towards +z.
			var fr := Stones.new(12)
			for side in [-1.0, 1.0]:
				for k in 11:
					var u := k / 10.0
					var big := fr.rng.randf_range(0.8, 1.5)
					fr.stone(Vector3(side * fr.rng.randf_range(1.8, 2.8), 5.0 * (1.0 - u) - 0.25, lerpf(-4.8, 0.8, u) + fr.rng.randf_range(-0.4, 0.3)), Vector3(big, big * 0.85, big * 1.1), 5, _tone(Stones.GREY, fr.rng.randf_range(-0.2, 0.05)), 1.0)
			for k in 6:
				fr.stone(Vector3(fr.rng.randf_range(-1.8, 1.8), 0.05, fr.rng.randf_range(1.6, 2.7)), Vector3.ONE * fr.rng.randf_range(0.3, 0.55), 3, _tone(Stones.GREY, fr.rng.randf_range(-0.25, 0.05)), 0.4)
			var falls := fr.commit()
			var fv := PackedVector3Array()
			var fn := PackedVector3Array()
			var fc := PackedColorArray()
			var path := [Vector2(-7.5, 5.7), Vector2(-5.4, 5.75), Vector2(-4.1, 5.6), Vector2(-3.0, 4.7), Vector2(-1.9, 3.5), Vector2(-0.9, 2.2), Vector2(-0.1, 1.0), Vector2(0.6, 0.35), Vector2(3.4, 0.2)]
			for i in path.size() - 1:
				for j in 6:
					var x0 := lerpf(-1.45, 1.45, j / 6.0)
					var x1 := lerpf(-1.45, 1.45, (j + 1) / 6.0)
					var bow := func(x: float) -> float: return 0.28 * (1.0 - x * x / 2.1)
					var spread := 1.0 if i < path.size() - 2 else 1.25
					var pts := [Vector3(x0, path[i].y, path[i].x + bow.call(x0)), Vector3(x1, path[i].y, path[i].x + bow.call(x1)), Vector3(x1 * spread, path[i + 1].y, path[i + 1].x + bow.call(x1)), Vector3(x0 * spread, path[i + 1].y, path[i + 1].x + bow.call(x0))]
					var face: Vector3 = (pts[1] - pts[0]).cross(pts[3] - pts[0]).normalized()
					for q in [0, 1, 2, 0, 2, 3]:
						fv.append(pts[q])
						fn.append(face if face.y > 0.0 else -face)
						fc.append(Color((j + (1 if q in [1, 2] else 0)) / 6.0, (i + (1 if q in [2, 3] else 0)) / float(path.size() - 1), 0))
			var fa := []
			fa.resize(Mesh.ARRAY_MAX)
			fa[Mesh.ARRAY_VERTEX] = fv
			fa[Mesh.ARRAY_NORMAL] = fn
			fa[Mesh.ARRAY_COLOR] = fc
			falls.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, fa)
			falls.surface_set_material(falls.get_surface_count() - 1, Shaders.material("falls"))
			return falls
		"cave_mouth":
			# A hump of boulders with a dark way in, facing +z.
			var cs := Stones.new(41)
			var br := cs.rng
			for k in 9:   # the arch
				var a := PI * k / 8.0
				var big := br.randf_range(0.8, 1.1)
				cs.stone(Vector3(cos(a) * 1.95, 0.55 + sin(a) * 2.35, 0.55 + br.randf_range(-0.2, 0.25)), Vector3(big, big * br.randf_range(0.8, 1.1), big), 5, _tone(Stones.GREY, br.randf_range(-0.14, 0.08)), 1.0, "", 0.0, 13, Vector3(br.randf(), br.randf() * 3.0, br.randf()))
			for k in 11:   # the hump behind
				var a := br.randf() * TAU
				var d := br.randf_range(0.2, 2.0)
				var big := br.randf_range(1.2, 1.8)
				cs.stone(Vector3(cos(a) * d * 1.1, maxf(0.4, 2.3 - d * 0.75), -1.5 - absf(sin(a)) * d * 0.7), Vector3(big, big * 0.85, big), 5, _tone(Stones.GREY, br.randf_range(-0.16, 0.05)), 1.0)
			for k in 7:   # loose stones by the way in
				var x := br.randf_range(1.6, 3.0) * (1.0 if k % 2 == 0 else -1.0)
				cs.stone(Vector3(x, 0.12, br.randf_range(0.8, 2.6)), Vector3.ONE * br.randf_range(0.2, 0.42), 3, _tone(Stones.GREY, br.randf_range(-0.2, 0.1)), 0.4)
			b.add(_box(Vector3(3.1, 3.0, 0.1)), Vector3(0, 1.35, 0.25), Color(0.015, 0.015, 0.02))
			b.add(_cyl(1.5, 1.7, 0.06, 9), Vector3(0, 0.26, 1.2), Color(0.3, 0.25, 0.2))
			var way_in := cs.commit()
			b.commit_into(way_in, material())
			return way_in
		"cave_exit":
			# A rope ladder up a shaft of daylight.
			var rope := Color(0.62, 0.48, 0.3)
			for x in [-0.3, 0.3]:
				b.add(_cyl(0.035, 0.035, 6.0, 5), Vector3(x, 3.0, 0), rope)
			for k in 14:
				b.add(_cyl(0.035, 0.035, 0.66, 5), Vector3(0, 0.35 + k * 0.42, 0), rope.darkened(0.25), Vector3(0, 0, PI / 2.0))
			var ladder := b.commit()
			var beam := _Builder.new()
			beam.add(_cyl(0.9, 1.5, 7.0, 10), Vector3(0, 3.5, 0), Color(1.0, 0.95, 0.75, 0.16))
			var bm := StandardMaterial3D.new()
			bm.vertex_color_use_as_albedo = true
			bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			bm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			bm.cull_mode = BaseMaterial3D.CULL_DISABLED
			beam.commit_into(ladder, bm)
			return ladder
		"cave_crystal":
			for c in [[Vector3(0, 0, 0), 0.0, 0.0, 1.9, 0.3], [Vector3(0.35, 0, 0.1), 0.0, -0.45, 1.3, 0.22], [Vector3(-0.32, 0, 0.12), 0.15, 0.5, 1.15, 0.2], [Vector3(0.05, 0, 0.36), 0.55, 0.0, 0.9, 0.17], [Vector3(-0.05, 0, -0.34), -0.5, 0.1, 1.05, 0.19]]:
				var tall: float = c[3]
				var way := Basis.from_euler(Vector3(c[1], 0, c[2]))
				b.add(_cyl(c[4], c[4] * 0.75, tall * 0.72, 6), c[0] + way * Vector3(0, tall * 0.36, 0), Color.WHITE, Vector3(c[1], 0, c[2]))
				b.add(_cyl(0.0, c[4], tall * 0.28, 6), c[0] + way * Vector3(0, tall * 0.86, 0), Color.WHITE, Vector3(c[1], 0, c[2]))
		"ice_vent":
			var ice := _Builder.new()
			var vs := Stones.new(9)
			for k in 8:
				var a := k * TAU / 8.0
				vs.stone(Vector3(cos(a) * 0.75, 0.08, sin(a) * 0.75), Vector3(1.0, 0.75, 1.0) * (0.32 + 0.07 * (k % 3)), 3, Color(0.52, 0.52, 0.56))
			ice.add(_cyl(0.6, 0.66, 0.1, 10), Vector3(0, 0.08, 0), Color.WHITE)
			for k in 5:
				var a := k * 1.35
				ice.add(_cyl(0.0, 0.09, 0.45 + 0.1 * (k % 2), 5), Vector3(cos(a) * 0.32, 0.3, sin(a) * 0.32), Color.WHITE, Vector3(sin(a) * 0.35, 0, -cos(a) * 0.35))
			var vent := vs.commit()
			var im := StandardMaterial3D.new()
			im.albedo_color = Color(0.6, 1.0, 0.92)
			im.emission_enabled = true
			im.emission = Color(0.3, 0.9, 0.8)
			im.emission_energy_multiplier = 0.8
			ice.commit_into(vent, im)
			return vent
		"glow_mushroom":
			var glow := _Builder.new()
			for c in [[Vector3(0, 0, 0), 0.42, 0.2], [Vector3(0.24, 0, 0.12), 0.26, 0.13], [Vector3(-0.18, 0, 0.17), 0.2, 0.11]]:
				b.add(_cyl(0.035, 0.05, c[1], 5), c[0] + Vector3(0, c[1] * 0.5, 0), Color(0.85, 0.85, 0.78))
				glow.add(_sphere(c[2], 7, 4), c[0] + Vector3(0, c[1], 0), Color(0.3, 0.9, 0.85), Vector3.ZERO, Vector3(1.0, 0.6, 1.0))
			var shroom := b.commit()
			var gm := StandardMaterial3D.new()
			gm.albedo_color = Color(0.35, 0.95, 0.9)
			gm.emission_enabled = true
			gm.emission = Color(0.2, 0.85, 0.8)
			gm.emission_energy_multiplier = 1.6
			glow.commit_into(shroom, gm)
			return shroom
		"treasure", "treasure_open":
			var wood := Color(0.42, 0.26, 0.14)
			var band := Color(0.85, 0.65, 0.28)
			b.add(_box(Vector3(1.0, 0.5, 0.64)), Vector3(0, 0.25, 0), wood)
			for x in [-0.36, 0.36]:
				b.add(_box(Vector3(0.1, 0.53, 0.68)), Vector3(x, 0.26, 0), band)
			var shut := type == "treasure"
			var lid := Vector3(0, 0.6, 0) if shut else Vector3(0, 0.78, -0.36)
			var tip := Vector3.ZERO if shut else Vector3(-1.2, 0, 0)
			b.add(_box(Vector3(1.04, 0.2, 0.68)), lid, wood.lightened(0.08), tip)
			for x in [-0.36, 0.36]:
				b.add(_box(Vector3(0.1, 0.23, 0.71)), lid + Vector3(x, 0, 0), band, tip)
			if shut:
				b.add(_box(Vector3(0.16, 0.18, 0.06)), Vector3(0, 0.5, 0.35), band.lightened(0.2))
			else:
				b.add(_box(Vector3(0.9, 0.02, 0.54)), Vector3(0, 0.46, 0), Color(0.12, 0.08, 0.05))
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
			return Shore.fishing_spot()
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
