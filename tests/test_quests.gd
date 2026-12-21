extends "res://tests/test_case.gd"
## Villager jobs: bring items, hunt, build and skill goals.

var _built := {}
var _kills := {}


func _ctx(inv: Inventory, skills: Skills, age := 1, names := ["Gwen", "Dai"]) -> Dictionary:
	var r := Research.new()
	return Quests.context(inv, WorldState.new(), skills, r, age, _kills, func(t: String) -> int: return int(_built.get(t, 0)), names)


func _rng() -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	return rng


func test_fill_makes_three_different_jobs_once_a_day() -> void:
	var q := Quests.new()
	var ctx := _ctx(Inventory.new(), Skills.new())
	assert_eq(q.fill(1, ctx, _rng()), 3)
	var kinds := {}
	for j in q.list:
		kinds[j["kind"]] = true
		assert_true(["Gwen", "Dai"].has(j["giver"]))
		assert_true(int(j["reward"]) > 0)
		assert_true(Quests.describe(j) != "")
	assert_eq(kinds.size(), 3, "three different kinds")
	q.list.remove_at(0)
	assert_eq(q.fill(1, ctx, _rng()), 0, "same day: nothing new")
	assert_eq(q.fill(2, ctx, _rng()), 1, "next morning: the empty slot fills")


func test_no_villagers_no_jobs() -> void:
	var q := Quests.new()
	assert_eq(q.fill(1, _ctx(Inventory.new(), Skills.new(), 1, []), _rng()), 0)


func test_fetch_takes_the_items() -> void:
	var q := Quests.new()
	var inv := Inventory.new()
	var ctx := _ctx(inv, Skills.new())
	q.list.append({"id": 1, "kind": "fetch", "target": "log", "amount": 10, "start": 0, "reward": 16, "giver": "Gwen", "told": false, "intro": ""})
	assert_eq(q.claim(1, ctx), 0, "not enough logs")
	inv.add("log", 12)
	assert_true(Quests.is_done(q.list[0], ctx))
	assert_eq(q.claim(1, ctx), 16)
	assert_eq(inv.count("log"), 2, "ten logs handed over")
	assert_true(q.list.is_empty())


func test_hunts_and_builds_only_count_after_the_job_is_given() -> void:
	var ctx := _ctx(Inventory.new(), Skills.new(), 3)
	_kills["dire_wolf"] = 5
	_built["kiln"] = 2
	var rng := _rng()
	var hunt := Quests.make("hunt", ctx, rng)
	assert_true(Creatures.TYPES.has(hunt["target"]))
	assert_true(Quests.hunt_pool(1).has("deer"))
	assert_true(not Quests.hunt_pool(1).has("stone_golem"), "no golems in the Stone Age")
	var h := {"kind": "hunt", "target": "dire_wolf", "amount": 2, "start": 5}
	assert_eq(Quests.progress(h, ctx), 0)
	_kills["dire_wolf"] = 7
	assert_true(Quests.is_done(h, ctx))
	var b := {"kind": "build", "target": "kiln", "amount": 1, "start": 2}
	assert_true(not Quests.is_done(b, ctx))
	_built["kiln"] = 3
	assert_true(Quests.is_done(b, ctx))


func test_skill_goal() -> void:
	var sk := Skills.new()
	var ctx := _ctx(Inventory.new(), sk)
	var q := Quests.make("skill", ctx, _rng())
	assert_eq(int(q["amount"]), 4, "a few levels above level 1")
	sk.add_xp(q["target"], Skills.xp_for_level(4))
	assert_true(Quests.is_done(q, ctx))


func test_skip_swaps_in_another_job() -> void:
	var q := Quests.new()
	var ctx := _ctx(Inventory.new(), Skills.new())
	q.fill(1, ctx, _rng())
	var first: Dictionary = q.list[0]
	q.skip(int(first["id"]), ctx, _rng())
	assert_eq(q.list.size(), 3)
	assert_true(q.find(int(first["id"])) < 0, "the old job is gone")


func test_build_jobs_come_from_research() -> void:
	var r := Research.new()
	assert_true(not Quests.build_pool(r, 1).has("library"), "the library needs Writing")
	r.done.append("writing")
	assert_true(Quests.build_pool(r, 2).has("library"))
	assert_eq(Quests.build_amount("stone_wall"), 4)
	assert_eq(Quests.build_amount("kiln"), 1)


func test_every_age_has_fetch_items() -> void:
	for a in range(1, Ages.AGES.size() + 1):
		var pool := Quests.fetch_pool(a)
		assert_true(not pool.is_empty(), "age %d" % a)
		for id in pool:
			assert_true(ItemDB.exists(id), "%s is an item" % id)


func test_save_round_trip() -> void:
	var q := Quests.new()
	q.fill(4, _ctx(Inventory.new(), Skills.new()), _rng())
	var copy := Quests.new()
	copy.from_data(JSON.parse_string(JSON.stringify(q.to_data())))
	assert_eq(copy.list.size(), 3)
	assert_eq(copy.last_fill_day, 4)
	assert_eq(copy.next_id, q.next_id)
	assert_eq(typeof(copy.list[0]["amount"]), TYPE_INT)
	copy.from_data({"list": [{"id": 1, "kind": "hunt", "target": "dragon", "amount": 1}]})
	assert_true(copy.list.is_empty(), "unknown targets are dropped")


func test_wording() -> void:
	assert_eq(Quests.describe({"kind": "hunt", "target": "dire_wolf", "amount": 3}), "Hunt 3 Dire wolves")
	assert_eq(Quests.describe({"kind": "hunt", "target": "deer", "amount": 4}), "Hunt 4 Deer")
	assert_eq(Quests.describe({"kind": "build", "target": "kiln", "amount": 1}), "Build a kiln")
	assert_eq(Quests.describe({"kind": "build", "target": "stone_wall", "amount": 4}), "Build 4 stone walls")
	assert_eq(Quests.describe({"kind": "skill", "target": "mining", "amount": 12}), "Reach Mining 12")
