class_name Toasts
extends VBoxContainer
## Short messages that fade out near the top of the screen.

const LIFE := 2.6
const MAX := 5


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	alignment = BoxContainer.ALIGNMENT_BEGIN


func show_text(text: String, colour := Color.WHITE) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 30)
	l.add_theme_color_override("font_color", colour)
	l.add_theme_constant_override("outline_size", 8)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	while get_child_count() > MAX:
		get_child(0).free()
	var tw := l.create_tween()
	tw.tween_interval(LIFE * 0.6)
	tw.tween_property(l, "modulate:a", 0.0, LIFE * 0.4)
	tw.tween_callback(l.queue_free)
