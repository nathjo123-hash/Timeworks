extends "res://tests/test_case.gd"


func test_level_one_at_zero_xp() -> void:
	var s := Skills.new()
	assert_eq(s.level("woodcutting"), 1)


func test_known_thresholds() -> void:
	assert_eq(Skills.xp_for_level(2), 83)
	assert_eq(Skills.xp_for_level(10), 1154)
	assert_eq(Skills.xp_for_level(50), 101333)
	assert_eq(Skills.level_for_xp(82), 1)
	assert_eq(Skills.level_for_xp(83), 2)


func test_add_xp_reports_levels() -> void:
	var s := Skills.new()
	assert_eq(s.add_xp("mining", 100), 1)
	assert_eq(s.level("mining"), 2)
	assert_eq(s.add_xp("mining", 10), 0)


func test_level_capped_at_50() -> void:
	var s := Skills.new()
	s.add_xp("fishing", 10_000_000)
	assert_eq(s.level("fishing"), 50)


func test_skills_roundtrip() -> void:
	var s := Skills.new()
	s.add_xp("cooking", 500)
	var c := Skills.new()
	c.from_data(JSON.parse_string(JSON.stringify(s.to_data())))
	assert_eq(c.xp("cooking"), 500)
	assert_eq(c.level("cooking"), s.level("cooking"))
