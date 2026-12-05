extends "res://tests/test_case.gd"


func test_tree_needs_axe() -> void:
	var r := Harvest.rule("pine")
	assert_eq(r["tool"], "axe")
	assert_eq(r["skill"], "woodcutting")
	assert_eq(r["item"], "log")


func test_stick_by_hand() -> void:
	var r := Harvest.rule("stick")
	assert_eq(r["tool"], "")
	assert_eq(r["action"], "Pick")


func test_not_gatherable() -> void:
	assert_eq(Harvest.rule("cactus"), {})


func test_success_chance_clamped() -> void:
	assert_near(Harvest.success_chance(1, 1), 0.35)
	assert_near(Harvest.success_chance(50, 1), 0.95)
	assert_near(Harvest.success_chance(1, 30), 0.25)


func test_every_rule_gives_known_item() -> void:
	for t in Harvest.RULES:
		assert_true(ItemDB.exists(Harvest.RULES[t]["item"]), t)
