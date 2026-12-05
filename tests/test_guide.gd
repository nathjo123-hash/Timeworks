extends "res://tests/test_case.gd"


func test_starts_with_the_axe() -> void:
	var g := Guide.new()
	assert_true(g.hint().contains("flint axe"))
	assert_eq(g.update({}), 0)


func test_moves_through_met_goals() -> void:
	var g := Guide.new()
	assert_eq(g.update({"axe": 1, "log": 7, "campfire": 1}), 3)
	assert_true(g.hint().contains("totem"))


func test_never_goes_back() -> void:
	var g := Guide.new()
	g.from_data([0, 1, 2, 3, 4, 5, 6, 7, 8])
	assert_eq(g.index, 9)
	assert_true(g.hint().contains("Ember Core"), "after shards, research the core")
	assert_eq(g.update({"ember_shards": 0}), 0)
	assert_eq(g.index, 9)


func test_out_of_order_waits_for_earlier_goals() -> void:
	var g := Guide.new()
	g.update({"villagers": 30})
	assert_true(g.hint().contains("flint axe"), "still starts at the axe")
	g.from_data(g.to_data() + [0, 1, 2, 3, 5, 6, 7, 8, 9])
	assert_true(g.hint().contains("Ember Core at the time machine"), "30 people already, so the core is next")
	g.update({"core_step": 3})
	assert_true(g.hint().contains("Bronze Age"), "then straight to the age-up")


func test_finishes_after_bronze() -> void:
	var g := Guide.new()
	var all := []
	for i in Guide.GOALS.size() - 1:
		all.append(i)
	g.from_data(all)
	g.update({"age": 2})
	assert_eq(g.hint(), Guide.DONE_HINT)
