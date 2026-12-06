extends "res://tests/test_case.gd"


func _extent(root: Node3D) -> AABB:
	var out := AABB()
	var first := true
	var stack: Array = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		stack.append_array(n.get_children())
		if n is MeshInstance3D:
			var xf := Transform3D.IDENTITY
			var p: Node = n
			while p != null and p != root:
				xf = (p as Node3D).transform * xf
				p = p.get_parent()
			var box: AABB = xf * (n as MeshInstance3D).mesh.get_aabb()
			out = box if first else out.merge(box)
			first = false
	return out


func test_every_creature_stands_on_the_ground() -> void:
	for t in Creatures.TYPES:
		var m := CreatureModel.new(t, Creatures.info(t)["colour"])
		for i in 30:
			m.animate(1.0 / 60.0, 0.0)
		var e := _extent(m)
		assert_near(e.position.y, 0.0, 0.06, "%s feet at the ground (%f)" % [t, e.position.y])
		assert_true(e.end.y > 0.8 and e.end.y < 2.4, "%s height %f" % [t, e.end.y])
		assert_true(e.size.z > 0.8, "%s has a body length (%f)" % [t, e.size.z])
		m.free()


func _joint_angles(m: Node3D) -> Dictionary:
	var out := {}
	var stack: Array = [m]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		stack.append_array(n.get_children())
		if n != m and n is Node3D and not (n is MeshInstance3D):
			out[n] = (n as Node3D).rotation.x
	return out


func test_legs_move_when_running() -> void:
	for t in ["deer", "boar", "rift_raptor"]:
		var m := CreatureModel.new(t, Color.BROWN)
		for i in 30:
			m.animate(1.0 / 60.0, 5.0)
		var a := _joint_angles(m)
		for i in 10:
			m.animate(1.0 / 60.0, 5.0)
		var b := _joint_angles(m)
		var moved := 0.0
		for n in a:
			moved = maxf(moved, absf(b[n] - a[n]))
		assert_true(moved > 0.3, "%s joints move when running (%f)" % [t, moved])
		m.free()


func test_held_items() -> void:
	var h := Humanoid.new()
	h.set_held("stone_axe")
	assert_eq(h.held(), "stone_axe")
	h.set_held("berries")
	assert_eq(h.held(), "berries", "remembered even with no model")
	h.set_held("")
	assert_eq(h.held(), "")
	for id in HeldItems.KINDS:
		assert_true(ItemDB.exists(id), "%s is a real item" % id)
		var n := HeldItems.build(id)
		assert_true(n.get_child_count() >= 2, "%s has a model" % id)
		n.free()
	h.free()
	var inv := Inventory.new()
	assert_eq(inv.best_tool("axe"), "")
	inv.add("flint_axe", 1)
	inv.add("stone_axe", 1)
	assert_eq(inv.best_tool("axe"), "stone_axe", "the better axe is shown")
