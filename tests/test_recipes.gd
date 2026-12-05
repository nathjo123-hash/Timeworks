extends "res://tests/test_case.gd"


func _skills() -> Skills:
	return Skills.new()


func test_craft_flint_axe() -> void:
	var inv := Inventory.new()
	inv.add("stick", 1)
	inv.add("flint", 2)
	inv.add("fiber", 2)
	var r := Recipes.find("flint_axe")
	assert_true(Recipes.can_craft(r, inv, false, _skills()))
	assert_true(Recipes.craft(r, inv))
	assert_eq(inv.count("flint_axe"), 1)
	assert_eq(inv.count("stick"), 0)
	assert_eq(inv.count("flint"), 0)


func test_craft_fails_without_materials() -> void:
	var inv := Inventory.new()
	inv.add("stick", 1)
	inv.add("flint", 1)
	var r := Recipes.find("flint_axe")
	assert_true(not Recipes.can_craft(r, inv, false, _skills()))
	assert_true(not Recipes.craft(r, inv))
	assert_eq(inv.count("stick"), 1)
	assert_eq(inv.count("flint"), 1)


func test_cooking_needs_campfire() -> void:
	var inv := Inventory.new()
	inv.add("raw_fish", 1)
	var r := Recipes.find("cooked_fish")
	assert_true(not Recipes.can_craft(r, inv, false, _skills()))
	assert_true(Recipes.can_craft(r, inv, true, _skills()))


func test_farm_plot_needs_digging_stick() -> void:
	var inv := Inventory.new()
	inv.add("stick", 4)
	var r := Recipes.find("farm_plot")
	assert_true(not Recipes.can_craft(r, inv, false, _skills()))
	inv.add("digging_stick", 1)
	assert_true(Recipes.can_craft(r, inv, false, _skills()))


func test_every_recipe_uses_known_items() -> void:
	for r in Recipes.ALL:
		assert_true(ItemDB.exists(r["out"]), "out " + r["out"])
		for id in r["needs"]:
			assert_true(ItemDB.exists(id), "needs " + id)


func test_stone_tools_need_research() -> void:
	var inv := Inventory.new()
	for id in ["stick", "stone", "flint", "fiber"]:
		inv.add(id, 10)
	var r := Research.new()
	var axe := Recipes.find("stone_axe")
	assert_true(not Recipes.can_craft(axe, inv, false, Skills.new(), r))
	r.done = ["stone_tools"]
	assert_true(Recipes.can_craft(axe, inv, false, Skills.new(), r))
	inv.add("stone_axe", 1)
	assert_near(inv.tool_power("axe"), 0.1)
