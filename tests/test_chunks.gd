extends "res://tests/test_case.gd"


func test_chunk_coord_negative() -> void:
	assert_eq(ChunkManager.chunk_coord(Vector3(-0.1, 0, -0.1)), Vector2i(-1, -1))
	assert_eq(ChunkManager.chunk_coord(Vector3(-32.0, 0, 0)), Vector2i(-1, 0))
	assert_eq(ChunkManager.chunk_coord(Vector3(-32.1, 0, 0)), Vector2i(-2, 0))


func test_chunk_coord_positive() -> void:
	assert_eq(ChunkManager.chunk_coord(Vector3(0, 0, 0)), Vector2i(0, 0))
	assert_eq(ChunkManager.chunk_coord(Vector3(31.9, 0, 64.0)), Vector2i(0, 2))


func test_wanted_chunks_radius_one() -> void:
	var w := ChunkManager.wanted_chunks(Vector2i(5, -3), 1)
	assert_eq(w.size(), 9)
	assert_eq(w[0], Vector2i(5, -3))


func test_chunk_edges_match() -> void:
	var g := WorldGen.new(3)
	var a := Chunk.build_data(g, Vector2i(0, 0), 32.0)
	var b := Chunk.build_data(g, Vector2i(1, 0), 32.0)
	var n: int = a["n"]
	var ha: PackedFloat32Array = a["heights"]
	var hb: PackedFloat32Array = b["heights"]
	for j in n:
		assert_near(ha[j * n + (n - 1)], hb[j * n + 0], 0.0001, "row %d" % j)


func test_chunk_data_has_mesh_arrays() -> void:
	var d := Chunk.build_data(WorldGen.new(3), Vector2i(2, 2), 32.0)
	var verts: PackedVector3Array = d["vertices"]
	assert_eq(verts.size(), 17 * 17)
	assert_eq((d["index"] as PackedInt32Array).size(), 16 * 16 * 6)
	assert_eq((d["colors"] as PackedColorArray).size(), verts.size())
