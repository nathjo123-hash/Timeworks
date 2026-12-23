extends SceneTree
## Stage 8b smoke run: the Renaissance research branch, clockwork gears, track and ore cart, the
## Grand Exchange, the Clockwork Regulator, 200 villagers and the Industrial Age.
## godot --headless --script res://tests/smoke_renaissance.gd

const SAVE := "user://smoke_renaissance.json"

var _main: Node
var _t := 0.0
var _step := 0
var _failures: Array[String] = []


func _initialize() -> void:
	SaveGame.delete(SAVE)
	SaveGame.save(SAVE, {"seed": 777, "time": 0.4, "look": {}, "age": 5})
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
			_check(m.age == 5, "save starts in the Renaissance")
			for id in ["storytelling", "stone_tools", "weaving", "stone_building", "ember_lore", "ember_core", "writing", "pottery",
					"prospecting", "wheel_and_cart", "smelting", "bronze_working", "bronze_casing", "iron_prospecting", "blast_furnace",
					"waterwheel", "arcana_lore", "iron_frame", "masonry", "milling", "trade_guilds", "rune_lens"]:
				m.research.done.append(id)
			_put("totem", 30, 30)
			var chest := _put("chest", 32, 30)
			_fill(chest, {"steel_bar": 120, "bronze_bar": 20, "log": 80, "coin": 150, "rune_shard": 40, "ember_shard": 20, "bread": 60,
				"cooked_meat": 60, "stone": 100, "brick": 60, "iron_bar": 20})
			_put("fire_circle", 36, 30)
			_put("library", 36, 36)
			m.skills.add_xp("smithing", Skills.xp_for_level(36))
			_study("clockwork")
			_study("railways")
			_study("banking")
			_study("clockwork_regulator")
			_check(m.research.age_complete(5), "Renaissance research done")
			# Clockwork gears at the anvil.
			var anvil := _put("anvil", 44, 30)
			m.inventory.add("steel_bar", 4)
			m.inventory.add("bronze_bar", 4)
			_run(anvil, "clockwork_gear")
			_check(m.inventory.count("clockwork_gear") >= 2, "clockwork gears forged")
			# Cart capacity: hand cart 3x, ore cart on a track 5x.
			_check(m.tribe.cart_factor() == 1, "no cart yet")
			_put("hand_cart", 40, 40)
			_check(m.tribe.cart_factor() == 3, "hand cart triples capacity")
			_put("ore_cart", 42, 40)
			_check(m.tribe.cart_factor() == 3, "ore cart needs a track")
			_put("track", 46, 40)
			_check(m.tribe.cart_factor() == 5, "ore cart on a track gives five times")
			# Grand Exchange.
			var ge := _put("grand_exchange", 52, 32)
			m._use_structure(ge)
			_check(m.exchange_panel.visible, "the exchange opens its own screen")
			var coin_before: int = m.inventory.count("coin")
			var worth: int = m.exchange.sell_value("clockwork_gear", 1)
			_check(worth > 8, "a gear is worth something (%d)" % worth)
			_check(m.exchange.sell("clockwork_gear", 1, m.inventory) == "", "sold a gear")
			_check(m.inventory.count("coin") == coin_before + worth, "paid for it")
			for t in ["trade", "offers", "talk"]:
				m.exchange_panel.show_tab(t)
			# The Clockwork Regulator.
			var tm: Dictionary = m.time_machine()
			_fill(chest, {"clockwork_gear": 40, "steel_bar": 40, "rune_shard": 20, "ember_shard": 10, "bread": 30, "cooked_meat": 30})
			for i in 3:
				m._give_step()
			_check(Ages.part_complete(tm, "clockwork_regulator"), "Clockwork Regulator built (step %d)" % Ages.part_step(tm, "clockwork_regulator"))
			m._age_up()
			_check(m.age == 5, "not with fewer than 200 villagers")
			while m.tribe.village.villagers.size() < 200:
				m.tribe.force_arrival()
			_check(Village.tier_name(m.tribe.village.villagers.size()) == "Metropolis", "Metropolis tier")
			m._age_up()
			_check(m.age == 6, "Industrial Age")
			m.save_game()
			var saved := SaveGame.load(SAVE)
			_check(int(saved.get("version", 0)) == 8, "save version 8")
			_check(int(saved.get("age", 0)) == 6, "age saved")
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
			_check(m.age == 6, "Industrial Age after loading")
			_check(m.research.is_done("clockwork_regulator"), "research kept")
			var kinds := {}
			for s in m.state.structures:
				kinds[s["type"]] = true
			for t in ["grand_exchange", "ore_cart", "track", "anvil"]:
				_check(kinds.has(t), "%s kept" % t)
			SaveGame.delete(SAVE)
			print("SMOKE OK" if _failures.is_empty() else "SMOKE FAILED: " + "; ".join(_failures))
			quit(0 if _failures.is_empty() else 1)
			_step = 99
	return false
