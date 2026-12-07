extends SceneTree
## Stage 9d smoke run: tents go up around the totem as villagers arrive, paths speed you up, and
## moving to the Modern Age rebuilds them as flats, changes the town centre and the clothes.
## godot --headless --script res://tests/smoke_city.gd

const SAVE := "user://smoke_city.json"

var _main: Node
var _t := 0.0
var _step := 0
var _failures: Array[String] = []
var _model_id := 0


func _initialize() -> void:
	SaveGame.delete(SAVE)
	SaveGame.save(SAVE, {"seed": 912, "time": 0.4, "look": {}, "age": 1})
	_main = load("res://scenes/main.tscn").instantiate()
	_main.save_path = SAVE
	root.add_child(_main)


func _check(ok: bool, msg: String) -> void:
	print(("ok   " if ok else "FAIL ") + msg)
	if not ok:
		_failures.append(msg)


func _put(type: String, x: float, z: float) -> Dictionary:
	var m = _main
	var s: Dictionary = m.state.add_structure(type, Vector3(x, m.chunks.ground_height(x, z), z), 0.0)
	m.structures.add(s)
	return s


func _homes() -> Array:
	return Housing.homes(_main.state)


func _drawn(s: Dictionary) -> bool:
	return _main.structures._nodes.has(Structures._id(s))


func _no_overlaps(list: Array) -> bool:
	for i in list.size():
		for j in range(i + 1, list.size()):
			var a: Dictionary = list[i]
			var b: Dictionary = list[j]
			var ra := BuildGrid.footprint("home", _main.state.structure_position(a), float(a.get("rot", 0.0)))
			var rb := BuildGrid.footprint("home", _main.state.structure_position(b), float(b.get("rot", 0.0)))
			if ra.intersects(rb):
				return false
	return true


func _process(delta: float) -> bool:
	if Time.get_ticks_msec() > 220000:
		print("SMOKE FAILED: timed out")
		quit(1)
		return true
	_t += delta
	if _t < 1.0:
		return false
	var m = _main
	match _step:
		0:
			_check(m.age == 1, "save starts in the Stone Age")
			var totem := _put("totem", 6, 6)
			for k in 5:
				m.tribe.force_arrival()
			_check(m.tribe.village.villagers.size() == 5, "five villagers")
			m.tribe.settle_homes()
			var homes := _homes()
			_check(homes.size() == 2, "two tents for five people (%d)" % homes.size())
			var ok := true
			for h in homes:
				ok = ok and h.get("style") == "tent" and _drawn(h)
				var d: Vector3 = m.state.structure_position(h) - m.state.structure_position(totem)
				ok = ok and Vector2(d.x, d.z).length() > 13.0
			_check(ok, "tents drawn, out of the square")
			_check(_no_overlaps(homes), "homes don't overlap")
			# A dirt path under your feet makes you quicker.
			var p: Vector3 = m.player.global_position
			_put("dirt_path", p.x, p.z)
			m._refresh_target()
			_check(is_equal_approx(m.player.ground_speed, BuildPieces.PATH_SPEED["dirt_path"]), "faster on a path (%.2f)" % m.player.ground_speed)
			# Jump to the Modern Age.
			var v_node = m.tribe._nodes.values()[0]
			_model_id = v_node._model.get_instance_id()
			m.age = 8
			m._apply_age_looks()
			m.tribe.settle_homes()
			var flats := 0
			for h in _homes():
				if h.get("style") == "flat" and _drawn(h):
					flats += 1
			_check(flats == _homes().size() and flats >= 2, "every home rebuilt as a flat (%d)" % flats)
			var tn: Node3D = m.structures._nodes[Structures._id(totem)]
			var tallest := 0.0
			for c in tn.get_children():
				if c is Node3D:
					tallest = maxf(tallest, c.position.y)
			_check(tallest > 8.0, "the totem is now a city-hall spire")
			_check(v_node._model.get_instance_id() != _model_id, "villagers changed clothes")
			m.save_game()
			_main.queue_free()
			_step = 1
			_t = 0.0
		1:
			_main = load("res://scenes/main.tscn").instantiate()
			_main.save_path = SAVE
			root.add_child(_main)
			_step = 2
			_t = 0.0
		2:
			_check(m.age == 8, "still Modern after loading")
			var homes := _homes()
			var ok := homes.size() >= 2
			for h in homes:
				ok = ok and h.get("style") == "flat" and _drawn(h)
			_check(ok, "flats kept and drawn (%d)" % homes.size())
			_check(m.tribe.age == 8 and m.structures.age == 8, "ages passed on at load")
			SaveGame.delete(SAVE)
			print("SMOKE OK" if _failures.is_empty() else "SMOKE FAILED: " + "; ".join(_failures))
			quit(0 if _failures.is_empty() else 1)
			_step = 99
	return false
