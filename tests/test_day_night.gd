extends "res://tests/test_case.gd"


func test_noon_sun_high() -> void:
	assert_near(DayNight.sun_elevation(0.5), PI / 2.0)


func test_midnight_sun_low() -> void:
	assert_near(DayNight.sun_elevation(0.0), -PI / 2.0)


func test_daylight_range() -> void:
	assert_near(DayNight.daylight(0.0), 0.0)
	assert_near(DayNight.daylight(0.5), 1.0)
	var dawn := DayNight.daylight(0.25)
	assert_true(dawn > 0.0 and dawn < 1.0, "dawn %f" % dawn)
