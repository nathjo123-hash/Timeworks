class_name GuideBubble
extends Control
## The talking power core: a glowing orb you can tap, and a speech bubble beside it.

const ORB := 92.0
const SHOW_FOR := 9.0

var _bubble: PanelContainer
var _text: Label
var _timer := 0.0
var _pulse := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(ORB, ORB)
	_bubble = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.08, 0.12, 0.88)
	sb.border_color = Color(0.45, 0.8, 1.0, 0.9)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(16)
	sb.set_content_margin_all(16)
	_bubble.add_theme_stylebox_override("panel", sb)
	_bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bubble.position = Vector2(ORB + 14, 0)
	_bubble.visible = false
	add_child(_bubble)
	_text = Label.new()
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size.x = 640
	_text.add_theme_font_size_override("font_size", 26)
	_text.add_theme_color_override("font_color", Color(0.85, 0.95, 1.0))
	_bubble.add_child(_text)


func orb_rect() -> Rect2:
	return Rect2(global_position, Vector2(ORB, ORB))


func say(text: String) -> void:
	_text.text = text
	_bubble.visible = true
	_bubble.reset_size()
	_timer = SHOW_FOR
	_pulse = 2.0


func toggle(text: String) -> void:
	if _bubble.visible:
		_bubble.visible = false
	else:
		say(text)


## Where the speech bubble ends, so messages can go under it. 0 when nothing is being said.
func bottom() -> float:
	return position.y + _bubble.size.y if _bubble.visible else 0.0


func is_open() -> bool:
	return _bubble.visible


func _process(delta: float) -> void:
	if _timer > 0.0:
		_timer -= delta
		if _timer <= 0.0:
			_bubble.visible = false
	_pulse = maxf(0.0, _pulse - delta)
	queue_redraw()


func _draw() -> void:
	var c := Vector2(ORB, ORB) * 0.5
	var t := Time.get_ticks_msec() * 0.003
	var glow := 0.5 + 0.25 * sin(t) + 0.25 * _pulse
	draw_circle(c, ORB * 0.5, Color(0.1, 0.35, 0.55, 0.35 + 0.2 * glow))
	draw_circle(c, ORB * 0.33, Color(0.4, 0.8, 1.0, 0.75 + 0.2 * glow))
	draw_circle(c, ORB * 0.16, Color(0.95, 1.0, 1.0, 0.95))
	draw_arc(c, ORB * 0.5 - 2.0, 0.0, TAU, 40, Color(0.7, 0.92, 1.0, 0.9), 3.0, true)
