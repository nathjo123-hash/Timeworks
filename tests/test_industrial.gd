extends "res://tests/test_case.gd"
## Stage 9a: the Industrial Age's coal, machines, research and the Pressure Drive.


func test_new_items_exist() -> void:
	for id in ["coal", "steel_plate", "piston"]:
		assert_true(ItemDB.ITEMS.has(id), "%s is an item" % id)


func test_industrial_recipes_use_known_items_and_machines() -> void:
	for r in ["coal_steel", "steel_plate", "gear_press", "piston"]:
		var rec: Dictionary = Smelting.RECIPES[r]
		assert_true(Smelting.MACHINES.has(rec["machine"]), "%s machine" % r)
		for id in rec["in"]:
			assert_true(ItemDB.ITEMS.has(id), "%s input %s" % [r, id])
		for id in rec["out"]:
			assert_true(ItemDB.ITEMS.has(id), "%s output %s" % [r, id])
		assert_true(Skills.NAMES.has(rec["skill"]), "%s skill" % r)
		assert_true(int(rec["level"]) <= Skills.MAX_LEVEL, "%s level" % r)


func test_new_pieces_are_buildable_and_unlocked_by_research() -> void:
	for p in ["steam_engine", "foundry", "factory"]:
		assert_true(BuildPieces.PIECES.has(p), "%s piece" % p)
		assert_true(BuildPieces.ORDER.has(p), "%s in build order" % p)
		for id in BuildPieces.PIECES[p]["cost"]:
			assert_true(ItemDB.ITEMS.has(id), "%s cost %s" % [p, id])
		assert_true(Research.unlocked_by("pieces", p) != "", "%s unlocked by research" % p)
	assert_true(BuildPieces.MACHINES.has("foundry") and BuildPieces.MACHINES.has("factory"))
	assert_true(not BuildPieces.MACHINES.has("steam_engine"), "the engine drives machines, it is not one")


func test_industrial_research_tree() -> void:
	for id in ["coal_mining", "steam_power", "steelworks", "mass_production", "pressure_drive"]:
		assert_true(Research.ORDER.has(id), "%s in order" % id)
		assert_eq(int(Research.NODES[id]["age"]), 6)
		for need in Research.NODES[id]["needs"]:
			assert_true(Research.ORDER.find(need) < Research.ORDER.find(id), "%s needs %s first" % [id, need])
	var r := Research.new()
	assert_true(not (r.prop_unlocked("coal_rock")))
	r.done.append("coal_mining")
	assert_true(r.prop_unlocked("coal_rock"))
	assert_true(not (r.part_unlocked("pressure_drive")))
	r.done.append("pressure_drive")
	assert_true(r.part_unlocked("pressure_drive"))


func test_pressure_drive_part_and_coal_harvest() -> void:
	assert_true(Ages.PARTS.has("pressure_drive"))
	for step in Ages.PARTS["pressure_drive"]["steps"]:
		for id in step["needs"]:
			assert_true(ItemDB.ITEMS.has(id), "drive step needs %s" % id)
	var rule: Dictionary = Harvest.RULES["coal_rock"]
	assert_eq(rule["item"], "coal")
	assert_eq(rule["research"], "coal_mining")


func test_steam_engine_boost_beats_waterwheel_and_has_range() -> void:
	var st := WorldState.new()
	var kiln := st.add_structure("kiln", Vector3(0, 0, 0), 0.0)
	assert_eq(Machine.boost(kiln, st), 1.0)
	st.add_structure("waterwheel", Vector3(5, 0, 0), 0.0)
	assert_eq(Machine.boost(kiln, st), Machine.WHEEL_BOOST)
	st.add_structure("steam_engine", Vector3(-5, 0, 0), 0.0)
	assert_eq(Machine.boost(kiln, st), Machine.ENGINE_BOOST)
	var far := st.add_structure("furnace", Vector3(100, 0, 0), 0.0)
	assert_eq(Machine.boost(far, st), 1.0)


func test_coal_sites_far_out_and_deterministic() -> void:
	var gen := WorldGen.new(42)
	var sites := 0
	var rocks := 0
	for cx in range(-14, 15):
		for cz in range(-14, 15):
			var a := gen.coal_site(cx, cz, 64.0)
			assert_eq(a, gen.coal_site(cx, cz, 64.0))
			if a.is_empty():
				continue
			sites += 1
			var p: Vector3 = a["pos"]
			assert_true(p.x * p.x + p.z * p.z >= WorldGen.IRON_MIN_DIST * WorldGen.IRON_MIN_DIST, "coal near spawn")
			for q in gen.props_for_chunk(cx, cz, 64.0):
				if q["type"] == "coal_rock":
					rocks += 1
	assert_true(sites > 0, "some coal sites")
	assert_true(rocks > 0, "some coal rocks")


func test_iron_sites_unchanged_by_coal() -> void:
	# Coal is appended last, so the other props of a chunk keep their order.
	var gen := WorldGen.new(42)
	for cx in range(-6, 7):
		var props := gen.props_for_chunk(cx, 5, 64.0)
		var seen_coal := false
		for q in props:
			if q["type"] == "coal_rock":
				seen_coal = true
			else:
				assert_true(not seen_coal, "coal comes after everything else")
