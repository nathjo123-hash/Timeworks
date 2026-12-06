extends SceneTree
## Stage 7a smoke run: library, research, kiln, furnace, anvil, the Bronze Casing, 50 villagers, the Iron Age,
## and a visit from the travelling trader.
## godot --headless --script res://tests/smoke_bronze.gd

const SAVE := "user://smoke_bronze.json"

var _main: Node
var _t := 0.0
var _step := 0
var _failures: Array[String] = []


func _initialize() -> void:
	SaveGame.delete(SAVE)
	SaveGame.save(SAVE, {"seed": 777, "time": 0.4, "look": {}, "age": 2})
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
	if m.research.current != id:
		print("note: chest has brick %d ore %d" % [Cost.count("brick", m.inventory, m.state), Cost.count("copper_ore", m.inventory, m.state)])
	_check(m.research.current == id, "studying %s" % id)
	m._tick_progress(1000.0)
	_check(m.research.is_done(id), "%s learned" % id)


## Runs one recipe through the work panel's own handlers: start, let it finish, collect.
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
			_check(m.age == 2, "save starts in the Bronze Age")
			for id in ["storytelling", "stone_tools", "weaving", "stone_building", "ember_lore", "ember_core"]:
				m.research.done.append(id)
			_put("totem", 30, 30)
			var chest := _put("chest", 32, 30)
			_fill(chest, {"clay": 60, "stick": 40, "stone": 100, "flint": 40, "log": 100, "fiber": 40})
			var chest2 := _put("chest", 32, 33)
			_fill(chest2, {"copper_ore": 40, "tin_ore": 20, "charcoal": 30, "brick": 60, "cooked_meat": 20})
			var chest3 := _put("chest", 32, 36)
			_fill(chest3, {"bronze_bar": 60, "log": 60})
			m.skills.add_xp("smithing", Skills.xp_for_level(6))
			m.skills.add_xp("crafting", Skills.xp_for_level(4))
			_put("fire_circle", 36, 30)
			_study("writing")
			m._study("pottery")
			_check(m.research.current == "", "pottery refused without a library")
			var lib := _put("library", 36, 36)
			_check(lib["type"] == "library", "library built")
			_study("pottery")
			for id in ["prospecting", "wheel_and_cart", "smelting"]:
				_study(id)
			var kiln := _put("kiln", 40, 30)
			var furnace := _put("furnace", 40, 34)
			m.inventory.add("log", 12)
			m.inventory.add("clay", 12)
			m.inventory.add("copper_ore", 12)
			m.inventory.add("tin_ore", 6)
			m.inventory.add("charcoal", 6)
			_run(kiln, "charcoal")
			_check(m.inventory.count("charcoal") >= 2, "charcoal made")
			_run(kiln, "brick")
			_check(m.inventory.count("brick") >= 2, "bricks made")
			_run(furnace, "copper_bar")
			_check(m.inventory.count("copper_bar") >= 1, "copper bar smelted")
			_run(furnace, "tin_bar")
			_check(m.inventory.count("tin_bar") >= 1, "tin bar smelted")
			m.inventory.add("copper_bar", 6)
			m.inventory.add("tin_bar", 3)
			_study("bronze_working")
			var anvil := _put("anvil", 44, 30)
			m.inventory.add("charcoal", 4)
			_run(furnace, "bronze_bar")
			_check(m.inventory.count("bronze_bar") >= 1, "bronze bar cast")
			m.inventory.add("bronze_bar", 4)
			m.inventory.add("stick", 2)
			m.inventory.add("fiber", 2)
			m.work_panel.machine = anvil
			var why := Machine.why_not(anvil, "bronze_axe", m.inventory, m.skills)
			_check(why == "", "the anvil can forge an axe (%s)" % why)
			_study("bronze_casing")
			_check(BuildPieces.available(m.research).has("anvil"), "anvil unlocked")
			_check(m.research.age_complete(2), "Bronze Age research done")
			# The trader comes on day 3 and leaves on day 4.
			m.state.clock = 3.0 * DayNight.DAY_LENGTH + 5.0
			m._check_trader()
			_check(not Trader.stall(m.state).is_empty(), "the trader arrives on day 3")
			m.state.clock = 4.0 * DayNight.DAY_LENGTH + 5.0
			m._check_trader()
			_check(Trader.stall(m.state).is_empty(), "the trader leaves on day 4")
			var tm: Dictionary = m.time_machine()
			for i in 3:
				m._give_step()
			_check(Ages.part_complete(tm, "bronze_casing"), "Bronze Casing built (step %d)" % Ages.part_step(tm, "bronze_casing"))
			m._age_up()
			_check(m.age == 2, "not with fewer than 50 villagers")
			while m.tribe.village.villagers.size() < 50:
				m.tribe.force_arrival()
			m._age_up()
			_check(m.age == 3, "Iron Age")
			m.save_game()
			var saved := SaveGame.load(SAVE)
			_check(int(saved.get("version", 0)) == 8, "save version 8")
			_check(int(saved.get("age", 0)) == 3, "age saved")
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
			_check(m.age == 3, "Iron Age after loading")
			_check(m.research.is_done("bronze_casing"), "research kept")
			_check(m.skills.level("smithing") >= 6, "smithing kept")
			var kinds := {}
			for s in m.state.structures:
				kinds[s["type"]] = true
			for t in ["library", "kiln", "furnace", "anvil"]:
				_check(kinds.has(t), "%s kept" % t)
			SaveGame.delete(SAVE)
			print("SMOKE OK" if _failures.is_empty() else "SMOKE FAILED: " + "; ".join(_failures))
			quit(0 if _failures.is_empty() else 1)
			_step = 99
	return false
