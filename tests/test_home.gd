extends "res://tests/test_case.gd"


func _s(type: String, x: float, z: float, y := 0.0) -> Dictionary:
	return {"type": type, "pos": [x, y, z], "rot": 0.0}


func test_comfort_counts_each_thing_once() -> void:
	var bed := _s("bed", 1, 1)
	assert_eq(Comfort.score([bed], Vector3(1, 0, 1)), 0)
	var home := [bed, _s("fur_rug", 1, 1), _s("fur_rug", 3, 1), _s("chair", 2, 2)]
	assert_eq(Comfort.score(home, Vector3(1, 0, 1)), 5)
	home.append(_s("roof", 2, 2))
	assert_eq(Comfort.score(home, Vector3(1, 0, 1)), 5 + Comfort.ROOF)
	home.append(_s("sofa", 30, 2))
	assert_eq(Comfort.score(home, Vector3(1, 0, 1)), 5 + Comfort.ROOF, "too far from the bed")
	home[3]["paint"] = 4
	assert_eq(Comfort.score(home, Vector3(1, 0, 1)), 5 + Comfort.ROOF + Comfort.PAINTED)


func test_a_better_home_rests_you_more() -> void:
	var a := Vitals.new()
	var b := Vitals.new()
	a.health = 10.0
	b.health = 10.0
	a.rest(0)
	b.rest(40)
	assert_true(b.health > a.health)
	a.health = 50.0
	b.health = 50.0
	a.tick(10.0)
	b.tick(10.0)
	assert_true(b.health > a.health, "heals faster while rested")
	var c := Vitals.new()
	c.from_data(b.to_data())
	assert_near(c.rested, b.rested, 0.01)
	b.rested = 0.0
	b.health = 50.0
	b.tick(10.0)
	assert_near(b.health, a.health, 0.01, "back to normal once it wears off")


func test_furniture_opens_with_the_ages() -> void:
	var r := Research.new()
	var last := 0
	for age in range(1, 10):
		var n := BuildPieces.available(r, age).filter(func(id: String) -> bool: return BuildPieces.is_furniture(id)).size()
		assert_true(n > last or age == 9 and n > last, "age %d brings something new" % age)
		last = n
	assert_true(not BuildPieces.available(r, 7).has("tv"))
	assert_true(BuildPieces.available(r, 8).has("tv"))


func test_every_piece_is_on_one_tab() -> void:
	var seen := {}
	for g in BuildPieces.GROUPS:
		for id in g[1]:
			assert_true(not seen.has(id), id + " is on two tabs")
			assert_true(BuildPieces.is_piece(id), id)
			seen[id] = true
	for id in BuildPieces.ORDER:
		assert_true(seen.has(id), id + " has no tab")


func test_every_furniture_piece_has_a_model() -> void:
	for id in BuildPieces.PIECES:
		if BuildPieces.is_furniture(id):
			var root := Node3D.new()
			Furniture.build(root, id)
			assert_true(root.get_child_count() > 1, id)
			Furniture.paint(root, 5)
			root.free()


func test_flatten_and_raise() -> void:
	var flat := func(_x: float, _z: float) -> float: return 3.0
	var p := Land.plan("raise", Vector3(6, 0, 6), 3.0, [], flat, flat)
	assert_eq(p["points"].size(), 9)
	assert_near(p["points"][Vector2i(3, 3)], 3.5, 0.001)
	p = Land.plan("flatten", Vector3(6, 0, 6), 3.0, [], flat, flat)
	assert_true(p["points"].is_empty() and p["reason"] != "", "already level")
	p = Land.plan("flatten", Vector3(6, 0, 6), 5.0, [], flat, flat)
	assert_near(p["points"][Vector2i(2, 2)], 5.0, 0.001)
	assert_true(Land.plan("flatten", Vector3(6, 0, 6), -1.0, [], flat, flat)["points"].is_empty(), "not from the water")
	# The points under a building stay put.
	p = Land.plan("raise", Vector3(6, 0, 6), 3.0, [_s("foundation", 10, 6)], flat, flat)
	assert_eq(p["points"].size(), 6)
	assert_true(Land.plan("raise", Vector3(6, 0, 6), 3.0, [_s("foundation", 6, 6)], flat, flat)["points"].is_empty())


func test_shaped_ground_joins_up_and_saves() -> void:
	var g := WorldGen.new(9)
	var w := WorldState.new()
	for j in range(-1, 2):
		w.land[Vector2i(16, 8 + j)] = 9.0   # right on the line between two chunks
	var again := WorldState.new()
	again.from_data(JSON.parse_string(JSON.stringify(w.to_data())))
	assert_near(again.land[Vector2i(16, 8)], 9.0, 0.001)
	var a := Chunk.build_data(g, Vector2i(0, 0), 32.0, w.land)
	var b := Chunk.build_data(g, Vector2i(1, 0), 32.0, w.land)
	assert_near(a["heights"][8 * 17 + 16], 9.0, 0.001)
	assert_near(b["heights"][8 * 17], 9.0, 0.001)
	assert_true((a["normals"][8 * 17 + 16] as Vector3).is_equal_approx(b["normals"][8 * 17]))
	for p in a["props"]:
		if p["type"] != "fishing_spot":
			assert_near(p["pos"].y, Chunk.sample(a["heights"], 17, p["pos"].x / 2.0, p["pos"].z / 2.0), 0.01, "props sit on the new ground")


func test_hanging_and_cells() -> void:
	var s := BuildGrid.snap("sofa", Vector3(3.2, 0, 1.7), 3)
	assert_eq(s["pos"], Vector3(3.5, 0, 1.5))
	assert_near(s["rot"], PI * 1.5, 0.001)
	assert_true(not BuildGrid.conflicts("chair", Vector3(1, 0, 1), 0.0, [_s("fur_rug", 1, 1)]), "chairs stand on rugs")
	assert_true(BuildGrid.conflicts("chair", Vector3(1, 0, 1), 0.0, [_s("dining_table", 1, 1)]))
