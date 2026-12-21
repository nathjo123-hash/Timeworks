extends "res://tests/test_case.gd"
## The Space Age: silicon, processors, light alloy, rocket fuel, the rocket, the Quantum Drive and going home.


func test_new_items_and_recipes() -> void:
	for id in ["silicon", "processor", "light_alloy", "rocket_fuel"]:
		assert_true(ItemDB.ITEMS.has(id), "%s is an item" % id)
		assert_true(ItemIcons.shape_of(id) != "gem", "%s has a picture" % id)
		var rec: Dictionary = Smelting.RECIPES[id]
		assert_true(Smelting.MACHINES.has(rec["machine"]), "%s machine" % id)
		for need in rec["in"]:
			assert_true(ItemDB.ITEMS.has(need), "%s input %s" % [id, need])
		assert_true(int(rec["level"]) <= Skills.MAX_LEVEL)


func test_space_research_and_part() -> void:
	for id in ["computing", "aerospace", "rocketry", "quantum_drive"]:
		assert_eq(int(Research.NODES[id]["age"]), 9)
		assert_true(Research.ORDER.has(id), "%s in order" % id)
		for need in Research.NODES[id]["needs"]:
			assert_true(Research.ORDER.find(need) < Research.ORDER.find(id), "%s needs %s first" % [id, need])
		for item in Research.NODES[id]["cost"]:
			assert_true(ItemDB.ITEMS.has(item), "%s costs %s" % [id, item])
	assert_eq(Ages.part_for(9), "quantum_drive")
	assert_eq(Ages.steps("quantum_drive").size(), 3)
	for step in Ages.steps("quantum_drive"):
		for id in step["needs"]:
			assert_true(ItemDB.ITEMS.has(id), "drive step needs %s" % id)
	assert_eq(Research.unlocked_by("parts", "quantum_drive"), "quantum_drive")


func test_rocket_piece() -> void:
	assert_true(BuildPieces.ORDER.has("rocket"))
	assert_eq(Research.unlocked_by("pieces", "rocket"), "rocketry")
	for id in BuildPieces.PIECES["rocket"]["cost"]:
		assert_true(ItemDB.ITEMS.has(id), "rocket cost %s" % id)
	assert_true(Gatherer.USABLE.has("rocket") and Gatherer.OPENS.has("rocket"))


func test_going_home_only_in_the_last_age() -> void:
	var tm := {"parts": {}}
	assert_true(not Ages.can_go_home(tm, 8))
	assert_true(not Ages.can_go_home(tm, 9), "not before the drive is built")
	tm["parts"]["quantum_drive"] = 3
	assert_true(Ages.can_go_home(tm, 9))
	assert_true(not Ages.can_age_up(tm, 9999, 9), "there's no age after the Space Age")


func test_launch_sound() -> void:
	var s := Sfx.get_stream("launch")
	assert_true(Sfx.duration(s) > 2.0 and Sfx.peak(s) > 0.3)
