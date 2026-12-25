extends "res://tests/test_case.gd"


func test_every_age_has_its_chapter_and_its_helper() -> void:
	assert_eq(StoryText.CHAPTERS.size(), Ages.AGES.size())
	assert_eq(StoryText.FAMILY.size(), Ages.AGES.size())
	for c in StoryText.CHAPTERS:
		for m in ["start", "learned", "half", "done"]:
			assert_true(str(c["beats"].get(m, "")).length() > 20, "%s %s" % [c["title"], m])


func test_the_family_runs_through_the_alphabet() -> void:
	for i in StoryText.FAMILY.size():
		assert_eq(StoryText.FAMILY[i]["name"][0], "CDEFGHIJK"[i])
		assert_true(not VillagerNames.NAMES.has(StoryText.FAMILY[i]["name"]))


func test_every_great_enemy_has_a_story() -> void:
	for id in Bosses.ORDER:
		assert_true(StoryText.BOSSES.has(id), id)


func test_every_tale_can_be_done_in_its_age() -> void:
	for t in StoryText.TALES:
		assert_true(t["steps"].size() >= 3, t["id"])
		for s in t["steps"]:
			var q: Dictionary = s.duplicate()
			q["id"] = 1
			assert_true(Quests._valid(q), "%s: %s" % [t["id"], s["target"]])
			for r in s["reward"]:
				assert_true(ItemDB.exists(r), r)
			if s["kind"] == "build":
				var by := Research.unlocked_by("pieces", s["target"])
				var age: int = int(Research.node(by)["age"]) if by != "" else 1
				age = maxi(age, int(BuildPieces.PIECES[s["target"]].get("age", 1)))
				assert_true(age <= int(t["age"]), "%s needs %s in age %d" % [t["id"], s["target"], age])
			if s["kind"] == "fetch":
				for r in Recipes.ALL:
					if r["out"] == s["target"]:
						var by := Research.unlocked_by("recipes", r["id"])
						if by != "":
							assert_true(int(Research.node(by)["age"]) <= int(t["age"]), "%s: %s" % [t["id"], s["target"]])


func test_clues_can_all_be_found() -> void:
	for c in StoryText.CLUES:
		var f: Array = c.get("from", "beat:1:start").split(":")
		match f[0]:
			"page":
				assert_true(int(f[1]) < StoryText.PAGES.size())
			"ruin":
				assert_true(int(f[1]) < StoryText.RUINS.size())
			"boss":
				assert_true(Bosses.ALL.has(f[1]))
			"beat":
				assert_true(StoryText.CHAPTERS[int(f[1]) - 1]["beats"].has(f[2]))


func test_moments_come_in_order() -> void:
	assert_eq(Story.due(1, false, 0, false), ["start"])
	assert_eq(Story.due(1, true, 0, false), ["start", "learned"])
	assert_eq(Story.due(1, true, 3, true), ["start", "learned", "half", "done"])


func test_pages_and_ruins_lie_on_dry_land() -> void:
	for sd in [7, 515, 90210]:
		var gen := WorldGen.new(sd, true)
		for q in [["page", StoryText.PAGES.size()], ["ruin", StoryText.RUINS.size()]]:
			for i in q[1]:
				var p := Story.place(gen, q[0], i)
				assert_true(gen.height(p.x, p.z) > WorldGen.SEA_LEVEL, "%d %s %d" % [sd, q[0], i])
				assert_eq(p, Story.place(gen, q[0], i))


func test_a_tale_is_told_step_by_step() -> void:
	var inv := Inventory.new()
	var ctx := Quests.context(inv, WorldState.new(), Skills.new(), Research.new(), 1, {"dire_wolf": 5}, func(_t: String) -> int: return 0, ["Bryn"])
	var d := {}
	Tales.begin(d, "fam1", ctx)
	assert_true(not Tales.ready(d, "fam1", ctx))
	inv.add("log", 10)
	assert_true(Tales.ready(d, "fam1", ctx))
	Tales.advance(d, "fam1", ctx)
	Tales.advance(d, "fam1", ctx)
	assert_eq(int(d["fam1"]["start"]), 5, "wolves killed before don't count")
	assert_true(not Tales.ready(d, "fam1", ctx))
	ctx["kills"]["dire_wolf"] = 6
	assert_true(Tales.ready(d, "fam1", ctx))
	Tales.advance(d, "fam1", ctx)
	assert_true(Tales.over(d, "fam1"))
	assert_true(not Tales.ready(d, "fam1", ctx))


func test_villagers_tell_one_new_tale_at_a_time() -> void:
	var ctx := Quests.context(Inventory.new(), WorldState.new(), Skills.new(), Research.new(), 9, {}, func(_t: String) -> int: return 0, ["Bryn"])
	var d := {}
	assert_eq(Tales.open(d, 9, [], ctx), [])
	assert_eq(Tales.open(d, 9, ["Bryn"], ctx), ["lost_boat"])
	assert_eq(Tales.open(d, 9, ["Bryn"], ctx), ["lost_boat"])
	d["lost_boat"]["step"] = 3
	assert_eq(Tales.open(d, 9, ["Bryn"], ctx), ["baker"])
	d["baker"]["step"] = 3
	assert_eq(Tales.open(d, 2, ["Bryn"], ctx), [], "the next waits for its age")
