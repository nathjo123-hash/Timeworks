class_name TouchButton
extends Control
## Round on-screen button that works with several fingers at once.

signal pressed

@export var label := ""
var held := false


func _draw() -> void:
	var r := minf(size.x, size.y) * 0.5
	var c := size * 0.5
	draw_circle(c, r, Color(0, 0, 0, 0.55 if held else 0.38))
	draw_arc(c, r - 2.0, 0.0, TAU, 40, Color(1, 1, 1, 0.9), 4.0, true)
	var font := get_theme_default_font()
	var fs := int(clampf(r * 0.42, 14.0, 40.0))
	var w := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	draw_string(font, c + Vector2(-w * 0.5, fs * 0.35), label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)


func set_held(v: bool) -> void:
	held = v
	queue_redraw()
