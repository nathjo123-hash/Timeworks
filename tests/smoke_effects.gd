extends SceneTree
## Stage 8d smoke run: machines show embers, smoke, sparks and dust only while they work; fires and the
## waterwheel always run.
## godot --headless --script res://tests/smoke_effects.gd

const SAVE := "user://smoke_effects.json"

var _main: Node
var _t := 0.0
var _step := 0
var _failures: Array[String] = []
var _built := {}


func _initialize() -> void:
	SaveGame.delete(SAVE)
	SaveGame.save(SAVE, {"seed": 4242, "look": {}, "age": 3})
	_main = load("res://scenes/main.tscn").instantiate()
	_main.save_path = SAVE
	root.add_child(_main)


func _check(ok: bool, msg: String) -> void:
	print(("ok   " if ok else "FAIL ") + msg)
	if not ok:
		_failures.append(msg)


func _emitters(s: Dictionary, only_fx := false) -> Array:
	var n: Node3D = _main.structures._nodes.get(Structures._id(s))
	var out := []
	if n == null:
		return out
	var holder: Node = n.get_node_or_null("Fx") if only_fx else n
	if holder == null:
		return out
	for c in holder.get_children():
		if c is CPUParticles3D:
			out.append(c)
	return out


func _process(delta: float) -> bool:
	if Time.get_ticks_msec() > 120000:
		print("SMOKE FAILED: timed out")
		quit(1)
		return true
	_t += delta
	if _t < 1.0:
		return false
	var m = _main
	match _step:
		0:
			var base: Vector3 = m.player.global_position
			var i := 0
			for type in ["kiln", "furnace", "blast_furnace", "anvil", "windmill", "waterwheel", "campfire", "fire_circle"]:
				var at := base + Vector3(8.0 + i * 5.0, 0.0, 12.0)
				at.y = m.chunks.ground_height(at.x, at.z)
				var s: Dictionary = m.state.add_structure(type, at, 0.0)
				m.structures.add(s)
				_built[type] = s
				i += 1
			_step = 1
			_t = 0.0
		1:
			if _t < 0.3:
				return false
			for type in ["kiln", "furnace", "blast_furnace", "anvil", "windmill"]:
				var s: Dictionary = _built[type]
				var fx := _emitters(s, true)
				_check(fx.size() >= 1, "%s has working effects" % type)
				var any_on := false
				for p in fx:
					any_on = any_on or p.emitting
				_check(not any_on, "%s effects are off while idle" % type)
			_check(_emitters(_built["blast_furnace"], true).size() == 3, "blast furnace has smoke, embers and sparks")
			_check(_emitters(_built["anvil"], true).size() == 1, "anvil has sparks")
			for type in ["waterwheel", "campfire", "fire_circle"]:
				var always := _emitters(_built[type])
				_check(always.size() >= 1, "%s has effects" % type)
				for p in always:
					_check(p.emitting, "%s effect always runs" % type)
			for type in ["kiln", "furnace", "blast_furnace", "anvil", "windmill"]:
				_built[type]["job"] = "test_job"
				_built[type]["left"] = 100.0
				m.structures.update_machine(_built[type])
			for type in ["kiln", "furnace", "blast_furnace", "anvil", "windmill"]:
				var all_on := true
				for p in _emitters(_built[type], true):
					all_on = all_on and p.emitting
				_check(all_on, "%s effects run while working" % type)
			_built["kiln"]["job"] = ""
			m.structures.update_machine(_built["kiln"])
			var off := true
			for p in _emitters(_built["kiln"], true):
				off = off and not p.emitting
			_check(off, "kiln effects stop when the job ends")
			_check(_emitters(m.time_machine()).size() >= 1, "crashed time machine smoulders")
			print("SMOKE OK" if _failures.is_empty() else "SMOKE FAILED: " + "; ".join(_failures))
			quit(0 if _failures.is_empty() else 1)
			_step = 99
	return false
