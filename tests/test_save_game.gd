extends "res://tests/test_case.gd"

const PATH := "user://test_save.json"


func _cleanup() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))


func test_save_roundtrip() -> void:
	var data := {"version": 1, "seed": 99, "player": [1.5, 2.0, -3.0], "time": 0.4}
	assert_true(SaveGame.save(PATH, data))
	var loaded := SaveGame.load(PATH)
	assert_eq(int(loaded["seed"]), 99)
	assert_near(loaded["time"], 0.4)
	assert_eq(loaded["player"].size(), 3)
	_cleanup()


func test_load_missing_save_is_empty() -> void:
	assert_eq(SaveGame.load("user://nope.json"), {})


func test_load_corrupt_save_is_empty() -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	f.store_string("{not json")
	f.close()
	assert_eq(SaveGame.load(PATH), {})
	_cleanup()
