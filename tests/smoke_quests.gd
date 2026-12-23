extends SceneTree
## Villager jobs smoke run: jobs appear once someone lives here, a hunt, a delivery and a build are
## finished and paid in coins, the board refills, and it all survives a reload.
## godot --headless --script res://tests/smoke_quests.gd

const SAVE := "user://smoke_quests.json"

var _main: Node
var _t := 0.0
var _step := 0
var _failures: Array[String] = []


func _initialize() -> void:
	SaveGame.delete(SAVE)
	SaveGame.save(SAVE, {"seed": 515, "time": 0.4, "look": {}})
	_main = load("res://scenes/main.tscn").instantiate()
	_main.save_path = SAVE
	root.add_child(_main)


func _check(ok: bool, msg: String) -> void:
	print(("ok   " if ok else "FAIL ") + msg)
	if not ok:
		_failures.append(msg)


func _ahead(d: float) -> Vector3:
	var m = _main
	return m.player.global_position + m.player.facing() * d


func _job(kind: String, target: String, amount: int, start: int) -> int:
	var m = _main
	var id: int = m.quests.next_id
	m.quests.next_id += 1
	m.quests.list.append({"id": id, "kind": kind, "target": target, "amount": amount, "start": start,
		"reward": 20, "giver": "Gwen", "told": false, "intro": "Hi."})
	return id


func _process(delta: float) -> bool:
	if Time.get_ticks_msec() > 200000:
		print("SMOKE FAILED: timed out")
		quit(1)
		return true
	_t += delta
	if _t < 1.5:
		return false
	var m = _main
	match _step:
		0:
			m._tick_progress(0.5)
			_check(m.quests.list.is_empty(), "no jobs before anyone lives here")
			var s: Dictionary = m.state.add_structure("totem", Vector3(20, m.chunks.ground_height(20, 20), 20), 0.0)
			m.structures.add(s)
			m.tribe.update_totem()
			m.tribe.force_arrival()
			m._tick_progress(0.5)
			_check(m.quests.list.size() == Quests.MAX, "three jobs on the board (%d)" % m.quests.list.size())
			m.quests.list.clear()
			# A hunt.
			var hunt := _job("hunt", "deer", 1, int(m.kill_types.get("deer", 0)))
			m.skills.add_xp("combat", Skills.xp_for_level(30))
			m.inventory.add("iron_sword", 1)
			var deer: Creature = m.creatures.spawn("deer", _ahead(1.2))
			for i in 40:
				if not deer.alive():
					break
				deer.position = _ahead(1.2)
				m._attack_cooldown = 0.0
				m.swing_first = false
				m.attack()
			_check(not deer.alive(), "deer down")
			m._check_quests()
			_check(m.quests.list[0]["told"], "told the hunt is done")
			var before: int = m.inventory.count("coin")
			m._claim_quest(hunt)
			_check(m.inventory.count("coin") == before + 20, "paid for the hunt")
			# A delivery.
			var fetch := _job("fetch", "log", 5, 0)
			m._claim_quest(fetch)
			_check(m.quests.find(fetch) >= 0, "can't hand in without the logs")
			m.inventory.add("log", 7)
			m._claim_quest(fetch)
			_check(m.quests.find(fetch) < 0 and m.inventory.count("log") == 2, "logs delivered")
			# A build.
			var build := _job("build", "kiln", 1, m._count_structures("kiln"))
			var k: Dictionary = m.state.add_structure("kiln", Vector3(30, m.chunks.ground_height(30, 26), 26), 0.0)
			m.structures.add(k)
			_check(Quests.is_done(m.quests.list[m.quests.find(build)], m.quest_ctx()), "kiln built")
			# The panel shows the board.
			m.village_panel.refresh()
			m.quests.last_fill_day = m._day() - 1
			m._tick_progress(0.5)
			_check(m.quests.list.size() == Quests.MAX, "a new morning fills the board again")
			m.save_game()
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
			_check(m.quests.list.size() == Quests.MAX, "jobs kept after loading")
			_check(int(m.kill_types.get("deer", 0)) >= 1, "kills by type kept")
			SaveGame.delete(SAVE)
			print("SMOKE OK" if _failures.is_empty() else "SMOKE FAILED: " + "; ".join(_failures))
			quit(0 if _failures.is_empty() else 1)
			_step = 99
	return false
