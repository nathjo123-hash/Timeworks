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
