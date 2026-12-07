extends "res://tests/test_case.gd"
## Stage 9c: the Modern Age's concrete, roads, glass, circuit boards and the Navigation Computer.


func test_new_items_and_recipes() -> void:
	for id in ["cement", "asphalt", "glass", "circuit_board"]:
		assert_true(ItemDB.ITEMS.has(id), "%s is an item" % id)
		var rec: Dictionary = Smelting.RECIPES[id]
		assert_true(Smelting.MACHINES.has(rec["machine"]), "%s machine" % id)
		for need in rec["in"]:
			assert_true(ItemDB.ITEMS.has(need), "%s input %s" % [id, need])
		assert_true(int(rec["level"]) <= Skills.MAX_LEVEL)


func test_modern_pieces_are_researched() -> void:
	for p in ["concrete_floor", "road", "concrete_wall", "glass_wall", "apartment_block", "radio_mast"]:
		assert_true(BuildPieces.ORDER.has(p), "%s in build order" % p)
		for id in BuildPieces.PIECES[p]["cost"]:
			assert_true(ItemDB.ITEMS.has(id), "%s cost %s" % [p, id])
		var by := Research.unlocked_by("pieces", p)
		assert_true(by != "" and int(Research.NODES[by]["age"]) == 8, "%s unlocked by Modern research" % p)


func test_roads_and_concrete_are_floors() -> void:
	assert_true(BuildPieces.is_floor("road"))
	assert_true(BuildPieces.is_floor("concrete_floor"))
	assert_true(not BuildPieces.is_floor("concrete_wall"))


func test_modern_research_and_part() -> void:
	for id in ["concrete", "roads", "glassworks", "electronics", "navigation_computer"]:
		assert_eq(int(Research.NODES[id]["age"]), 8)
		for need in Research.NODES[id]["needs"]:
			assert_true(Research.ORDER.find(need) < Research.ORDER.find(id), "%s needs %s first" % [id, need])
		for item in Research.NODES[id]["cost"]:
			assert_true(ItemDB.ITEMS.has(item), "%s costs %s" % [id, item])
	assert_eq(Ages.part_for(8), "navigation_computer")
	assert_eq(Ages.steps("navigation_computer").size(), 3)
	for step in Ages.steps("navigation_computer"):
		for id in step["needs"]:
			assert_true(ItemDB.ITEMS.has(id), "computer step needs %s" % id)
