extends SceneTree
## Loads the main scene, walks forward, cycles every camera, checks the player stays on the ground.
## godot --headless --script res://tests/smoke_main.gd

var _main: Node
var _frame := 0
var _modes_seen := {}


func _initialize() -> void:
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)


func _process(_delta: float) -> bool:
	_frame += 1
	if _frame == 1:
		_main.hud.stick.press(0, _main.hud.stick.get_global_rect().get_center())
		_main.hud.stick.drag(0, _main.hud.stick.get_global_rect().get_center() + Vector2(0, -200))
	if _frame % 40 == 0:
		_main.rig.cycle_mode()
		_modes_seen[_main.rig.mode] = true
	if _frame < 160:
		return false
	var p: Player = _main.player
	var ground: float = _main.terrain.height_at(p.global_position.x, p.global_position.z)
	var ok := p.global_position.y > ground - 0.5 and p.global_position.y < ground + 3.0
	var moved := Vector2(p.global_position.x, p.global_position.z).length() > 2.0
	var all_modes := _modes_seen.size() == 3
	print("player y=%.2f ground=%.2f moved=%s modes=%d" % [p.global_position.y, ground, moved, _modes_seen.size()])
	if ok and moved and all_modes:
		print("SMOKE OK")
		quit(0)
	else:
		print("SMOKE FAILED")
		quit(1)
	return true
