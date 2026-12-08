extends "res://tests/test_case.gd"
## Bows and guns: which one you shoot with, ammo, recipes and models.


func test_no_ranged_without_ammo() -> void:
	var inv := Inventory.new()
	inv.add("bow", 1)
	assert_true(Combat.ranged(inv).is_empty(), "a bow with no arrows can't shoot")
	inv.add("arrow", 3)
	var r := Combat.ranged(inv)
	assert_eq(r.get("id", ""), "bow")
	assert_eq(r.get("ammo", ""), "arrow")


func test_best_gun_with_ammo_wins() -> void:
	var inv := Inventory.new()
	inv.add("bow", 1)
	inv.add("arrow", 10)
	inv.add("musket", 1)
	assert_eq(Combat.ranged(inv)["id"], "bow", "the musket has no balls yet")
	inv.add("musket_ball", 5)
	assert_eq(Combat.ranged(inv)["id"], "musket")
	inv.add("assault_rifle", 1)
	inv.add("rifle", 1)
	inv.add("cartridge", 20)
	assert_eq(Combat.ranged(inv)["id"], "assault_rifle", "most damage per second")


func test_each_age_hits_harder_per_second() -> void:
	var order := ["bow", "musket", "rifle", "repeater", "assault_rifle"]
	var last := 0.0
	for id in order:
		var r: Dictionary = ItemDB.get_item(id)["ranged"]
		var dps := float(r["damage"]) / float(r["cooldown"])
		assert_true(dps > last, "%s beats the one before (%.1f)" % [id, dps])
		last = dps
		assert_true(ItemDB.exists(r["ammo"]), "%s ammo exists" % id)
		assert_true(HeldItems.has_model(id), "%s has a model in the hand" % id)
		assert_true(ItemIcons.shape_of(id) != "gem", "%s has a picture" % id)


func test_guns_and_bows() -> void:
	assert_true(not Combat.is_gun("bow"))
	for id in ["musket", "rifle", "repeater", "assault_rifle"]:
		assert_true(Combat.is_gun(id), id)


func test_how_each_is_made() -> void:
	assert_eq(Recipes.find("bow")["needs"], {"stick": 3, "fiber": 6})
	assert_eq(int(Recipes.find("arrow")["count"]), 5)
	var r := Research.new()
	assert_true(not r.recipe_unlocked("bow"), "the bow needs Weaving")
	r.done.append("weaving")
	assert_true(r.recipe_unlocked("bow") and r.recipe_unlocked("arrow"))
	assert_eq(Smelting.find("musket")["machine"], "anvil")
	assert_eq(Smelting.find("rifle")["machine"], "foundry")
	for id in ["cartridge", "repeater", "assault_rifle"]:
		assert_eq(Smelting.find(id)["machine"], "factory", id)
	assert_eq(Smelting.find("gunpowder")["machine"], "kiln")
	assert_eq(Factory.recipe("m_cartridge")["machine"], "assembler")


func test_new_sounds() -> void:
	for n in ["bow", "shot"]:
		var s := Sfx.get_stream(n)
		assert_true(Sfx.duration(s) > 0.1 and Sfx.peak(s) > 0.3, n)
