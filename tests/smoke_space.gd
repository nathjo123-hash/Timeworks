extends SceneTree
## Space Age smoke run: Modern to Space Age, silicon, processors, light alloy and rocket fuel, the Space
## research, the rocket and its launch, the Quantum Drive, and going home (saved).
## godot --headless --script res://tests/smoke_space.gd

const SAVE := "user://smoke_space.json"

var _main: Node
var _t := 0.0
var _step := 0
var _failures: Array[String] = []
var _rocket: Dictionary


func _initialize() -> void:
	SaveGame.delete(SAVE)
	SaveGame.save(SAVE, {"seed": 909, "time": 0.4, "look": {}, "age": 8})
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
			for id in Research.ORDER:
				if int(Research.NODES[id]["age"]) < 9:
					m.research.done.append(id)
			var tm: Dictionary = m.time_machine()
			tm["parts"]["navigation_computer"] = Ages.steps("navigation_computer").size()
			_put("totem", 30, 30)
			m.tribe.update_totem()
			while m.tribe.village.villagers.size() < 500:
				m.tribe.force_arrival()
			m._age_up()
			_check(m.age == 9, "Space Age")
			var chest := _put("chest", 32, 30)
			_fill(chest, {"circuit_board": 10, "glass": 10, "processor": 10, "steel_plate": 10, "light_alloy": 6, "rocket_fuel": 10, "rune_shard": 14})
			_put("library", 36, 36)
			m.skills.add_xp("crafting", Skills.xp_for_level(50))
			m.skills.add_xp("smithing", Skills.xp_for_level(50))
			for id in ["computing", "aerospace", "rocketry", "quantum_drive"]:
				_study(id)
			_check(m.research.age_complete(9), "Space research done")
			_check(m.research.piece_unlocked("rocket"), "rocket unlocked")
			var foundry := _put("foundry", 50, 30)
			_run_with(foundry, "silicon", {"stone": 4, "coal": 2})
			_check(m.inventory.count("silicon") >= 2, "silicon")
			_run_with(foundry, "light_alloy", {"steel_plate": 2, "copper_bar": 2, "tin_bar": 1})
			_check(m.inventory.count("light_alloy") >= 2, "light alloy")
			var factory := _put("factory", 58, 30)
			_run_with(factory, "processor", {"circuit_board": 2, "copper_wire": 4})
			_check(m.inventory.count("processor") >= 1, "processor")
			_run_with(factory, "rocket_fuel", {"coal": 4, "charcoal": 2})
			_check(m.inventory.count("rocket_fuel") >= 2, "rocket fuel")
			# The rocket, and its launch.
			_rocket = _put("rocket", 70, 70)
			_check(m.structures._nodes.has(Structures._id(_rocket)), "rocket drawn")
			m._use_structure(_rocket)
			_check(m.rockets == 1, "lift-off")
			m._use_structure(_rocket)
			_check(m.rockets == 1, "only one rocket in the air at a time")
			# Not home yet.
			m._go_home()
			_check(not m.been_home, "can't go home before the drive is built")
			var chest2 := _put("chest", 32, 34)
			_fill(chest2, {"light_alloy": 20, "processor": 20, "rune_shard": 25, "ember_shard": 15, "rocket_fuel": 30, "bread": 30, "cooked_meat": 30})
			for i in 3:
				m._give_step()
			_check(Ages.part_complete(tm, "quantum_drive"), "Quantum Drive built")
			m._go_home()
			var ask = m.hud.get_children().filter(func(c) -> bool: return c is ChoicePanel and c.visible)[-1]
			ask.picked.emit("home")
			_check(m.been_home and m.adventure.story.data()["endings"] == ["home"], "went home")
			m._age_up()
			_check(m.age == 9, "no age after the Space Age")
			_check(bool(SaveGame.load(SAVE).get("stats", {}).get("home", false)), "going home is saved")
			_step = 1
			_t = 0.0
		1:
			if _t < 3.5:
				return false
			var rk: Node3D = m.structures._nodes[Structures._id(_rocket)].get_node("Rocket")
			_check(rk.position.y > 2.0, "the rocket is climbing (%.1f m)" % rk.position.y)
			SaveGame.delete(SAVE)
			print("SMOKE OK" if _failures.is_empty() else "SMOKE FAILED: " + "; ".join(_failures))
			quit(0 if _failures.is_empty() else 1)
			_step = 99
	return false
