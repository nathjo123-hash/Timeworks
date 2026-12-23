extends SceneTree
## Village life smoke run: people stop to talk to each other, change clothes with their job, bring goods home
## in their arms, and sit round the fire at dusk.
## godot --headless --script res://tests/smoke_folk.gd

const SAVE := "user://smoke_folk.json"
var _main: Node
var _t := 0.0
var _step := 0
var _failures: Array[String] = []
var _seen := {}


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


func _put(type: String, x: float, z: float) -> Dictionary:
	var m = _main
	var s: Dictionary = m.state.add_structure(type, Vector3(x, m.chunks.ground_height(x, z), z), 0.0)
	if type == "chest":
		s["items"] = []
	m.structures.add(s)
	return s


func _process(delta: float) -> bool:
	if Time.get_ticks_msec() > 220000:
		print("SMOKE FAILED: timed out")
		quit(1)
		return true
	_t += delta
	if _t < 1.0:
		return false
	var m = _main
	m.vitals.food = 100.0
	match _step:
		0:
			var p: Vector3 = m.player.global_position
			_put("totem", p.x + 5, p.z + 5)
			_put("campfire", p.x + 3, p.z + 2)
			_put("chest", p.x + 7, p.z + 2)
			for i in 6:
				var v: Dictionary = m.tribe.force_arrival()
				v["quest"] = ""
				v["food"] = 100.0
				v["happiness"] = 95.0
				v["job"] = "gatherer" if i == 0 else ""
			m.day_night.set_process(false)
			Engine.time_scale = 4.0
			_step = 1
			_t = 1.0
		1:
			m.day_night.time = 0.4
			for n in m.tribe._nodes.values():
				if n._friend != null:
					_seen["friend"] = true
				if n._model.gesturing():
					_seen[n._model._gesture] = true
				if n._model._load != null:
					_seen["load"] = true
				if n._dressed == "gatherer":
					_seen["dressed"] = true
			if _t > 90.0:
				_check(_seen.has("friend"), "people stop to talk")
				_check(_seen.has("talk") or _seen.has("point") or _seen.has("shrug") or _seen.has("think"), "and say something (%s)" % [_seen.keys()])
				_check(_seen.has("listen") or _seen.has("nod") or _seen.has("laugh"), "and the other one listens")
				_check(_seen.has("load"), "the gatherer brings things home in a basket")
				_check(_seen.has("dressed"), "dressed for the job")
				_step = 2
				_t = 1.0
		2:
			var at := 0.7
			while DayNight.daylight(at) > 0.3:
				at += 0.002
			m.day_night.time = at
			if _t > 40.0:
				var n_eve := 0
				var sat := 0
				for n in m.tribe._nodes.values():
					n_eve += 1 if n.mode == "evening" else 0
					sat += 1 if n._model._gesture == "sit" else 0
				_check(n_eve >= 4, "%d round the fire at dusk" % n_eve)
				_check(sat >= 1, "%d sitting down" % sat)
				SaveGame.delete(SAVE)
				print("SMOKE OK" if _failures.is_empty() else "SMOKE FAILED: " + "; ".join(_failures))
				quit(0 if _failures.is_empty() else 1)
				_step = 3
	return false
