extends "res://tests/test_case.gd"
## Feet that stay where they land, hands that stay on the handle, and bodies that come back to rest.

const DT := 1.0 / 60.0


func _at(n: Node3D, root: Node3D, p := Vector3.ZERO) -> Vector3:
	var xf := Transform3D.IDENTITY
	var q: Node = n
	while q != null and q != root:
		xf = (q as Node3D).transform * xf
		q = q.get_parent()
	return xf * p


## How far a foot slides over the ground for each metre travelled, while it is down.
func _slip(ends: Callable, step: Callable, speed: float, low: float) -> float:
	var slid := 0.0
	var gone := 0.0
	var last: Array = ends.call()
	for i in 240:
		step.call()
		var now: Array = ends.call()
		gone += speed * DT
		for f in now.size():
			if now[f].y < low and last[f].y < low:   # forward is -z, so a planted foot drifts back by +speed
				slid += absf((now[f].z - last[f].z) - speed * DT) / now.size()
		last = now
	return slid / gone


func test_feet_stay_planted() -> void:
	for speed in [1.2, 3.0, 6.0]:
		var h := Humanoid.new()
		for i in 60:
			h.animate(DT, speed)
		var feet := func() -> Array: return h._ankles.map(func(a: Node3D) -> Vector3: return _at(a, h))
		var slip := _slip(feet, func() -> void: h.animate(DT, speed), speed, 0.085)
		assert_true(slip < 0.22, "at %.1f m/s feet slide %.2f of the way" % [speed, slip])
		h.free()


func test_animals_feet_stay_planted() -> void:
	for t in ["dire_wolf", "horse", "cave_bear", "rift_raptor"]:
		for speed in [1.0, 5.0]:
			var m := CreatureModel.new(t, Color.GRAY)
			for i in 120:
				m.animate(DT, speed)
			var feet := func() -> Array: return m._legs.map(func(l: Dictionary) -> Vector3: return _at(l["foot"], m, Vector3(0, -float(l["f"]), -float(l["toe"]))))
			var slip := _slip(feet, func() -> void: m.animate(DT, speed), speed, 0.015)
			assert_true(slip < 0.12, "%s at %.1f m/s slides %.2f" % [t, speed, slip])
			m.free()


func _settled(m: CreatureModel, what: String, secs: float) -> void:
	m._rest_for = 99.0
	m.act(what)
	m._idle_w = 1.0
	m._idle_t = 0.3 * float(CreatureModel.IDLES[what])
	for i in int(secs / DT):
		m._idle_t = 0.3 * float(CreatureModel.IDLES[what])
		m.animate(DT, 0.0)


func test_grazers_reach_the_grass() -> void:
	for t in CreatureModel.GRAZERS:
		var m := CreatureModel.new(t, Color.GRAY)
		assert_true(m._down_neck > -1.97, "%s can reach the ground (%.2f)" % [t, m._down_neck])
		m.free()


func test_animals_rest_on_the_ground() -> void:
	for t in CreatureModel.HABITS:
		for what in ["lie", "sit"]:
			if what not in CreatureModel.HABITS[t]:
				continue
			var m := CreatureModel.new(t, Color.GRAY)
			_settled(m, what, 1.5)
			assert_true(m._body.position.y < m._body_y - 0.08, "%s goes down to %s" % [t, what])
			for l in m._legs:
				assert_true(_at(l["foot"], m).y > -0.12, "%s: feet stay above ground to %s (%.2f)" % [t, what, _at(l["foot"], m).y])
			assert_true(_at(m._tail, m).y > 0.0, "%s: tail above ground to %s" % [t, what])
			m.free()


func test_an_animal_drops_what_it_is_doing_when_it_runs() -> void:
	var m := CreatureModel.new("dire_wolf", Color.GRAY)
	_settled(m, "sit", 1.0)
	for i in 40:
		m.animate(DT, 5.0)
	assert_eq(m._idle, "")
	assert_true(absf(m._body.rotation.x) < 0.3, "it is level again")
	m.free()


func test_every_habit_ends() -> void:
	for t in CreatureModel.HABITS:
		var m := CreatureModel.new(t, Color.GRAY)
		for what in CreatureModel.HABITS[t]:
			assert_true(CreatureModel.IDLES.has(what), "%s has a length" % what)
			m.act(what)
			for i in int((float(CreatureModel.IDLES[what]) + 1.5) / DT):
				m.animate(DT, 0.0)
				if m._idle == "":
					break
			assert_eq(m._idle, "", "%s %s comes to an end" % [t, what])
		m.free()


func test_both_hands_hold_the_tool() -> void:
	for pair in [["steel_pick", "mine"], ["steel_axe", "chop"], ["digging_stick", "dig"]]:
		var h := Humanoid.new()
		h.set_held(pair[0])
		h.working = true
		h.work_kind = pair[1]
		var worst := 0.0
		for i in 200:
			h.animate(DT, 0.0)
			if i > 60:
				var hand := _at(h._elbows[0], h, Vector3(0, -Humanoid.ARM_B, 0))
				var on := _at(h._grip, h, Vector3(0, 0, Toil.BUTT if pair[1] == "chop" else Humanoid.BOTH[HeldItems.KINDS[pair[0]]]))
				worst = maxf(worst, hand.distance_to(on))
		assert_true(worst < 0.16, "%s: left hand strays %.2f m" % [pair[1], worst])
		h.free()


