class_name TouchStick
extends Control
## On-screen thumbstick. Tracks one finger by its touch index.

signal changed(vector: Vector2)

@export var radius := 110.0
@export var dead_zone := 12.0

var output := Vector2.ZERO
var touch_index := -1
var _centre := Vector2.ZERO
var _knob := Vector2.ZERO


static func compute_vector(offset: Vector2, radius: float, dead_zone: float) -> Vector2:
	var length := offset.length()
	if length <= dead_zone or radius <= dead_zone:
		return Vector2.ZERO
	var strength := clampf((length - dead_zone) / (radius - dead_zone), 0.0, 1.0)
	return offset / length * strength


## Claims the touch if it lands inside this control and no finger is held. Positions are global.
func press(index: int, pos: Vector2) -> bool:
	if touch_index != -1 or not get_global_rect().has_point(pos):
		return false
	touch_index = index
	_centre = pos
	_set_knob(pos)
	return true


func drag(index: int, pos: Vector2) -> void:
	if index == touch_index:
		_set_knob(pos)


func release(index: int) -> void:
	if index == touch_index:
		release_all()


func release_all() -> void:
	touch_index = -1
	_knob = Vector2.ZERO
	_update(Vector2.ZERO)


func _set_knob(pos: Vector2) -> void:
	var offset := pos - _centre
	_knob = offset.limit_length(radius)
	_update(compute_vector(offset, radius, dead_zone))


func _update(v: Vector2) -> void:
	if v != output:
		output = v
		changed.emit(v)
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		radius = minf(size.x, size.y) * 0.36
		dead_zone = radius * 0.1
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		release_all()


func _draw() -> void:
	var c := (_centre - global_position) if touch_index != -1 else size * 0.5
	draw_circle(c, radius, Color(1, 1, 1, 0.12))
	draw_arc(c, radius, 0.0, TAU, 48, Color(1, 1, 1, 0.35), 3.0, true)
	draw_circle(c + _knob, radius * 0.42, Color(1, 1, 1, 0.45))
