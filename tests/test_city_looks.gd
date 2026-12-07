extends "res://tests/test_case.gd"
## Stage 9d: homes that grow with the ages, paths, the town centre and clothes by age.


func test_home_style_per_age() -> void:
	assert_eq(Housing.style_for(1), "tent")
	assert_eq(Housing.style_for(2), "hut")
	assert_eq(Housing.style_for(4), "cottage")
	assert_eq(Housing.style_for(6), "terrace")
	assert_eq(Housing.style_for(9), "flat")
	assert_eq(Housing.style_for(99), "flat")
	assert_eq(Housing.style_for(0), "tent")
	var last := 0
	for style in Housing.ORDER:
		assert_true(Housing.capacity(style) > last, "%s holds more than the one before" % style)
		last = Housing.capacity(style)
	assert_true(Housing.older("tent", "hut"))
	assert_true(not Housing.older("flat", "hut"))
	assert_true(not Housing.older("hut", "hut"))


func test_homes_needed() -> void:
	assert_eq(Housing.homes_needed(0, 1), 0)
	assert_eq(Housing.homes_needed(1, 1), 1)
	assert_eq(Housing.homes_needed(4, 1), 2)
	assert_eq(Housing.homes_needed(24, 8), 2)
	assert_eq(Housing.homes_needed(5000, 1), Housing.MAX_HOMES)


func test_plots_are_unique_and_clear_of_the_totem() -> void:
	var a := Housing.plots()
	assert_eq(a, Housing.plots(), "same order every time")
	assert_true(a.size() >= Housing.MAX_HOMES, "enough plots for every home")
	var seen := {}
	for p in a:
		assert_true(not seen.has(p), "plot %s once" % p)
		seen[p] = true
		var pos: Vector3 = Housing.plot_position(Vector3.ZERO, p)
		assert_true(Vector2(pos.x, pos.z).length() >= 14.0 - 0.01, "plot %s is out of the square" % p)


func test_homes_face_the_totem() -> void:
	var centre := Vector3(10, 0, 10)
	for p in [Vector3(10, 0, 30), Vector3(10, 0, -10), Vector3(30, 0, 10), Vector3(-10, 0, 10)]:
		var dir: Vector3 = Basis(Vector3.UP, Housing.facing(centre, p)) * Vector3(0, 0, 1)
		var to: Vector3 = (centre - p).normalized()
		assert_true(dir.dot(to) > 0.99, "door at %s faces the totem" % p)


func test_homes_avoid_other_structures() -> void:
	var pos := Vector3(20, 0, 0)
	assert_true(not Housing.blocked(pos, []))
	assert_true(Housing.blocked(pos, [{"type": "chest", "pos": [21.0, 0.0, 1.0], "rot": 0.0}]))
	assert_true(not Housing.blocked(pos, [{"type": "chest", "pos": [40.0, 0.0, 0.0], "rot": 0.0}]))
	assert_true(BuildGrid.footprint("home", pos, 0.0).size.x > 4.0, "homes have a footprint")


func test_path_speeds() -> void:
	assert_true(BuildPieces.PATH_SPEED["dirt_path"] > 1.0)
	assert_true(BuildPieces.PATH_SPEED["cobble_path"] > BuildPieces.PATH_SPEED["dirt_path"])
	assert_true(BuildPieces.PATH_SPEED["road"] > BuildPieces.PATH_SPEED["cobble_path"])
	var list := [{"type": "dirt_path", "pos": [0.0, 1.0, 0.0], "rot": 0.0}, {"type": "road", "pos": [10.0, 1.0, 0.0], "rot": 0.0}]
	assert_eq(BuildPieces.path_speed_at(list, Vector3(0.5, 1.0, 0.5)), BuildPieces.PATH_SPEED["dirt_path"])
	assert_eq(BuildPieces.path_speed_at(list, Vector3(10.0, 1.1, 1.0)), BuildPieces.PATH_SPEED["road"])
	assert_eq(BuildPieces.path_speed_at(list, Vector3(5.0, 1.0, 0.0)), 1.0, "off the path")
	assert_eq(BuildPieces.path_speed_at(list, Vector3(0.0, 6.0, 0.0)), 1.0, "high above the path")


func test_paths_are_pieces() -> void:
	for p in BuildPieces.PATHS:
		assert_true(BuildPieces.ORDER.has(p), "%s in build order" % p)
		assert_true(BuildPieces.is_path(p))
		assert_true(not BuildPieces.is_floor(p))
		for id in BuildPieces.PIECES[p]["cost"]:
			assert_true(ItemDB.ITEMS.has(id), "%s cost %s" % [p, id])
	assert_eq(Research.unlocked_by("pieces", "dirt_path"), "", "dirt paths from the start")
	assert_eq(Research.unlocked_by("pieces", "cobble_path"), "masonry")


func test_outfits_by_age() -> void:
	assert_eq(Humanoid.outfit_for(1), "furs")
	assert_eq(Humanoid.outfit_for(2), "tunic")
	assert_eq(Humanoid.outfit_for(6), "workwear")
	assert_eq(Humanoid.outfit_for(9), "modern")
	var stone := Humanoid.villager_style("Bryn", Color.RED, 1)
	var modern := Humanoid.villager_style("Bryn", Color.RED, 8)
	assert_true(stone != modern, "clothes change with the age")
	assert_eq(stone.get("hair"), modern.get("hair"), "same face and hair")
	assert_eq(Humanoid.villager_style("Bryn", Color.RED, 6).get("hat"), "cap")
