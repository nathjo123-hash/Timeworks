class_name LookPad
extends Control
## Drag area on the right side of the screen for looking and aiming. Tracks one finger.

signal looked(delta: Vector2)

var touch_index := -1
var _last := Vector2.ZERO


func press(index: int, pos: Vector2) -> bool:
	if touch_index != -1 or not get_global_rect().has_point(pos):
		return false
	touch_index = index
	_last = pos
	return true


func drag(index: int, pos: Vector2) -> void:
	if index != touch_index:
		return
	looked.emit(pos - _last)
	_last = pos


func release(index: int) -> void:
	if index == touch_index:
		touch_index = -1


func release_all() -> void:
	touch_index = -1
