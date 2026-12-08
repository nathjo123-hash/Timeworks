extends "res://tests/test_case.gd"


func test_add_stacks() -> void:
	var inv := Inventory.new()
	assert_eq(inv.add("stick", 30), 0)
	assert_eq(inv.add("stick", 30), 0)
	assert_eq(inv.count("stick"), 60)
	assert_eq(inv.slots[0]["count"], 50)
	assert_eq(inv.slots[1]["count"], 10)


func test_add_returns_leftover_when_full() -> void:
	var inv := Inventory.new()
	for i in Inventory.SIZE:
		inv.add("flint_axe", 1)
	assert_eq(inv.add("stick", 5), 5)
	assert_eq(inv.count("stick"), 0)
	assert_eq(inv.count("flint_axe"), Inventory.SIZE)


func test_tools_do_not_stack() -> void:
	var inv := Inventory.new()
	inv.add("flint_axe", 2)
	assert_eq(inv.slots[0]["count"], 1)
	assert_eq(inv.slots[1]["count"], 1)
	assert_true(inv.has_tool("axe"))
	assert_true(not inv.has_tool("pick"))


func test_remove_and_count() -> void:
	var inv := Inventory.new()
	inv.add("flint", 7)
	assert_true(inv.remove("flint", 5))
	assert_eq(inv.count("flint"), 2)
	assert_true(not inv.remove("flint", 3))
	assert_eq(inv.count("flint"), 2)
	assert_true(inv.remove("flint", 2))
	assert_eq(inv.slots[0], null)


func test_inventory_roundtrip() -> void:
	var inv := Inventory.new()
	inv.add("log", 12)
	inv.add("flint_pick", 1)
	var copy := Inventory.new()
	copy.from_data(JSON.parse_string(JSON.stringify(inv.to_data())))
	assert_eq(copy.count("log"), 12)
	assert_eq(copy.count("flint_pick"), 1)


func test_unknown_items_ignored_on_load() -> void:
	var inv := Inventory.new()
	inv.from_data([{"id": "laser_sword", "count": 1}, {"id": "stick", "count": 3}])
	assert_eq(inv.count("stick"), 3)
	assert_eq(inv.count("laser_sword"), 0)


func test_move_into_empty_swap_and_merge() -> void:
	var inv := Inventory.new()
	inv.add("log", 10)
	inv.add("stone", 5)
	assert_eq(inv.slots[0]["id"], "log")
	inv.move(0, 7)
	assert_true(inv.slots[0] == null and inv.slots[7]["id"] == "log", "moved to an empty slot")
	inv.move(1, 7)
	assert_true(inv.slots[1]["id"] == "log" and inv.slots[7]["id"] == "stone", "two items swap places")
	inv.slots[2] = {"id": "log", "count": 45}
	inv.move(1, 2)
	assert_eq(inv.slots[2]["count"], 50, "merged up to a full stack")
	assert_eq(inv.slots[1]["count"], 5, "the rest stays behind")
	inv.move(1, 1)
	assert_eq(inv.count("log"), 55, "nothing lost")
