extends SceneTree
## Stage 6 smoke run: hunt a deer with a club, a wolf bites, it gives up past its leash,
## dying makes a grave with everything you carried, emptying a grave removes it.
## godot --headless --script res://tests/smoke_combat.gd

const SAVE := "user://smoke_combat.json"

var _main: Node
var _t := 0.0
var _step := 0
var _wait := 0.0
var _failures: Array[String] = []
var _wolf: Creature
var _health := 0.0


func _initialize() -> void:
	SaveGame.delete(SAVE)
	SaveGame.save(SAVE, {"seed": 777, "time": 0.4, "look": {}})
	_main = load("res://scenes/main.tscn").instantiate()
	_main.save_path = SAVE
	root.add_child(_main)


func _check(ok: bool, msg: String) -> void:
	print(("ok   " if ok else "FAIL ") + msg)
	if not ok:
		_failures.append(msg)


func _graves() -> Array:
	return _main.state.structures.filter(func(s: Dictionary) -> bool: return s["type"] == "grave")


func _ahead(d: float) -> Vector3:
	var m = _main
	return m.player.global_position + m.player.facing() * d


func _process(delta: float) -> bool:
	if Time.get_ticks_msec() > 240000:
		print("SMOKE FAILED: timed out after 4 minutes")
		quit(1)
		return true
	_t += delta
	_wait -= delta
	if _wait > 0.0 or _t < 1.5:
		return false
	var m = _main
	match _step:
		0:
			m.day_night.time = 0.4
			m.creatures.sync()
			_check(m.creatures.all().size() > 0, "animals live near the start (%d)" % m.creatures.all().size())
			var near_hostiles: Array = m.creatures.all().filter(func(c: Creature) -> bool:
				return Creatures.is_hostile(c.type) and Vector2(c.home.x, c.home.z).length() < Combat.RINGS[0])
			_check(near_hostiles.is_empty(), "nothing hostile in the safe ring (%d)" % near_hostiles.size())
			m.inventory.add("wooden_club", 1)
			var deer: Creature = m.creatures.spawn("deer", _ahead(1.6))
			for i in 30:
				if not deer.alive():
					break
				deer.position = _ahead(1.6)
				m._attack_cooldown = 0.0
				m.swing_first = false
				m.attack()
			_check(not deer.alive(), "the deer is down")
			_check(m.kills == 1, "kill counted")
			_check(m.inventory.count("raw_meat") == 2 and m.inventory.count("hide") == 2, "meat and hide in the bag")
			_check(m.skills.xp("combat") > 0, "combat xp %d" % m.skills.xp("combat"))
			m._check_guide()
			_check(m.guide.passed.has("weapon") and m.guide.passed.has("hunt"), "power core saw the weapon and the hunt")
			_health = m.vitals.health
			_wolf = m.creatures.spawn("dire_wolf", _ahead(4.0))
			_step = 1
			_wait = 4.0
		1:
			_check(m.vitals.health < _health, "the wolf bites (%.1f -> %.1f)" % [_health, m.vitals.health])
			var p: Vector3 = m.player.global_position
			m.player.global_position = Vector3(p.x + 40.0, m.chunks.ground_height(p.x + 40.0, p.z) + 0.5, p.z)
			_step = 2
			_wait = 8.0
		2:
			var home_d := Gatherer._flat_dist(_wolf.position, _wolf.home)
			_check(_wolf.mode == "return" or _wolf.mode == "wander" or home_d < 3.0, "the wolf gives up and goes home (%s, %.1f m)" % [_wolf.mode, home_d])
			_check(home_d <= Creatures.LEASH + 2.0, "the wolf stays on its leash")
			m.inventory.add("log", 7)
			var stacks := 0
			for s in m.inventory.slots:
				if s != null:
					stacks += 1
			m._on_player_hit(500.0, _wolf)
			var graves := _graves()
			_check(graves.size() == 1, "dying made a grave")
			var bag_empty := true
			for s in m.inventory.slots:
				if s != null:
					bag_empty = false
			_check(bag_empty, "the bag is empty after dying")
			if graves.size() == 1:
				var in_grave: int = graves[0]["items"].filter(func(x) -> bool: return x != null).size()
				_check(in_grave == stacks, "every stack went into the grave (%d of %d)" % [in_grave, stacks])
			_check(m.player.global_position.distance_to(m.player.spawn_point) < 1.0, "woke up at home")
			_check(m.vitals.health >= Vitals.MAX - 0.1, "health back to full")
			m.inventory.add("stick", 3)
			m._die("Test")
			_check(_graves().size() == 2, "a second death makes a second grave")
			var g: Dictionary = _graves()[0]
			m._use_structure(g)
			var loot: Inventory = m.hud.chest_panel.chest
			for i in Inventory.SIZE:
				var s = loot.slots[i]
				if s != null:
					m.inventory.add(s["id"], s["count"])
					loot.remove_at(i, s["count"])
			_check(_graves().size() == 1, "an emptied grave goes away")
			_check(m.inventory.count("wooden_club") == 1, "the club came back")
			m.save_game()
			var saved := SaveGame.load(SAVE)
			_check(int(saved.get("version", 0)) == 8, "save version 8")
			_check(int(saved.get("stats", {}).get("kills", 0)) == 1, "kills saved")
			SaveGame.delete(SAVE)
			print("SMOKE OK" if _failures.is_empty() else "SMOKE FAILED: " + "; ".join(_failures))
			quit(0 if _failures.is_empty() else 1)
			_step = 99
	return false
