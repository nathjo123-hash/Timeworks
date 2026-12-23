extends "res://tests/test_case.gd"


func _at(n: Node3D, root: Node3D, p := Vector3.ZERO) -> Vector3:
	var xf := Transform3D.IDENTITY
	var q: Node = n
	while q != null and q != root:
		xf = (q as Node3D).transform * xf
		q = q.get_parent()
	return xf * p


func test_a_leg_down_each_side_of_the_horse() -> void:
	var side := 0.5 * float(CreatureModel.SHAPES["horse"]["w"]) * 1.15
	for speed in [0.0, 4.0, 10.0]:
		var horse := Mount.new("horse")
		var h := Humanoid.new()
		h.riding = "saddle"
		for i in 120:
			horse.animate(1.0 / 60.0, speed)
			h.jog = horse.jog()
			h.animate(1.0 / 60.0, speed)
			if i > 40:
				for k in 2:
					var out := -1.0 if k == 0 else 1.0
					assert_true(_at(h._knees[k], h).x * out > side + 0.05, "knee outside the horse at %.0f m/s" % speed)
					assert_true(_at(h._knees[k], h, Vector3(0, -0.4, 0)).x * out > side + 0.03, "foot outside the horse at %.0f m/s" % speed)
		h.free()
		horse.free()


func test_a_cut_never_stops_dead_or_goes_through_you() -> void:
	for move in [0, 1, 3]:
		var h := Humanoid.new()
		h.set_held("steel_sword")
		for i in 40:
			h.animate(1.0 / 60.0, 0.0)
		h.swing()
		h._move = move
		var last := Vector3.INF
		var quick := 0.0
		while h.is_swinging():
			h.animate(1.0 / 60.0, 0.0)
			var tip := _at(h._grip, h, Vector3(0, 0, -0.95))
			var u := h._swing_t / h._swing_time
			if last != Vector3.INF:
				quick = maxf(quick, tip.distance_to(last))
				if u > 0.3 and u < 0.5:
					assert_true(tip.distance_to(last) > 0.05, "move %d keeps moving" % move)
			if u > 0.15 and u < 0.7 and tip.y < 1.9:
				assert_true(Vector2(tip.x, tip.z).length() > 0.35, "move %d: the blade stays clear of the body" % move)
			last = tip
		assert_true(quick > 0.25, "move %d is quick" % move)
		h.free()
