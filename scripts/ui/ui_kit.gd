class_name UiKit
extends RefCounted
## Shared look for the big touch panels.


## The look every button, bar and scroll bar shares unless a panel says otherwise.
static func theme() -> Theme:
	var t := Theme.new()
	for st in [["normal", Color(0.27, 0.22, 0.17), Color(0.5, 0.41, 0.29)], ["hover", Color(0.31, 0.26, 0.2), Color(0.6, 0.49, 0.34)],
			["pressed", Color(0.62, 0.43, 0.16), Color(0.95, 0.74, 0.36)], ["disabled", Color(0.16, 0.14, 0.12, 0.8), Color(0.26, 0.23, 0.2, 0.8)]]:
		var b := StyleBoxFlat.new()
		b.bg_color = st[1]
		b.border_color = st[2]
		b.set_border_width_all(2)
		b.border_width_bottom = 4 if st[0] != "pressed" else 2
		b.set_corner_radius_all(12)
		b.set_content_margin_all(10)
		t.set_stylebox(st[0], "Button", b)
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "Button", Color(0.97, 0.93, 0.85))
	t.set_color("font_pressed_color", "Button", Color.WHITE)
	t.set_color("font_disabled_color", "Button", Color(0.6, 0.56, 0.5))
	for part in [["background", Color(0.25, 0.23, 0.2)], ["fill", Color(0.35, 0.75, 0.4)]]:
		var p := StyleBoxFlat.new()
		p.bg_color = part[1]
		p.set_corner_radius_all(8)
		t.set_stylebox(part[0], "ProgressBar", p)
	return t


static func panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.11, 0.09, 0.075, 0.95)
	style.border_color = Color(0.46, 0.37, 0.25)
	style.set_border_width_all(3)
	style.set_corner_radius_all(18)
	style.shadow_color = Color(0, 0, 0, 0.35)
	style.shadow_size = 14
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


## A button that offers something for watching an ad. It says so, and rests when there are none left.
static func ad_button(text: String, action: Callable) -> Button:
	var why := Ads.why_not()
	var b := button("%s\n%s" % [text, "Watch an ad" if why == "" else why], Vector2(300, 92))
	b.add_theme_font_size_override("font_size", 22)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.disabled = why != ""
	b.pressed.connect(action)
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
