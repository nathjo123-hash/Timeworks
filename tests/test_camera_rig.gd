extends "res://tests/test_case.gd"


func test_mode_cycle_order() -> void:
	assert_eq(CameraRig.next_mode(CameraRig.Mode.FIRST), CameraRig.Mode.THIRD)
	assert_eq(CameraRig.next_mode(CameraRig.Mode.THIRD), CameraRig.Mode.TOP_DOWN)
	assert_eq(CameraRig.next_mode(CameraRig.Mode.TOP_DOWN), CameraRig.Mode.FIRST)


func test_first_person_pitch_clamped() -> void:
	assert_near(CameraRig.clamp_pitch(CameraRig.Mode.FIRST, 2.0), 1.4)
	assert_near(CameraRig.clamp_pitch(CameraRig.Mode.FIRST, -2.0), -1.4)


func test_third_person_pitch_clamped() -> void:
	assert_near(CameraRig.clamp_pitch(CameraRig.Mode.THIRD, 2.0), 0.5)
	assert_near(CameraRig.clamp_pitch(CameraRig.Mode.THIRD, -2.0), -1.2)


func test_top_down_pitch_fixed() -> void:
	assert_near(CameraRig.clamp_pitch(CameraRig.Mode.TOP_DOWN, 0.0), -1.05)
