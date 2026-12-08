extends "res://tests/test_case.gd"


func _inv(items: Dictionary) -> Inventory:
	var inv := Inventory.new()
	for id in items:
		inv.add(id, items[id])
	return inv


func test_every_recipe_uses_real_items_and_skills() -> void:
	var skills := Skills.new()
	for id in Smelting.RECIPES:
		var r: Dictionary = Smelting.RECIPES[id]
		assert_true(Smelting.MACHINES.has(r["machine"]), id)
		assert_true(Skills.NAMES.has(r["skill"]), id)
		for item in r["in"]:
			assert_true(ItemDB.exists(item), id + " input " + item)
		for item in r["out"]:
			assert_true(ItemDB.exists(item), id + " output " + item)
		assert_true(r["time"] > 0.0, id)
	assert_eq(skills.level("smithing"), 1)


func test_smelt_all_or_nothing() -> void:
	var skills := Skills.new()
	var inv := _inv({"copper_ore": 1, "charcoal": 1})
	assert_true(not Smelting.start("copper_bar", inv, skills))
	assert_eq(inv.count("copper_ore"), 1, "nothing taken when short")
	assert_eq(inv.count("charcoal"), 1)
	inv.add("copper_ore", 1)
	assert_true(Smelting.start("copper_bar", inv, skills))
	assert_eq(inv.count("copper_ore"), 0)
	assert_eq(inv.count("charcoal"), 0)


func test_skill_level_gates_a_recipe() -> void:
	var skills := Skills.new()
	var inv := _inv({"bronze_bar": 2, "stick": 1, "fiber": 1})
	assert_eq(Smelting.why_not("bronze_axe", inv, skills), "Needs Smithing 6")
	skills.add_xp("smithing", Skills.xp_for_level(6))
	assert_eq(Smelting.why_not("bronze_axe", inv, skills), "")
	assert_true(Smelting.start("bronze_axe", inv, skills))
	assert_eq(Smelting.outputs("bronze_axe"), {"bronze_axe": 1})


func test_machines_list_their_recipes() -> void:
	assert_true(Smelting.for_machine("kiln").has("charcoal"))
	assert_true(Smelting.for_machine("furnace").has("bronze_bar"))
	assert_true(Smelting.for_machine("anvil").has("bronze_cuirass"))
	assert_eq(Smelting.for_machine("kiln").size(), 4)   # charcoal, brick, cement, gunpowder


func test_bronze_gear_is_better_than_stone() -> void:
	assert_true(ItemDB.get_item("bronze_sword")["weapon"]["damage"] > ItemDB.get_item("stone_club")["weapon"]["damage"])
	assert_true(ItemDB.get_item("bronze_cuirass")["armour"] > ItemDB.get_item("hide_vest")["armour"])
	assert_true(ItemDB.get_item("bronze_axe")["power"] > ItemDB.get_item("stone_axe")["power"])


func test_old_save_new_skills() -> void:
	var s := Skills.new()
	s.from_data({"woodcutting": 500})
	assert_eq(s.level("smithing"), 1)
	assert_eq(s.level("crafting"), 1)
	assert_true(s.level("woodcutting") > 1)


func test_iron_chain_and_gear_progression() -> void:
	assert_eq(Smelting.RECIPES["iron_bar"]["machine"], "blast_furnace")
	assert_eq(Smelting.for_machine("blast_furnace").size(), 2)
	for id in ["iron_axe", "iron_pick", "iron_sword", "iron_helm", "iron_greaves", "iron_cuirass"]:
		assert_eq(Smelting.RECIPES[id]["machine"], "anvil", id)
		assert_true(Smelting.RECIPES[id]["level"] > Smelting.RECIPES["iron_bar"]["level"] - 1, id)
	assert_true(ItemDB.get_item("iron_sword")["weapon"]["damage"] > ItemDB.get_item("bronze_sword")["weapon"]["damage"])
	assert_true(ItemDB.get_item("iron_cuirass")["armour"] > ItemDB.get_item("bronze_cuirass")["armour"])
	assert_true(ItemDB.get_item("iron_pick")["power"] > ItemDB.get_item("bronze_pick")["power"])


func test_arcana_skill_exists_and_old_saves_start_at_one() -> void:
	var s := Skills.new()
	s.from_data({"woodcutting": 500})
	assert_eq(s.level("arcana"), 1)


func test_steel_and_windmill_chain() -> void:
	assert_eq(Smelting.RECIPES["steel_bar"]["machine"], "blast_furnace")
	assert_eq(Smelting.RECIPES["flour"]["machine"], "windmill")
	assert_eq(Smelting.RECIPES["bread"]["machine"], "windmill")
	assert_eq(Smelting.for_machine("windmill").size(), 2)
	assert_true(ItemDB.get_item("steel_sword")["weapon"]["damage"] > ItemDB.get_item("iron_sword")["weapon"]["damage"])
	assert_true(ItemDB.get_item("steel_cuirass")["armour"] > ItemDB.get_item("iron_cuirass")["armour"])


func test_clockwork_gear_is_forged_at_the_anvil() -> void:
	var r := Smelting.find("clockwork_gear")
	assert_eq(r["machine"], "anvil")
	assert_eq(r["out"]["clockwork_gear"], 2)
	assert_true(Smelting.for_machine("anvil").has("clockwork_gear"))
