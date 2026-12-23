extends "res://tests/test_case.gd"


func test_height_is_deterministic() -> void:
	var a := WorldGen.new(42)
	var b := WorldGen.new(42)
	assert_eq(a.height(123.0, -456.0), b.height(123.0, -456.0))


func test_spawn_is_land() -> void:
	for s in [1, 2, 3, 99, 12345]:
		var g := WorldGen.new(s)
		assert_true(g.height(0, 0) > 1.0, "seed %d height %f" % [s, g.height(0, 0)])
		assert_eq(g.biome(0, 0), WorldGen.Biome.GRASSLAND, "seed %d" % s)


func test_biomes_vary() -> void:
	var g := WorldGen.new(7)
	var seen := {}
	for i in range(-20, 21):
		for j in range(-20, 21):
			seen[g.biome(i * 100.0, j * 100.0)] = true
	assert_true(seen.size() >= 5, "only %d biomes" % seen.size())


func test_props_deterministic() -> void:
	var a := WorldGen.new(5).props_for_chunk(3, -2, 32.0)
	var b := WorldGen.new(5).props_for_chunk(3, -2, 32.0)
	assert_eq(a.size(), b.size())
	assert_eq(a, b)


func test_props_inside_chunk() -> void:
	var g := WorldGen.new(5)
	for c in [Vector2i(0, 0), Vector2i(-3, 4), Vector2i(10, -10)]:
		for p in g.props_for_chunk(c.x, c.y, 32.0):
			var pos: Vector3 = p["pos"]
			assert_true(pos.x >= c.x * 32.0 and pos.x < (c.x + 1) * 32.0, "x in chunk")
			assert_true(pos.z >= c.y * 32.0 and pos.z < (c.y + 1) * 32.0, "z in chunk")


func test_some_props_exist() -> void:
	var g := WorldGen.new(11)
	var total := 0
	for i in range(-3, 4):
		for j in range(-3, 4):
			total += g.props_for_chunk(i, j, 32.0).size()
	assert_true(total > 50, "props %d" % total)


func test_ember_rocks_far_from_spawn_and_last() -> void:
	var g := WorldGen.new(5)
	var found := 0
	for i in range(-12, 13):
		for j in range(-12, 13):
			var props := g.props_for_chunk(i, j, 32.0)
			var seen_ember := false
			for p in props:
				if p["type"] == "ember_rock":
					seen_ember = true
					found += 1
					var pos: Vector3 = p["pos"]
					assert_true(Vector2(pos.x, pos.z).length() >= WorldGen.EMBER_MIN_DIST, "ember rock near spawn")
				elif p["type"] != "rift" and not ["copper_rock", "tin_rock", "clay_pit", "iron_rock", "ruin", "coal_rock", "waterfall", "cave_mouth", "gone"].has(p["type"]):
					assert_true(not seen_ember, "ember rocks come after the normal props")
	assert_true(found > 10, "ember rocks found: %d" % found)


func test_rifts_far_out_and_appended_last() -> void:
	var g := WorldGen.new(5)
	var found := 0
	for rx in range(-3, 3):
		for rz in range(-3, 3):
			var r := g.rift_in_region(rx, rz, 32.0)
			if r.is_empty():
				continue
			found += 1
			var c: Vector2i = r["chunk"]
			var pos: Vector3 = r["pos"]
			assert_true(Vector2(pos.x, pos.z).length() >= WorldGen.RIFT_MIN_DIST, "rift too close to spawn")
			var props := g.props_for_chunk(c.x, c.y, 32.0)
			# Ore and clay are appended after the rift; the rift is the last of the older props.
			var last := props.size() - 1
			while last > 0 and ["copper_rock", "tin_rock", "clay_pit", "iron_rock", "ruin", "coal_rock", "waterfall", "cave_mouth", "gone"].has(props[last]["type"]):
				last -= 1
			assert_eq(props[last]["type"], "rift", "the rift is the last older prop")
			var mobs := g.creatures_for_chunk(c.x, c.y, 32.0)
			assert_true(mobs.any(func(m: Dictionary) -> bool: return m["type"] == "rift_raptor"), "raptors guard the rift")
	assert_true(found >= 3, "rifts found: %d" % found)


func test_creatures_safe_near_spawn() -> void:
	var g := WorldGen.new(5)
	var animals := 0
	for i in range(-3, 3):
		for j in range(-3, 3):
			for m in g.creatures_for_chunk(i, j, 32.0):
				assert_true(not Creatures.is_hostile(m["type"]), "hostile %s near spawn" % m["type"])
				animals += 1
	assert_true(animals > 3, "some animals near spawn (%d)" % animals)
	var a := g.creatures_for_chunk(9, -7, 32.0)
	assert_eq(a, g.creatures_for_chunk(9, -7, 32.0), "deterministic")


