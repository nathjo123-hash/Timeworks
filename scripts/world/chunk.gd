class_name Chunk
extends Node3D
## One 32 m square of world: terrain mesh, collision, water and props.
## land holds the ground the player has reshaped here: Vector2i (grid point) -> height.
## build_data() is pure and runs on a worker thread; apply() runs on the main thread.

const STEP := 2.0

var coord := Vector2i.ZERO
var props: Array = []           # from WorldGen.props_for_chunk; index = prop id
var hidden := {}                # prop id -> true while depleted (Stage 2)
var cleared := {}               # prop id -> true when built over (never comes back)
var heights := PackedFloat32Array()
var samples := 0

var _prop_root: Node3D
var _prop_body: StaticBody3D
var _prop_types := {}           # MultiMeshInstance3D -> prop type
var _near := false
var _grass: Node3D
var _grass_data := PackedFloat32Array()
var _shore: Node3D
var _shore_data := {}
var bare: Array = []            # Rect2s in world x, z with no grass (see ChunkManager.cover)


static func build_data(gen: WorldGen, c: Vector2i, size: float, land := {}) -> Dictionary:
	var n := int(size / STEP) + 1
	var ox := c.x * size
	var oz := c.y * size
	# One extra row all round, so slopes and colours match the next chunk along.
	var m := n + 2
	var wide := PackedFloat32Array()
	wide.resize(m * m)
	var paint := PackedColorArray()
	paint.resize(m * m)
	var has_water := false
	for j in m:
		for i in m:
			var x := ox + (i - 1) * STEP
			var z := oz + (j - 1) * STEP
			var h := gen.height(x, z)
			if not land.is_empty():
				h = land.get(Vector2i(roundi(x / STEP), roundi(z / STEP)), h)
			wide[j * m + i] = h
			paint[j * m + i] = gen.ground_colour(gen._biome_at(x, z, h), h)
			if h < WorldGen.SEA_LEVEL:
				has_water = true
	var hs := PackedFloat32Array()
	hs.resize(n * n)
	var verts := PackedVector3Array()
	verts.resize(n * n)
	var normals := PackedVector3Array()
	normals.resize(n * n)
	var colors := PackedColorArray()
	colors.resize(n * n)
	for j in n:
		for i in n:
			var w := (j + 1) * m + i + 1
			var k := j * n + i
			hs[k] = wide[w]
			verts[k] = Vector3(i * STEP, wide[w], j * STEP)
			normals[k] = Vector3(wide[w - 1] - wide[w + 1], 2.0 * STEP, wide[w - m] - wide[w + m]).normalized()
			colors[k] = paint[w] * 0.4 + (paint[w - 1] + paint[w + 1] + paint[w - m] + paint[w + m]) * 0.15
	var index := PackedInt32Array()
	index.resize((n - 1) * (n - 1) * 6)
	var q := 0
	for j in n - 1:
		for i in n - 1:
			var a := j * n + i
			for v in [a, a + 1, a + n, a + 1, a + n + 1, a + n]:
				index[q] = v
				q += 1
	var props_here := gen.props_for_chunk(c.x, c.y, size)
	if not land.is_empty():
		for p in props_here:
			_settle(p, hs, n, ox, oz)
	var data := {
		"coord": c, "n": n, "heights": hs, "vertices": verts, "normals": normals, "index": index,
		"colors": colors, "has_water": has_water, "props": props_here,
		"grass": Grass.build(c, size, n, STEP, hs, normals, colors),
	}
	if has_water:
		data.merge(_water_data(hs, n))
		data["shore"] = Shore.plan(gen, c, size, n, STEP, hs)
	return data


## Puts a prop back on the ground after the ground has moved.
static func _settle(p: Dictionary, hs: PackedFloat32Array, n: int, ox: float, oz: float) -> void:
	if p["type"] == "fishing_spot":
		return
	var at: Vector3 = p["pos"]
	at.y = sample(hs, n, (at.x - ox) / STEP, (at.z - oz) / STEP)
	p["pos"] = at


## Height between grid points; lx and lz count in grid steps.
static func sample(hs: PackedFloat32Array, n: int, lx: float, lz: float) -> float:
	lx = clampf(lx, 0.0, n - 1.001)
	lz = clampf(lz, 0.0, n - 1.001)
	var i := int(lx)
	var j := int(lz)
	return lerpf(lerpf(hs[j * n + i], hs[j * n + i + 1], lx - i), lerpf(hs[(j + 1) * n + i], hs[(j + 1) * n + i + 1], lx - i), lz - j)


