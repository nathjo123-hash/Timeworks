extends "res://tests/test_case.gd"


func test_height_is_deterministic() -> void:
	var a := WorldGen.new(42)
	var b := WorldGen.new(42)
	assert_eq(a.height(123.0, -456.0), b.height(123.0, -456.0))


func test_spawn_is_land() -> void:
	for s in [1, 2, 3, 99, 12345]:
		var g := WorldGen.new(s)
		assert_true(g.height(0, 0) > 1.0, "seed %d height %f" % [s, g.height(0, 0)])
		assert_eq(g.biome(0, 0), WorldGen.Biome.GRASSLAND, "seed %d" % s)


func test_biomes_vary() -> void:
	var g := WorldGen.new(7)
	var seen := {}
	for i in range(-20, 21):
		for j in range(-20, 21):
			seen[g.biome(i * 100.0, j * 100.0)] = true
	assert_true(seen.size() >= 5, "only %d biomes" % seen.size())


func test_props_deterministic() -> void:
	var a := WorldGen.new(5).props_for_chunk(3, -2, 32.0)
	var b := WorldGen.new(5).props_for_chunk(3, -2, 32.0)
	assert_eq(a.size(), b.size())
	assert_eq(a, b)


func test_props_inside_chunk() -> void:
	var g := WorldGen.new(5)
	for c in [Vector2i(0, 0), Vector2i(-3, 4), Vector2i(10, -10)]:
		for p in g.props_for_chunk(c.x, c.y, 32.0):
			var pos: Vector3 = p["pos"]
			assert_true(pos.x >= c.x * 32.0 and pos.x < (c.x + 1) * 32.0, "x in chunk")
			assert_true(pos.z >= c.y * 32.0 and pos.z < (c.y + 1) * 32.0, "z in chunk")


func test_some_props_exist() -> void:
	var g := WorldGen.new(11)
	var total := 0
	for i in range(-3, 4):
		for j in range(-3, 4):
			total += g.props_for_chunk(i, j, 32.0).size()
	assert_true(total > 50, "props %d" % total)
