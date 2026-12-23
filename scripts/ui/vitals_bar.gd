class_name VitalsBar
extends Control
## Health and food bars in the top-left corner.

const W := 300.0
const H := 24.0

var vitals: Vitals
## Your power (shown once the tribe knows of any): {value, most} or empty.
var power := {}
var _box := StyleBoxFlat.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.set_corner_radius_all(8)
	size = Vector2(W + 90, H * 3 + 24)


func _process(_d: float) -> void:
	queue_redraw()


func _draw() -> void:
	if vitals == null:
		return
	_bar(0.0, vitals.health / Vitals.MAX, Color(0.85, 0.2, 0.2), "Health")
	if vitals.rested > 0.0:   # well rested: you heal faster
		draw_string(get_theme_default_font(), Vector2(80 + W + 10, H - 5), "Rested", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.65, 1.0, 0.75))
	_bar(H + 10, vitals.food / Vitals.MAX, Color(0.95, 0.6, 0.15), "Food")
	if not power.is_empty():
		_bar((H + 10) * 2.0, power["value"] / power["most"], Color(0.6, 0.42, 1.0), "Power")


func _bar(y: float, f: float, c: Color, text: String) -> void:
	var font := get_theme_default_font()
	draw_string(font, Vector2(0, y + H - 4), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color.WHITE)
	var r := Rect2(80, y, W, H)
	_box.bg_color = Color(0.1, 0.08, 0.07, 0.75)
	if f < 0.25 and text != "Power":   # nearly empty: the frame pulses
		_box.bg_color = Color(0.1, 0.08, 0.07).lerp(Color(1.0, 0.3, 0.2), 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.007))
	draw_style_box(_box, r.grow(3))
	var full := Rect2(r.position, Vector2(W * clampf(f, 0.0, 1.0), H))
	if full.size.x > 4.0:
		_box.bg_color = c
		draw_style_box(_box, full)
		draw_rect(Rect2(full.position + Vector2(6, 3), Vector2(maxf(full.size.x - 12, 0.0), 5)), Color(1, 1, 1, 0.25))
