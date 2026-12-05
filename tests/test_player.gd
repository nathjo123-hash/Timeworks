extends "res://tests/test_case.gd"


func test_forward_with_zero_yaw() -> void:
	var d := Player.move_direction(Vector2(0, -1), 0.0)
	assert_near(d.x, 0.0)
	assert_near(d.y, 0.0)
	assert_near(d.z, -1.0)


func test_forward_with_quarter_turn() -> void:
	var d := Player.move_direction(Vector2(0, -1), PI / 2.0)
	assert_near(d.x, -1.0)
	assert_near(d.z, 0.0)


func test_should_respawn_below_floor() -> void:
	assert_true(Player.should_respawn(-51.0))
	assert_true(not Player.should_respawn(-49.0))
