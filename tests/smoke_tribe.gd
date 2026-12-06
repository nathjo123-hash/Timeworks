extends SceneTree
## Tribe smoke run: a villager arrives, takes a questline, becomes a gatherer, fills the chest,
## sleeps at night, and is saved.
## godot --headless --script res://tests/smoke_tribe.gd

const SAVE := "user://smoke_tribe.json"
const GATHERED := ["stick", "flint", "fiber", "berries", "wheat_seeds"]

var _main: Node
var _t := 0.0
var _step := 0
var _wait := 0.0
var _failures: Array[String] = []
var _chest := {}


func _initialize() -> void:
	SaveGame.delete(SAVE)
	SaveGame.save(SAVE, {"seed": 777, "time": 0.3, "look": {}})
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
	if type == "chest":
		s["items"] = []
	m.structures.add(s)
	return s


func _gathered_in_chest() -> int:
	var inv := Village.chest_inventory(_chest)
	var n := 0
	for id in GATHERED:
		n += inv.count(id)
	return n


func _process(delta: float) -> bool:
	if Time.get_ticks_msec() > 240000:
		print("SMOKE FAILED: timed out after 4 minutes")
		quit(1)
		return true
	_t += delta
	_wait -= delta
	if _wait > 0.0 or _t < 1.0:
		return false
	var m = _main
	match _step:
		0:
			Engine.time_scale = 4.0
			m.day_night.time = 0.3
			_put("totem", 6, 6)
			_chest = _put("chest", 8, 6)
			var c := Inventory.new()
			c.add("berries", 12)
			_chest["items"] = c.to_data()
			_put("bed", 4, 10)
			_put("bed", 8, 10)
			_wait = 8.0
			_step = 1
		1:
			m.day_night.time = 0.3
			_check(m.tribe.village.villagers.size() == 1, "a villager arrived (%d)" % m.tribe.village.villagers.size())
			var v: Dictionary = m.tribe.village.villagers[0]
			_check(v["name"] == "Bryn" and v["quest"] == "elder", "Bryn arrives with the elder questline")
			_check(not Village.can_work(v), "can't work before the quest")
			m.inventory.add("berries", 10)
			m.inventory.add("cooked_fish", 5)
			_check(m.tribe.village.hand_in(v, m.inventory), "hand in step 1")
			_check(m.tribe.village.hand_in(v, m.inventory), "hand in step 2")
			_check(Village.can_work(v), "quest done")
			_check(m.inventory.count("wheat_seeds") >= 5, "reward received")
			v["job"] = "gatherer"
			_wait = 60.0
			_step = 2
		2:
			m.day_night.time = 0.35
			var got := _gathered_in_chest()
			_check(got > 0, "gatherer filled the chest (%d items)" % got)
			_check(Village.job_level(m.tribe.village.villagers[0]) >= 1, "job xp counted")
			m.day_night.time = 0.02
			_wait = 30.0
			_step = 3
		3:
			m.day_night.time = 0.02
			var node: Villager = m.tribe.node_for("Bryn")
			_check(node.mode == "sleeping", "sleeps at night (mode %s)" % node.mode)
			m.save_game()
			var saved := SaveGame.load(SAVE)
			var vs: Array = saved.get("village", {}).get("villagers", [])
			_check(vs.size() == 1 and vs[0]["job"] == "gatherer", "villager saved with job")
			Engine.time_scale = 1.0
			SaveGame.delete(SAVE)
			print("SMOKE OK" if _failures.is_empty() else "SMOKE FAILED: " + "; ".join(_failures))
			quit(0 if _failures.is_empty() else 1)
			_step = 99
	return false