func test_guardians_in_rings() -> void:
	var g := WorldGen.new(8)
	var seen := {}
	for i in range(-30, 30, 3):
		for j in range(-30, 30, 3):
			for m in g.creatures_for_chunk(i, j, 32.0):
				if m["type"] != "rift_raptor" and Creatures.is_hostile(m["type"]):
					var ring := Combat.ring(m["home"])
					assert_true(ring > 0, "guardian in the safe ring")
					seen[m["type"]] = true
	assert_true(seen.has("dire_wolf") and seen.has("sabre_tooth") and seen.has("cave_bear"), "all guardians appear: %s" % str(seen.keys()))


func _find_ore_chunk(gen: WorldGen, ring_min: int) -> Vector2i:
	for cz in range(-40, 40):
		for cx in range(-40, 40):
			var site := gen.ore_site(cx, cz, 64.0)
			if not site.is_empty() and Combat.ring(site["pos"]) >= ring_min:
				return Vector2i(cx, cz)
	return Vector2i(9999, 9999)


func test_ore_is_deterministic_and_appended_last() -> void:
	var gen := WorldGen.new(4242)
	var c := _find_ore_chunk(gen, 0)
	assert_true(c.x != 9999, "some chunk has ore")
	var a := gen.props_for_chunk(c.x, c.y, 64.0)
	var b := gen.props_for_chunk(c.x, c.y, 64.0)
	assert_eq(a.size(), b.size())
	# Ore comes after every older prop, so earlier prop ids never move.
	var seen_ore := false
	for p in a:
		var is_new: bool = p["type"] in ["copper_rock", "tin_rock", "clay_pit", "iron_rock", "ruin", "coal_rock"]
		if is_new:
			seen_ore = true
		elif seen_ore:
			assert_true(false, "old prop after ore: " + p["type"])
	assert_true(seen_ore)


func test_ore_never_near_spawn_and_tin_only_outside_safe_area() -> void:
	var gen := WorldGen.new(777)
	var tin_near := 0
	for cz in range(-6, 6):
		for cx in range(-6, 6):
			var site := gen.ore_site(cx, cz, 64.0)
			if site.is_empty():
				continue
			var pos: Vector3 = site["pos"]
			assert_true(Vector2(pos.x, pos.z).length() >= WorldGen.ORE_MIN_DIST)
			if site["kind"] == "tin_rock" and Combat.ring(pos) == 0:
				tin_near += 1
	assert_eq(tin_near, 0)


func test_rich_ore_is_guarded_and_safe_ore_is_not() -> void:
	var gen := WorldGen.new(4242)
	var far := _find_ore_chunk(gen, 1)
	assert_true(far.x != 9999)
	var site := gen.ore_site(far.x, far.y, 64.0)
	assert_true(site["guard"] in ["bandit", "troll"])
	var kinds := []
	for m in gen.creatures_for_chunk(far.x, far.y, 64.0):
		kinds.append(m["type"])
	assert_true(kinds.has(site["guard"]), "guards spawn at the site")
	for cz in range(-3, 3):
		for cx in range(-3, 3):
			var s := gen.ore_site(cx, cz, 64.0)
			if not s.is_empty() and Combat.ring(s["pos"]) == 0:
				assert_eq(s["guard"], "")


func test_clay_sits_low_near_water() -> void:
	var gen := WorldGen.new(4242)
	var found := 0
	for cz in range(-12, 12):
		for cx in range(-12, 12):
			for p in gen.props_for_chunk(cx, cz, 64.0):
				if p["type"] == "clay_pit":
					found += 1
					assert_true(p["pos"].y < WorldGen.SEA_LEVEL + 4.0)
	assert_true(found > 0, "clay exists")


func test_iron_and_ruins_are_deterministic_far_out_and_guarded() -> void:
	var gen := WorldGen.new(42)
	var irons := 0
	var ruins := 0
	for cx in range(-14, 15):
		for cz in range(-14, 15):
			var a := gen.iron_site(cx, cz, 64.0)
			assert_eq(a, gen.iron_site(cx, cz, 64.0))
			if not a.is_empty():
				irons += 1
				var p: Vector3 = a["pos"]
				assert_true(p.x * p.x + p.z * p.z >= WorldGen.IRON_MIN_DIST * WorldGen.IRON_MIN_DIST, "iron near spawn")
			var r := gen.ruin_site(cx, cz, 64.0)
			if not r.is_empty():
				ruins += 1
				assert_eq(r["guard"], "stone_golem")
				var found := false
				for c in gen.creatures_for_chunk(cx, cz, 64.0):
					if c["type"] == "stone_golem":
						found = true
				assert_true(found or r["guard_count"] > 0, "golem camps at ruin")
	assert_true(irons > 0, "some iron sites")
	assert_true(ruins > 0, "some ruins")
