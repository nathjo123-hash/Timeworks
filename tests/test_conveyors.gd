extends "res://tests/test_case.gd"
## Stage 10b: belts, splitters, mergers and storage containers.


func _piece(state: WorldState, type: String, cell: Vector2i, dir := Vector2i(1, 0)) -> Dictionary:
	var s := state.add_structure(type, Conveyors.cell_center(cell), Conveyors.rot_for(dir))
	if BuildPieces.is_storage(type):
		s["items"] = []
	return s


func _run(state: WorldState, seconds: float) -> void:
	var grid := Conveyors.index(state)
	var t := 0.0
	while t < seconds:
		Conveyors.tick(state, 0.05, grid)
		t += 0.05


func _count(s: Dictionary, id: String) -> int:
	return Village.chest_inventory(s).count(id)


func test_directions() -> void:
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		assert_eq(Conveyors.dir_of(Conveyors.rot_for(d)), d, "round trip %s" % d)
	assert_eq(Conveyors.dir_of(0.0), Vector2i(0, -1), "unturned faces -z, like everything else")
	assert_eq(Conveyors.left_of(Vector2i(0, -1)), Vector2i(-1, 0))
	assert_eq(Conveyors.right_of(Vector2i(0, -1)), Vector2i(1, 0))
	assert_eq(Conveyors.cell_of(Conveyors.cell_center(Vector2i(-3, 5))), Vector2i(-3, 5))


func test_drawn_belt_path() -> void:
	var p := Conveyors.path_cells(Vector2i(0, 0), Vector2i(3, 2), Vector2i(0, -1))
	assert_eq(p.size(), 6)
	assert_eq(p[0], [Vector2i(0, 0), Vector2i(1, 0)], "along x first")
	assert_eq(p[3], [Vector2i(3, 0), Vector2i(0, 1)], "then turns the corner")
	assert_eq(p[5], [Vector2i(3, 2), Vector2i(0, 1)], "the end carries on the same way")
	var one := Conveyors.path_cells(Vector2i(2, 2), Vector2i(2, 2), Vector2i(-1, 0))
	assert_eq(one, [[Vector2i(2, 2), Vector2i(-1, 0)]], "a single tile faces where you look")
	var back := Conveyors.path_cells(Vector2i(0, 0), Vector2i(-2, 0), Vector2i(0, 1))
	assert_eq(back[0][1], Vector2i(-1, 0), "works backwards too")


func test_belt_carries_into_a_container() -> void:
	var st := WorldState.new()
	var src := _piece(st, "storage_container", Vector2i(0, 0))
	var inv := Village.chest_inventory(src)
	inv.add("log", 6)
	src["items"] = inv.to_data()
	for x in range(1, 4):
		_piece(st, "belt", Vector2i(x, 0), Vector2i(1, 0))
	var dst := _piece(st, "storage_container", Vector2i(4, 0))
	_run(st, 8.0)
	assert_eq(_count(dst, "log"), 6, "every log arrived")
	assert_eq(_count(src, "log"), 0)


func test_belt_waits_when_nothing_takes_it() -> void:
	var st := WorldState.new()
	var b := _piece(st, "belt", Vector2i(0, 0), Vector2i(1, 0))
	b["moving"] = [{"id": "stone", "p": 0.0}]
	_run(st, 3.0)
	assert_eq(Conveyors.moving(b).size(), 1, "the item stays on the belt")
	assert_near(float(Conveyors.moving(b)[0]["p"]), 1.0)
	b["moving"].append({"id": "stone", "p": 0.0})
	_run(st, 3.0)
	assert_near(float(Conveyors.moving(b)[1]["p"]), 1.0 - Conveyors.SPACING, 0.001, "queues up behind")


func test_belts_only_take_from_behind() -> void:
	var st := WorldState.new()
	var b := _piece(st, "belt", Vector2i(0, 0), Vector2i(1, 0))
	assert_true(Conveyors.accepts(b, Vector2i(0, 0), Vector2i(-1, 0)), "from behind")
	assert_true(not Conveyors.accepts(b, Vector2i(0, 0), Vector2i(0, 1)), "not from the side")
	assert_true(not Conveyors.accepts(b, Vector2i(0, 0), Vector2i(1, 0)), "not from the front")
	var m := _piece(st, "merger", Vector2i(5, 5), Vector2i(1, 0))
	assert_true(Conveyors.accepts(m, Vector2i(5, 5), Vector2i(5, 4)), "a merger takes from the side")
	assert_true(not Conveyors.accepts(m, Vector2i(5, 5), Vector2i(6, 5)), "but not from its front")


func test_splitter_shares_out() -> void:
	var st := WorldState.new()
	var src := _piece(st, "storage_container", Vector2i(0, 0))
	var inv := Village.chest_inventory(src)
	inv.add("stone", 9)
	src["items"] = inv.to_data()
	_piece(st, "belt", Vector2i(1, 0), Vector2i(1, 0))
	_piece(st, "splitter", Vector2i(2, 0), Vector2i(1, 0))
	var outs := []
	for d in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		_piece(st, "belt", Vector2i(2, 0) + d, d)
		outs.append(_piece(st, "storage_container", Vector2i(2, 0) + d * 2))
	_run(st, 15.0)
	for o in outs:
		assert_eq(_count(o, "stone"), 3, "each way gets a third")


func test_merger_joins_lines() -> void:
	var st := WorldState.new()
	for z in [-1, 1]:
		var src := _piece(st, "storage_container", Vector2i(2, z * 2))
		var inv := Village.chest_inventory(src)
		inv.add("log" if z < 0 else "stone", 3)
		src["items"] = inv.to_data()
		_piece(st, "belt", Vector2i(2, z), Vector2i(0, -z))
	_piece(st, "merger", Vector2i(2, 0), Vector2i(1, 0))
	_piece(st, "belt", Vector2i(3, 0), Vector2i(1, 0))
	var dst := _piece(st, "storage_container", Vector2i(4, 0))
	_run(st, 12.0)
	assert_eq(_count(dst, "log"), 3)
	assert_eq(_count(dst, "stone"), 3)


func test_conveyors_research_and_saving() -> void:
	for p in Conveyors.TYPES:
		assert_eq(Research.unlocked_by("pieces", p), "conveyors")
		assert_true(BuildPieces.ORDER.has(p))
	assert_eq(int(Research.NODES["conveyors"]["age"]), 6)
	assert_true(BuildPieces.is_storage("storage_container"))
	var a := WorldState.new()
	var b := _piece(a, "belt", Vector2i(0, 0))
	b["moving"] = [{"id": "log", "p": 0.4}]
	var c := WorldState.new()
	c.from_data(JSON.parse_string(JSON.stringify(a.to_data())))
	assert_eq(Conveyors.contents(c.structures[0]), {"log": 1}, "what's riding survives a save")
