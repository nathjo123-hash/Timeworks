extends "res://tests/test_case.gd"
## Stage 10a: ghost (planned) buildings, builders and zones.


func _chest(state: WorldState, items: Dictionary, x := 0.0) -> Dictionary:
	var c := state.add_structure("chest", Vector3(x, 0, 0), 0.0)
	var inv := Inventory.new()
	for id in items:
		inv.add(id, items[id])
	c["items"] = inv.to_data()
	return c


func test_give_and_complete() -> void:
	var state := WorldState.new()
	var g := state.add_ghost("wall", Vector3(4, 0, 4), 0.0, BuildPieces.PIECES["wall"]["cost"])
	assert_true(not Ghosts.is_complete(g))
	assert_eq(Ghosts.give(g, "log", 10), 3, "only takes what it needs")
	assert_eq(Ghosts.give(g, "stone", 5), 0, "ignores what it doesn't need")
	assert_eq(Ghosts.missing_text(g), "2 Stick")
	assert_eq(Ghosts.put_in(g), {"log": 3})
	Ghosts.give(g, "stick", 2)
	assert_true(Ghosts.is_complete(g))
	var s := Ghosts.complete(state, g)
	assert_eq(state.ghosts.size(), 0)
	assert_eq(s["type"], "wall")
	assert_true(state.structures.has(s))


func test_fill_from_bag() -> void:
	var state := WorldState.new()
	var g := state.add_ghost("chest", Vector3.ZERO, 0.0, BuildPieces.PIECES["chest"]["cost"])
	var inv := Inventory.new()
	inv.add("log", 2)
	assert_eq(Ghosts.fill_from(g, inv), {"log": 2})
	assert_eq(inv.count("log"), 0)
	assert_eq(Ghosts.need(g), {"log": 2})
	inv.add("log", 9)
	Ghosts.fill_from(g, inv)
	assert_eq(inv.count("log"), 7, "keeps the rest")
	assert_true(Ghosts.is_complete(g))
	var s := Ghosts.complete(state, g)
	assert_eq(s["items"], [], "a finished chest is an empty chest")


func test_builder_task() -> void:
	var state := WorldState.new()
	state.add_structure("totem", Vector3(2, 0, 2), 0.0)   # chests only count near the totem
	var far := state.add_ghost("wall", Vector3(40, 0, 0), 0.0, {"log": 3})
	var near := state.add_ghost("wall", Vector3(8, 0, 0), 0.0, {"log": 3, "stick": 2})
	assert_true(Ghosts.task_for(state, Vector3.ZERO, {}).is_empty(), "nothing in store, nothing to do")
	_chest(state, {"log": 10})
	var t := Ghosts.task_for(state, Vector3.ZERO, {})
	assert_true(t["ghost"] == near and t["item"] == "log" and t["count"] == 3)
	t = Ghosts.task_for(state, Vector3.ZERO, {Ghosts.key(near): {"log": 3}})
	assert_true(t["ghost"] == far, "skips what is already on its way")


func test_ghosts_and_zones_save() -> void:
	var a := WorldState.new()
	var g := a.add_ghost("wall", Vector3(4, 1, 4), PI / 2.0, {"log": 3, "stick": 2})
	Ghosts.give(g, "log", 1)
	a.toggle_zone(10, 10, "factory", 2.0)
	var b := WorldState.new()
	b.from_data(JSON.parse_string(JSON.stringify(a.to_data())))
	assert_eq(b.ghosts.size(), 1)
	assert_eq(Ghosts.need(b.ghosts[0]), {"log": 2, "stick": 2})
	assert_near(float(b.ghosts[0]["rot"]), PI / 2.0)
	assert_eq(b.zone_at(10, 10), "factory")
	var old := WorldState.new()
	old.from_data({"structures": []})
	assert_eq(old.ghosts.size(), 0, "old saves have no ghosts")


func test_zone_toggle() -> void:
	var s := WorldState.new()
	assert_eq(s.toggle_zone(1, 1, "town", 0.0), "town")
	assert_eq(s.zone_at(3.9, 0.1), "town", "same 4 m square")
	assert_eq(s.zone_at(4.1, 0.1), "")
	assert_eq(s.toggle_zone(1, 1, "factory", 0.0), "factory", "switches kind")
	assert_eq(s.toggle_zone(1, 1, "factory", 0.0), "", "same kind again clears it")


func test_homes_respect_zones() -> void:
	var s := WorldState.new()
	var pos := Vector3(20, 0, 20)
	assert_true(Housing.zone_ok(pos, s.zones))
	s.toggle_zone(18, 18, "factory", 0.0)
	assert_true(not Housing.zone_ok(pos, s.zones), "no homes on factory ground")
	s.zones.clear()
	s.toggle_zone(-50, -50, "town", 0.0)
	assert_true(not Housing.zone_ok(pos, s.zones), "with a town marked, homes stay in town")
	s.toggle_zone(20, 20, "town", 0.0)
	assert_true(Housing.zone_ok(pos, s.zones))
	var g := s.add_ghost("wall", Vector3(20, 0, 20), 0.0, {"log": 3})
	assert_true(Housing.blocked(pos, s.structures + s.ghosts, s.zones), "plans keep their ground")


func test_zones_and_builder_are_available() -> void:
	for z in BuildPieces.ZONES:
		assert_true(BuildPieces.ORDER.has(z))
		assert_eq(Research.unlocked_by("pieces", z), "")
	assert_true(Village.JOB_ORDER.has("builder"))
	assert_true(Village.job_unlocked("builder", Skills.new(), null))
	assert_true(BuildPieces.clears_props("foundation") and BuildPieces.clears_props("kiln") and not BuildPieces.clears_props("chest"))