func test_a_blow_and_a_gesture_end_at_rest() -> void:
	for id in ["", "steel_sword", "flint_spear", "bull_hammer"]:
		var h := Humanoid.new()
		h.set_held(id)
		for n in 5:   # right round the combination
			h.swing()
			h.impact()
			for i in 60:
				h.animate(DT, 0.0)
			assert_true(not h.is_swinging(), id)
		for i in 240:   # the guard comes down after a while
			h.animate(DT, 0.0)
		h.gesture("nod")
		for i in 70:
			h.animate(DT, 0.0)
		assert_true(absf(h.joint("shoulder", 1).rotation.x) < 0.5, "%s: arm back down (%f)" % [id, h.joint("shoulder", 1).rotation.x])
		h.free()
	var g := Humanoid.new()
	for k in Humanoid.GESTURES:
		g.gesture(k)
		for i in int(Humanoid.GESTURES[k] / DT) + 45:
			g.animate(DT, 0.0)
			assert_true(is_finite(g._body.position.y) and is_finite(g._shoulders[0].rotation.x))
		assert_true(not g.gesturing(), k)
	g.free()


func _traveller(l := {}) -> Humanoid:
	return Humanoid.new(Look.to_style(l))


## Runs a body through something and checks nothing breaks: no part goes far underground or gets lost.
func _sound(h: Humanoid, frames: int, step: Callable, what: String, low := -0.12) -> void:
	for i in frames:
		step.call(i)
		var head := _at(h._head, h)
		assert_true(head.is_finite(), what + " stays in one piece")
		assert_true(head.y > low, "%s: head at %.2f" % [what, head.y])
		for a in h._ankles:
			var y := _at(a, h).y
			if y < low:
				assert_true(false, "%s: a foot at %.2f" % [what, y])
				return


func test_the_traveller_plants_their_feet_too() -> void:
	for speed in [1.2, 3.0, 6.0]:
		for back in [0.0, PI]:
			var h := _traveller()
			h.heading = back
			for i in 60:
				h.animate(DT, speed)
			var feet := func() -> Array: return h._ankles.map(func(a: Node3D) -> Vector3: return _at(a, h))
			var slip := _slip(feet, func() -> void: h.animate(DT, speed), speed if back == 0.0 else -speed, 0.085)
			assert_true(slip < 0.26, "at %.1f m/s, heading %.1f, feet slide %.2f of the way" % [speed, back, slip])
			h.free()


func test_every_gesture_every_roll_and_getting_up() -> void:
	for kind in Gestures.TIMES:
		for held in ["", "steel_sword"]:
			var h := _traveller()
			h.set_held(held)
			h.gesture(kind)
			_sound(h, mini(int(Gestures.TIMES[kind] / DT) + 40, 360), func(_i: int) -> void: h.animate(DT, 0.0), kind)
			assert_eq(h.gesturing(), kind == "sit", kind)
			for i in 40:      # walking off ends anything
				h.animate(DT, 3.0)
			assert_true(kind != "sit" or not h.gesturing(), "gets up from sitting")
			h.free()
	for way in [0.0, PI, PI / 2.0, -2.0]:
		var h := _traveller()
		h.heading = way
		_sound(h, 40, func(i: int) -> void:
			h.roll = clampf(i / 18.0, 0.0, 1.0) if i < 18 else 0.0
			h.animate(DT, 5.0), "roll %.1f" % way, -0.25)
		assert_true(absf(h._body.rotation.x) < 0.6 and absf(h._body.rotation.z) < 0.4, "back on their feet")
		h.free()
	var s := _traveller()
	s.wake()
	for i in 5:
		s.animate(DT, 0.0)
	assert_true(_at(s._head, s).y < 0.7, "down")
	for i in 160:
		s.animate(DT, 0.0)
	assert_true(_at(s._head, s).y > 1.35 and s.dead == 0.0, "up again")
	s.free()


func test_standing_about_does_things_that_fit() -> void:
	seed(3)
	var h := _traveller()
	var seen := {}
	for i in 60 * 50:
		h.animate(DT, 0.0)
		if h.gesturing():
			seen[h._gesture] = true
	assert_true(seen.size() >= 4, "several different idles, saw %s" % [seen.keys()])
	h.free()
	for i in 40:
		assert_true(Gestures.pick(true, "", "cold", []) in ["shiver", "warm"])
		assert_true(not Gestures.pick(false, "", "", []) in ["watch", "straps", "inspect"], "villagers have no gear to fiddle with")
		assert_true(not Gestures.pick(true, "sword", "", []) in ["cross", "dust"], "not with a sword in hand")
		for m in ["", "cold", "hot", "hurt", "night"]:
			assert_true(Gestures.TIMES.has(Gestures.pick(i % 2 == 0, "sword" if i % 3 else "", m, ["yawn", "shiver"])))


