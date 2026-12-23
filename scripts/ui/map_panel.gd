class_name MapPanel
extends PanelContainer
## The world map: everywhere you've been, and what you found there. Drag to look around, tap to drop a
## pin that shows on the compass.

signal closed
signal pinned(pos: Vector3)
signal unpinned

const ZOOMS := [0.5, 1.0, 2.0, 4.0]     # metres per pixel

var map: WorldMap
var state: WorldState
var research: Research
var here := Vector3.ZERO
var facing := 0.0
var places: Array = []

var _view: Control
var _middle := Vector2.ZERO
var _zoom := 1
var _press := Vector2.ZERO
var _dragged := false
var _pressed := false
var _clear: Button


func _ready() -> void:
	add_theme_stylebox_override("panel", UiKit.panel_style())
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	add_child(box)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	box.add_child(top)
	var title := UiKit.label("Map   ·   drag to look around, tap to drop a pin", 26, Color.WHITE, 0.0)
	title.autowrap_mode = TextServer.AUTOWRAP_OFF
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	_clear = _button(top, "Clear pin", 170, func() -> void:
		unpinned.emit()
		_view.queue_redraw())
	_button(top, "−", 84, func() -> void: _set_zoom(_zoom + 1))
	_button(top, "+", 84, func() -> void: _set_zoom(_zoom - 1))
	_button(top, "Me", 100, func() -> void:
		_middle = Vector2(here.x, here.z)
		_view.queue_redraw())
	_button(top, "Close", 150, func() -> void: closed.emit())
	_view = Control.new()
	_view.custom_minimum_size = Vector2(1360, 720)
	_view.clip_contents = true
	_view.draw.connect(_draw_map)
	_view.gui_input.connect(_on_input)
	box.add_child(_view)


func _button(row: HBoxContainer, text: String, w: float, action: Callable) -> Button:
	var b := UiKit.button(text, Vector2(w, 70))
	b.pressed.connect(action)
	row.add_child(b)
	return b


func open(p: Vector3, yaw: float, list: Array) -> void:
	here = p
	facing = yaw
	places = list
	_middle = Vector2(p.x, p.z)
	_view.queue_redraw()


func _set_zoom(z: int) -> void:
	_zoom = clampi(z, 0, ZOOMS.size() - 1)
	_view.queue_redraw()


func _process(_d: float) -> void:
	if map and visible and map.update():
		_view.queue_redraw()


func to_screen(x: float, z: float) -> Vector2:
	return (Vector2(x, z) - _middle) / ZOOMS[_zoom] + _view.size * 0.5


func to_world(p: Vector2) -> Vector2:
	return (p - _view.size * 0.5) * ZOOMS[_zoom] + _middle


func _on_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			_press = e.position
			_pressed = true
			_dragged = false
		elif _pressed:
			_pressed = false
			if not _dragged:
				var w := to_world(e.position)
				pinned.emit(Vector3(w.x, 0.0, w.y))
				_view.queue_redraw()
	elif e is InputEventMouseMotion and _pressed:
		if _dragged or e.position.distance_to(_press) > 14.0:
			_dragged = true
			_middle -= e.relative * ZOOMS[_zoom]
			_view.queue_redraw()


func _draw_map() -> void:
	var v := _view
	_clear.disabled = state.pin == null
	v.draw_rect(Rect2(Vector2.ZERO, v.size), Color(0.13, 0.11, 0.09))
	var a := to_world(Vector2.ZERO)
	var b := to_world(v.size)
	var from := WorldMap.cell_of(Vector3(a.x, 0, a.y))
	var to := WorldMap.cell_of(Vector3(b.x, 0, b.y))
	var px: float = WorldMap.CELL / ZOOMS[_zoom]
	var found := []
	for z in range(from.y, to.y + 1):
		for x in range(from.x, to.x + 1):
			var c := Vector2i(x, z)
			if not state.seen.has(c):
				continue
			var at := to_screen(x * WorldMap.CELL, z * WorldMap.CELL)
			var pic := map.picture(c)
			if pic:
				v.draw_texture_rect(pic, Rect2(at, Vector2(px + 0.5, px + 0.5)), false)
			else:
				v.draw_rect(Rect2(at, Vector2(px, px)), Color(0.2, 0.17, 0.14))
			found.append_array(map.sites(c))
	var font := get_theme_default_font()
	for f in found:
		if _zoom > 2 or (research != null and WorldMap.SITE_NEEDS[f["kind"]] != "" and not research.is_done(WorldMap.SITE_NEEDS[f["kind"]])):
			continue
		var at := to_screen(f["pos"].x, f["pos"].z)
		MapMarkers.draw(v, f["kind"], at, 18.0 if _zoom < 2 else 11.0)
		if _zoom == 0:
			_name(font, at + Vector2(0, 34), WorldMap.SITE_NAME[f["kind"]])
	for p in places:
		var at := to_screen(p["pos"].x, p["pos"].z)
		MapMarkers.draw(v, p["kind"], at, 20.0)
		_name(font, at + Vector2(0, 38), MapMarkers.NAMES.get(p["kind"], ""))
	if state.pin != null:
		MapMarkers.draw(v, "pin", to_screen(state.pin[0], state.pin[1]), 18.0)
	var me := to_screen(here.x, here.z)
	var fwd := Vector2(-sin(facing), -cos(facing))
	var side := Vector2(-fwd.y, fwd.x)
	v.draw_colored_polygon(PackedVector2Array([me + fwd * 23, me - fwd * 15 + side * 16, me - fwd * 7, me - fwd * 15 - side * 16]), Color(0.05, 0.05, 0.05))
	v.draw_colored_polygon(PackedVector2Array([me + fwd * 18, me - fwd * 11 + side * 11, me - fwd * 5, me - fwd * 11 - side * 11]), Color(0.45, 0.9, 1.0))
	# A scale bar, bottom left.
	var metres: float = [50.0, 100.0, 200.0, 500.0][_zoom]
	var y := v.size.y - 24.0
	v.draw_line(Vector2(24, y), Vector2(24 + metres / ZOOMS[_zoom], y), Color.WHITE, 4.0)
	_name(font, Vector2(24 + metres / ZOOMS[_zoom] * 0.5, y - 10), "%d m" % int(metres))


func _name(font: Font, at: Vector2, text: String) -> void:
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	_view.draw_string_outline(font, at - Vector2(w * 0.5, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 6, Color(0, 0, 0, 0.85))
	_view.draw_string(font, at - Vector2(w * 0.5, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)
