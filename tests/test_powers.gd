extends "res://tests/test_case.gd"


func test_powers_open_with_research_and_arcana() -> void:
	var r := Research.new()
	var p := Powers.new()
	assert_true(Powers.known(r).is_empty())
	assert_true(p.problem("bolt", r, 1) != "")
	r.done = ["ember_lore"]
	assert_eq(Powers.known(r), ["bolt"])
	assert_eq(p.problem("bolt", r, 1), "")
	r.done = Research.ORDER.duplicate()
	assert_eq(Powers.known(r).size(), Powers.ORDER.size())
	assert_true(p.problem("storm", r, 10).contains("Arcana"))
	for id in Powers.ORDER:
		assert_true(Research.NODES.has(Powers.ALL[id]["needs"]), id)
		assert_true(float(Powers.ALL[id]["cost"]) <= Powers.most(int(Powers.ALL[id]["level"])), "%s can be used as soon as it opens" % id)


func test_power_is_spent_and_comes_back() -> void:
	var r := Research.new()
	r.done = ["ember_lore"]
	var p := Powers.new()
	for i in 4:
		assert_eq(p.problem("bolt", r, 1), "")
		assert_true(p.use("bolt") > 0)
		assert_true(p.problem("bolt", r, 1).begins_with("Ready in"))
		p.tick(1.1, 1)
	assert_true(p.problem("bolt", r, 1).begins_with("Not enough"))
	assert_true(p.feed("ember_shard", 1))
	assert_eq(p.problem("bolt", r, 1), "")
	p.tick(1000.0, 1)
	assert_near(p.power, Powers.most(1), 0.01)
	assert_true(not p.feed("rune_shard", 1), "no shard wasted when full")
	assert_true(not p.feed("log", 1))
	var q := Powers.new()
	p.use("ward")
	p.picked = "ward"
	q.from_data(p.to_data())
	assert_near(q.power, p.power, 0.01)
	assert_eq(q.picked, "ward")
	assert_true(p.ward > 10.0)
	p.tick(20.0, 1)
	assert_eq(p.ward, 0.0)


func test_magic_becomes_science() -> void:
	assert_eq(Powers.title("bolt", 1), "Fire bolt")
	assert_eq(Powers.title("bolt", 6), "Plasma bolt")
