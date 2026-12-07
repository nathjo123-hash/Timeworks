extends SceneTree
## Stage 9a smoke run: the Industrial research branch, foundry steel, the factory's gears and pistons,
## the steam engine's boost and the Pressure Drive.
## godot --headless --script res://tests/smoke_industrial.gd

const SAVE := "user://smoke_industrial.json"

var _main: Node
var _t := 0.0
var _step := 0
var _failures: Array[String] = []


func _initialize() -> void:
	SaveGame.delete(SAVE)
	SaveGame.save(SAVE, {"seed": 778, "time": 0.4, "look": {}, "age": 6})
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


func _run(machine: Dictionary, recipe: String) -> void:
	var m = _main
	m.work_panel.machine = machine
	m._start_machine(recipe)
	_check(Machine.busy(machine), "%s started" % recipe)
	m._tick_progress(1000.0)
	m._collect_machine()
	_check(not Machine.busy(machine) and Machine.waiting(machine).is_empty(), "%s collected" % recipe)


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
				if int(Research.NODES[id]["age"]) < 6:
					m.research.done.append(id)
			_put("totem", 30, 30)
			var chest := _put("chest", 32, 30)
			# A chest holds a limited number of stacks, so keep this short.
			_fill(chest, {"steel_bar": 100, "rune_shard": 40, "bread": 40, "brick": 60, "clockwork_gear": 30, "steel_plate": 10})
			_put("fire_circle", 36, 30)
			_put("library", 36, 36)
			m.skills.add_xp("smithing", Skills.xp_for_level(40))
			m.skills.add_xp("crafting", Skills.xp_for_level(20))
			_check(not m.research.prop_unlocked("coal_rock"), "coal locked before research")
			_study("coal_mining")
			_check(m.research.prop_unlocked("coal_rock"), "coal unlocked")
			_study("steam_power")
			_study("steelworks")
			_study("conveyors")
			_study("automation")
			_study("mass_production")
			_study("pressure_drive")
			_check(m.research.age_complete(6), "Industrial research done")
			# Foundry: steel from iron and coal, then plate.
			var foundry := _put("foundry", 44, 30)
			_run_with(foundry, "coal_steel", {"iron_bar": 2, "coal": 2})
			_check(m.inventory.count("steel_bar") >= 2, "foundry steel")
			_run_with(foundry, "steel_plate", {"steel_bar": 2, "coal": 1})
			_check(m.inventory.count("steel_plate") >= 3, "steel plate")
			# Factory: gears and pistons.
			var factory := _put("factory", 52, 30)
			_run_with(factory, "gear_press", {"steel_bar": 1, "bronze_bar": 1})
			_check(m.inventory.count("clockwork_gear") >= 4, "gear press")
			_run_with(factory, "piston", {"steel_plate": 2, "clockwork_gear": 2})
			_check(m.inventory.count("piston") >= 1, "piston made")
			# The steam engine beats a waterwheel's speed boost.
			_check(Machine.boost(foundry, m.state) == 1.0, "no engine, no boost")
			_put("steam_engine", 46, 36)
			_check(Machine.boost(foundry, m.state) == Machine.ENGINE_BOOST, "steam engine boost")
			# The Pressure Drive.
			var tm: Dictionary = m.time_machine()
			var chest2 := _put("chest", 32, 34)
			_fill(chest2, {"steel_plate": 40, "brick": 40, "piston": 10, "steel_bar": 40, "coal": 60, "bread": 30, "cooked_meat": 30})
			for i in 3:
				m._give_step()
			_check(Ages.part_complete(tm, "pressure_drive"), "Pressure Drive built (step %d)" % Ages.part_step(tm, "pressure_drive"))
			m.save_game()
			var saved := SaveGame.load(SAVE)
			_check(int(saved.get("version", 0)) == 8, "save version 8")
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
			_check(m.age == 6, "still Industrial after loading")
			_check(m.research.is_done("pressure_drive"), "research kept")
			var kinds := {}
			for s in m.state.structures:
				kinds[s["type"]] = true
			for t in ["foundry", "factory", "steam_engine"]:
				_check(kinds.has(t), "%s kept" % t)
			SaveGame.delete(SAVE)
			print("SMOKE OK" if _failures.is_empty() else "SMOKE FAILED: " + "; ".join(_failures))
			quit(0 if _failures.is_empty() else 1)
			_step = 99
	return false


## Puts the recipe's inputs in the pack, then runs it.
func _run_with(machine: Dictionary, recipe: String, ins: Dictionary) -> void:
	for id in ins:
		_main.inventory.add(id, ins[id])
	_run(machine, recipe)