## The sea over one chunk: only the squares that are near or under water, each corner knowing its depth.
static func _water_data(hs: PackedFloat32Array, n: int) -> Dictionary:
	var v := PackedVector3Array()
	var col := PackedColorArray()
	var index := PackedInt32Array()
	for j in n:
		for i in n:
			v.append(Vector3(i * STEP, 0.0, j * STEP))
			col.append(Color(clampf((WorldGen.SEA_LEVEL - hs[j * n + i]) / 6.0, 0.0, 1.0), 0, 0))
	for j in n - 1:
		for i in n - 1:
			var a := j * n + i
			if minf(minf(hs[a], hs[a + 1]), minf(hs[a + n], hs[a + n + 1])) < WorldGen.SEA_LEVEL + 0.1:
				index.append_array([a, a + 1, a + n, a + 1, a + n + 1, a + n])
	return {"water_vertices": v, "water_colors": col, "water_index": index}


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
	arrays[Mesh.ARRAY_INDEX] = data["index"]
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = Shaders.material("ground")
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
	if data["has_water"] and not (data["water_index"] as PackedInt32Array).is_empty():
		var wa := []
		wa.resize(Mesh.ARRAY_MAX)
		wa[Mesh.ARRAY_VERTEX] = data["water_vertices"]
		wa[Mesh.ARRAY_COLOR] = data["water_colors"]
		wa[Mesh.ARRAY_INDEX] = data["water_index"]
		var up := PackedVector3Array()
		up.resize((data["water_vertices"] as PackedVector3Array).size())
		up.fill(Vector3.UP)
		wa[Mesh.ARRAY_NORMAL] = up
		var wm := ArrayMesh.new()
		wm.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, wa)
		var w := MeshInstance3D.new()
		w.mesh = wm
		w.material_override = Shaders.material("water")
		w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		w.position.y = WorldGen.SEA_LEVEL
		add_child(w)
	_grass_data = data["grass"]
	_shore_data = data.get("shore", {})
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
	_prop_types.clear()
	var by_type := {}
	for id in props.size():
		var p: Dictionary = props[id]
		var t: String = p["type"]
		if cleared.has(id) or t == "gone":
			continue
		if hidden.has(id):
			t = Harvest.rule(t).get("left", "")
			if t == "":
				continue
		t = PropMeshes.variant(t, id, p["pos"])
		if not by_type.has(t):
			by_type[t] = []
		by_type[t].append(p)
	for t in by_type:
		var list: Array = by_type[t]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = PropMeshes.get_mesh(t) if _near else PropMeshes.far_mesh(t)
		mm.instance_count = list.size()
		for k in list.size():
			var p: Dictionary = list[k]
			var s: float = p["scale"]
			var xf := Transform3D(Basis(Vector3.UP, p["rot"]).scaled(Vector3(s, s, s)), p["pos"] - position)
			mm.set_instance_transform(k, xf)
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.cast_shadow = _shadows()
		_prop_types[mmi] = t
		_prop_root.add_child(mmi)
	_prop_body = null
	if _near:
		_add_colliders()


func set_near(v: bool) -> void:
	if v == _near:
		return
	_near = v
	refresh_grass()
	if _shore != null:
		_shore.queue_free()
		_shore = null
	if v and not _shore_data.is_empty():
		_shore = Shore.node(_shore_data, (samples - 1) * STEP)
		_shore.position.y = WorldGen.SEA_LEVEL
		add_child(_shore)
	for mmi: MultiMeshInstance3D in _prop_types:
		var t: String = _prop_types[mmi]
		mmi.multimesh.mesh = PropMeshes.get_mesh(t) if v else PropMeshes.far_mesh(t)
		mmi.cast_shadow = _shadows()
	if v:
		_add_colliders()
	elif _prop_body:
		_prop_body.queue_free()
		_prop_body = null


func _shadows() -> GeometryInstance3D.ShadowCastingSetting:
	return GeometryInstance3D.SHADOW_CASTING_SETTING_ON if _near else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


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
	return sample(heights, samples, (x - position.x) / STEP, (z - position.z) / STEP)


## Draws the grass again, leaving bare the places something has been built on (world x, z).
func refresh_grass() -> void:
	if _grass:
		_grass.queue_free()
		_grass = null
	if not _near or _grass_data.is_empty():
		return
	var areas := []
	for r in bare:
		areas.append(Rect2(r.position - Vector2(position.x, position.z), r.size))
	var buf := Grass.without(_grass_data, areas)
	if buf.is_empty():
		return
	_grass = Grass.node(buf)
	add_child(_grass)
