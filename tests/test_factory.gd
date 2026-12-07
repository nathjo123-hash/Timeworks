extends "res://tests/test_case.gd"
## Stage 10c: miners, smelters, constructors and assemblers on the belt grid.


func _piece(state: WorldState, type: String, cell: Vector2i, dir := Vector2i(1, 0)) -> Dictionary:
	var s := state.add_structure(type, Conveyors.cell_center(cell), Conveyors.rot_for(dir))
	if BuildPieces.is_storage(type):
		s["items"] = []
	return s


func _run(state: WorldState, seconds: float) -> void:
	var grid := Conveyors.index(state)
	Factory.refresh_power(state, grid)
	var t := 0.0
	while t < seconds:
		Conveyors.tick(state, 0.05, grid)
		t += 0.05


func _count(s: Dictionary, id: String) -> int:
	return Village.chest_inventory(s).count(id)


func _engine(state: WorldState, cell: Vector2i) -> void:
	state.add_structure("steam_engine", Conveyors.cell_center(cell), 0.0)


func test_ore_under_a_miner() -> void:
	var props := [{"type": "pine", "pos": Vector3(1, 0, 1)}, {"type": "iron_rock", "pos": Vector3(1.5, 0, 0.5)},
		{"type": "copper_rock", "pos": Vector3(4, 0, 4)}]
	assert_eq(Factory.ore_near(props, Vector3(1, 0, 1)), "iron_ore", "the nearest ore rock, not the tree")
	assert_eq(Factory.ore_near(props, Vector3(10, 0, 10)), "", "nothing near")
	assert_eq(Factory.ore_near([{"type": "rock", "pos": Vector3.ZERO}], Vector3(0.5, 0, 0)), "stone")


func test_no_power_no_work() -> void:
	var st := WorldState.new()
	var miner := _piece(st, "miner", Vector2i(0, 0))
	miner["ore"] = "copper_ore"
	_run(st, 20.0)
	assert_true(Factory.made(miner).is_empty(), "a miner without power does nothing")
	assert_true(Factory.problem(miner).begins_with("No power"))


func test_miner_fills_a_container_along_a_belt() -> void:
	var st := WorldState.new()
	_engine(st, Vector2i(0, 3))
	var miner := _piece(st, "miner", Vector2i(0, 0))
	miner["ore"] = "copper_ore"
	_piece(st, "belt", Vector2i(1, 0))
	_piece(st, "belt", Vector2i(2, 0))
	var box := _piece(st, "storage_container", Vector2i(3, 0))
	_run(st, 30.0)
	assert_eq(float(miner["power"]), Factory.STEAM, "steam engine close by")
	var n := _count(box, "copper_ore")
	assert_true(n >= 5 and n <= 8, "about one ore every 4 s reached the container (got %d)" % n)


func test_electric_is_twice_as_fast() -> void:
	var st := WorldState.new()
	st.add_structure("generator", Conveyors.cell_center(Vector2i(0, 3)), 0.0)
	var miner := _piece(st, "miner", Vector2i(0, 0))
	miner["ore"] = "coal"
	var box := _piece(st, "storage_container", Vector2i(1, 0))
	_run(st, 20.5)
	assert_eq(float(miner["power"]), Factory.ELECTRIC)
	assert_eq(_count(box, "coal"), 10, "one coal every 2 s straight into the container in front")


func test_miner_stops_when_full() -> void:
	var st := WorldState.new()
	_engine(st, Vector2i(0, 3))
	var miner := _piece(st, "miner", Vector2i(0, 0))
	miner["ore"] = "stone"
	_run(st, 120.0)
	assert_eq(Factory._total(Factory.made(miner)), Factory.BUFFER, "keeps no more than the buffer")
	assert_true(Factory.problem(miner).begins_with("Full"))


func test_smelter_line() -> void:
	# Container of ore -> belt -> smelter -> belt -> container.
	var st := WorldState.new()
	_engine(st, Vector2i(2, 3))
	var src := _piece(st, "storage_container", Vector2i(0, 0))
	var inv := Village.chest_inventory(src)
	inv.add("iron_ore", 4)
	src["items"] = inv.to_data()
	_piece(st, "belt", Vector2i(1, 0))
	var sm := _piece(st, "smelter", Vector2i(2, 0))
	_piece(st, "belt", Vector2i(3, 0))
	var dst := _piece(st, "storage_container", Vector2i(4, 0))
	_run(st, 10.0)
	assert_eq(_count(dst, "iron_bar"), 0, "no recipe picked, nothing made")
	assert_eq(Factory.problem(sm), "Pick something to make")
	Factory.set_recipe(sm, "m_iron_bar")
	_run(st, 40.0)
	assert_eq(_count(dst, "iron_bar"), 4, "every ore became a bar")
	assert_eq(_count(src, "iron_ore"), 0)


