extends "res://tests/test_case.gd"
## Stage 9b: the Electric Age's wire, magnets, the power grid and the Dynamo Coil.


func test_new_items_and_recipes() -> void:
	for id in ["copper_wire", "magnet"]:
		assert_true(ItemDB.ITEMS.has(id), "%s is an item" % id)
	for r in ["copper_wire", "magnet"]:
		var rec: Dictionary = Smelting.RECIPES[r]
		assert_eq(rec["machine"], "factory")
		for id in rec["in"]:
			assert_true(ItemDB.ITEMS.has(id), "%s input %s" % [r, id])
		assert_true(int(rec["level"]) <= Skills.MAX_LEVEL)


func test_electric_pieces_are_researched_and_not_machines() -> void:
	for p in ["generator", "power_pole", "street_lamp"]:
		assert_true(BuildPieces.ORDER.has(p), "%s in build order" % p)
		for id in BuildPieces.PIECES[p]["cost"]:
			assert_true(ItemDB.ITEMS.has(id), "%s cost %s" % [p, id])
		assert_true(Research.unlocked_by("pieces", p) != "", "%s unlocked by research" % p)
		assert_true(not BuildPieces.MACHINES.has(p), "%s is not a machine" % p)


func test_electric_research_tree() -> void:
	for id in ["electricity", "generators", "power_lines", "street_lighting", "dynamo_coil"]:
		assert_eq(int(Research.NODES[id]["age"]), 7)
		for need in Research.NODES[id]["needs"]:
			assert_true(Research.ORDER.find(need) < Research.ORDER.find(id), "%s needs %s first" % [id, need])
	assert_eq(Research.unlocked_by("parts", "dynamo_coil"), "dynamo_coil")
	assert_eq(Ages.part_for(7), "dynamo_coil")
	assert_eq(Ages.steps("dynamo_coil").size(), 3)
	for step in Ages.steps("dynamo_coil"):
		for id in step["needs"]:
			assert_true(ItemDB.ITEMS.has(id), "coil step needs %s" % id)


func test_generator_powers_nearby_machines() -> void:
	var st := WorldState.new()
	var kiln := st.add_structure("kiln", Vector3(0, 0, 0), 0.0)
	assert_eq(Machine.boost(kiln, st), 1.0)
	st.add_structure("generator", Vector3(6, 0, 0), 0.0)
	assert_eq(Machine.boost(kiln, st), Machine.ELECTRIC_BOOST)
	st.add_structure("steam_engine", Vector3(-4, 0, 0), 0.0)
	assert_eq(Machine.boost(kiln, st), Machine.ELECTRIC_BOOST, "electricity beats steam")


func test_poles_carry_power_in_a_chain_and_stop_at_a_gap() -> void:
	var st := WorldState.new()
	st.add_structure("generator", Vector3(0, 0, 0), 0.0)
	var far := st.add_structure("furnace", Vector3(40, 0, 0), 0.0)
	assert_eq(Machine.boost(far, st), 1.0, "too far without poles")
	st.add_structure("power_pole", Vector3(12, 0, 0), 0.0)
	assert_eq(Machine.boost(far, st), 1.0, "one pole is not enough")
	st.add_structure("power_pole", Vector3(24, 0, 0), 0.0)
	st.add_structure("power_pole", Vector3(34, 0, 0), 0.0)
	assert_eq(Machine.boost(far, st), Machine.ELECTRIC_BOOST, "the chain reaches")
	assert_eq(Machine.power_points(st).size(), 4)
	# A pole too far from the chain stays dark.
	st.add_structure("power_pole", Vector3(80, 0, 0), 0.0)
	assert_eq(Machine.power_points(st).size(), 4)
	assert_true(not Machine.powered(Vector3(80, 0, 0), st))


func test_poles_without_a_generator_carry_nothing() -> void:
	var st := WorldState.new()
	st.add_structure("power_pole", Vector3(0, 0, 0), 0.0)
	assert_eq(Machine.power_points(st).size(), 0)
	assert_true(not Machine.powered(Vector3(1, 0, 0), st))
