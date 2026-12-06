extends "res://tests/test_case.gd"


func _state_with(types: Array) -> WorldState:
	var w := WorldState.new()
	var x := 0.0
	for t in types:
		var s := w.add_structure(t, Vector3(x, 0, 0), 0.0)
		if t == "chest":
			s["items"] = []
		x += 2.0
	return w


func _chest(w: WorldState) -> Dictionary:
	for s in w.structures:
		if s["type"] == "chest":
			return s
	return {}


func test_tier_names() -> void:
	assert_eq(Village.tier_name(0), "Camp")
	assert_eq(Village.tier_name(29), "Camp")
	assert_eq(Village.tier_name(30), "Village")
	assert_eq(Village.tier_name(50), "Large village")
	assert_eq(Village.tier_name(100), "Town")
	assert_eq(Village.tier_name(150), "City")
	assert_eq(Village.tier_name(199), "City")
	assert_eq(Village.tier_name(200), "Metropolis")


func test_arrival_needs_totem_bed_and_food() -> void:
	var v := Village.new()
	var w := _state_with(["chest", "bed"])
	var c := Village.chest_inventory(_chest(w))
	c.add("berries", 10)
	_chest(w)["items"] = c.to_data()
	assert_true(not v.can_arrive(w, 0), "no totem")
	w.add_structure("totem", Vector3(4, 0, 4), 0.0)
	assert_true(v.can_arrive(w, 0), "totem, bed and food")
	v.add_villager("Bryn", Vector3.ZERO)
	assert_true(not v.can_arrive(w, 1), "bed taken")


func test_one_arrival_per_day() -> void:
	var v := Village.new()
	var w := _state_with(["chest", "bed", "bed", "totem"])
	var c := Village.chest_inventory(_chest(w))
	c.add("cooked_fish", 20)
	_chest(w)["items"] = c.to_data()
	assert_true(v.can_arrive(w, 3))
	v.add_villager("A", Vector3.ZERO)
	v.last_arrival_day = 3
	assert_true(not v.can_arrive(w, 3), "same day")
	assert_true(v.can_arrive(w, 4), "next day")


func test_food_store_counts_and_takes() -> void:
	var w := _state_with(["chest", "totem"])
	var c := Village.chest_inventory(_chest(w))
	c.add("berries", 3)
	c.add("log", 5)
	_chest(w)["items"] = c.to_data()
	assert_eq(Village.food_in_store(w), 3)
	assert_true(Village.take_food(w) > 0.0)
	assert_eq(Village.food_in_store(w), 2)


func test_job_unlocks_at_level_5() -> void:
	var s := Skills.new()
	assert_true(Village.job_unlocked("gatherer", s))
	assert_true(not Village.job_unlocked("woodcutter", s))
	s.add_xp("woodcutting", Skills.xp_for_level(5))
	assert_true(Village.job_unlocked("woodcutter", s))


func test_quest_hand_in() -> void:
	var v := Village.new()
	var vil := v.add_villager("Bryn", Vector3.ZERO)
	vil["quest"] = "elder"
	vil["quest_step"] = 0
	var inv := Inventory.new()
	inv.add("berries", 4)
	assert_true(not v.hand_in(vil, inv), "not enough berries")
	inv.add("berries", 6)
	assert_true(v.hand_in(vil, inv), "10 berries handed in")
	assert_eq(inv.count("berries"), 0)
	assert_eq(vil["quest_step"], 1)
	assert_true(not Village.can_work(vil), "quest not finished")


func test_claims_are_unique() -> void:
	var v := Village.new()
	assert_true(v.claim("0:0:5", "Bryn"))
	assert_true(not v.claim("0:0:5", "Nia"))
	v.release("Bryn")
	assert_true(v.claim("0:0:5", "Nia"))


func test_deliver_to_full_chest() -> void:
	var w := _state_with(["chest", "totem"])
	var c := Village.chest_inventory(_chest(w))
	for i in Inventory.SIZE:
		c.add("flint_axe", 1)
	_chest(w)["items"] = c.to_data()
	assert_eq(Village.deliver(w, "log", 3), 3, "nothing fits")


func test_old_save_loads() -> void:
	var v := Village.new()
	v.from_data({})
	assert_eq(v.villagers.size(), 0)
	v.from_data({"villagers": [{"name": "Cai"}], "last_arrival_day": 2})
	assert_eq(v.villagers.size(), 1)
	assert_eq(v.villagers[0]["job"], "")


func test_arrivals_grow_with_tribe() -> void:
	var v := Village.new()
	var types := ["chest", "totem"]
	for i in 15:
		types.append("bed")
	var w := _state_with(types)
	var c := Village.chest_inventory(_chest(w))
	c.add("cooked_fish", 50)
	_chest(w)["items"] = c.to_data()
	assert_eq(v.arrivals_today(w, 1), 1, "small tribe: one a day")
	for i in 10:
		v.add_villager("P%d" % i, Vector3.ZERO)
	assert_eq(v.arrivals_today(w, 1), 2, "ten people: two a day")
	for i in 3:
		v.add_villager("Q%d" % i, Vector3.ZERO)
	assert_eq(v.arrivals_today(w, 1), 2, "still two")
	for i in 1:
		v.add_villager("R%d" % i, Vector3.ZERO)
	assert_eq(v.arrivals_today(w, 1), 1, "only one bed left")
	c.remove("cooked_fish", 45)
	_chest(w)["items"] = c.to_data()
	assert_eq(v.arrivals_today(w, 1), 0, "not enough food")


func test_scholar_needs_storytelling() -> void:
	var s := Skills.new()
	var r := Research.new()
	assert_true(not Village.job_unlocked("scholar", s, r))
	assert_true(not Village.job_unlocked("scholar", s))
	r.done = ["storytelling"]
	assert_true(Village.job_unlocked("scholar", s, r))
	assert_true(Village.job_unlocked("gatherer", s, r))


func test_baskets_count_as_storage() -> void:
	var w := _state_with(["reed_basket", "totem"])
	var b: Dictionary = w.structures[0]
	b["items"] = []
	assert_eq(Village.deliver(w, "berries", 4), 0)
	assert_eq(Village.food_in_store(w), 4)


func test_tier_index() -> void:
	assert_eq(Village.tier_index(0), 0)
	assert_eq(Village.tier_index(29), 0)
	assert_eq(Village.tier_index(30), 1)
	assert_eq(Village.tier_index(99), 2)
	assert_eq(Village.tier_index(150), 4)
	assert_eq(Village.tier_index(200), 5)
