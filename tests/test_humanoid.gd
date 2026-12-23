extends "res://tests/test_case.gd"


## Lowest and highest point of every mesh, worked out through the parent chain (no scene tree needed).
func _extent(h: Humanoid) -> Vector2:
	var lo := INF
	var hi := -INF
	var stack: Array = [h]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		stack.append_array(n.get_children())
		if n is MeshInstance3D:
			var xf := Transform3D.IDENTITY
			var p: Node = n
			while p != null and p != h:
				xf = (p as Node3D).transform * xf
				p = p.get_parent()
			var box: AABB = xf * (n as MeshInstance3D).mesh.get_aabb()
			lo = minf(lo, box.position.y)
			hi = maxf(hi, box.end.y)
	return Vector2(lo, hi)


func _run(h: Humanoid, seconds: float, speed: float) -> void:
	var t := 0.0
	while t < seconds:
		h.animate(1.0 / 60.0, speed)
		t += 1.0 / 60.0


func test_person_sized_with_feet_on_the_ground() -> void:
	var h := Humanoid.new()
	_run(h, 1.0, 0.0)
	var e := _extent(h)
	assert_near(e.x, 0.0, 0.05, "feet at the ground (%f)" % e.x)
	assert_true(e.y > 1.7 and e.y < 1.95, "about 1.8 m tall (%f)" % e.y)
	assert_eq(h.name, "Model")
	h.free()


func test_legs_swing_opposite_when_walking() -> void:
	var h := Humanoid.new()
	var swung := 0.0
	var apart := 0
	for i in 60:
		h.animate(1.0 / 60.0, 6.0)
		swung = maxf(swung, absf(h.joint("hip", 0).rotation.x))
		# Half a stride apart: where one foot is well in front, the other is behind it.
		var l: float = h.joint("hip", 0).rotation.x + h.joint("knee", 0).rotation.x * 0.5
		var r: float = h.joint("hip", 1).rotation.x + h.joint("knee", 1).rotation.x * 0.5
		if i > 20 and absf(l - r) > 0.5:
			apart |= 1 if l > r else 2
	assert_eq(apart, 3, "each leg takes its turn in front")
	assert_true(swung > 0.35, "legs swing when walking (%f)" % swung)
	_run(h, 1.0, 0.0)
	assert_true(absf(h.joint("hip", 0).rotation.x) < 0.32, "legs come to rest when standing")
	h.free()


func test_attack_raises_the_right_arm() -> void:
	var h := Humanoid.new()
	h.set_held("stone_club")
	_run(h, 0.5, 0.0)
	h.swing()
	var highest := 0.0
	for i in 40:
		h.animate(1.0 / 60.0, 0.0)
		highest = maxf(highest, (h._body.transform * h._torso.transform * h._shoulders[1].transform * h._elbows[1].transform * h._grip.transform).origin.y)
	assert_true(highest > 1.65, "arm goes overhead (%f)" % highest)
	assert_true(not h.is_swinging(), "swing finishes")
	h.free()


func test_poses() -> void:
	var h := Humanoid.new()
	h.blocking = true
	_run(h, 0.5, 0.0)
	assert_true(h.joint("shoulder", 0).rotation.x > 1.0 and h.joint("shoulder", 1).rotation.x > 1.0, "both arms up to block")
	h.blocking = false
	h.sitting = true
	_run(h, 0.5, 0.0)
	assert_true(h.joint("hip", 0).rotation.x > 1.2, "thighs forward when sitting")
	assert_true(_extent(h).y < 1.3, "lower when sitting")
	h.sitting = false
	h.lying = true
	_run(h, 0.5, 0.0)
	assert_true(_extent(h).y < 0.6, "flat when lying (%f)" % _extent(h).y)
	h.free()


func test_villager_looks_stay_the_same() -> void:
	var a := Humanoid.villager_style("Oona", Color.RED)
	var b := Humanoid.villager_style("Oona", Color.RED)
	assert_eq(a, b)
	var looks := {}
	for n in ["Oona", "Bram", "Tala", "Kesh", "Ivo", "Mira", "Dax", "Lume"]:
		var s := Humanoid.villager_style(n, Color.RED)
		looks["%s %s %s" % [s["skin"], s["hair"], s["hair_style"]]] = true
	assert_true(looks.size() >= 5, "villagers look different (%d)" % looks.size())
