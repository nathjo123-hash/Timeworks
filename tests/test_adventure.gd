extends "res://tests/test_case.gd"
## The rules behind bosses, pets, rides, pens, crops, raids, islands and the Moon.


func test_every_age_has_a_boss() -> void:
	assert_eq(Bosses.ORDER.size(), Ages.AGES.size())
	for i in Bosses.ORDER.size():
		var b: Dictionary = Bosses.ALL[Bosses.ORDER[i]]
		assert_eq(int(b["age"]), i + 1)
		assert_true(ItemDB.exists(b["loot"]), b["loot"])
		assert_true(HumanoidFoe.handles(Bosses.ORDER[i]) or BossModel.handles(Bosses.ORDER[i]) or CreatureModel.SHAPES.has(Bosses.ORDER[i]), "%s has a body" % Bosses.ORDER[i])
		if b.has("calls"):
			assert_true(not Creatures.info(b["calls"]).is_empty())
		assert_true(not (b["moves"] as Array).has("call") or b.has("calls"))


func test_lairs_are_dry_and_stay_put() -> void:
	for s in [515, 77, 1234]:
		var g := WorldGen.new(s, true)
		var last := Vector3.INF
		for id in Bosses.ORDER:
			var p := Bosses.lair(g, id)
			assert_true(p.y > WorldGen.SEA_LEVEL + 0.5, "%s stands on dry land" % id)
			assert_eq(p, Bosses.lair(g, id))
			assert_true(Vector2(p.x, p.z).length() > 100.0, "well away from the start")
			assert_true(p.distance_to(last) > Bosses.ARENA * 2.0, "rings don't overlap")
			last = p


func test_a_boss_is_a_fair_fight() -> void:
	# With the ordinary weapon and armour of the age, a boss takes a while but not for ever, and a few hits
	# never finish you.
	var kit := {1: ["stone_club", 13], 2: ["bronze_sword", 20], 3: ["iron_sword", 32], 4: ["steel_sword", 44], 5: ["steel_sword", 44], 6: ["steel_sword", 44], 7: ["steel_sword", 44], 8: ["steel_sword", 44], 9: ["steel_sword", 44]}
	for id in Bosses.ORDER:
		var b: Dictionary = Bosses.ALL[id]
		var w: Dictionary = ItemDB.get_item(kit[b["age"]][0])["weapon"]
		var level := int(b["level"]) - 3
		var dps := Combat.damage_dealt(float(w["damage"]), level) * Combat.hit_chance(level, int(b["level"])) / float(w["cooldown"]) * 0.55
		var time := float(b["hp"]) / dps
		assert_true(time > 20.0 and time < 130.0, "%s takes %d s" % [id, int(time)])
		var worst := Combat.damage_taken(float(b["hit"]) * 1.4, kit[b["age"]][1], false)
		assert_true(worst < 34.0, "%s hits for %d" % [id, int(worst)])


func test_boss_prize_comes_once_then_a_rest() -> void:
	var s := WorldState.new()
	assert_true(Bosses.is_waiting(s, "dragon"))
	assert_eq(int(Bosses.reward(s, "dragon").get("dragon_blade", 0)), 1)
	s.beaten["dragon"] = s.clock
	assert_true(not Bosses.is_waiting(s, "dragon"))
	assert_true(not Bosses.reward(s, "dragon").has("dragon_blade"))
	s.clock += Bosses.AGAIN_AFTER + 1.0
	assert_true(Bosses.is_waiting(s, "dragon"))


func test_pen_makes_things_while_there_is_feed() -> void:
	var s := {"animals": [{"type": "cow", "due": 0.0}, {"type": "chicken", "due": 0.0}], "feed": 5, "t": 0.0}
	Pens.grow(s, 310.0)
	assert_eq(int(s["ready"]["milk"]), 2)
	assert_eq(int(s["ready"]["egg"]), 3)
	assert_eq(int(s["feed"]), 0)
	Pens.grow(s, 2000.0)
	assert_eq(int(s["ready"]["milk"]), 2, "nothing without feed")
	for t in Pens.GIVES:
		assert_true(ItemDB.exists(Pens.GIVES[t]) and Livestock.TYPES.has(t) and Pens.EVERY.has(t) and Pens.COATS.has(t))


func test_two_of_a_kind_have_young() -> void:
	var s := {"animals": [{"type": "sheep", "due": 0.0}, {"type": "sheep", "due": 0.0}], "feed": 40, "t": 0.0}
	for i in 20:
		Pens.grow(s, (i + 1) * 60.0)
	assert_eq(s["animals"].size(), 3)
	for i in 400:
		s["feed"] = 40
		Pens.grow(s, 1200.0 + i * 60.0)
	assert_eq(s["animals"].size(), Pens.ROOM, "never more than there is room for")


