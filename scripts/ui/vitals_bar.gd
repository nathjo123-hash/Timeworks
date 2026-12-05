class_name VitalsBar
extends Control
## Health and food bars in the top-left corner.

const W := 300.0
const H := 24.0

var vitals: Vitals


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(W + 90, H * 2 + 12)


func _process(_d: float) -> void:
	queue_redraw()


func _draw() -> void:
	if vitals == null:
		return
	_bar(0.0, vitals.health / Vitals.MAX, Color(0.85, 0.2, 0.2), "Health")
	_bar(H + 10, vitals.food / Vitals.MAX, Color(0.95, 0.6, 0.15), "Food")


func _bar(y: float, f: float, c: Color, text: String) -> void:
	var font := get_theme_default_font()
	draw_string(font, Vector2(0, y + H - 4), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color.WHITE)
	var r := Rect2(80, y, W, H)
	draw_rect(r, Color(0, 0, 0, 0.5))
	draw_rect(Rect2(r.position, Vector2(W * clampf(f, 0.0, 1.0), H)), c)
	draw_rect(r, Color(1, 1, 1, 0.7), false, 2.0)
