extends SceneTree
## Things that move must look the way they go: the arrows on belts, and creatures on the hunt.
## godot --headless --script res://tests/smoke_facing.gd

const SAVE := "user://smoke_facing.json"

var _main: Node
var _t := 0.0
var _foes: Array = []
var _last: Array = []
var _worst: Array = []
var _far: Array = []
var _hunt := 0.0
var _failures: Array[String] = []


func _initialize() -> void:
	SaveGame.delete(SAVE)
	SaveGame.save(SAVE, {"seed": 515, "time": 0.4, "look": {}, "age": 6})
	_main = load("res://scenes/main.tscn").instantiate()
	_main.save_path = SAVE
	root.add_child(_main)


func _check(ok: bool, msg: String) -> void:
	print(("ok   " if ok else "FAIL ") + msg)
	if not ok:
		_failures.append(msg)


## Every slanted bar on a belt must lean back from a point at the front (local -z).
func _arrows() -> void:
	var belt: Node3D = _main.structures._assemble({"type": "belt", "pos": [0, 0, 0], "rot": 0.0})
	var bars := 0
	var right := 0
	for n in belt.find_children("*", "MeshInstance3D", true, false):
		if absf(n.rotation.y) < 0.1 or absf(n.rotation.y) > 1.4:
			continue
		bars += 1
		var a: Vector3 = n.transform * Vector3(0.22, 0, 0)
		var b: Vector3 = n.transform * Vector3(-0.22, 0, 0)
		var inner := a if absf(a.x) < absf(b.x) else b
		var outer := b if inner == a else a
		if inner.z < outer.z:
			right += 1
	_check(bars == 4 and right == 4, "belt arrows point the way it runs (%d of %d)" % [right, bars])
	belt.free()


func _process(delta: float) -> bool:
	if Time.get_ticks_msec() > 200000:
		print("SMOKE FAILED: timed out")
		quit(1)
		return true
	_t += delta
	if _t < 1.5:
		return false
	var m = _main
	if _foes.is_empty():
		_arrows()
		var i := 0
		for t in ["spider", "rogue_machine", "mammoth"]:
			var a := i * TAU / 3.0
			var c = m.creatures.spawn(t, m.player.global_position + Vector3(sin(a) * 10.0, 0, cos(a) * 10.0))
			c.angry = true
			_foes.append(c)
			_last.append(c.position)
			_worst.append(0.0)
			_far.append(0.0)
			i += 1
		return false
	_hunt += delta
	m.vitals.health = 100.0
	# The player runs rings round them, the hardest thing to keep facing.
	m.player.global_position += Vector3(cos(_hunt), 0, sin(_hunt)) * 4.0 * delta
	for i in _foes.size():
		var c = _foes[i]
		var d: Vector3 = c.position - _last[i]
		d.y = 0.0
		_last[i] = c.position
		if d.length() > 0.01:
			_far[i] += d.length()
			_worst[i] = maxf(_worst[i], absf(angle_difference(c._model.rotation.y, atan2(-d.x, -d.z))))
	if _hunt < 6.0:
		return false
	for i in _foes.size():
		_check(_far[i] > 1.0 and _worst[i] < 0.35, "%s walks the way it faces (%.1f m, worst %d degrees off)" % [_foes[i].type, _far[i], int(rad_to_deg(_worst[i]))])
	print("SMOKE OK" if _failures.is_empty() else "SMOKE FAILED: %s" % ", ".join(_failures))
	quit(0 if _failures.is_empty() else 1)
	return true
