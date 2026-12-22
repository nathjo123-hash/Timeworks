extends "res://tests/test_case.gd"
## The fresh-eyes pass: safer saves, nothing lost to a full bag, a tribe that scales, the map,
## the compass and the power core's advice in every age.

const PATH := "user://test_backup.json"


func _full_bag(id := "stick") -> Inventory:
	var inv := Inventory.new()
	for i in Inventory.SIZE:
		inv.slots[i] = {"id": id, "count": ItemDB.stack(id)}
	return inv


func _put(w: WorldState, type: String, x := 0.0, z := 0.0) -> Dictionary:
	return w.add_structure(type, Vector3(x, 0, z), 0.0)


func _tribe(n: int, w: WorldState) -> VillageManager:
	var m := VillageManager.new()
	m.state = w
	for i in n:
		m.village.add_villager("V%d" % i, Vector3.ZERO)
	return m


# ---- saves

func test_damaged_save_falls_back_to_the_one_before() -> void:
	SaveGame.delete(PATH)
	assert_true(SaveGame.save(PATH, {"seed": 1}))
	assert_true(SaveGame.save(PATH, {"seed": 2}))
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	f.store_string("{\"seed\": 2, \"wor")
	f.close()
	assert_eq(int(SaveGame.load(PATH).get("seed", 0)), 1, "the backup is used")
	SaveGame.delete(PATH)
	assert_eq(SaveGame.load(PATH), {}, "a new world clears the backup too")


# ---- nothing lost to a full bag

func test_crafting_with_a_full_bag_takes_nothing() -> void:
	var inv := _full_bag()
	inv.slots[0] = {"id": "stick", "count": 10}
	inv.slots[1] = {"id": "flint", "count": 10}
	inv.slots[2] = {"id": "fiber", "count": 10}
	assert_true(not Recipes.craft(Recipes.find("flint_axe"), inv), "no room")
	assert_eq(inv.count("flint"), 10)
	assert_eq(inv.count("fiber"), 10)
	assert_eq(inv.count("flint_axe"), 0)


func test_crafting_can_use_the_slot_it_empties() -> void:
	var inv := _full_bag("stone")
	inv.slots[0] = {"id": "log", "count": 2}
	assert_true(Recipes.craft(Recipes.find("wooden_club"), inv), "the logs' slot is free again")
	assert_eq(inv.count("wooden_club"), 1)


func test_craft_many_and_xp() -> void:
	var inv := Inventory.new()
	inv.add("stick", 7)
	inv.add("flint", 5)
	inv.add("fiber", 9)
	assert_eq(Recipes.times(Recipes.find("arrow"), inv), 5)
	assert_true(Recipes.craft_xp(Recipes.find("arrow")) > 0, "Crafting can be trained in the Stone Age")
	assert_eq(Recipes.craft_xp(Recipes.find("cooked_fish")), 0, "cooking pays Cooking XP")


func test_sort_keeps_the_hotbar_and_every_item() -> void:
	var inv := Inventory.new()
	inv.slots[0] = {"id": "flint_axe", "count": 1}
	inv.slots[8] = {"id": "stone", "count": 30}
	inv.slots[12] = {"id": "stick", "count": 4}
	inv.slots[20] = {"id": "stone", "count": 40}
	inv.sort()
	assert_eq(inv.slots[0]["id"], "flint_axe")
	assert_eq(inv.slots[6]["id"], "stick")
	assert_eq(inv.slots[7]["count"], 50)
	assert_eq(inv.count("stone"), 70)
	assert_eq(inv.count("stick"), 4)


func test_put_all_in_leaves_your_gear() -> void:
	for id in ["iron_sword", "bow", "arrow", "cartridge", "flint_axe", "hide_vest"]:
		assert_true(ChestPanel.is_gear(id), id)
	for id in ["log", "bread", "copper_ore"]:
		assert_true(not ChestPanel.is_gear(id), id)


# ---- the tribe

func test_feeding_takes_only_what_is_eaten() -> void:
	var w := WorldState.new()
	_put(w, "totem")
	var c := _put(w, "chest", 3)
	var inv := Inventory.new()
	inv.add("bread", 10)
	c["items"] = inv.to_data()
	var m := _tribe(4, w)
	for v in m.village.villagers:
		v["food"] = 49.0
	m.feed_all(1.0)
	assert_eq(Village.food_in_store(w), 6, "one loaf each")
	for v in m.village.villagers:
		assert_true(float(v["food"]) > 90.0)
	m.feed_all(1.0)
	assert_eq(Village.food_in_store(w), 6, "nobody eats twice")
	m.free()


func test_hungry_tribe_with_bare_chests() -> void:
	var w := WorldState.new()
	_put(w, "totem")
	_put(w, "chest", 3)
	var m := _tribe(3, w)
	for v in m.village.villagers:
		v["food"] = 10.0
	m.feed_all(1.0)
	assert_true(float(m.village.villagers[0]["happiness"]) < 60.0, "hungry people grow unhappy")
	m.free()


func test_homes_make_room_from_the_bronze_age() -> void:
	var w := WorldState.new()
	_put(w, "totem")
	_put(w, "bed", 2)
	for i in 3:
		_put(w, "home", 14.0 + i * 7.0)["style"] = "hut"
	assert_eq(Village.room(w, 1), 1, "Stone Age: beds you made")
	assert_eq(Village.room(w, 2), 12, "Bronze Age: three huts of four")


