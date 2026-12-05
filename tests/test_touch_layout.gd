extends "res://tests/test_case.gd"

const PATH := "user://test_controls.cfg"


func test_clamp_keeps_button_on_screen() -> void:
	var r := TouchLayout.clamp_rect(Rect2(1900, 1000, 120, 120), Vector2(1920, 1080))
	assert_eq(r.position, Vector2(1800, 960))
	assert_eq(r.size, Vector2(120, 120))


func test_clamp_negative_position() -> void:
	var r := TouchLayout.clamp_rect(Rect2(-40, -10, 100, 100), Vector2(1920, 1080))
	assert_eq(r.position, Vector2.ZERO)


func test_layout_roundtrip() -> void:
	TouchLayout.save_layout(PATH, {"jump": Rect2(10, 20, 100, 100)})
	var loaded := TouchLayout.load_layout(PATH)
	assert_eq(loaded.get("jump"), Rect2(10, 20, 100, 100))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))


func test_missing_layout_is_empty() -> void:
	assert_eq(TouchLayout.load_layout("user://does_not_exist.cfg"), {})
