extends SceneTree
## Bow and gun smoke run: a deer out of sword reach is shot with the bow (arrows used up), a creature
## next to you still gets the sword, and a rifle downs a wolf at range.
## godot --headless --script res://tests/smoke_ranged.gd

const SAVE := "user://smoke_ranged.json"

var _main: Node
var _t := 0.0
var _step := 0
var _failures: Array[String] = []


func _initialize() -> void:
	SaveGame.delete(SAVE)
	SaveGame.save(SAVE, {"seed": 4242, "time": 0.4, "look": {}})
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


func _fire_until_down(c: Creature, dist: float, tries: int) -> int:
	var m = _main
	var shots := 0
	for i in tries:
		if not c.alive():
			break
		c.position = _ahead(dist)
		m._attack_cooldown = 0.0
		m.swing_first = false
		m.attack()
		shots += 1
	return shots


func _process(_delta: float) -> bool:
	if Time.get_ticks_msec() > 200000:
		print("SMOKE FAILED: timed out")
		quit(1)
		return true
	_t += _delta
	if _t < 1.5:
		return false
	var m = _main
	match _step:
		0:
			m.inventory.from_data([])
			m.skills.add_xp("combat", Skills.xp_for_level(30))
			m.inventory.add("wooden_club", 1)
			m.inventory.add("bow", 1)
			m.inventory.add("arrow", 40)
			# A deer ten metres off: out of club reach, so the bow is used.
			var deer: Creature = m.creatures.spawn("deer", _ahead(10.0))
			var shots := _fire_until_down(deer, 10.0, 30)
			_check(not deer.alive(), "the bow brought the deer down in %d shots" % shots)
			_check(m.inventory.count("arrow") == 40 - shots, "one arrow per shot (%d left)" % m.inventory.count("arrow"))
			_check(m.player.held() == "bow", "the bow is in your hand after shooting (%s)" % m.player.held())
			# Something right beside you gets the club, and no arrow is used.
			var boar: Creature = m.creatures.spawn("boar", _ahead(1.4))
			var before: int = m.inventory.count("arrow")
			m._attack_cooldown = 0.0
			m.swing_first = false
			m.attack()
			_check(m.inventory.count("arrow") == before, "close up, it's the club, not an arrow")
			if boar.alive():
				m.creatures.on_killed(boar)   # take it out of the fight
				boar.queue_free()
			# Out of arrows: nothing to shoot with.
			m.inventory.remove("arrow", m.inventory.count("arrow"))
			_check(Combat.ranged(m.inventory).is_empty(), "no arrows, no bow")
			# The rifle at range.
			m.inventory.add("rifle", 1)
			m.inventory.add("cartridge", 20)
			var wolf: Creature = m.creatures.spawn("dire_wolf", _ahead(18.0))
			var bullets := _fire_until_down(wolf, 18.0, 20)
			_check(not wolf.alive(), "the rifle downed the wolf at 18 m in %d shots" % bullets)
			_check(m.inventory.count("cartridge") == 20 - bullets, "cartridges used up (%d left after %d shots)" % [m.inventory.count("cartridge"), bullets])
			_check(m.kills >= 2, "kills counted (%d)" % m.kills)
			_step = 1
		1:
			SaveGame.delete(SAVE)
			print("SMOKE OK" if _failures.is_empty() else "SMOKE FAILED: " + "; ".join(_failures))
			quit(0 if _failures.is_empty() else 1)
			_step = 99
	return false
