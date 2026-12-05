extends "res://tests/test_case.gd"


func _terrain(s: int) -> TestTerrain:
	var t := TestTerrain.new()
	t.seed = s
	return t


func test_terrain_is_deterministic() -> void:
	var a := _terrain(1234)
	var b := _terrain(1234)
	assert_eq(a.height_at(10, 20), b.height_at(10, 20))
	a.free()
	b.free()


func test_terrain_differs_by_seed() -> void:
	var a := _terrain(1)
	var b := _terrain(2)
	assert_true(a.height_at(10, 20) != b.height_at(10, 20))
	a.free()
	b.free()
