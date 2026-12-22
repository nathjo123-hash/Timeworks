class_name TouchButton
extends Control
## Round on-screen button that works with several fingers at once.

signal pressed

@export var label := ""
var held := false
var enabled := true


func _draw() -> void:
	var r := minf(size.x, size.y) * 0.5
	var c := size * 0.5
	var a := 1.0 if enabled else 0.45
	draw_circle(c, r, Color(0.13, 0.11, 0.09, (0.8 if held else 0.55) * a), true, -1.0, true)
	draw_arc(c, r - 3.0, 0.0, TAU, 48, Color(0.93, 0.76, 0.45, 0.95 * a) if held else Color(0.9, 0.82, 0.68, 0.75 * a), 4.0, true)
	draw_arc(c, r - 9.0, PI * 1.15, PI * 1.85, 24, Color(1, 1, 1, 0.16 * a), 5.0, true)
	var font := get_theme_default_font()
	var fs := int(clampf(r * 0.42, 14.0, 40.0))
	var w := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	draw_string(font, c + Vector2(-w * 0.5, fs * 0.35), label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 1, 1, a))


func set_label(text: String, is_enabled: bool) -> void:
	if text != label or is_enabled != enabled:
		label = text
		enabled = is_enabled
		queue_redraw()


func set_held(v: bool) -> void:
	held = v
	queue_redraw()
