class_name UiKit
extends RefCounted
## Shared look for the big touch panels.


static func panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.07, 0.06, 0.94)
	style.set_corner_radius_all(18)
	style.set_content_margin_all(22)
	return style


static func row_style(highlight := false) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1.0, 0.75, 0.3, 0.14) if highlight else Color(1, 1, 1, 0.06)
	sb.set_corner_radius_all(10)
	sb.set_content_margin_all(12)
	return sb


static func label(text: String, fs: int, c: Color, min_width := 820.0) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", c)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = min_width
	return l


static func button(text: String, min_size: Vector2) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.add_theme_font_size_override("font_size", 26)
	return b


## Header row with a title and a Close button; returns [box, header label, content box].
static func frame(owner: PanelContainer, on_close: Callable, scroll_size := Vector2(1180, 600)) -> Array:
	owner.add_theme_stylebox_override("panel", panel_style())
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	owner.add_child(box)
	var top := HBoxContainer.new()
	box.add_child(top)
	var header := label("", 30, Color.WHITE, 0.0)
	header.autowrap_mode = TextServer.AUTOWRAP_OFF
	header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(header)
	var close := button("Close", Vector2(160, 70))
	close.pressed.connect(on_close)
	top.add_child(close)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = scroll_size
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 14)
	scroll.add_child(content)
	return [box, header, content]
