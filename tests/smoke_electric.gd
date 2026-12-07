extends SceneTree
## Stage 9b smoke run: Industrial to Electric Age, wire and magnets at the factory, the Electric research,
## a generator and a chain of poles powering a far machine and a lamp, and the Dynamo Coil.
## godot --headless --script res://tests/smoke_electric.gd

const SAVE := "user://smoke_electric.json"

var _main: Node
var _t := 0.0
var _step := 0
var _failures: Array[String] = []


func _initialize() -> void:
	SaveGame.delete(SAVE)
	SaveGame.save(SAVE, {"seed": 779, "time": 0.4, "look": {}, "age": 6})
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


func _lamp_on(s: Dictionary) -> bool:
	var n: Node3D = _main.structures._nodes.get(Structures._id(s))
	return n != null and n.get_node("Lamp").visible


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
			_check(m.age == 6, "save starts in the Industrial Age")
			for id in Research.ORDER:
				if int(Research.NODES[id]["age"]) < 7:
					m.research.done.append(id)
			# Age up: the Pressure Drive is built and the city has 300 people.
			var tm: Dictionary = m.time_machine()
			tm["parts"]["pressure_drive"] = Ages.steps("pressure_drive").size()
			_put("totem", 30, 30)
			m.tribe.update_totem()
			m._age_up()
			_check(m.age == 6, "not with fewer than 300 villagers")
			while m.tribe.village.villagers.size() < 300:
				m.tribe.force_arrival()
			m._age_up()
			_check(m.age == 7, "Electric Age")
			var chest := _put("chest", 32, 30)
			_fill(chest, {"steel_plate": 30, "copper_bar": 20, "copper_wire": 60, "log": 40, "steel_bar": 30, "rune_shard": 30, "magnet": 4})
			_put("library", 36, 36)
			m.skills.add_xp("crafting", Skills.xp_for_level(30))
			_study("electricity")
			_study("generators")
			_study("power_lines")
			_study("street_lighting")
			_study("dynamo_coil")
			_check(m.research.age_complete(7), "Electric research done")
			for p in ["generator", "power_pole", "street_lamp"]:
				_check(m.research.piece_unlocked(p), "%s unlocked" % p)
			# Factory: wire and magnets.
			var factory := _put("factory", 44, 30)
			_run_with(factory, "copper_wire", {"copper_bar": 1})
			_check(m.inventory.count("copper_wire") >= 4, "copper wire")
			_run_with(factory, "magnet", {"steel_bar": 2, "rune_shard": 1})
			_check(m.inventory.count("magnet") >= 1, "magnet")
			# The grid: a generator, a chain of poles, a far furnace and a lamp at the end.
			var furnace := _put("furnace", 90, 36)
			var lamp := _put("street_lamp", 88, 34)
			_check(not _lamp_on(lamp), "lamp dark with no grid")
			_check(Machine.boost(furnace, m.state) == 1.0, "far furnace unpowered")
			_put("generator", 50, 34)
			_check(Machine.boost(factory, m.state) == Machine.ELECTRIC_BOOST, "factory beside the generator is powered")
			for x in [62, 74, 86]:
				_put("power_pole", x, 40)
			_check(Machine.boost(furnace, m.state) == Machine.ELECTRIC_BOOST, "furnace powered down the line")
			_check(_lamp_on(lamp), "lamp lit by the grid")
			_check(m.structures._wires.get_child_count() >= 3, "cables drawn")
			# The Dynamo Coil.
			var chest2 := _put("chest", 32, 34)
			_fill(chest2, {"copper_wire": 60, "steel_plate": 15, "magnet": 8, "rune_shard": 15, "ember_shard": 10, "coal": 40, "bread": 25, "cooked_meat": 25})
			for i in 3:
				m._give_step()
			_check(Ages.part_complete(tm, "dynamo_coil"), "Dynamo Coil built (step %d)" % Ages.part_step(tm, "dynamo_coil"))
			m.save_game()
			_check(int(SaveGame.load(SAVE).get("age", 0)) == 7, "age saved")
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
			_check(m.age == 7, "still Electric after loading")
			var lamp_lit := false
			for s in m.state.structures:
				if s["type"] == "street_lamp":
					lamp_lit = _lamp_on(s)
			_check(lamp_lit, "lamp lit again after loading")
			SaveGame.delete(SAVE)
			print("SMOKE OK" if _failures.is_empty() else "SMOKE FAILED: " + "; ".join(_failures))
			quit(0 if _failures.is_empty() else 1)
			_step = 99
	return false
