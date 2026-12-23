extends "res://tests/test_case.gd"


func test_default_matches_the_original_traveller() -> void:
	var s := Look.to_style(Look.DEFAULT)
	assert_eq(s["top"], Humanoid.PLAYER_STYLE["top"])
	assert_eq(s["skin"], Humanoid.PLAYER_STYLE["skin"])
	assert_eq(s["glow"], Humanoid.PLAYER_STYLE["glow"])
	assert_true(not s["beard"])


func test_bad_saves_fall_back() -> void:
	assert_eq(Look.normalize(null), Look.DEFAULT)
	assert_eq(Look.normalize({"suit": "red"}), Look.DEFAULT)
	assert_eq(int(Look.normalize({"suit": 99})["suit"]), 99 % Look.OPTIONS["suit"].size())
	assert_eq(int(Look.normalize({"skin": 2.0})["skin"]), 2, "JSON numbers load")


func test_stepping_wraps_round() -> void:
	var l := Look.step(Look.DEFAULT, "glow", -1)
	assert_eq(int(l["glow"]), Look.OPTIONS["glow"].size() - 1)
	assert_eq(int(Look.step(l, "glow", 1)["glow"]), 0)


func test_every_choice_builds_a_body() -> void:
	for key in Look.ORDER:
		for i in Look.OPTIONS[key].size():
			var l := Look.DEFAULT.duplicate()
			l[key] = i
			var h := Humanoid.new(Look.to_style(l))
			assert_true(h.get_child_count() > 0, "%s %d" % [key, i])
			h.free()
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	assert_eq(Look.normalize(Look.random(rng)).size(), Look.ORDER.size())


func test_homes_are_whole_and_light_enough() -> void:
	for style in ["tent", "hut", "cottage", "terrace", "flat"]:
		var sizes := {}
		for s in 3:
			var root := Node3D.new()
			Facades.new(root, s * 71 + 3).home(style)
			MeshKit.bake(root)
			assert_eq(root.get_child_count(), 1, "%s is one mesh" % style)
			var mesh: Mesh = (root.get_child(0) as MeshInstance3D).mesh
			var tris: int = (mesh as ArrayMesh).surface_get_array_index_len(0) / 3
			assert_true(tris > 1000 and tris < 8000, "%s has %d triangles" % [style, tris])
			var box := mesh.get_aabb()
			assert_true(box.position.y > -0.6 and box.size.x < 5.6 and box.size.z < 5.6, "%s keeps to its plot (%s)" % [style, box])
			sizes[tris] = true
			root.free()
		assert_true(style in ["tent"] or sizes.size() > 1, "%s homes are not all alike" % style)


func test_reeds_stand_at_the_edge_and_fish_keep_under_water() -> void:
	var gen := WorldGen.new(3)
	var found := {}
	for x in range(-8, 8):
		for z in range(-8, 8):
			var d := Chunk.build_data(gen, Vector2i(x, z), 32.0)
			var plan: Dictionary = d.get("shore", {})
			for kind in plan:
				found[kind] = true
				var b: PackedFloat32Array = plan[kind]
				var stride := b.size() / maxi(1, b.size() / 16) 
				assert_eq(b.size() % 16, 0, "%s buffer is whole" % kind)
				for i in range(0, b.size(), stride):
					var y := b[i + 7]
					if kind == "fish" or kind == "weed":
						assert_true(y < -0.2, "%s is under water (%f)" % [kind, y])
					elif kind == "reeds":
						assert_true(y > -0.6 and y < 0.3, "reeds are at the edge (%f)" % y)
	assert_true(found.has("reeds") and found.has("fish"), "there is a shoreline: %s" % [found.keys()])
