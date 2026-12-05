extends "res://tests/test_case.gd"


func test_food_drains() -> void:
	var v := Vitals.new()
	v.tick(600.0)
	assert_near(v.food, 50.0, 0.01)


func test_starving_hurts() -> void:
	var v := Vitals.new()
	v.food = 0.0
	v.tick(10.0)
	assert_near(v.health, 90.0, 0.01)


func test_regenerates_when_fed() -> void:
	var v := Vitals.new()
	v.health = 50.0
	v.tick(10.0)
	assert_true(v.health > 50.0)


func test_eat_caps_food() -> void:
	var v := Vitals.new()
	v.health = 80.0
	v.eat(25, 10)
	assert_near(v.food, 100.0)
	assert_near(v.health, 90.0)


func test_death_reported() -> void:
	var v := Vitals.new()
	v.food = 0.0
	v.health = 0.5
	assert_true(v.tick(1.0))
