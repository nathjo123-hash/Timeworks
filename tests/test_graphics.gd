extends "res://tests/test_case.gd"
## The look of the world: packed models, merged meshes, grass, pixel effects and shaders.


func test_packed_props_unpack_whole() -> void:
	for set in [ModelsPlants.MODELS, ModelsFar.MODELS]:
		for id in set:
			var a := MeshPack.unpack(set[id])
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			assert_true(v.size() > 20, id)
			assert_eq((a[Mesh.ARRAY_NORMAL] as PackedVector3Array).size(), v.size(), id)
			assert_eq((a[Mesh.ARRAY_COLOR] as PackedColorArray).size(), v.size(), id)
			for n: Vector3 in a[Mesh.ARRAY_NORMAL]:
				if n.length() < 0.9:
					assert_true(false, "%s has a broken normal" % id)
					break


func test_far_props_are_much_lighter() -> void:
	for id in ModelsFar.MODELS:
		var near := PropMeshes.get_mesh(id).get_faces().size()
		var far := PropMeshes.far_mesh(id).get_faces().size()
		assert_true(far * 2 < near, "%s far %d near %d" % [id, far, near])


func test_machine_models() -> void:
	for set in [ModelsFactory.MODELS, ModelsWorks.MODELS, ModelsRocket.MODELS]:
		for id in set:
			var m := MeshPack.painted(id, set[id])
			var box := m.mesh.get_aabb()
			assert_true(box.position.y > -0.1 and box.size.y > 1.5, "%s stands on the ground (%s)" % [id, box])
			var size: Vector3 = BuildPieces.get_piece(id).get("size", Vector3(9, 20, 9))
			assert_true(box.size.x < size.x + 1.4 and box.size.z < size.z + 1.4, "%s fits its plot (%s)" % [id, box.size])
			assert_true(m.mesh == MeshPack.painted(id, set[id]).mesh, "%s shares one mesh" % id)


func test_bake_merges_parts_and_keeps_named_ones() -> void:
	var root := Node3D.new()
	for k in 5:
		var m := MeshInstance3D.new()
		m.mesh = BoxMesh.new()
		m.position.x = k * 2.0
		m.material_override = Player._flat(Structures.BRICK)
		root.add_child(m)
	var lamp := MeshInstance3D.new()
	lamp.name = "Lamp"
	lamp.mesh = BoxMesh.new()
	lamp.material_override = Player._flat(Color.WHITE)
	root.add_child(lamp)
	MeshKit.bake(root)
	assert_eq(root.get_child_count(), 2, "one merged mesh and the lamp")
	assert_true(root.has_node("Lamp"))
	var box := (root.get_node("Baked") as MeshInstance3D).mesh.get_aabb()
	assert_near(box.size.x, 9.0, 0.01)
	assert_near(box.size.y, 1.0, 0.01)
	root.free()


func test_shapes_face_outwards() -> void:
	# Godot shows the side a triangle's points run clockwise on.
	var shapes := {"box": MeshKit.box_arrays(Vector3(1, 2, 3), 0.1), "limb": MeshKit.loft([[0.0, 0.2, 0.2], [0.5, 0.3, 0.3], [1.0, 0.1, 0.1]]),
		"body": MeshKit.loft([[1.0, 0.2, 0.2], [0.5, 0.3, 0.3], [0.0, 0.1, 0.1]], true)}
	for id in shapes:
		var v: PackedVector3Array = shapes[id][0]
		var n: PackedVector3Array = shapes[id][1]
		var idx: PackedInt32Array = shapes[id][2]
		var wrong := 0
		for t in idx.size() / 3:
			var a := v[idx[t * 3]]
			var f := (v[idx[t * 3 + 2]] - a).cross(v[idx[t * 3 + 1]] - a)
			if f.length() > 0.00001 and f.dot(n[idx[t * 3]] + n[idx[t * 3 + 1]] + n[idx[t * 3 + 2]]) < 0.0:
				wrong += 1
		assert_eq(wrong, 0, id)


