extends "res://tests/test_case.gd"


func _make() -> TouchStick:
	var j := TouchStick.new()
	j.position = Vector2.ZERO
	j.size = Vector2(300, 300)
	j.radius = 100.0
	return j


func test_dead_zone_is_zero() -> void:
	assert_eq(TouchStick.compute_vector(Vector2(5, 0), 100.0, 10.0), Vector2.ZERO)


func test_full_push_is_unit() -> void:
	var v := TouchStick.compute_vector(Vector2(200, 0), 100.0, 10.0)
	assert_near(v.x, 1.0)
	assert_near(v.y, 0.0)


func test_half_push() -> void:
	var v := TouchStick.compute_vector(Vector2(55, 0), 100.0, 10.0)
	assert_near(v.x, 0.5)


func test_two_touches_keep_their_own_index() -> void:
	var j := _make()
	assert_true(j.press(0, Vector2(150, 150)), "first touch claimed")
	j.drag(0, Vector2(250, 150))
	var before := j.output
	assert_true(not j.press(1, Vector2(100, 100)), "second touch not claimed")
	j.drag(1, Vector2(0, 0))
	assert_eq(j.touch_index, 0)
	assert_eq(j.output, before)
	j.free()


func test_release_all_resets_vector() -> void:
	var j := _make()
	j.press(0, Vector2(150, 150))
	j.drag(0, Vector2(300, 150))
	j.release_all()
	assert_eq(j.output, Vector2.ZERO)
	assert_eq(j.touch_index, -1)
	j.free()
