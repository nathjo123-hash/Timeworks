extends SceneTree
## Loads the main scene, walks, cycles every camera, then jumps 300 m away and checks the world
## streams in under the player and old chunks unload.
## godot --headless --script res://tests/smoke_main.gd

const SAVE := "user://smoke_save.json"

var _main: Node
var _frame := 0
var _modes_seen := {}
var _failures: Array[String] = []


func _initialize() -> void:
	SaveGame.delete(SAVE)
	SaveGame.save(SAVE, {"look": {}})       # a new random world, without the Change look screen
	_main = load("res://scenes/main.tscn").instantiate()
	_main.save_path = SAVE
	root.add_child(_main)


func _check(ok: bool, msg: String) -> void:
	if not ok:
		_failures.append(msg)


func _on_ground(label: String) -> void:
	var p: Player = _main.player
	var ground: float = _main.chunks.ground_height(p.global_position.x, p.global_position.z)
	print("%s: player y=%.2f ground=%.2f chunks=%d" % [label, p.global_position.y, ground, _main.chunks.loaded_count()])
	# Above deep water the player floats or sinks towards swimming depth instead of standing on the bottom.
	var top := ground + 3.0 if ground > WorldGen.SEA_LEVEL - 1.0 else WorldGen.SEA_LEVEL + 1.0
	_check(p.global_position.y > ground - 0.6 and p.global_position.y < top, label + " not on ground or in water")


func _process(_delta: float) -> bool:
	if Time.get_ticks_msec() > 240000:
		print("SMOKE FAILED: timed out after 4 minutes")
		quit(1)
		return true
	_frame += 1
	var hud: Hud = _main.hud
	if _frame == 1:
		hud.stick.press(0, hud.stick.get_global_rect().get_center())
		hud.stick.drag(0, hud.stick.get_global_rect().get_center() + Vector2(0, -200))
	if _frame % 40 == 0 and _frame <= 120:
		_main.rig.cycle_mode()
		_modes_seen[_main.rig.mode] = true
	if _frame == 160:
		hud.stick.release_all()
		var p: Player = _main.player
		_check(Vector2(p.global_position.x, p.global_position.z).length() > 2.0, "did not move")
		_check(_modes_seen.size() == 3, "not all camera modes")
		_on_ground("start")
		p.global_position = Vector3(300, _main.gen.height(300, 40) + 1.0, 40)
	if _frame == 400:
		var c := ChunkManager.chunk_coord(_main.player.global_position)
		_check(_main.chunks.is_loaded(c), "chunk under player not loaded")
		var r: int = _main.chunks.view_radius
		_check(_main.chunks.loaded_count() <= (2 * r + 3) * (2 * r + 3), "too many chunks")
		_check(not _main.chunks.is_loaded(Vector2i(-5, 0)), "old chunks not unloaded")
		_on_ground("after 300 m")
		_main.save_game()
		var saved := SaveGame.load(SAVE)
		_check(saved.get("seed", 0) == _main.gen.world_seed, "seed not saved")
		SaveGame.delete(SAVE)
		if _failures.is_empty():
			print("SMOKE OK")
			quit(0)
		else:
			print("SMOKE FAILED: ", "; ".join(_failures))
			quit(1)
	return false
