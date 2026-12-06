extends "res://tests/test_case.gd"


func _bag(items: Dictionary) -> Inventory:
	var inv := Inventory.new()
	for id in items:
		inv.add(id, items[id])
	return inv


func test_age_names() -> void:
	assert_eq(Ages.age_name(1), "Stone Age")
	assert_eq(Ages.age_name(2), "Bronze Age")
	assert_eq(Ages.part_for(1), "ember_core")
	assert_eq(Ages.part_name("ember_core"), "Ember Core")


func test_part_needs_research() -> void:
	var tm := {"type": "time_machine"}
	var r := Research.new()
	var bag := _bag({"stone": 40, "log": 20})
	assert_eq(Ages.hand_in_problem(tm, "ember_core", bag, null, r), "Research The Ember Core first")
	assert_true(not Ages.hand_in(tm, "ember_core", bag, null, r))
	assert_eq(bag.count("stone"), 40)


func test_part_built_in_steps() -> void:
	var tm := {"type": "time_machine"}
	var r := Research.new()
	r.done = ["ember_core"]
	var bag := _bag({"stone": 40, "log": 20, "ember_shard": 12, "flint": 20, "fiber": 30, "flatbread": 10})
	assert_eq(Ages.step_needs(tm, "ember_core"), {"stone": 40, "log": 20})
	assert_true(Ages.hand_in(tm, "ember_core", bag, null, r))
	assert_eq(Ages.part_step(tm, "ember_core"), 1)
	assert_true(Ages.hand_in(tm, "ember_core", bag, null, r))
	assert_true(not Ages.part_complete(tm, "ember_core"))
	assert_true(Ages.hand_in(tm, "ember_core", bag, null, r))
	assert_true(Ages.part_complete(tm, "ember_core"))
	assert_eq(Ages.hand_in_problem(tm, "ember_core", bag, null, r), "Already built")


func test_age_up_needs_part_and_village() -> void:
	var tm := {"type": "time_machine", "parts": {"ember_core": 3}}
	assert_true(not Ages.can_age_up(tm, 29, 1), "29 people")
	assert_true(Ages.can_age_up(tm, 30, 1))
	assert_true(not Ages.can_age_up({"parts": {"ember_core": 2}}, 40, 1), "part unfinished")
	assert_true(not Ages.can_age_up(tm, 60, 2), "Bronze part not built")


func test_iron_frame_has_three_steps_and_gates_the_medieval_age() -> void:
	assert_eq(Ages.steps("iron_frame").size(), 3)
	var tm := {"type": "time_machine", "parts": {"ember_core": 3, "bronze_casing": 3, "iron_frame": 2}}
	assert_true(not Ages.can_age_up(tm, 100, 3), "frame unfinished")
	tm["parts"]["iron_frame"] = 3
	assert_true(not Ages.can_age_up(tm, 99, 3), "99 people")
	assert_true(Ages.can_age_up(tm, 100, 3))


func test_rune_lens_has_three_steps_and_gates_the_renaissance() -> void:
	assert_eq(Ages.steps("rune_lens").size(), 3)
	var tm := {"type": "time_machine", "parts": {"ember_core": 3, "bronze_casing": 3, "iron_frame": 3, "rune_lens": 2}}
	assert_true(not Ages.can_age_up(tm, 150, 4), "lens unfinished")
	tm["parts"]["rune_lens"] = 3
	assert_true(not Ages.can_age_up(tm, 149, 4), "149 people")
	assert_true(Ages.can_age_up(tm, 150, 4))


func test_clockwork_regulator_has_three_steps_and_gates_the_industrial_age() -> void:
	assert_eq(Ages.steps("clockwork_regulator").size(), 3)
	assert_eq(Ages.part_for(5), "clockwork_regulator")
	var tm := {"type": "time_machine", "parts": {"clockwork_regulator": 2}}
	assert_true(not Ages.can_age_up(tm, 200, 5), "regulator unfinished")
	tm["parts"]["clockwork_regulator"] = 3
	assert_true(not Ages.can_age_up(tm, 199, 5), "199 people")
	assert_true(Ages.can_age_up(tm, 200, 5))