func test_machine_only_takes_what_its_recipe_needs() -> void:
	var st := WorldState.new()
	var sm := _piece(st, "smelter", Vector2i(0, 0), Vector2i(1, 0))
	Factory.set_recipe(sm, "m_copper_bar")
	var cell := Vector2i(0, 0)
	assert_true(Conveyors.accepts(sm, cell, Vector2i(-1, 0), "copper_ore"), "from behind")
	assert_true(Conveyors.accepts(sm, cell, Vector2i(0, 1), "copper_ore"), "from the side")
	assert_true(not Conveyors.accepts(sm, cell, Vector2i(1, 0), "copper_ore"), "never through the front")
	assert_true(not Conveyors.accepts(sm, cell, Vector2i(-1, 0), "tin_ore"), "not tin")
	assert_true(Conveyors.push(sm, cell, Vector2i(-1, 0), "copper_ore"))
	assert_true(Conveyors.push(sm, cell, Vector2i(-1, 0), "copper_ore"))
	assert_true(not Conveyors.push(sm, cell, Vector2i(-1, 0), "copper_ore"), "holds two batches at most")


func test_assembler_two_inputs_from_containers_beside_it() -> void:
	var st := WorldState.new()
	_engine(st, Vector2i(1, 3))
	var asm := _piece(st, "assembler", Vector2i(1, 0), Vector2i(1, 0))
	Factory.set_recipe(asm, "m_steel_bar")
	var a := _piece(st, "storage_container", Vector2i(0, 0))
	var ia := Village.chest_inventory(a)
	ia.add("iron_bar", 3)
	a["items"] = ia.to_data()
	var b := _piece(st, "storage_container", Vector2i(1, 1))
	var ib := Village.chest_inventory(b)
	ib.add("coal", 3)
	b["items"] = ib.to_data()
	var out := _piece(st, "storage_container", Vector2i(2, 0))
	_run(st, 40.0)
	assert_eq(_count(out, "steel_bar"), 3, "three steel bars made from iron and coal")


func test_changing_recipe_hands_back_inputs() -> void:
	var st := WorldState.new()
	var c := _piece(st, "constructor", Vector2i(0, 0))
	Factory.set_recipe(c, "m_copper_wire")
	Factory.take(c, "copper_bar")
	var back := Factory.set_recipe(c, "m_steel_plate")
	assert_eq(back, {"copper_bar": 1})
	assert_true(Factory.held(c).is_empty())


func test_contents_come_back_on_removal() -> void:
	var st := WorldState.new()
	var c := _piece(st, "constructor", Vector2i(0, 0))
	c["buf"] = {"steel_bar": 2}
	c["made"] = {"steel_plate": 3}
	assert_eq(Conveyors.contents(c), {"steel_bar": 2, "steel_plate": 3})


func test_every_recipe_uses_real_items() -> void:
	for id in Factory.RECIPES:
		var r := Factory.recipe(id)
		assert_true(Factory.is_factory(r["machine"]), id)
		for key in ["in", "out"]:
			for item in r[key]:
				assert_true(ItemDB.get_item(item).has("name"), "%s: %s exists" % [id, item])
	for t in ["smelter", "constructor", "assembler"]:
		assert_true(Factory.recipes_for(t).size() >= 3, "%s has recipes" % t)


func test_planned_miner_keeps_its_ore() -> void:
	var st := WorldState.new()
	var g := st.add_ghost("miner", Vector3(1, 0, 1), 0.0, BuildPieces.PIECES["miner"]["cost"])
	g["ore"] = "iron_ore"
	var back := WorldState.new()
	back.from_data(JSON.parse_string(JSON.stringify(st.to_data())))
	assert_eq(back.ghosts[0].get("ore", ""), "iron_ore", "saved and loaded")
	var s := Ghosts.complete(back, back.ghosts[0])
	assert_eq(s.get("ore", ""), "iron_ore", "the finished miner digs it")