func test_paint_means_material() -> void:
	assert_eq(MeshKit.kind_of(Structures.BRICK), MeshKit.BRICK)
	assert_eq(MeshKit.kind_of(Structures.STONE), MeshKit.STONE)
	assert_eq(MeshKit.kind_of(Structures.METAL), MeshKit.METAL)
	assert_eq(MeshKit.kind_of(Structures.THATCH), MeshKit.THATCH)
	assert_eq(MeshKit.kind_of(Structures.LOG), MeshKit.WOOD)
	assert_eq(MeshKit.kind_of(Structures.BELT), MeshKit.PLAIN)


func test_grass_grows_on_green_land_but_not_under_buildings() -> void:
	var g := WorldGen.new(515)
	var d := Chunk.build_data(g, Vector2i(0, 0), 32.0)
	var buf: PackedFloat32Array = d["grass"]
	assert_true(buf.size() > 100 * Grass.FLOATS, "grass at the start (%d)" % (buf.size() / Grass.FLOATS))
	var area := Rect2(4, 4, 10, 10)
	var left := Grass.without(buf, [area])
	assert_true(left.size() < buf.size(), "some removed")
	for k in left.size() / Grass.FLOATS:
		if area.has_point(Vector2(left[k * Grass.FLOATS + 3], left[k * Grass.FLOATS + 11])):
			assert_true(false, "grass left under the building")
			break
	var before := Grass.density
	Grass.density = Grass.PER_CHUNK["low"]
	assert_true((Chunk.build_data(g, Vector2i(0, 0), 32.0)["grass"] as PackedFloat32Array).is_empty(), "none on low")
	Grass.density = before


func test_chunk_slopes_and_colours_match_next_door() -> void:
	var g := WorldGen.new(3)
	var a := Chunk.build_data(g, Vector2i(0, 0), 32.0)
	var b := Chunk.build_data(g, Vector2i(1, 0), 32.0)
	var n: int = a["n"]
	for j in n:
		assert_true((a["normals"][j * n + n - 1] as Vector3).is_equal_approx(b["normals"][j * n]), "slope row %d" % j)
		assert_true((a["colors"][j * n + n - 1] as Color).is_equal_approx(b["colors"][j * n]), "colour row %d" % j)


func test_pixel_effects() -> void:
	for set in [FxCombat.SHEETS, FxWorld.SHEETS]:
		for id in set:
			var s: Dictionary = set[id]
			var t := PixelFx.texture_of(id)
			assert_eq(t.get_width(), int(s["w"]) * int(s["cols"]), id)
			assert_eq(t.get_height(), int(s["h"]) * int(s["rows"]), id)
			assert_true(int(s["frames"]) <= int(s["cols"]) * int(s["rows"]), id)
			var f := PixelFx.make(id, 1.0)
			f._process(100.0)
			assert_eq(f.is_queued_for_deletion(), not s["loop"], "%s ends unless it loops" % id)
			f.free()


func test_shaders_load() -> void:
	for id in ["ground", "water", "grass", "surface", "sky", "foliage", "rain", "birds", "butterflies"]:
		assert_true(Shaders.material(id).shader.get_shader_uniform_list().size() >= 0, id)


func test_weather_starts_fine_and_rains_now_and_then() -> void:
	assert_eq(Weather.at(0.0), Vector2.ZERO, "a new world starts sunny")
	var wet := 0
	var cloudy := 0
	for i in 5000:
		var w := Weather.at(i * 20.0)
		assert_true(w.x >= 0.0 and w.x <= 1.0 and w.y <= w.x + 0.001, "it only rains from clouds")
		wet += 1 if w.y > 0.3 else 0
		cloudy += 1 if w.x > 0.5 else 0
	assert_true(wet > 150 and wet < 1000, "wet %d of 5000" % wet)
	assert_true(cloudy > wet, "cloudy %d" % cloudy)