func test_crops_grow_from_real_seeds() -> void:
	var s := WorldState.new()
	for c in Crops.ALL:
		assert_true(ItemDB.exists(c) and ItemDB.exists(Crops.ALL[c]["seed"]), c)
		var plot := s.add_structure("farm_plot", Vector3.ZERO, 0.0)
		s.plant(plot, c)
		var was := s.clock
		s.clock += WorldState.GROW_TIME * Crops.grow_time(c) + 1.0
		assert_eq(s.crop_progress(plot), 1.0, c)
		s.clock = was
	var inv := Inventory.new()
	assert_eq(Crops.plantable(inv, 50), [])
	inv.add("corn_seeds", 1)
	assert_eq(Crops.plantable(inv, 1), [], "corn needs Farming 9")
	assert_eq(Crops.plantable(inv, 9), ["corn"])


func test_a_meal_helps_for_a_while() -> void:
	var v := Vitals.new()
	assert_eq(v.helped("strong", 1.25), 1.0)
	v.enjoy("strong")
	assert_eq(v.helped("strong", 1.25), 1.25)
	assert_eq(v.helped("quick", 1.2), 1.0)
	v.enjoy("all")
	assert_eq(v.helped("quick", 1.2), 1.2)
	v.tick(Vitals.MEAL_TIME + 1.0)
	assert_eq(v.helped("quick", 1.2), 1.0)
	for id in ItemDB.ITEMS:
		if ItemDB.ITEMS[id].has("meal"):
			assert_true(Vitals.MEALS.has(ItemDB.ITEMS[id]["meal"]), id)


func test_rides_and_pets_are_real() -> void:
	for i in Stable.FROM_ITEM:
		assert_true(ItemDB.exists(i) and Mount.KINDS.has(Stable.FROM_ITEM[i]), i)
		assert_true(not Recipes.find(i).is_empty(), "%s can be made" % i)
	for p in Pet.KINDS:
		assert_true(Creatures.TYPES.has(p))
		for f in Pet.KINDS[p]["food"]:
			assert_true(ItemDB.exists(f), f)
	for k in Mount.KINDS:
		var m := Mount.new(k)
		m.animate(0.1, 4.0)
		m.free()


func test_raids_grow_but_not_for_ever() -> void:
	assert_true(Raids.size_of(2, 0) >= 3)
	assert_true(Raids.size_of(9, 50) <= 12)
	for a in range(2, 10):
		assert_true(not Creatures.info(Raids.who(a)).is_empty())
		assert_true(HumanoidFoe.handles(Raids.who(a)))
	for t in Raids.TOWERS:
		assert_true(BuildPieces.is_piece(t), t)
	for w in Raids.WALLS:
		assert_true(BuildPieces.is_piece(w), w)


func test_islands_stand_in_the_sea() -> void:
	var g := WorldGen.new(515, true)
	var n := 0
	for i in 30:
		for p in Isles.in_ring(g, 200.0 + i * 34.0):
			n += 1
			assert_true(p.y > 1.0)
	assert_true(n > 0, "at least one island near home")
	for id in Isles.treasure(Vector3(500, 0, 0), 9):
		assert_true(ItemDB.exists(id), id)


func test_moon_base_can_be_built_in_order() -> void:
	var built := {}
	for id in SpaceTrip.ORDER:
		var m: Dictionary = SpaceTrip.MODULES[id]
		for n in m.get("needs", []):
			assert_true(built.has(n), "%s before %s" % [n, id])
		for c in m["cost"]:
			assert_true(ItemDB.exists(c), c)
		for c in m.get("makes", []):
			assert_true(ItemDB.exists(c), c)
		built[id] = true
	assert_eq(SpaceTrip.made({"t": 0.0}, "drill", 250.0), 2)
	assert_eq(SpaceTrip.made({"t": 0.0}, "drill", 999999.0), 40)
	var plan := MoonPlan.new(5)
	assert_true(plan.can_stand(0, 6) and not plan.can_stand(MoonPlan.WIDE, 0))
	assert_true(plan.props.size() > 20)


func test_adventure_is_saved() -> void:
	var s := WorldState.new()
	s.beaten["spider"] = 12.0
	s.adventure = {"pet": {"type": "dire_wolf", "name": "Ash"}, "rides": {"raft": {}}, "isles": ["1:2"]}
	var t := WorldState.new()
	t.from_data(JSON.parse_string(JSON.stringify(s.to_data())))
	assert_eq(t.beaten["spider"], 12.0)
	assert_eq(t.adventure["pet"]["name"], "Ash")
	assert_true(t.adventure["rides"].has("raft"))
	t.from_data({})
	assert_true(t.beaten.is_empty() and t.adventure.is_empty())


func test_seasons_turn_and_rivers_only_run_in_new_worlds() -> void:
	assert_true(Weather.season_at(0.0) != Weather.season_at(DayNight.DAY_LENGTH * Weather.SEASON_DAYS * 2.0))
	var old := WorldGen.new(515)
	var new_ := WorldGen.new(515, true)
	var differ := 0
	for i in 400:
		var x := i * 3.0 - 600.0
		if absf(old.height(x, 260.0) - new_.height(x, 260.0)) > 0.5:
			differ += 1
	assert_true(differ > 0, "a river crosses here")
	assert_true(BuildPieces.is_floor("bridge") and BuildPieces.HANG_WALLS.has("window_wall"))
