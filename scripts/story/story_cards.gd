class_name StoryCards
extends Control
## An ending, told a card at a time over a slow sky drawn in code. Tap to go on; it moves on by itself too.

signal finished

const HOLD := 8.5

var _list: Array = []
var _at := -1
var _t := 0.0
var _name := ""
var _head: Label
var _text: Label
var _hint: Label
var _age := 0.0
var _going := false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	size = get_viewport().get_visible_rect().size
	_head = _line(64, Color(1.0, 0.82, 0.45), 0.34, 90)
	_text = _line(36, Color(1.0, 0.97, 0.9), 0.47, 260)
	_hint = _line(24, Color(1, 1, 1, 0.55), 0.9, 40)
	_hint.text = "Tap to go on"
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 1.0)


func _line(fs: int, c: Color, down: float, tall: float) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", c)
	l.add_theme_constant_override("outline_size", 10)
	l.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.1, 0.8))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.position = Vector2(size.x * 0.14, size.y * down)
	l.size = Vector2(size.x * 0.72, tall)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l


func play(cards: Array, title: String) -> void:
	_list = cards
	_name = title
	_next()


func _next() -> void:
	if _going:
		return
	_at += 1
	_t = 0.0
	if _at > _list.size():
		_going = true
		var tw := create_tween()
		tw.tween_property(self, "modulate:a", 0.0, 1.0)
		tw.tween_callback(func() -> void:
			finished.emit()
			queue_free())
		return
	_head.text = _list[_at][0] if _at < _list.size() else "TIMEWORKS"
	_text.text = _list[_at][1] if _at < _list.size() else "%s\n\nThank you for playing" % _name
	for l in [_head, _text]:
		l.modulate.a = 0.0
		create_tween().tween_property(l, "modulate:a", 1.0, 1.1)


func _gui_input(e: InputEvent) -> void:
	if (e is InputEventScreenTouch or e is InputEventMouseButton) and e.pressed and _t > 0.7:
		accept_event()
		_next()


func _process(delta: float) -> void:
	_t += delta
	_age += delta
	if _t > HOLD:
		_next()
	queue_redraw()


## Dusk hills under stars, with lamps coming on along the valley.
func _draw() -> void:
	var w := size.x
	var h := size.y
	for k in 24:
		var u := k / 23.0
		draw_rect(Rect2(0, h * u * 0.96, w, h / 23.0 + 1.0), Color(0.05, 0.05, 0.16).lerp(Color(0.62, 0.3, 0.3), pow(u, 2.2)))
	for k in 90:
		var p := Vector2(fposmod(sin(k * 12.9898) * 43758.5, 1.0) * w, fposmod(sin(k * 78.233) * 12345.6, 1.0) * h * 0.6)
		draw_circle(p, 1.2 + (k % 3) * 0.6, Color(1, 1, 0.92, 0.35 + 0.4 * (0.5 + 0.5 * sin(_age * 1.3 + k))))
	for layer in 3:
		var pts := PackedVector2Array([Vector2(0, h)])
		for k in 33:
			var x := k / 32.0
			pts.append(Vector2(x * w, h * (0.74 + layer * 0.08) - sin(x * (5.0 + layer * 2.0) + layer * 2.1 + _age * 0.015 * (layer + 1)) * h * 0.045))
		pts.append(Vector2(w, h))
		draw_colored_polygon(pts, Color(0.13, 0.09, 0.18).darkened(layer * 0.3))
	var lit := mini(26, int(_age * 1.6))
	for k in lit:
		var x := fposmod(k * 0.381966, 1.0)
		var p := Vector2(w * (0.06 + 0.88 * x), h * (0.88 + 0.07 * fposmod(k * 0.7236, 1.0)))
		draw_circle(p, 11.0, Color(1.0, 0.7, 0.3, 0.14))
		draw_circle(p, 3.2, Color(1.0, 0.85, 0.5))
