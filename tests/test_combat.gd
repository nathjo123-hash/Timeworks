extends "res://tests/test_case.gd"


func _bag(items: Dictionary) -> Inventory:
	var inv := Inventory.new()
	for id in items:
		inv.add(id, items[id])
	return inv


func test_best_weapon_is_used() -> void:
	assert_eq(Combat.weapon(Inventory.new())["name"], "Fists")
	var w := Combat.weapon(_bag({"flint_spear": 1, "wooden_club": 1, "log": 5}))
	assert_eq(w["id"], "wooden_club")
	assert_near(w["damage"], 7.0)
	assert_near(Combat.weapon(_bag({"flint_spear": 1}))["reach"], 2.8)


func test_armour_takes_best_per_slot() -> void:
	assert_eq(Combat.armour(Inventory.new()), 0)
	assert_eq(Combat.armour(_bag({"hide_hood": 1, "hide_vest": 1, "hide_leggings": 1})), 13)
	var two_hoods := _bag({"hide_hood": 1})
	two_hoods.add("hide_hood", 1)
	assert_eq(Combat.armour(two_hoods), 3, "two hoods don't stack")


func test_damage_taken() -> void:
	assert_near(Combat.damage_taken(10.0, 0, false), 10.0)
	assert_near(Combat.damage_taken(10.0, 10, false), 7.0)
	assert_near(Combat.damage_taken(10.0, 100, false), 4.0, 0.001, "armour caps at 60%")
	assert_near(Combat.damage_taken(10.0, 0, true), 3.0, 0.001, "block lets 30% through")


func test_hit_chance_and_level_bonus() -> void:
	assert_near(Combat.hit_chance(1, 1), 0.75)
	assert_near(Combat.hit_chance(1, 50), 0.35)
	assert_near(Combat.hit_chance(50, 1), 0.95)
	assert_near(Combat.damage_dealt(10.0, 1), 10.0)
	assert_near(Combat.damage_dealt(10.0, 11), 12.0)


func test_danger_rings() -> void:
	assert_eq(Combat.ring(Vector3(0, 0, 0)), 0)
	assert_eq(Combat.ring(Vector3(149, 0, 0)), 0)
	assert_eq(Combat.ring(Vector3(0, 0, 200)), 1)
	assert_eq(Combat.ring(Vector3(500, 0, 0)), 2)
	assert_eq(Combat.ring(Vector3(-900, 0, 0)), 3)


func test_creature_table() -> void:
	for t in Creatures.TYPES:
		var c: Dictionary = Creatures.info(t)
		assert_true(int(c["hp"]) > 0, t)
		for id in c["drops"]:
			assert_true(ItemDB.exists(id), "%s drops %s" % [t, id])
	assert_true(Creatures.is_hostile("dire_wolf"))
	assert_true(not Creatures.is_hostile("deer"))
	for r in Creatures.RING_GUARDIANS:
		assert_true(Creatures.TYPES.has(Creatures.RING_GUARDIANS[r]))


func test_bandits_and_trolls_exist_and_hit_hard() -> void:
	for t in ["bandit", "troll"]:
		var i := Creatures.info(t)
		assert_true(Creatures.is_hostile(t))
		assert_true(HumanoidFoe.handles(t))
		for d in i["drops"]:
			assert_true(ItemDB.exists(d), t + " drop " + d)
	assert_true(Creatures.info("troll")["hp"] > Creatures.info("cave_bear")["hp"])


func test_humanoid_foe_animates() -> void:
	var f := HumanoidFoe.new("troll")
	f.windup = true
	f.animate(0.1, 3.0)
	f.lunge()
	assert_true(f.scale.x > 1.4)
	f.free()
