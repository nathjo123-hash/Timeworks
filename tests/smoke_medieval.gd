extends SceneTree
## Stage 8a smoke run: the Medieval research branch, steel, windmill, market, the Rune Lens,
## 150 villagers and the Renaissance.
## godot --headless --script res://tests/smoke_medieval.gd

const SAVE := "user://smoke_medieval.json"

var _main: Node
var _t := 0.0
var _step := 0
var _failures: Array[String] = []


func _initialize() -> void:
	SaveGame.delete(SAVE)
	SaveGame.save(SAVE, {"seed": 777, "time": 0.4, "look": {}, "age": 4})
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
			_check(m.age == 4, "save starts in the Medieval Age")
			for id in ["storytelling", "stone_tools", "weaving", "stone_building", "ember_lore", "ember_core", "writing", "pottery",
					"prospecting", "wheel_and_cart", "smelting", "bronze_working", "bronze_casing", "iron_prospecting", "blast_furnace",
					"waterwheel", "arcana_lore", "iron_frame"]:
				m.research.done.append(id)
			_put("totem", 30, 30)
			var chest := _put("chest", 32, 30)
			_fill(chest, {"iron_bar": 80, "stone": 200, "brick": 80, "log": 80, "ember_shard": 10, "charcoal": 60, "iron_ore": 30,
				"stick": 10, "fiber": 60, "cooked_meat": 40, "wheat": 40, "rune_shard": 40, "bread": 20, "coin": 0})
			_put("fire_circle", 36, 30)
			_put("library", 36, 36)
			m.skills.add_xp("smithing", Skills.xp_for_level(32))
			m.skills.add_xp("crafting", Skills.xp_for_level(10))
			_study("masonry")
			_study("milling")
			_study("trade_guilds")
			_study("rune_lens")
			_check(m.research.age_complete(4), "Medieval Age research done")
			# Windmill: wheat -> flour -> bread.
			var wm := _put("windmill", 40, 34)
			m.inventory.add("wheat", 8)
			_run(wm, "flour")
			_check(m.inventory.count("flour") >= 3, "flour milled")
			_run(wm, "bread")
			_check(m.inventory.count("bread") >= 3, "bread baked")
			# Steel and a steel sword.
			var bf := _put("blast_furnace", 44, 34)
			m.inventory.add("iron_bar", 8)
			m.inventory.add("charcoal", 10)
			_run(bf, "steel_bar")
			_check(m.inventory.count("steel_bar") >= 1, "steel bar made")
			m.inventory.add("steel_bar", 6)
			m.inventory.add("stick", 2)
			m.inventory.add("fiber", 2)
			var anvil := _put("anvil", 44, 30)
			_run(anvil, "steel_sword")
			_check(m.inventory.count("steel_sword") >= 1, "steel sword forged")
			# Market: sell an iron bar for coin, then buy with coin.
			var mk := _put("market", 48, 30)
			m._use_structure(mk)
			_check(m.trade_panel.market, "the market opens the market list")
			var coin_before: int = m.inventory.count("coin")
			m.trade_panel.visible = true
			var idx: int = -1
			for i in Trader.MARKET.size():
				if Trader.MARKET[i]["give"].has("iron_bar"):
					idx = i
			m._trade(idx)
			_check(m.inventory.count("coin") == coin_before + 5, "sold an iron bar for 5 coin")
			# The Rune Lens.
			var tm: Dictionary = m.time_machine()
			_fill(chest, {"steel_bar": 40, "stone": 100, "rune_shard": 20, "ember_shard": 10, "bread": 30, "cooked_meat": 30})
			for i in 3:
				m._give_step()
			_check(Ages.part_complete(tm, "rune_lens"), "Rune Lens built (step %d)" % Ages.part_step(tm, "rune_lens"))
			m._age_up()
			_check(m.age == 4, "not with fewer than 150 villagers")
			while m.tribe.village.villagers.size() < 150:
				m.tribe.force_arrival()
			m._age_up()
			_check(m.age == 5, "Renaissance Age")
			m.save_game()
			var saved := SaveGame.load(SAVE)
			_check(int(saved.get("version", 0)) == 8, "save version 8")
			_check(int(saved.get("age", 0)) == 5, "age saved")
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
			_check(m.age == 5, "Renaissance after loading")
			_check(m.research.is_done("rune_lens"), "research kept")
			var kinds := {}
			for s in m.state.structures:
				kinds[s["type"]] = true
			for t in ["windmill", "market", "blast_furnace", "anvil"]:
				_check(kinds.has(t), "%s kept" % t)
			SaveGame.delete(SAVE)
			print("SMOKE OK" if _failures.is_empty() else "SMOKE FAILED: " + "; ".join(_failures))
			quit(0 if _failures.is_empty() else 1)
			_step = 99
	return false
