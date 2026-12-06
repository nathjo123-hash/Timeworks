extends "res://tests/test_case.gd"


func _village_with_chest(items: Dictionary) -> WorldState:
	var w := WorldState.new()
	w.add_structure("totem", Vector3.ZERO, 0.0)
	var c := w.add_structure("chest", Vector3(2, 0, 0), 0.0)
	var inv := Inventory.new()
	for id in items:
		inv.add(id, items[id])
	c["items"] = inv.to_data()
	return w


func test_prerequisites_block_start() -> void:
	var r := Research.new()
	assert_eq(r.can_start("ember_lore"), "Needs Storytelling first")
	assert_eq(r.can_start("storytelling"), "")
	assert_eq(r.can_start("nope"), "Unknown topic")


func test_pay_all_or_nothing() -> void:
	var w := _village_with_chest({"stone": 6})
	var bag := Inventory.new()
	bag.add("stone", 5)
	bag.add("flint", 7)
	assert_true(not Cost.pay({"stone": 10, "flint": 8}, bag, w), "one flint short")
	assert_eq(bag.count("stone"), 5, "bag untouched")
	assert_eq(Cost.count("stone", bag, w), 11, "chest untouched")
	bag.add("flint", 1)
	assert_true(Cost.pay({"stone": 10, "flint": 8}, bag, w))
	assert_eq(bag.count("stone"), 0, "bag paid first")
	assert_eq(Cost.count("stone", bag, w), 1, "rest from chest")


func test_one_topic_at_a_time() -> void:
	var r := Research.new()
	var bag := Inventory.new()
	bag.add("berries", 10)
	bag.add("stick", 5)
	bag.add("fiber", 20)
	assert_true(r.start("storytelling", bag, null))
	assert_eq(bag.count("berries"), 0)
	assert_eq(r.can_start("weaving"), "Already studying Storytelling")
	assert_true(not r.start("weaving", bag, null))
	assert_eq(bag.count("fiber"), 20, "nothing taken")


func test_scholars_speed_up() -> void:
	var r := Research.new()
	var bag := Inventory.new()
	bag.add("berries", 10)
	bag.add("stick", 5)
	r.start("storytelling", bag, null)
	assert_eq(r.tick(20.0, 2, true), "")
	assert_near(r.fraction(), 40.0 / 60.0)
	assert_eq(r.tick(20.0, 2, true), "storytelling")
	assert_true(r.is_done("storytelling"))
	assert_true(r.job_unlocked("scholar"))
	assert_eq(r.current, "")


func test_research_pauses_without_circle() -> void:
	var r := Research.new()
	var bag := Inventory.new()
	bag.add("fiber", 20)
	r.start("weaving", bag, null)
	r.tick(30.0, 0, true)
	r.tick(500.0, 0, false)
	assert_near(r.progress, 30.0)
	assert_eq(r.current, "weaving")


func test_unlock_lookups() -> void:
	var r := Research.new()
	assert_true(not r.recipe_unlocked("stone_axe"))
	assert_true(r.recipe_unlocked("flint_axe"), "unlisted recipes are open")
	assert_true(not r.piece_unlocked("stone_wall"))
	assert_true(r.piece_unlocked("wall"))
	assert_true(not r.prop_unlocked("ember_rock"))
	assert_true(r.prop_unlocked("rock"))
	assert_true(not r.job_unlocked("scholar"))
	r.done = ["stone_tools", "stone_building"]
	assert_true(r.recipe_unlocked("stone_axe"))
	assert_true(r.piece_unlocked("stone_wall"))
	assert_true(not r.age_complete(1))


func test_research_roundtrip() -> void:
	var r := Research.new()
	r.done = ["storytelling"]
	r.current = "ember_lore"
	r.progress = 33.0
	var c := Research.new()
	c.from_data(JSON.parse_string(JSON.stringify(r.to_data())))
	assert_eq(c.done, ["storytelling"])
	assert_eq(c.current, "ember_lore")
	assert_near(c.progress, 33.0)
	var bad := Research.new()
	bad.from_data({"done": ["storytelling", "made_up"], "current": "storytelling", "progress": 5})
	assert_eq(bad.done, ["storytelling"])
	assert_eq(bad.current, "", "can't be studying something already known")


func test_iron_chain_needs_every_branch() -> void:
	var r := Research.new()
	for id in ["iron_prospecting", "blast_furnace", "waterwheel", "arcana_lore", "iron_frame"]:
		assert_eq(Research.node(id)["age"], 3, id)
		assert_true(Research.ORDER.has(id), id)
	assert_eq(Research.node("iron_frame")["needs"].size(), 3)
	assert_true(r.can_start("iron_frame") != "")


func test_renaissance_chain_needs_every_branch() -> void:
	var r := Research.new()
	for id in ["clockwork", "railways", "banking", "clockwork_regulator"]:
		assert_eq(Research.node(id)["age"], 5, id)
		assert_true(Research.ORDER.has(id), id)
	assert_eq(Research.node("clockwork_regulator")["needs"].size(), 3)
	assert_true(r.can_start("clockwork_regulator") != "")
	assert_eq(r.can_start("railways"), "Needs Clockwork first")
	assert_true(not r.age_complete(5))
	assert_eq(Research.unlocked_by("pieces", "grand_exchange"), "banking")
	assert_eq(Research.unlocked_by("pieces", "ore_cart"), "railways")
	assert_eq(Research.unlocked_by("parts", "clockwork_regulator"), "clockwork_regulator")
