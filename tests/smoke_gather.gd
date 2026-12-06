extends SceneTree
## Gathering smoke run: chop a tree, pick a stick, eat, place a campfire, cook, save.
## godot --headless --script res://tests/smoke_gather.gd

const SAVE := "user://smoke_gather.json"

var _main: Node
var _t := 0.0
var _step := 0
var _wait := 0.0
var _failures: Array[String] = []


func _initialize() -> void:
	SaveGame.delete(SAVE)
	SaveGame.save(SAVE, {"seed": 777, "look": {}})
	_main = load("res://scenes/main.tscn").instantiate()
	_main.save_path = SAVE
	root.add_child(_main)


func _check(ok: bool, msg: String) -> void:
	print(("ok   " if ok else "FAIL ") + msg)
	if not ok:
		_failures.append(msg)


func _find_prop(types: Array) -> Dictionary:
	var best := {}
	var best_d := INF
	for ch in _main.chunks.loaded_chunks():
		for id in ch.props.size():
			var p: Dictionary = ch.props[id]
			if p["type"] in types and not ch.hidden.has(id):
				var d: float = p["pos"].length()
				if d < best_d:
					best_d = d
					best = {"chunk": ch.coord, "id": id, "pos": p["pos"], "type": p["type"]}
	return best


func _stand_by(pos: Vector3, gap: float) -> void:
	var p: Player = _main.player
	var spot := pos + Vector3(gap, 0, 0)
	spot.y = _main.chunks.ground_height(spot.x, spot.z) + 0.2
	p.global_position = spot
	p.velocity = Vector3.ZERO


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
			# This run is about gathering; move the time machine wreck out of the way.
			var wreck: Dictionary = m.time_machine()
			_check(not wreck.is_empty(), "a new world has the time machine wreck")
			m.structures.remove(wreck)
			m.state.remove_structure(wreck)
			var tree := _find_prop(["pine", "dead_tree"])
			_check(not tree.is_empty(), "found a tree")
			_stand_by(tree["pos"], 1.6)
			m.inventory.add("flint_axe", 1)
			m.gatherer.rng.seed = 3
			_wait = 0.3
			_step = 1
		1:
			var t: Dictionary = m.gatherer.find_target(m.player.global_position)
			_check(t.get("label", "") == "Chop", "target says Chop (got %s)" % t.get("label", "none"))
			m.gatherer.start(t)
			_check(m.gatherer.busy, "gatherer busy")
			_wait = 12.0
			_step = 2
		2:
			_check(m.inventory.count("log") > 0, "got logs: %d" % m.inventory.count("log"))
			_check(m.skills.xp("woodcutting") > 0, "woodcutting xp %d" % m.skills.xp("woodcutting"))
			m.gatherer.stop()
			var stick := _find_prop(["stick"])
			_check(not stick.is_empty(), "found a stick")
			_stand_by(stick["pos"], 0.8)
			_wait = 0.3
			_step = 3
		3:
			var before: int = m.inventory.count("stick")
			var t: Dictionary = m.gatherer.find_target(m.player.global_position)
			_check(t.get("type", "") == "stick", "target is the stick (got %s)" % t.get("type", "none"))
			m.gatherer.start(t)
			_check(m.inventory.count("stick") == before + 1, "picked a stick")
			_check(m.state.depleted.size() >= 1, "stick marked as used up")
			m.vitals.food = 50.0
			m.inventory.add("berries", 3)
			var slot := _slot_of("berries")
			m.use_slot(slot)
			_check(m.vitals.food > 50.0, "eating berries fills food")
			m.inventory.add("campfire", 1)
			m.player.get_node("Model").rotation.y = 0.0
			m.use_slot(_slot_of("campfire"))
			_check(m.state.structures.size() == 1, "campfire placed")
			m.inventory.add("raw_fish", 3)
			var fire: Vector3 = m.state.structure_position(m.state.structures[0])
			_stand_by(fire, 1.4)
			_wait = 0.3
			_step = 4
		4:
			var t: Dictionary = m.gatherer.find_target(m.player.global_position)
			_check(t.get("label", "") == "Cook", "target says Cook (got %s)" % t.get("label", "none"))
			m.gatherer.start(t)
			_wait = 5.0
			_step = 5
		5:
			var done: int = m.inventory.count("cooked_fish") + m.inventory.count("burnt_fish")
			_check(done >= 3, "cooked or burnt all fish (%d)" % done)
			_check(m.inventory.count("raw_fish") == 0, "no raw fish left")
			m.save_game()
			var saved := SaveGame.load(SAVE)
			_check(saved.get("version", 0) >= 2, "save has a version")
			var inv := Inventory.new()
			inv.from_data(saved.get("inventory", []))
			_check(inv.count("log") == m.inventory.count("log"), "logs saved")
			_check((saved.get("world", {}).get("structures", []) as Array).size() == 1, "campfire saved (and nothing else)")
			SaveGame.delete(SAVE)
			print("SMOKE OK" if _failures.is_empty() else "SMOKE FAILED: " + "; ".join(_failures))
			quit(0 if _failures.is_empty() else 1)
			_step = 99
	return false


func _slot_of(id: String) -> int:
	for i in Inventory.SIZE:
		var s = _main.inventory.slots[i]
		if s != null and s["id"] == id:
			return i
	return -1
