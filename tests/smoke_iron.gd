extends SceneTree
## Stage 7b smoke run: the Iron research branch, blast furnace, waterwheel, iron gear, the Iron Frame,
## 100 villagers and the Medieval Age.
## godot --headless --script res://tests/smoke_iron.gd

const SAVE := "user://smoke_iron.json"

var _main: Node
var _t := 0.0
var _step := 0
var _failures: Array[String] = []


func _initialize() -> void:
	SaveGame.delete(SAVE)
	SaveGame.save(SAVE, {"seed": 777, "time": 0.4, "look": {}, "age": 3})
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
			_check(m.age == 3, "save starts in the Iron Age")
			for id in ["storytelling", "stone_tools", "weaving", "stone_building", "ember_lore", "ember_core", "writing", "pottery",
					"prospecting", "wheel_and_cart", "smelting", "bronze_working", "bronze_casing"]:
				m.research.done.append(id)
			_put("totem", 30, 30)
			var chest := _put("chest", 32, 30)
			_fill(chest, {"bronze_bar": 40, "stone": 60, "brick": 80, "log": 60, "ember_shard": 6, "charcoal": 40, "iron_ore": 30,
				"stick": 10, "fiber": 20, "cooked_meat": 30, "flatbread": 20, "rune_shard": 20})
			_put("fire_circle", 36, 30)
			_put("library", 36, 36)
			m.skills.add_xp("smithing", Skills.xp_for_level(14))
			_check(m.research.age_complete(2), "Bronze Age research done")
			_study("iron_prospecting")
			_check(Harvest.rule("iron_rock")["research"] == "iron_prospecting", "iron ore gated by research")
			_study("blast_furnace")
			_study("waterwheel")
			_study("arcana_lore")
			var bf := _put("blast_furnace", 40, 34)
			var why := Machine.why_not(bf, "iron_bar", m.inventory, m.skills)
			_check(why != "", "no ore in the bag yet (%s)" % why)
			m.inventory.add("iron_ore", 8)
			m.inventory.add("charcoal", 8)
			_run(bf, "iron_bar")
			_check(m.inventory.count("iron_bar") >= 1, "iron bar smelted")
			# A waterwheel beside the furnace doubles its speed.
			_check(Machine.boost(bf, m.state) == 1.0, "no boost without a wheel")
			_put("waterwheel", 44, 34)
			_check(Machine.boost(bf, m.state) == Machine.WHEEL_BOOST, "waterwheel boosts the furnace")
			_run(bf, "iron_bar")
			var anvil := _put("anvil", 44, 30)
			m.inventory.add("iron_bar", 8)
			m.inventory.add("stick", 2)
			m.inventory.add("fiber", 2)
			m.skills.add_xp("smithing", Skills.xp_for_level(16))
			var why2 := Machine.why_not(anvil, "iron_sword", m.inventory, m.skills)
			_check(why2 == "", "the anvil can forge iron gear (%s)" % why2)
			m.work_panel.machine = anvil
			_run(anvil, "iron_sword")
			_check(m.inventory.count("iron_sword") >= 1, "iron sword forged")
			m.inventory.add("iron_bar", 8)
			m.inventory.add("rune_shard", 4)
			_study("iron_frame")
			_check(m.research.age_complete(3), "Iron Age research done")
			var tm: Dictionary = m.time_machine()
			_fill(chest, {"iron_bar": 70, "brick": 20, "rune_shard": 8, "cooked_meat": 15, "flatbread": 10})
			for i in 3:
				m._give_step()
			_check(Ages.part_complete(tm, "iron_frame"), "Iron Frame built (step %d)" % Ages.part_step(tm, "iron_frame"))
			m._age_up()
			_check(m.age == 3, "not with fewer than 100 villagers")
			while m.tribe.village.villagers.size() < 100:
				m.tribe.force_arrival()
			m._age_up()
			_check(m.age == 4, "Medieval Age")
			m.save_game()
			var saved := SaveGame.load(SAVE)
			_check(int(saved.get("version", 0)) == 8, "save version 8")
			_check(int(saved.get("age", 0)) == 4, "age saved")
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
			_check(m.age == 4, "Medieval Age after loading")
			_check(m.research.is_done("iron_frame"), "research kept")
			_check(m.skills.level("smithing") >= 14, "smithing kept")
			var kinds := {}
			for s in m.state.structures:
				kinds[s["type"]] = true
			for t in ["blast_furnace", "waterwheel", "anvil"]:
				_check(kinds.has(t), "%s kept" % t)
			SaveGame.delete(SAVE)
			print("SMOKE OK" if _failures.is_empty() else "SMOKE FAILED: " + "; ".join(_failures))
			quit(0 if _failures.is_empty() else 1)
			_step = 99
	return false