func test_the_traveller_blinks_and_closes_a_fist() -> void:
	var h := _traveller()
	var least := 9.0
	var most := 0.0
	for i in 600:
		h.animate(DT, 0.0)
		least = minf(least, h._lids[0].scale.y)
		most = maxf(most, h._lids[0].scale.y)
	assert_true(least < 0.35 and most > 0.9, "eyes open and shut")
	assert_true(h._palms[0][0].visible and not h._palms[0][1].visible, "hands loose at rest")
	h.set_held("steel_axe")
	h.animate(DT, 0.0)
	assert_true(h._palms[1][1].visible, "a fist round the handle")
	h.free()


func test_the_fallen_lie_flat() -> void:
	var h := Humanoid.new()
	h.dead = 1.0
	for i in 60:
		h.animate(DT, 0.0)
	assert_true(_at(h._head, h).y < 0.4, "a person lies down")
	h.free()
	for t in Creatures.TYPES:
		if HumanoidFoe.handles(t):
			continue
		var m := CreatureModel.new(t, Color.GRAY)
		m.dead = 1.0
		for i in 60:
			m.animate(DT, 0.0)
		assert_true(absf(m._body.rotation.z) > 1.4 and m._body.position.y < 0.6, "%s lies on its side" % t)
		m.free()


func test_many_legged_bosses_plant_their_feet() -> void:
	for t in ["spider", "moon_crawler", "rogue_machine"]:
		var m := BossModel.new(t)
		for i in 60:
			m.animate(DT, 3.0)
		var slid := 0.0
		var tips := func() -> Array: return m._legs.map(func(l: Dictionary) -> Vector3: return _at(l["shin"], m, Vector3(l["b"], 0, 0)) * m.scale.y)
		var last: Array = tips.call()
		for i in 120:
			var down: Array = m._legs.map(func(l: Dictionary) -> bool: return float(l["step"]) >= 1.0)
			m.animate(DT, 3.0)
			var now: Array = tips.call()
			for f in now.size():
				if down[f] and float(m._legs[f]["step"]) >= 1.0:
					slid = maxf(slid, absf(now[f].z - last[f].z - 3.0 * DT))
			last = now
		assert_true(slid < 0.05, "%s: a planted foot slips %.3f m in a frame" % [t, slid])
		m.windup = true
		for i in 30:
			m.animate(DT, 0.0)
		m.dead = 1.0
		for i in 60:
			m.animate(DT, 0.0)
		assert_true(m._body.position.y < 0.8, "%s sinks down when it dies" % t)
		var mesh := (m._pelt.skeleton.get_child(0) as MeshInstance3D).mesh as ArrayMesh
		assert_true(mesh.surface_get_array_index_len(0) / 3 < 17000, "%s has %d triangles" % [t, mesh.surface_get_array_index_len(0) / 3])
		m.free()


func test_the_axe_and_pick_stop_on_what_they_hit() -> void:
	for job in [["steel_axe", "chop", ["pine", "oak", "palm", "dead_tree"]], ["steel_pick", "mine", ["rock", "copper_rock", "coal_rock", "ember_rock", "moon_rock"]]]:
		for type in job[2]:
			for size in [0.8, 1.0, 1.3]:
				var prop := {"type": type, "pos": Vector3(3, 0, 2), "rot": 0.7, "scale": size}
				var mark := Toil.contact(job[1], prop, 0, Vector3(4.5, 0, 3.0))
				var spot := Toil.place(job[1], mark)
				var wide: float = float(PropMeshes.COLLIDERS[type][0]) * float(size)
				var gap := Vector2(spot[0].x - 3.0, spot[0].z - 2.0).length()
				assert_true(gap > wide + 0.38 or type == "moon_rock" or size > 1.2, "%s x%.1f: there is room to stand (%.2f from the middle, needs %.2f)" % [type, size, gap, wide + 0.4])
				var h := Humanoid.new()
				h.position = Vector3(spot[0].x, 0, spot[0].z)
				h.rotation.y = spot[1]
				h.set_held(job[0])
				h.working = true
				h.work_kind = job[1]
				h.mark = mark
				var hits := []
				var deepest := 0.0
				h.struck.connect(func(_at: Vector3) -> void: hits.append(true))
				for i in 260:
					h.animate(DT, 0.0)
					var held: Vector2 = Toil.HEAD[job[1]]
					var edge := h.transform * _at(h._grip, h, Vector3(0, -held.y, -held.x))
					var u := fposmod(h._work_t / Toil.PERIOD, 1.0)
					if u < 0.1 or u > 0.78:
						deepest = maxf(deepest, -(edge - (mark["at"] as Vector3)).dot(mark["out"]))
					if hits.size() == 2:
						hits.append(false)
						var off := edge.distance_to(mark["at"])
						assert_true(off < 0.09, "%s x%.1f: the edge lands %.2f m from the mark" % [type, size, off])
				assert_true(hits.size() >= 3, "%s: blows land" % type)
				assert_true(deepest < 0.12, "%s x%.1f: goes %.2f m in" % [type, size, deepest])
				h.free()