func test_every_tree_is_one_draw_with_cut_out_leaves() -> void:
	for kind in Trees.KINDS:
		for i in Trees.KINDS[kind].size():
			var id: String = kind if i == 0 else "%s@%d" % [kind, i]
			var m := PropMeshes.get_mesh(id) as ArrayMesh
			var far := PropMeshes.far_mesh(id) as ArrayMesh
			assert_eq(m.get_surface_count(), 1, id)
			assert_true(m.surface_get_material(0) is ShaderMaterial, id)
			var a := m.surface_get_arrays(0)
			var n: int = a[Mesh.ARRAY_VERTEX].size() / 3
			var fn: int = far.surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size() / 3
			assert_true(n < 1400 and fn <= 210 and fn < n, "%s: %d near, %d far" % [id, n, fn])
			var cards := 0
			for uv: Vector2 in a[Mesh.ARRAY_TEX_UV]:
				cards += 1 if uv.x > 1.5 else 0
			assert_eq(cards > 0, kind != "dead_tree", id + " has leaves unless it is dead")
			for p: Vector3 in a[Mesh.ARRAY_NORMAL]:
				if absf(p.length() - 1.0) > 0.01:
					assert_true(false, id + " has a bad normal")
					break
			var near_box := m.get_aabb()
			var far_box := far.get_aabb()
			assert_true(near_box.position.y > -0.3 and near_box.end.y < 6.1 and near_box.size.x < 5.0, "%s keeps its size %s" % [id, near_box])
			assert_true(absf(near_box.end.y - far_box.end.y) < 0.35, "%s is as tall from far off" % id)


## A stretch of wood keeps to one or two species, and there is a good mix over the land.
func test_species_grow_in_stands() -> void:
	var all := {}
	for gx in 12:
		for gz in 12:
			var here := {}
			for i in 30:
				here[PropMeshes.variant("oak", i, Vector3(gx * 32.0 + i, 0, gz * 32.0 + (i * 7) % 32))] = true
			assert_true(here.size() <= 2, "at most two species in a stand")
			all.merge(here)
	assert_eq(all.size(), Trees.KINDS["oak"].size())


func test_leaf_picture_has_leaves_and_gaps() -> void:
	var im := LeafArt.texture().get_image()
	assert_true(im.has_mipmaps())
	for t in 4:
		var solid := 0
		for y in range(0, 256, 4):
			for x in range(0, 256, 4):
				solid += 1 if im.get_pixel((t % 2) * 256 + x, (t / 2) * 256 + y).a > 0.5 else 0
		assert_true(solid > 800 and solid < 3300, "tile %d: %d of 4096" % [t, solid])


func test_grass_is_drawn_square_by_square() -> void:
	var buf: PackedFloat32Array = Chunk.build_data(WorldGen.new(515), Vector2i(0, 0), 32.0)["grass"]
	var node := Grass.node(buf)
	var near := 0
	var flowers := 0
	for mi: MultiMeshInstance3D in node.get_children():
		if mi.visibility_range_begin == 0.0:
			if mi.multimesh.mesh == Grass.mesh("flowers"):
				flowers += mi.multimesh.instance_count
			else:
				near += mi.multimesh.instance_count
				var x := {}
				for k in mi.multimesh.instance_count:
					x[mi.multimesh.buffer[k * Grass.FLOATS + 3] < 16.0] = true
				assert_eq(x.size(), 1, "each square keeps to its own half")
	assert_eq(near + flowers, buf.size() / Grass.FLOATS, "every tuft is drawn once close by")
	assert_true(flowers > 0 and flowers < near / 4, "some flowers (%d of %d)" % [flowers, near])
	node.free()


func test_stones_are_whole_and_not_too_heavy() -> void:
	for t in Stones.TYPES:
		for k in int(Stones.SHAPES.get(t, 1)):
			var id: String = t if k == 0 else "%s@%d" % [t, k]
			var m := PropMeshes.get_mesh(id) as ArrayMesh
			var box := m.get_aabb()
			assert_eq(m.get_surface_count(), 1, id)
			assert_true(box.position.y < 0.05 and box.end.y > 0.05, "%s sits in the ground (%s)" % [id, box])
			assert_true(m.surface_get_array_index_len(0) / 3 < 3000, "%s: %d triangles" % [id, m.surface_get_array_index_len(0) / 3])
			for n: Vector3 in m.surface_get_arrays(0)[Mesh.ARRAY_NORMAL]:
				if absf(n.length() - 1.0) > 0.02:
					assert_true(false, id + " has a bad normal")
					break