func test_moving_workers_picks_the_least_experienced() -> void:
	var v := Village.new()
	for i in 3:
		v.add_villager("V%d" % i, Vector3.ZERO)
		v.villagers[i]["job"] = "woodcutter"
		v.villagers[i]["job_xp"] = [500, 20, 300][i]
	assert_eq(v.move_worker("woodcutter", "")["name"], "V1")
	assert_eq(v.job_counts()["woodcutter"], 2)
	assert_eq(v.job_counts()[""], 1)
	assert_eq(v.move_worker("fisher", ""), {}, "nobody to move")


func test_stock_matches_count() -> void:
	var w := WorldState.new()
	_put(w, "totem")
	var c := _put(w, "chest", 3)
	var inv := Inventory.new()
	inv.add("log", 60)
	c["items"] = inv.to_data()
	var bag := Inventory.new()
	bag.add("log", 5)
	assert_eq(Cost.count("log", bag, w), 65)
	assert_eq(int(Cost.stock(bag, w)["log"]), 65)


# ---- map and compass

func test_explored_map_survives_a_save() -> void:
	var w := WorldState.new()
	assert_true(w.explore(Vector3(10, 0, -10)))
	assert_true(not w.explore(Vector3(12, 0, -12)), "nothing new next door")
	w.pin = [40.0, -90.0]
	var again := WorldState.new()
	again.from_data(JSON.parse_string(JSON.stringify(w.to_data())))
	assert_eq(again.seen.size(), 9)
	assert_true(again.seen.has(Vector2i(0, -1)))
	assert_eq(again.pin, [40.0, -90.0])
	again.from_data({})
	assert_true(again.pin == null and again.seen.is_empty(), "older saves have no map yet")


func test_map_sites_are_where_the_ore_is() -> void:
	var g := WorldGen.new(515)
	var m := WorldMap.new()
	m.gen = g
	var found := 0
	for z in range(-6, 6):
		for x in range(-6, 6):
			for s in m.sites(Vector2i(x, z)):
				found += 1
				assert_eq(WorldMap.cell_of(s["pos"]), Vector2i(x, z), "in its own square")
				assert_true(WorldMap.SITE_ITEM.has(s["kind"]) and ItemDB.exists(WorldMap.SITE_ITEM[s["kind"]]))
	assert_true(found > 5, "there are finds to show (%d)" % found)


func test_map_picture() -> void:
	var img := WorldMap.draw(WorldGen.new(515), Vector2i(0, 0))
	assert_eq(img.get_width(), WorldMap.PIXELS)
	assert_true(img.get_pixel(8, 8).g > 0.3, "grass by the start")


func test_compass_bearings() -> void:
	assert_near(Compass.bearing(Vector3(0, 0, -1)), 0.0, 0.001)
	assert_near(Compass.bearing(Vector3(1, 0, 0)), PI / 2.0, 0.001)
	assert_near(absf(Compass.bearing(Vector3(0, 0, 1))), PI, 0.001)


# ---- what to do next

func test_every_age_has_advice_from_start_to_finish() -> void:
	for age in range(2, Ages.AGES.size() + 1):
		var r := Research.new()
		for id in Research.ORDER:
			if int(Research.node(id)["age"]) < age:
				r.done.append(id)
		var w := WorldState.new()
		_put(w, "totem")
		var part := Ages.part_for(age)
		var goal := Research.unlocked_by("parts", part)
		var tm := {"parts": {}}
		var guard := 0
		# Following the advice alone must get all the way through the research...
		while not r.part_unlocked(part) and guard < 40:
			guard += 1
			var p := NextStep.plan(age, r, tm, Inventory.new(), w, 0, 0, func(_t): return true)
			assert_true(p["key"].begins_with("study:"), "%s: %s" % [Ages.age_name(age), p["key"]])
			var id: String = p["key"].split(":")[1]
			assert_eq(r.can_start(id), "", "%s can be started" % id)
			r.done.append(id)
		assert_true(r.is_done(goal), "reaches %s" % goal)
		# ...then every step of the part, naming where the missing things come from...
		for i in Ages.steps(part).size():
			tm["parts"][part] = i
			var p := NextStep.plan(age, r, tm, Inventory.new(), w, 0, 0, func(_t): return true)
			assert_eq(p["key"], "gather:%s:%d" % [part, i])
			for item in Ages.steps(part)[i]["needs"]:
				assert_true(NextStep.where(item) != "", "where to get %s" % item)
		# ...then the people, then the next age or home.
		tm["parts"][part] = Ages.steps(part).size()
		var need := int(Ages.info(age)["village"])
		if not Ages.is_last(age):
			assert_eq(NextStep.plan(age, r, tm, Inventory.new(), w, need - 1, need, func(_t): return true)["key"], "grow:%d" % age)
			assert_eq(NextStep.plan(age, r, tm, Inventory.new(), w, need, need, func(_t): return true)["key"], "go:%d" % age)
		else:
			assert_eq(NextStep.plan(age, r, tm, Inventory.new(), w, 0, 0, func(_t): return true)["key"], "home")


func test_advice_asks_for_the_library_first() -> void:
	var r := Research.new()
	for id in Research.ORDER:
		if int(Research.node(id)["age"]) < 2:
			r.done.append(id)
	r.done.append("writing")
	var p := NextStep.plan(2, r, {}, Inventory.new(), WorldState.new(), 0, 0, func(_t): return false)
	assert_eq(p["key"], "hall:library")


func test_settings_choices_have_a_default() -> void:
	for id in Settings.CHOICES:
		assert_true((Settings.CHOICES[id]["options"] as Array).has(Settings.CHOICES[id]["default"]), id)
