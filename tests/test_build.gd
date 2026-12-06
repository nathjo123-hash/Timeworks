extends "res://tests/test_case.gd"


func test_foundation_snaps_to_4m_cells() -> void:
	var s := BuildGrid.snap("foundation", Vector3(5.3, 0, -1.2), 0)
	assert_eq(s["pos"], Vector3(6, 0, -2))


func test_wall_snaps_to_edges() -> void:
	var a := BuildGrid.snap("wall", Vector3(5.3, 0, 3.1), 0)
	assert_eq(a["pos"], Vector3(6, 0, 4))
	assert_near(a["rot"], 0.0)
	var b := BuildGrid.snap("wall", Vector3(5.3, 0, 3.1), 1)
	assert_eq(b["pos"], Vector3(4, 0, 2))
	assert_near(b["rot"], PI / 2.0)


func test_small_objects_snap_to_2m() -> void:
	var s := BuildGrid.snap("chest", Vector3(-0.4, 0, 2.9), 0)
	assert_eq(s["pos"], Vector3(-1, 0, 3))


func test_footprint_rotates() -> void:
	var r0 := BuildGrid.footprint("wall", Vector3(6, 0, 4), 0.0)
	var r1 := BuildGrid.footprint("wall", Vector3(4, 0, 2), PI / 2.0)
	assert_true(r0.size.x > r0.size.y)
	assert_true(r1.size.y > r1.size.x)


func test_overlap_refused() -> void:
	var existing := [{"type": "foundation", "pos": [2.0, 0.0, 2.0], "rot": 0.0}]
	assert_true(BuildGrid.conflicts("foundation", Vector3(2, 0, 2), 0.0, existing))
	assert_true(not BuildGrid.conflicts("foundation", Vector3(6, 0, 2), 0.0, existing))
	assert_true(not BuildGrid.conflicts("wall", Vector3(2, 0, 4), 0.0, existing), "walls sit on foundation edges")


func test_walls_and_objects_conflict() -> void:
	var existing := [{"type": "wall", "pos": [2.0, 0.0, 4.0], "rot": 0.0}]
	assert_true(BuildGrid.conflicts("chest", Vector3(1, 0, 4), 0.0, existing))


func test_every_piece_costs_known_items() -> void:
	for id in BuildPieces.PIECES:
		var p: Dictionary = BuildPieces.PIECES[id]
		for item in p["cost"]:
			assert_true(ItemDB.exists(item), "%s costs %s" % [id, item])


func test_locked_pieces_hidden() -> void:
	var r := Research.new()
	var open := BuildPieces.available(r)
	assert_true(open.has("fire_circle"), "fire circle needs no research")
	assert_true(not open.has("stone_wall"))
	assert_true(not open.has("reed_basket"))
	r.done = ["stone_tools", "stone_building", "weaving"]
	open = BuildPieces.available(r)
	assert_true(open.has("stone_wall") and open.has("stone_floor") and open.has("reed_basket"))


func test_stone_floor_holds_a_roof() -> void:
	assert_true(BuildPieces.is_floor("stone_floor"))
	assert_true(BuildPieces.is_storage("reed_basket"))


func test_wreck_not_removable() -> void:
	assert_true(not BuildPieces.is_piece("time_machine"), "not a build piece, so build mode can't remove it")
	var w := WorldState.new()
	w.add_structure("time_machine", Vector3(8, 0, 8), 0.0)
	assert_true(BuildGrid.conflicts("chest", Vector3(8, 0, 8), 0.0, w.structures), "can't build on the wreck")


func test_renaissance_pieces_are_buildable_and_listed() -> void:
	for id in ["track", "ore_cart", "grand_exchange"]:
		assert_true(BuildPieces.is_piece(id), id)
		assert_true(BuildPieces.ORDER.has(id), id)
		for item in BuildPieces.PIECES[id]["cost"]:
			assert_true(ItemDB.exists(item), "%s cost item %s" % [id, item])
	assert_true(BuildPieces.available(null).has("grand_exchange"))
