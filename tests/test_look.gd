extends "res://tests/test_case.gd"


func test_default_matches_the_original_traveller() -> void:
	var s := Look.to_style(Look.DEFAULT)
	assert_eq(s["top"], Humanoid.PLAYER_STYLE["top"])
	assert_eq(s["skin"], Humanoid.PLAYER_STYLE["skin"])
	assert_eq(s["glow"], Humanoid.PLAYER_STYLE["glow"])
	assert_true(not s["beard"])


func test_bad_saves_fall_back() -> void:
	assert_eq(Look.normalize(null), Look.DEFAULT)
	assert_eq(Look.normalize({"suit": "red"}), Look.DEFAULT)
	assert_eq(int(Look.normalize({"suit": 99})["suit"]), 99 % Look.OPTIONS["suit"].size())
	assert_eq(int(Look.normalize({"skin": 2.0})["skin"]), 2, "JSON numbers load")


func test_stepping_wraps_round() -> void:
	var l := Look.step(Look.DEFAULT, "glow", -1)
	assert_eq(int(l["glow"]), Look.OPTIONS["glow"].size() - 1)
	assert_eq(int(Look.step(l, "glow", 1)["glow"]), 0)


func test_every_choice_builds_a_body() -> void:
	for key in Look.ORDER:
		for i in Look.OPTIONS[key].size():
			var l := Look.DEFAULT.duplicate()
			l[key] = i
			var h := Humanoid.new(Look.to_style(l))
			assert_true(h.get_child_count() > 0, "%s %d" % [key, i])
			h.free()
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	assert_eq(Look.normalize(Look.random(rng)).size(), Look.ORDER.size())
