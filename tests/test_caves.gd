extends "res://tests/test_case.gd"


func _sites(g: WorldGen) -> Array:
	var out := []
	for rz in range(-6, 7):
		for rx in range(-6, 7):
			var c := g.cave_in_region(rx, rz, 32.0)
			if not c.is_empty():
				out.append(c)
	return out


func test_caves_are_found_and_stay_put() -> void:
	for s in [5, 515, 90210]:
		var g := WorldGen.new(s)
		var list := _sites(g)
		assert_true(list.size() > 40, "plenty of caves in world %d: %d" % [s, list.size()])
		var near := INF
		for c in list:
			near = minf(near, Vector2(c["pos"].x, c["pos"].z).length())
			assert_true(c["pos"].y > WorldGen.SEA_LEVEL + 1.0)
		assert_true(near >= WorldGen.CAVE_MIN_DIST and near < 330.0, "one within a short walk (%d m)" % near)
		assert_eq(JSON.stringify(_sites(WorldGen.new(s))), JSON.stringify(list))


func test_cave_mouth_never_moves_other_ids() -> void:
	var g := WorldGen.new(515)
	var c: Dictionary = _sites(g)[0]
	var props := g.props_for_chunk(c["chunk"].x, c["chunk"].y, 32.0)
	assert_eq(props[-1]["type"], "cave_mouth")
	for i in props.size() - 1:
		assert_true(props[i]["type"] != "cave_mouth")


func test_every_room_can_be_reached() -> void:
	for s in 24:
		var p := CavePlan.new(s * 77 + 3, s % 4)
		# Flood out from the way in over a 1 m grid.
		var seen := {Vector2i.ZERO: true}
		var todo := [Vector2i.ZERO]
		while not todo.is_empty():
			var c: Vector2i = todo.pop_back()
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var n: Vector2i = c + d
				if not seen.has(n) and p.depth(n.x * 0.5, n.y * 0.5) < -0.4:
					seen[n] = true
					todo.append(n)
		for m in p.rooms:
			assert_true(seen.has(Vector2i((m["at"] * 2.0).round())), "cave %d room at %s" % [s, m["at"]])
		assert_true(p.creatures.size() >= 2 or p.ring == 0)
		var ore := 0
		var chest := 0
		for q in p.props:
			ore += 1 if str(q["type"]).ends_with("_rock") else 0
			chest += 1 if q["type"] == "treasure" else 0
			assert_true(p.depth(q["pos"].x, q["pos"].z) < 0.0, "%s is out in the open" % q["type"])
		assert_true(ore >= 3, "cave %d has %d ore" % [s, ore])
		assert_eq(chest, 1)


func test_deeper_caves_are_guarded_by_worse() -> void:
	var worst := []
	for ring in 4:
		var top := 0
		for t in CavePlan.GUARDS[ring]:
			top = maxi(top, int(Creatures.info(t)["level"]))
		worst.append(top)
	assert_true(worst[0] < worst[1] and worst[1] < worst[2] and worst[2] < worst[3])
