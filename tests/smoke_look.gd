extends SceneTree
## Change look: a new world opens the screen, choices show on the body, Done saves them,
## and they come back after a reload.
## godot --headless --script res://tests/smoke_look.gd

const SAVE := "user://smoke_look.json"

var _main: Node
var _t := 0.0
var _step := 0
var _failures: Array[String] = []


func _initialize() -> void:
	SaveGame.delete(SAVE)
	SaveGame.save(SAVE, {"seed": 777, "time": 0.4})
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


func _process(delta: float) -> bool:
	if Time.get_ticks_msec() > 240000:
		print("SMOKE FAILED: timed out after 4 minutes")
		quit(1)
		return true
	_t += delta
	if _t < 1.0:
		return false
	var m = _main
	match _step:
		0:
			_check(m.look_panel.visible, "a new world opens Change look")
			_check(m.hud.blocked, "game controls wait while choosing")
			var before: int = m.player.get_node("Model").get_instance_id()
			m.look_panel._step("suit", 1)
			m.look_panel._step("hair_style", 3)
			m.look_panel._step("beard", 2)
			_check(m.player.look["suit"] == 1 and m.player.look["hair_style"] == 3, "choices reach the player")
			var after: int = m.player.get_node("Model").get_instance_id()
			_check(before != after, "the body was rebuilt")
			_check(m.look_panel._values["suit"].text == "Red", "the screen shows the new suit name")
			m.look_panel.closed.emit()
			_check(not m.look_panel.visible and not m.hud.blocked, "Done closes it")
			var saved := SaveGame.load(SAVE)
			_check(int(saved.get("look", {}).get("suit", -1)) == 1, "look saved")
			_main.queue_free()
			_step = 1
		1:
			_start()
			_step = 2
		2:
			_check(not m.look_panel.visible, "a loaded world doesn't ask again")
			_check(m.player.look["suit"] == 1 and m.player.look["beard"] == 2, "look loaded")
			m.hud.menu.look_requested.emit()
			_check(m.look_panel.visible, "Menu > Change look opens it")
			m.look_panel.closed.emit()
			SaveGame.delete(SAVE)
			print("SMOKE OK" if _failures.is_empty() else "SMOKE FAILED: " + "; ".join(_failures))
			quit(0 if _failures.is_empty() else 1)
			_step = 99
	return false
