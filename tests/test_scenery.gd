extends "res://tests/test_case.gd"
## Falling trees, armour on the body, things on belts, footprints, scaffolding, photos and the water's colours.


func test_a_tree_leans_then_falls_and_settles() -> void:
	assert_near(Felling.lean(0.0), 0.0, 0.001)
	assert_true(Felling.lean(Felling.FALL * 0.5) < 0.2, "slow to start")
	assert_near(Felling.lean(Felling.FALL), 1.0, 0.001)
	assert_true(Felling.lean(Felling.FALL + 0.2) < 1.0, "a bounce")
	assert_near(Felling.lean(Felling.FALL + 2.0), 1.0, 0.001)


func test_every_piece_of_armour_shows_and_comes_off() -> void:
	for id in ItemDB.ITEMS:
		var item := ItemDB.get_item(id)
		if not item.has("armour"):
			continue
		var h := Humanoid.new(Look.to_style(Look.DEFAULT))
		var on := {"head": "", "body": "", "legs": ""}
		on[item["slot"]] = id
		var got := Armour.wear(h, on)
		assert_true(got.size() >= 1, id)
		for n in got:
			assert_true(n.get_child_count() > 0, id + " has a model")
		h.free()
	var bare := Humanoid.new(Look.to_style(Look.DEFAULT))
	assert_eq(Armour.wear(bare, {"head": "", "body": "", "legs": ""}), [])
	bare.free()


func test_things_on_belts_look_like_what_they_are() -> void:
	assert_eq(ConveyorView.shape_for("iron_bar"), "bar")
	assert_eq(ConveyorView.shape_for("iron_ore"), "lump")
	assert_eq(ConveyorView.shape_for("clockwork_gear"), "gear")
	assert_eq(ConveyorView.shape_for("copper_wire"), "coil")
	assert_eq(ConveyorView.shape_for("log"), "log")
	for s in ConveyorView.SHAPES:
		var box := ConveyorView.mesh_for(s).get_aabb()
		assert_true(box.size.x < 0.6 and box.size.y < 0.5 and box.size.z < 0.6, "%s fits the belt" % s)


func test_prints_only_in_sand_and_snow() -> void:
	var gen := WorldGen.new(515, true)
	var seen := {}
	for k in 4000:
		var x := sin(k * 1.7) * (40.0 + k * 0.4)
		var z := cos(k * 2.3) * (40.0 + k * 0.4)
		var h := gen.height(x, z)
		var g := Footprints.ground(gen, x, z, h, 0.0)
		seen[g] = true
		if g != "":
			assert_true(h > WorldGen.SEA_LEVEL)
	assert_true(seen.has("") and seen.has("sand"), str(seen.keys()))
	assert_eq(Footprints.ground(gen, 0, 0, 3.0, 0.9), "snow", "snow lies in winter")


func test_buildings_go_up_in_three_pushes() -> void:
	assert_near(Scaffold.risen(0.0), 0.0, 0.001)
	assert_near(Scaffold.risen(1.0), 1.0, 0.001)
	assert_near(Scaffold.risen(0.32), Scaffold.risen(0.25), 0.001)   # a rest between them
	var last := -1.0
	for k in 50:
		assert_true(Scaffold.risen(k / 49.0) >= last)
		last = Scaffold.risen(k / 49.0)


func test_a_photo_is_saved() -> void:
	var path := PhotoMode.save(Image.create(8, 8, false, Image.FORMAT_RGB8))
	assert_true(path.ends_with(".png") and FileAccess.file_exists(path), path)
	DirAccess.remove_absolute(path)
	assert_eq(PhotoMode.save(null), "")
