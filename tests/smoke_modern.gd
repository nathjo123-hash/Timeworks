extends SceneTree
## Stage 9c smoke run: Electric to Modern Age, cement, asphalt, glass and circuit boards, the Modern research,
## roads, concrete, glass walls, an apartment block and a radio mast, and the Navigation Computer.
## godot --headless --script res://tests/smoke_modern.gd

const SAVE := "user://smoke_modern.json"

var _main: Node
var _t := 0.0
var _step := 0
var _failures: Array[String] = []


func _initialize() -> void:
	SaveGame.delete(SAVE)
	SaveGame.save(SAVE, {"seed": 780, "time": 0.4, "look": {}, "age": 7})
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
	if BuildPieces.is_storage(type):
		s["items"] = []
	m.structures.add(s)
	return s


func _fill(chest: Dictionary, items: Dictionary) -> void:
	var inv := Village.chest_inventory(chest)
	for id in items:
		inv.add(id, items[id])
	chest["items"] = inv.to_data()


func _study(id: String) -> void:
	var m = _main
	m._study(id)
	_check(m.research.current == id, "studying %s" % id)
	m._tick_progress(1000.0)
	_check(m.research.is_done(id), "%s learned" % id)


func _run_with(machine: Dictionary, recipe: String, ins: Dictionary) -> void:
	var m = _main
	for id in ins:
		m.inventory.add(id, ins[id])
	m.work_panel.machine = machine
	m._start_machine(recipe)
	_check(Machine.busy(machine), "%s started" % recipe)
	m._tick_progress(1000.0)
	m._collect_machine()
	_check(not Machine.busy(machine) and Machine.waiting(machine).is_empty(), "%s collected" % recipe)


func _drawn(s: Dictionary) -> bool:
	return _main.structures._nodes.has(Structures._id(s))


func _process(delta: float) -> bool:
	if Time.get_ticks_msec() > 240000:
		print("SMOKE FAILED: timed out after 4 minutes")
		quit(1)
		return true
	_t += delta
	if _t < 1.0:
		return false
	var m = _main
	match _step:
		0:
			_check(m.age == 7, "save starts in the Electric Age")
			for id in Research.ORDER:
				if int(Research.NODES[id]["age"]) < 8:
					m.research.done.append(id)
			# Age up: the Dynamo Coil is built and the city has 400 people.
			var tm: Dictionary = m.time_machine()
			tm["parts"]["dynamo_coil"] = Ages.steps("dynamo_coil").size()
			_put("totem", 30, 30)
			m.tribe.update_totem()
			m._age_up()
			_check(m.age == 7, "not with fewer than 400 villagers")
			while m.tribe.village.villagers.size() < 400:
				m.tribe.force_arrival()
			m._age_up()
			_check(m.age == 8, "Modern Age")
			var chest := _put("chest", 32, 30)
			_fill(chest, {"steel_plate": 30, "coal": 60, "cement": 20, "steel_bar": 30, "copper_wire": 40, "glass": 20, "circuit_board": 4, "rune_shard": 20})
			_put("library", 36, 36)
			m.skills.add_xp("crafting", Skills.xp_for_level(40))
			for id in ["concrete", "roads", "glassworks", "electronics", "navigation_computer"]:
				_study(id)
			_check(m.research.age_complete(8), "Modern research done")
			for p in ["concrete_floor", "road", "concrete_wall", "glass_wall", "apartment_block", "radio_mast"]:
				_check(m.research.piece_unlocked(p), "%s unlocked" % p)
			# The new materials.
			_run_with(_put("kiln", 44, 30), "cement", {"stone": 3, "clay": 1, "coal": 1})
			_check(m.inventory.count("cement") >= 2, "cement")
			var foundry := _put("foundry", 50, 30)
			_run_with(foundry, "asphalt", {"coal": 2, "stone": 2})
			_check(m.inventory.count("asphalt") >= 3, "asphalt")
			_run_with(foundry, "glass", {"stone": 2, "coal": 1})
			_check(m.inventory.count("glass") >= 2, "glass")
			_run_with(_put("factory", 58, 30), "circuit_board", {"copper_wire": 3, "steel_plate": 1})
			_check(m.inventory.count("circuit_board") >= 1, "circuit board")
			# The new pieces are drawn.
			var pieces := ["road", "concrete_floor", "concrete_wall", "glass_wall", "apartment_block", "radio_mast"]
			for i in pieces.size():
				var p: String = pieces[i]
				var s := _put(p, 40 + i * 6, 60)
				_check(_drawn(s), "%s drawn" % p)
			# The Navigation Computer.
			var chest2 := _put("chest", 32, 34)
			_fill(chest2, {"circuit_board": 30, "glass": 20, "steel_plate": 15, "rune_shard": 20, "ember_shard": 12, "cement": 40, "bread": 30, "cooked_meat": 30})
			for i in 3:
				m._give_step()
			_check(Ages.part_complete(tm, "navigation_computer"), "Navigation Computer built (step %d)" % Ages.part_step(tm, "navigation_computer"))
			m.save_game()
			_check(int(SaveGame.load(SAVE).get("age", 0)) == 8, "age saved")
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
			var roads := 0
			for s in m.state.structures:
				if s["type"] == "road" and _drawn(s):
					roads += 1
			_check(roads == 1, "road kept and drawn")
			SaveGame.delete(SAVE)
			print("SMOKE OK" if _failures.is_empty() else "SMOKE FAILED: " + "; ".join(_failures))
			quit(0 if _failures.is_empty() else 1)
			_step = 99
	return false
