extends "res://tests/test_case.gd"
## Every item has a picture of its own, and the pictures only name real items.


func test_every_item_has_a_picture() -> void:
	for id in ItemDB.ITEMS:
		assert_true(ItemIcons.shape_of(id) != "gem", "%s has its own picture" % id)


func test_pictures_name_real_items() -> void:
	for id in ItemIcons.SHAPES:
		assert_true(ItemDB.exists(id), "%s is an item" % id)


func test_tools_take_their_metal_colour() -> void:
	assert_eq(ItemIcons.material_colour("steel_pick"), ItemIcons.MATERIALS["steel"])
	assert_eq(ItemIcons.material_colour("bronze_helm"), ItemIcons.MATERIALS["bronze"])
	assert_eq(ItemIcons.material_colour("coin"), ItemDB.colour("coin"), "not a tool: its own colour")


func test_every_picture_is_painted_and_unlike_the_others() -> void:
	var seen := {}
	for id in ItemDB.ITEMS:
		var img := ItemIcons.pixel_image(id)
		assert_eq(img.get_size(), Vector2i(PixelArt.N, PixelArt.N), id)
		var filled := 0
		var colours := {}
		for y in PixelArt.N:
			for x in PixelArt.N:
				var c := img.get_pixel(x, y)
				if c.a > 0.0:
					filled += 1
					colours[c.to_rgba32()] = true
		assert_true(filled > 150 and filled < 960, "%s fills its square (%d)" % [id, filled])
		assert_true(colours.size() >= 5, "%s is shaded (%d colours)" % [id, colours.size()])
		var key := hash(img.get_data())
		assert_true(not seen.has(key), "%s looks just like %s" % [id, seen.get(key, "")])
		seen[key] = id
