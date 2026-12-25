extends SceneTree
## A brand new world opens with the crash, then asks what you look like, then plays. A tap skips it.

const SAVE := "user://smoke_opening.json"
var m
var bad := 0
var f := 0
var stage := 0


func _initialize() -> void:
	SaveGame.delete(SAVE)
	_start()


func _start() -> void:
	m = load("res://scenes/main.tscn").instantiate()
	m.save_path = SAVE
	m.show_opening = true
	root.add_child(m)


func _check(ok: bool, what: String) -> void:
	if not ok:
		bad += 1
		print("FAIL ", what)


func _film():
	var l: Array = m.get_children().filter(func(c) -> bool: return c is Opening and not c.is_queued_for_deletion())
	return l[0] if not l.is_empty() else null


func _process(_d: float) -> bool:
	f += 1
	if f < 12:
		return false
	match stage:
		0:
			_check(_film() != null and not m.hud.visible and m.hud.blocked, "the crash plays first")
			_film()._t = 11.0
			stage = 1
			f = -60
		1:
			_check(_film() == null, "and ends by itself")
			_check(m.hud.visible and m.look_panel.visible and m.rig.camera.current, "then you choose your look")
			m.look_panel.closed.emit()
			_check(not m.hud.blocked and m.player.visible, "and off you go")
			m.save_game()
			m.queue_free()
			stage = 2
			f = 0
		2:
			_start()
			stage = 3
			f = 0
		3:
			_check(_film() == null, "only the first time")
			m.queue_free()
			SaveGame.delete(SAVE)
			stage = 4
			f = 0
		4:
			_start()
			stage = 5
			f = 0
		5:
			var e := InputEventScreenTouch.new()
			e.pressed = true
			_film()._t = 1.0
			_film()._tap(e)
			_check(_film() == null and m.look_panel.visible, "a tap skips it")
			SaveGame.delete(SAVE)
			print("SMOKE OK" if bad == 0 else "SMOKE FAILED")
			m.queue_free()
			quit(bad)
			return true
	return false
