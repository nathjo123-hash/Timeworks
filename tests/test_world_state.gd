extends "res://tests/test_case.gd"


func test_respawn_after_time() -> void:
	var w := WorldState.new()
	w.deplete(Vector2i(1, -2), 7, 90.0)
	assert_true(w.is_depleted(Vector2i(1, -2), 7))
	assert_eq(w.tick(89.0), [])
	var back := w.tick(2.0)
	assert_eq(back, [WorldState.key(Vector2i(1, -2), 7)])
	assert_true(not w.is_depleted(Vector2i(1, -2), 7))


func test_world_state_roundtrip() -> void:
	var w := WorldState.new()
	w.tick(10.0)
	w.deplete(Vector2i(0, 0), 3, 100.0)
	var s := w.add_structure("farm_plot", Vector3(1, 2, 3), 0.5)
	s["crop"] = "wheat"
	s["planted"] = 12.0
	var c := WorldState.new()
	c.from_data(JSON.parse_string(JSON.stringify(w.to_data())))
	assert_near(c.clock, 10.0)
	assert_true(c.is_depleted(Vector2i(0, 0), 3))
	assert_eq(c.structures.size(), 1)
	assert_eq(c.structures[0]["type"], "farm_plot")
	assert_eq(c.structures[0]["crop"], "wheat")
	assert_eq(c.structure_position(c.structures[0]), Vector3(1, 2, 3))


func test_crop_growth() -> void:
	var w := WorldState.new()
	var s := w.add_structure("farm_plot", Vector3.ZERO, 0.0)
	assert_eq(w.crop_progress(s), -1.0)
	w.plant(s, "wheat")
	w.tick(WorldState.GROW_TIME * 0.5)
	assert_near(w.crop_progress(s), 0.5)
	w.tick(WorldState.GROW_TIME)
	assert_near(w.crop_progress(s), 1.0)


func test_cleared_ground_never_regrows() -> void:
	var w := WorldState.new()
	w.depleted[WorldState.key(Vector2i(0, 0), 1)] = w.clock + WorldState.CLEARED
	w.tick(100000.0)
	assert_true(w.is_depleted(Vector2i(0, 0), 1))


func test_structure_extras_survive_a_reload() -> void:
	var w := WorldState.new()
	var tm := w.add_structure("time_machine", Vector3(10, 4, 3), 0.6)
	tm["parts"] = {"ember_core": 2}
	var t := w.add_structure("totem", Vector3.ZERO, 0.0)
	t["tier"] = 1
	var c := WorldState.new()
	c.from_data(JSON.parse_string(JSON.stringify(w.to_data())))
	assert_eq(Ages.part_step(c.structures[0], "ember_core"), 2, "time machine steps kept")
	assert_eq(int(c.structures[1].get("tier", 0)), 1, "totem tier kept")


func test_world_state_roundtrip_slain() -> void:
	var w := WorldState.new()
	w.slay(Vector2i(2, -1), 3, 300.0)
	var c := WorldState.new()
	c.from_data(JSON.parse_string(JSON.stringify(w.to_data())))
	assert_true(c.is_slain(Vector2i(2, -1), 3))
	c.tick(301.0)
	assert_true(not c.is_slain(Vector2i(2, -1), 3), "creature comes back")
	var old := WorldState.new()
	old.from_data({"clock": 5.0})
	assert_true(old.slain.is_empty(), "Stage 5 saves have no slain list")
