extends "res://tests/test_case.gd"

const PLANTS := ["pine", "oak", "palm", "dead_tree", "cactus", "bush", "berry_bush", "stump"]


func test_every_plant_builds_a_real_mesh() -> void:
	for t in PLANTS:
		var mesh := PropMeshes.get_mesh(t)
		assert_true(mesh.get_surface_count() > 0, t)
		var box := mesh.get_aabb()
		assert_true(box.size.y > 0.3, t + " has height")
		assert_true(box.position.y > -0.3, t + " sits on the ground")


func test_trees_and_bushes_sway_but_rocks_do_not() -> void:
	for t in PropMeshes.SWAYS:
		assert_true(PropMeshes.get_mesh(t).surface_get_material(0) in [Shaders.material("foliage"), Shaders.material("evergreen")], t + " sways")
	for t in ["rock", "cactus", "stump", "boulder"]:
		assert_true(PropMeshes.get_mesh(t).surface_get_material(0) in [Shaders.material("surface"), Shaders.material("stone")], t + " stays still")


func test_trees_stay_tree_sized() -> void:
	for t in ["pine", "oak", "palm", "dead_tree"]:
		var box := PropMeshes.get_mesh(t).get_aabb()
		assert_true(box.end.y > 2.5 and box.end.y < 6.0, t + " height " + str(box.end.y))
		# Wide enough to cover its collider, narrow enough not to swallow paths.
		var r: float = PropMeshes.COLLIDERS[t][0]
		assert_true(box.size.x > r * 2.0 and box.size.x < 5.0, t + " width " + str(box.size.x))


func test_bushes_stay_low() -> void:
	for t in ["bush", "berry_bush"]:
		var box := PropMeshes.get_mesh(t).get_aabb()
		assert_true(box.end.y < 1.6, t)
		assert_true(box.size.x > 1.0, t + " is a clump, not a ball")
