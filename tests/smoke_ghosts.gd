extends SceneTree
## Stage 10a smoke run: plan buildings you can't afford as ghosts, fill one from your bag, let a
## builder villager fill another from the chests, mark zones, and keep it all through a reload.
## godot --headless --script res://tests/smoke_ghosts.gd

const SAVE := "user://smoke_ghosts.json"

var _main: Node
var _t := 0.0
var _step := 0
var _wait := 0.0
var _failures: Array[String] = []
var _builder_ghost := {}


func _initialize() -> void:
	SaveGame.delete(SAVE)
	SaveGame.save(SAVE, {"seed": 4242, "time": 0.35, "look": {}, "age": 2})
	_main = load("res://scenes/main.tscn").instantiate()
	_main.save_path = SAVE
	root.add_child(_main)


func _check(ok: bool, msg: String) -> void:
	print(("ok   " if ok else "FAIL ") + msg)
	if not ok:
		_failures.append(msg)


func _ground(x: float, z: float) -> Vector3:
	return Vector3(x, _main.chunks.ground_height(x, z), z)


func _put(type: String, x: float, z: float) -> Dictionary:
	var s: Dictionary = _main.state.add_structure(type, _ground(x, z), 0.0)
	if BuildPieces.is_storage(type):
		s["items"] = []
	_main.structures.add(s)
	return s


func _count(type: String) -> int:
	var n := 0
	for s in _main.state.structures:
		if s["type"] == type:
			n += 1
	return n


func _process(delta: float) -> bool:
	if Time.get_ticks_msec() > 220000:
		print("SMOKE FAILED: timed out")
		quit(1)
		return true
	_t += delta
	_wait -= delta
	if _t < 1.0 or _wait > 0.0:
		return false
	var m = _main
	match _step:
		0:
			# Build mode with an empty bag: the piece goes down as a ghost.
			m.inventory.from_data([])
			m._toggle_build()
			m.build.choose("chest")
			var before: int = m.state.ghosts.size()
			_check(m.build.confirm(), "placing with an empty bag works")
			_check(m.state.ghosts.size() == before + 1 and _count("chest") == 0, "it went down as a ghost")
			var g: Dictionary = m.state.ghosts.back()
			_check(m.structures._ghost_nodes.has(Ghosts.key(g)), "the ghost is drawn")
			# Mark a zone, then clear it.
			m.build.choose("factory_zone")
			m.build.confirm()
			_check(m.state.zones.size() == 1, "factory zone marked")
			m.build.confirm()
			_check(m.state.zones.is_empty(), "marking again clears it")
			m.build.choose("town_zone")
			m.build.confirm()
			_check(m.structures._zones.visible, "zones show in build mode")
			m._toggle_build()
			_check(not m.structures._zones.visible, "and hide outside it")
			# Fill the ghost from the bag in two goes.
			m.inventory.add("log", 1)
			m._fill_ghost(g)
			_check(Ghosts.need(g) == {"log": 3}, "one log put in")
			m.inventory.add("log", 5)
			m._fill_ghost(g)
			_check(not m.state.ghosts.has(g) and _count("chest") == 1, "the chest is built")
			_check(m.inventory.count("log") == 2, "only what it needed was used")
			# A builder fetches from the chests for another ghost.
			var p: Vector3 = m.player.global_position
			_put("totem", p.x + 6, p.z + 6)
			var store := _put("chest", p.x + 4, p.z)
			var inv := Village.chest_inventory(store)
			inv.add("log", 10)
			inv.add("stick", 10)
			store["items"] = inv.to_data()
			_builder_ghost = m.state.add_ghost("wall", _ground(p.x - 6, p.z), 0.0, BuildPieces.PIECES["wall"]["cost"])
			m.structures.add_ghost(_builder_ghost)
			var v: Dictionary = m.tribe.force_arrival()
			v["quest"] = ""
			v["job"] = "builder"
			v["food"] = 100.0
			v["happiness"] = 90.0
			Engine.time_scale = 4.0
			_wait = 10.0
			_step = 1
		1:
			Engine.time_scale = 1.0
			var walls := _count("wall")
			_check(not m.state.ghosts.has(_builder_ghost) and walls == 1, "the builder finished the wall (%d, need %s)" % [walls, Ghosts.missing_text(_builder_ghost)])
			# One more ghost to keep through a reload.
			var p: Vector3 = m.player.global_position
			var g: Dictionary = m.state.add_ghost("bed", _ground(p.x, p.z - 6), 0.0, BuildPieces.PIECES["bed"]["cost"])
			Ghosts.give(g, "log", 1)
			m.structures.add_ghost(g)
			m.save_game()
			_main.queue_free()
			_step = 2
			_t = 0.0
		2:
			_main = load("res://scenes/main.tscn").instantiate()
			_main.save_path = SAVE
			root.add_child(_main)
			_step = 3
			_t = 0.0
		3:
			var beds: Array = m.state.ghosts.filter(func(g: Dictionary) -> bool: return g["type"] == "bed")
			_check(beds.size() == 1 and Ghosts.need(beds[0]).get("log", 0) == 1, "the bed plan and what was put in survive a reload")
			_check(beds.size() == 1 and m.structures._ghost_nodes.has(Ghosts.key(beds[0])), "and it is drawn again")
			_check(m.state.zones.size() == 1, "the town zone survives too")
			SaveGame.delete(SAVE)
			print("SMOKE OK" if _failures.is_empty() else "SMOKE FAILED: " + "; ".join(_failures))
			quit(0 if _failures.is_empty() else 1)
			_step = 99
	return false
