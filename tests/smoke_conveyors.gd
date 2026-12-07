extends SceneTree
## Stage 10b smoke run: draw a belt in build mode, then watch a container empty along a belt into another.
## godot --headless --script res://tests/smoke_conveyors.gd

const SAVE := "user://smoke_conveyors.json"

var _main: Node
var _t := 0.0
var _step := 0
var _wait := 0.0
var _failures: Array[String] = []
var _dst := {}
var _seen_crates := 0


func _initialize() -> void:
	SaveGame.delete(SAVE)
	SaveGame.save(SAVE, {"seed": 5150, "time": 0.4, "look": {}, "age": 6})
	_main = load("res://scenes/main.tscn").instantiate()
	_main.save_path = SAVE
	root.add_child(_main)


func _check(ok: bool, msg: String) -> void:
	print(("ok   " if ok else "FAIL ") + msg)
	if not ok:
		_failures.append(msg)


func _put(type: String, cell: Vector2i, dir: Vector2i) -> Dictionary:
	var m = _main
	var p := Conveyors.cell_center(cell)
	p.y = m.chunks.ground_height(p.x, p.z)
	var s: Dictionary = m.state.add_structure(type, p, Conveyors.rot_for(dir))
	if BuildPieces.is_storage(type):
		s["items"] = []
	m.structures.add(s)
	return s


func _count(type: String) -> int:
	return _main.state.structures.filter(func(s): return s["type"] == type).size()


func _process(delta: float) -> bool:
	if Time.get_ticks_msec() > 200000:
		print("SMOKE FAILED: timed out")
		quit(1)
		return true
	_t += delta
	_wait -= delta
	if _main and _main.conveyors and _main.conveyors.multimesh:
		_seen_crates = maxi(_seen_crates, _main.conveyors.multimesh.visible_instance_count)
	if _t < 1.0 or _wait > 0.0:
		return false
	var m = _main
	match _step:
		0:
			# Draw a belt with the build tools: start a few cells back, end where we aim.
			m.inventory.from_data([])
			m.inventory.add("steel_bar", 3)
			m.inventory.add("fiber", 6)
			m._toggle_build()
			m.build.choose("belt")
			var aim: Vector3 = m.build.aim_point()
			var end_cell := Conveyors.cell_of(aim)
			m.build.belt_start = end_cell - Conveyors.dir_for_yaw(m.rig.yaw) * 4
			var before := _count("belt")
			_check(m.build.confirm(), "drawing a belt works")
			var laid := _count("belt") - before
			var ghosts: int = m.state.ghosts.filter(func(g): return g["type"] == "belt").size()
			_check(laid == 3 and ghosts == 2, "3 built with what we had, 2 planned as ghosts (%d, %d)" % [laid, ghosts])
			_check(m.build.belt_start == null, "ready for the next belt")
			m._toggle_build()
			# A container empties along a belt into another, well away from the drawn one.
			var base := Conveyors.cell_of(m.player.global_position) + Vector2i(0, 6)
			var src := _put("storage_container", base, Vector2i(1, 0))
			var inv := Village.chest_inventory(src)
			inv.add("log", 8)
			src["items"] = inv.to_data()
			for x in range(1, 5):
				_put("belt", base + Vector2i(x, 0), Vector2i(1, 0))
			_dst = _put("storage_container", base + Vector2i(5, 0), Vector2i(1, 0))
			_wait = 9.0
			_step = 1
		1:
			_check(Village.chest_inventory(_dst).count("log") == 8, "all the logs rode across (%d)" % Village.chest_inventory(_dst).count("log"))
			_check(_seen_crates > 0, "crates were drawn on the belt (%d at once)" % _seen_crates)
			SaveGame.delete(SAVE)
			print("SMOKE OK" if _failures.is_empty() else "SMOKE FAILED: " + "; ".join(_failures))
			quit(0 if _failures.is_empty() else 1)
			_step = 99
	return false
