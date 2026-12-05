class_name Chunk
extends Node3D
## One 32 m square of world: terrain mesh, collision, water and props.
## build_data() is pure and runs on a worker thread; apply() runs on the main thread.

const STEP := 2.0

static var _water_mesh: PlaneMesh
static var _ground_material: StandardMaterial3D

var coord := Vector2i.ZERO
var props: Array = []           # from WorldGen.props_for_chunk; index = prop id
var hidden := {}                # prop id -> true while depleted (Stage 2)
var cleared := {}               # prop id -> true when built over (never comes back)
var heights := PackedFloat32Array()
var samples := 0

var _prop_root: Node3D
var _prop_body: StaticBody3D
var _near := false


static func build_data(gen: WorldGen, c: Vector2i, size: float) -> Dictionary:
	var n := int(size / STEP) + 1
	var ox := c.x * size
	var oz := c.y * size
	var hs := PackedFloat32Array()
	hs.resize(n * n)
	var cols := PackedColorArray()
	cols.resize(n * n)
	var has_water := false
	for j in n:
		for i in n:
			var x := ox + i * STEP
			var z := oz + j * STEP
			var h := gen.height(x, z)
			hs[j * n + i] = h
			cols[j * n + i] = gen.ground_colour(gen._biome_at(x, z, h), h)
			if h < WorldGen.SEA_LEVEL:
				has_water = true
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	for j in n - 1:
		for i in n - 1:
			var a := Vector3(i * STEP, hs[j * n + i], j * STEP)
			var b := Vector3((i + 1) * STEP, hs[j * n + i + 1], j * STEP)
			var cc := Vector3(i * STEP, hs[(j + 1) * n + i], (j + 1) * STEP)
			var d := Vector3((i + 1) * STEP, hs[(j + 1) * n + i + 1], (j + 1) * STEP)
			var ca := cols[j * n + i]
			var cb := cols[j * n + i + 1]
			var cc_col := cols[(j + 1) * n + i]
			var cd := cols[(j + 1) * n + i + 1]
			_tri(verts, normals, colors, a, b, cc, (ca + cb + cc_col) / 3.0)
			_tri(verts, normals, colors, b, d, cc, (cb + cd + cc_col) / 3.0)
	return {
		"coord": c, "n": n, "heights": hs, "vertices": verts, "normals": normals,
		"colors": colors, "has_water": has_water, "props": gen.props_for_chunk(c.x, c.y, size),
	}


static func _tri(verts: PackedVector3Array, normals: PackedVector3Array, colors: PackedColorArray,
		a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
	var nrm := -(b - a).cross(c - a).normalized()
	var shade := 0.94 + 0.06 * nrm.y
	var tint := Color(col.r * shade, col.g * shade, col.b * shade)
	for v in [a, b, c]:
		verts.append(v)
		normals.append(nrm)
		colors.append(tint)


func apply(data: Dictionary, size: float) -> void:
	coord = data["coord"]
	samples = data["n"]
	heights = data["heights"]
	props = data["props"]
	position = Vector3(coord.x * size, 0.0, coord.y * size)
	name = "Chunk_%d_%d" % [coord.x, coord.y]
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = data["vertices"]
	arrays[Mesh.ARRAY_NORMAL] = data["normals"]
	arrays[Mesh.ARRAY_COLOR] = data["colors"]
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _ground()
	add_child(mi)
	var body := StaticBody3D.new()
	var shape := HeightMapShape3D.new()
	shape.map_width = samples
	shape.map_depth = samples
	shape.map_data = heights
	var col := CollisionShape3D.new()
	col.shape = shape
	col.scale = Vector3(STEP, 1.0, STEP)
	col.position = Vector3(size * 0.5, 0.0, size * 0.5)
	body.add_child(col)
	add_child(body)
	if data["has_water"]:
		var w := MeshInstance3D.new()
		w.mesh = _water(size)
		w.position = Vector3(size * 0.5, WorldGen.SEA_LEVEL, size * 0.5)
		add_child(w)
	_prop_root = Node3D.new()
	add_child(_prop_root)
	rebuild_props()


func clear_prop(id: int) -> void:
	cleared[id] = true
	hidden[id] = true
	rebuild_props()


func set_hidden(id: int, v: bool) -> void:
	if v:
		hidden[id] = true
	else:
		hidden.erase(id)
	rebuild_props()


## Rebuilds prop visuals (and colliders when near) after props are hidden or shown.
func rebuild_props() -> void:
	for ch in _prop_root.get_children():
		ch.queue_free()
	var by_type := {}
	for id in props.size():
		var p: Dictionary = props[id]
		var t: String = p["type"]
		if cleared.has(id):
			continue
		if hidden.has(id):
			t = Harvest.rule(t).get("left", "")
			if t == "":
				continue
		if not by_type.has(t):
			by_type[t] = []
		by_type[t].append(p)
	for t in by_type:
		var list: Array = by_type[t]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = PropMeshes.get_mesh(t)
		mm.instance_count = list.size()
		for k in list.size():
			var p: Dictionary = list[k]
			var s: float = p["scale"]
			var xf := Transform3D(Basis(Vector3.UP, p["rot"]).scaled(Vector3(s, s, s)), p["pos"] - position)
			mm.set_instance_transform(k, xf)
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		_prop_root.add_child(mmi)
	_prop_body = null
	if _near:
		_add_colliders()


func set_near(v: bool) -> void:
	if v == _near:
		return
	_near = v
	if v:
		_add_colliders()
	elif _prop_body:
		_prop_body.queue_free()
		_prop_body = null


func _add_colliders() -> void:
	_prop_body = StaticBody3D.new()
	for id in props.size():
		if hidden.has(id):
			continue
		var p: Dictionary = props[id]
		if not PropMeshes.COLLIDERS.has(p["type"]):
			continue
		var dims: Array = PropMeshes.COLLIDERS[p["type"]]
		var s: float = p["scale"]
		var cyl := CylinderShape3D.new()
		cyl.radius = dims[0] * s
		cyl.height = dims[1] * s
		var cs := CollisionShape3D.new()
		cs.shape = cyl
		cs.position = p["pos"] - position + Vector3(0, cyl.height * 0.5, 0)
		_prop_body.add_child(cs)
	_prop_root.add_child(_prop_body)


## Terrain height at a world x,z inside this chunk (bilinear between samples).
func height_at(x: float, z: float) -> float:
	var lx := clampf((x - position.x) / STEP, 0.0, samples - 1.001)
	var lz := clampf((z - position.z) / STEP, 0.0, samples - 1.001)
	var i := int(lx)
	var j := int(lz)
	var fx := lx - i
	var fz := lz - j
	var h00 := heights[j * samples + i]
	var h10 := heights[j * samples + i + 1]
	var h01 := heights[(j + 1) * samples + i]
	var h11 := heights[(j + 1) * samples + i + 1]
	return lerpf(lerpf(h00, h10, fx), lerpf(h01, h11, fx), fz)


static func _ground() -> StandardMaterial3D:
	if _ground_material == null:
		_ground_material = StandardMaterial3D.new()
		_ground_material.vertex_color_use_as_albedo = true
		_ground_material.vertex_color_is_srgb = true
		_ground_material.roughness = 1.0
	return _ground_material


static func _water(size: float) -> PlaneMesh:
	if _water_mesh == null:
		_water_mesh = PlaneMesh.new()
		_water_mesh.size = Vector2(size, size)
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.14, 0.42, 0.78, 0.75)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.roughness = 0.15
		m.metallic_specular = 0.8
		_water_mesh.material = m
	return _water_mesh
