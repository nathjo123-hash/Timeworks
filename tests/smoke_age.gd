extends SceneTree
## Stage 5 smoke run: fire circle, research, ember rocks, scholars, the Ember Core, 30 people,
## the Bronze Age; then an older save gets the wreck on clear ground.
## godot --headless --script res://tests/smoke_age.gd

const SAVE := "user://smoke_age.json"

var _main: Node
var _t := 0.0
var _step := 0
var _wait := 0.0
var _failures: Array[String] = []
var _blocker := Vector3.ZERO


func _initialize() -> void:
	SaveGame.delete(SAVE)
	SaveGame.save(SAVE, {"seed": 777, "time": 0.4, "look": {}})
	_start()


func _start() -> void:
	_main = load("res://scenes/main.tscn").instantiate()
	_main.save_path = SAVE
	root.add_child(_main)
	_t = 0.0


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


func _ember_rock() -> Dictionary:
	for ch in _main.chunks.loaded_chunks():
		for id in ch.props.size():
			if ch.props[id]["type"] == "ember_rock" and not ch.hidden.has(id):
				return {"kind": "prop", "type": "ember_rock", "pos": ch.props[id]["pos"], "chunk": ch.coord, "id": id,
					"rule": Harvest.rule("ember_rock"), "label": "Mine"}
	return {}


func _finish_research(id: String) -> void:
	var m = _main
	m._study(id)
	_check(m.research.current == id, "studying %s" % id)
	m._tick_progress(1000.0)
	_check(m.research.is_done(id), "%s learned" % id)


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
			_check(not m.time_machine().is_empty(), "the wreck is there")
			_check(m.guide.hint().contains("flint axe"), "the power core starts with the axe")
			_put("totem", 30, 30)
			var c1 := _put("chest", 32, 30)
			var c2 := _put("reed_basket", 34, 30)
			_fill(c1, {"berries": 50, "stick": 40, "stone": 200, "flint": 100, "log": 100})
			_fill(c2, {"fiber": 50, "cooked_fish": 40})
			m.inventory.add("stone_pick", 1)
			m.skills.add_xp("mining", Skills.xp_for_level(5))
			m.research.done.clear()
			m._study("storytelling")
			_check(m.research.current == "storytelling", "study paid from the chests")
			m._tick_progress(1000.0)
			_check(not m.research.is_done("storytelling"), "no progress without a fire circle")
			_put("fire_circle", 36, 36)
			m._tick_progress(1000.0)
			_check(m.research.is_done("storytelling"), "storytelling learned at the fire circle")
			_check(Village.job_unlocked("scholar", m.skills, m.research), "scholar job open")
			var rock := _ember_rock()
			if rock.is_empty():
				print("note: no ember rock loaded near spawn on this seed")
			else:
				var p: Vector3 = rock["pos"]
				m.player.global_position = Vector3(p.x + 1.2, m.chunks.ground_height(p.x + 1.2, p.z) + 0.3, p.z)
				m.gatherer.start(rock)
				_check(not m.gatherer.busy, "ember rock refused before Ember lore")
			_finish_research("ember_lore")
			if not rock.is_empty():
				m.gatherer.start(rock)
				_check(m.gatherer.busy, "ember rock can be mined after Ember lore")
				m.gatherer.stop()
			m.player.global_position = Vector3(30, m.chunks.ground_height(30, 26) + 0.5, 26)
			var v: Dictionary = m.tribe.force_arrival()
			v["quest_step"] = 99
			v["job"] = "scholar"
			_step = 1
			_wait = 12.0
		1:
			m.day_night.time = 0.4
			_check(m.tribe.scholars() == 1, "the scholar is studying at the fire circle (%d)" % m.tribe.scholars())
			for id in ["stone_tools", "weaving", "stone_building"]:
				_finish_research(id)
			_check(BuildPieces.available(m.research).has("stone_wall"), "stone wall unlocked")
			m.inventory.add("ember_shard", 15)
			_finish_research("ember_core")
			_check(m.research.age_complete(1), "Stone Age research done")
			m.inventory.add("flatbread", 10)
			var tm: Dictionary = m.time_machine()
			for i in 3:
				m._give_step()
			_check(Ages.part_complete(tm, "ember_core"), "Ember Core built (step %d)" % Ages.part_step(tm, "ember_core"))
			m._age_up()
			_check(m.age == 1, "not with one villager")
			while m.tribe.village.villagers.size() < 30:
				m.tribe.force_arrival()
			m._age_up()
			_check(m.age == 2, "Bronze Age")
			_check(m.hud.age_overlay.visible, "age-up moment shows")
			m._check_guide()
			_check(m.guide.hint() == Guide.DONE_HINT, "the power core welcomes you to the Bronze Age")
			m.save_game()
			var saved := SaveGame.load(SAVE)
			_check(int(saved.get("age", 0)) == 2, "age saved")
			_check((saved.get("research", {}).get("done", []) as Array).size() == 6, "research saved")
			_check(int(saved.get("version", 0)) >= 5, "save version 5 or newer")
			# Now an older save, with a floor where the wreck would first try to go.
			_main.queue_free()
			var w := WorldState.new()
			var g := WorldGen.new(777)
			var a := 0.3
			_blocker = Vector3(cos(a) * 12.0, g.height(cos(a) * 12.0, sin(a) * 12.0), sin(a) * 12.0)
			w.add_structure("foundation", _blocker, 0.0)
			SaveGame.save(SAVE, {"version": 4, "seed": 777, "time": 0.4, "world": w.to_data()})
			_step = 2
			_wait = 0.5
		2:
			_start()
			_step = 3
		3:
			var tm: Dictionary = m.time_machine()
			_check(not tm.is_empty(), "old save gets the wreck")
			var d := Gatherer._flat_dist(m.state.structure_position(tm), _blocker)
			_check(d >= 9.0, "wreck placed clear of old buildings (%.1f m)" % d)
			_check(m.age == 1 and m.research.done.is_empty(), "old save starts in the Stone Age with no research")
			var cleared := 0
			for k in m.state.depleted:
				if m.state.depleted[k] >= WorldState.CLEARED:
					cleared += 1
			var under := 0
			var wp: Vector3 = m.state.structure_position(tm)
			for ch in m.chunks.loaded_chunks():
				for id in ch.props.size():
					var pp: Vector3 = ch.props[id]["pos"]
					if absf(pp.x - wp.x) < 3.5 and absf(pp.z - wp.z) < 3.5 and not ch.hidden.has(id):
						under += 1
			_check(under == 0, "no props showing under the wreck (%d cleared, %d showing)" % [cleared, under])
			SaveGame.delete(SAVE)
			print("SMOKE OK" if _failures.is_empty() else "SMOKE FAILED: " + "; ".join(_failures))
			quit(0 if _failures.is_empty() else 1)
			_step = 99
	return false
