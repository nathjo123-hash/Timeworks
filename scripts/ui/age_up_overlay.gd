class_name AgeUpOverlay
extends Control
## The age-up moment: a white flash, then the new age's name across the screen.

var _flash: ColorRect
var _band: ColorRect
var _title: Label
var _sub: Label


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_band = ColorRect.new()
	_band.color = Color(0.05, 0.03, 0.02, 0.8)
	_band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_band)
	_title = Label.new()
	_title.add_theme_font_size_override("font_size", 110)
	_title.add_theme_color_override("font_color", Color(1.0, 0.78, 0.35))
	_title.add_theme_constant_override("outline_size", 14)
	_title.add_theme_color_override("font_outline_color", Color(0.25, 0.1, 0.0))
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_title)
	_sub = Label.new()
	_sub.add_theme_font_size_override("font_size", 34)
	_sub.add_theme_color_override("font_color", Color(1.0, 0.95, 0.85))
	_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_sub)
	_flash = ColorRect.new()
	_flash.color = Color(1, 1, 1, 0)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_flash)


func play(title: String, subtitle: String) -> void:
	var screen := get_viewport().get_visible_rect().size
	size = screen
	_flash.size = screen
	_band.size = Vector2(screen.x, 300)
	_band.position = Vector2(0, screen.y * 0.5 - 170)
	_title.size = Vector2(screen.x, 140)
	_title.position = Vector2(0, screen.y * 0.5 - 150)
	_sub.size = Vector2(screen.x * 0.8, 100)
	_sub.position = Vector2(screen.x * 0.1, screen.y * 0.5 + 0)
	_title.text = title.to_upper()
	_sub.text = subtitle
	visible = true
	modulate = Color.WHITE
	_flash.color.a = 1.0
	for c in [_band, _title, _sub]:
		c.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(_flash, "color:a", 0.0, 1.2)
	tw.parallel().tween_property(_band, "modulate:a", 1.0, 0.8)
	tw.parallel().tween_property(_title, "modulate:a", 1.0, 1.0)
	tw.tween_property(_sub, "modulate:a", 1.0, 0.8)
	tw.tween_interval(4.5)
	tw.tween_property(self, "modulate:a", 0.0, 1.2)
	tw.tween_callback(func() -> void: visible = false)
