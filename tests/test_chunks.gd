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


func test_paths_wear_in_and_grow_back() -> void:
	var t := Trodden.new()
	t.state = WorldState.new()
	t.player = Player.new()
	assert_eq(t.worn(3.0, -3.0), 0.0)
	var before := 0.0
	for walk in 40:
		t._last.clear()
		for k in 41:
			t._follow("you", Vector3(-10.0 + k * 0.5, 0, -3.1), Trodden.YOU)
		if walk == 1:
			before = t.worn(0.0, -3.1)
	assert_true(before > 0.0 and before < 0.2, "a couple of walks hardly show (%.2f)" % before)
	assert_true(t.worn(0.0, -3.1) > 0.7, "forty wear it bare (%.2f)" % t.worn(0.0, -3.1))
	assert_eq(t.worn(0.0, 0.0), 0.0, "and only where feet went")
	assert_eq(t.worn(-9.0, -3.1) > 0.7, true, "across the edge of a square too")
	var back := Trodden.new()
	back.state = t.state
	back.from_data(JSON.parse_string(JSON.stringify(t.to_data())))
	assert_near(back.worn(0.0, -3.1), t.worn(0.0, -3.1))
	var was := t.worn(0.0, -3.1)
	t.state.clock += Trodden.FADE_EVERY * 20.0
	for k in 4:
		t._grow_back()
	assert_true(t.worn(0.0, -3.1) < was - 0.05, "it grows back when nobody comes")
	t._last["you"] = Vector3.ZERO
	t._follow("you", Vector3(50, 0, 50), Trodden.YOU)
	assert_eq(t.worn(25.0, 25.0), 0.0, "waking up at home leaves no trail")
	t.player.free()
	t.free()
	back.free()


func test_new_homes_get_a_track_to_the_totem() -> void:
	var t := Trodden.new()
	t.state = WorldState.new()
	t.player = Player.new()
	t.state.add_structure("totem", Vector3(100, 2, 100), 0.0)
	t.state.add_structure("home", Vector3(100, 2, 88), 0.0)
	t.state.add_structure("home", Vector3(300, 2, 300), 0.0)
	t._find_new()
	assert_eq(t._queue.size(), 1, "one that far off is somebody else's village")
	while not t._queue.is_empty():
		t._lead(t._queue.pop_front())
	assert_true(t.worn(100.0, 91.0) > 0.4 or t.worn(100.5, 91.0) > 0.4, "worn outside the door")
	assert_true(t.worn(100.0, 98.7) > 0.4, "and at the totem")
	t._find_new()
	assert_eq(t._queue.size(), 0, "only once")
	t.player.free()
	t.free()


func test_a_big_village_gets_its_tracks_without_a_stutter() -> void:
	var t := Trodden.new()
	t.state = WorldState.new()
	t.player = Player.new()
	t.state.add_structure("totem", Vector3.ZERO, 0.0)
	for i in 100:
		var p := Vector3((i % 10 - 5) * 9.0 + 4.0, 0, (i / 10 - 5) * 9.0 + 4.0)
		t.state.add_structure("home", p, Housing.facing(Vector3.ZERO, p))
		for k in 15:
			t.state.add_structure("wall", p + Vector3(k, 0, 90), 0.0)
	var clock := Time.get_ticks_usec()
	t._find_new()
	var first := Time.get_ticks_usec() - clock
	var worst := 0
	var n := t._queue.size()
	while not t._queue.is_empty():
		clock = Time.get_ticks_usec()
		t._lead(t._queue.pop_front())
		worst = maxi(worst, Time.get_ticks_usec() - clock)
	assert_true(n > 70)
	assert_true(worst < 30000, "the slowest took %d us" % worst)
	t.player.free()
	t.free()
