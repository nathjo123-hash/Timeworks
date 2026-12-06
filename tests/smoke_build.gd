extends SceneTree
## Building smoke run: floor, wall, roof, chest, overlap refused, remove refunds, bed sets spawn.
## godot --headless --script res://tests/smoke_build.gd

const SAVE := "user://smoke_build.json"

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


func _count(type: String) -> int:
	var n := 0
	for s in _main.state.structures:
		if s["type"] == type:
			n += 1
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
	var b: BuildMode = m.build
	match _step:
		0:
			for it in [["log", 30], ["stick", 20], ["fiber", 20], ["stone", 4]]:
				m.inventory.add(it[0], it[1])
			m.rig.yaw = 0.0
			m._toggle_build()
			_check(b.active and m.hud.building, "build mode on")
			b.choose("foundation")
			_wait = 0.2
			_step = 1
		1:
			_check(b.confirm(), "floor built")
			_check(m.inventory.count("log") == 26, "floor cost 4 logs")
			_check(not b.confirm(), "second floor in same place refused")
			b.choose("wall")
			_wait = 0.2
			_step = 2
		2:
			_check(b.confirm(), "wall built")
			b.choose("roof")
			_wait = 0.2
			_step = 3
		3:
			_check(b.confirm(), "roof built on the floor")
			var floor_y: float = 0.0
			for s in m.state.structures:
				if s["type"] == "foundation":
					floor_y = s["pos"][1]
			for s in m.state.structures:
				if s["type"] == "roof":
					_check(absf(float(s["pos"][1]) - floor_y) < 0.01, "roof sits at floor height")
			m.rig.yaw = PI
			b.choose("chest")
			_wait = 0.2
			_step = 4
		4:
			_check(b.confirm(), "chest built behind")
			_check(_count("chest") == 1, "one chest")
			b.toggle_remove()
			_wait = 0.2
			_step = 5
		5:
			var logs: int = m.inventory.count("log")
			_check(b.confirm(), "chest removed")
			_check(m.inventory.count("log") == logs + 4, "chest refunded 4 logs")
			b.toggle_remove()
			b.choose("bed")
			_wait = 0.2
			_step = 6
		6:
			_check(b.confirm(), "bed built")
			m._toggle_build()
			_check(not b.active, "build mode off")
			var bed := {}
			for s in m.state.structures:
				if s["type"] == "bed":
					bed = s
			m.day_night.time = 0.05
			m._use_structure(bed)
			_check(m.day_night.time > 0.25 and m.day_night.time < 0.3, "slept until morning")
			_check(m.player.spawn_point.distance_to(m.state.structure_position(bed)) < 1.0, "bed sets spawn")
			m.save_game()
			var saved := SaveGame.load(SAVE)
			var pieces := (saved["world"]["structures"] as Array).filter(func(x: Dictionary) -> bool: return x["type"] != "time_machine")
			_check(pieces.size() == 4, "4 pieces saved (got %d)" % pieces.size())
			SaveGame.delete(SAVE)
			print("SMOKE OK" if _failures.is_empty() else "SMOKE FAILED: " + "; ".join(_failures))
			quit(0 if _failures.is_empty() else 1)
			_step = 99
	return false
