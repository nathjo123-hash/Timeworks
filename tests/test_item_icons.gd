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
