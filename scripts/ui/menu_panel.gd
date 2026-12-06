class_name MenuPanel
extends PanelContainer
## Pause-style menu: view distance, save, new world.

signal view_changed(quality: String)
signal volume_changed(level: String)
signal save_requested
signal new_world_requested
signal look_requested
signal closed

var _view_buttons := {}
var _volume_buttons := {}
var _status: Label
var _confirm_new := false
var _new_button: Button


func _ready() -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.07, 0.06, 0.92)
	style.set_corner_radius_all(18)
	style.set_content_margin_all(28)
	add_theme_stylebox_override("panel", style)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	add_child(box)
	box.add_child(_label("Menu", 44))
	box.add_child(_label("View distance", 30))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	for q in ["low", "medium", "high"]:
		var b := _button(q.capitalize())
		b.toggle_mode = true
		b.pressed.connect(_on_view.bind(q))
		row.add_child(b)
		_view_buttons[q] = b
	box.add_child(_label("Sound", 30))
	var vrow := HBoxContainer.new()
	vrow.add_theme_constant_override("separation", 12)
	box.add_child(vrow)
	for q in Settings.AUDIO_LEVELS:
		var vb := _button(q.capitalize())
		vb.custom_minimum_size = Vector2(150, 84)
		vb.toggle_mode = true
		vb.pressed.connect(_on_volume.bind(q))
		vrow.add_child(vb)
		_volume_buttons[q] = vb
	show_volume(Settings.audio_level())
	var look := _button("Change look")
	look.pressed.connect(func() -> void: look_requested.emit())
	box.add_child(look)
	var save := _button("Save now")
	save.pressed.connect(func() -> void: save_requested.emit())
	box.add_child(save)
	_new_button = _button("New world")
	_new_button.pressed.connect(_on_new)
	box.add_child(_new_button)
	var close := _button("Close")
	close.pressed.connect(func() -> void: closed.emit())
	box.add_child(close)
	_status = _label("", 26)
	box.add_child(_status)
	show_quality(Settings.view_quality())


func show_quality(q: String) -> void:
	for k in _view_buttons:
		_view_buttons[k].button_pressed = k == q


func show_volume(q: String) -> void:
	for k in _volume_buttons:
		_volume_buttons[k].button_pressed = k == q


func set_status(text: String) -> void:
	_status.text = text


func reset() -> void:
	_confirm_new = false
	_new_button.text = "New world"
	_status.text = ""


func _on_view(q: String) -> void:
	show_quality(q)
	view_changed.emit(q)


func _on_volume(q: String) -> void:
	show_volume(q)
	volume_changed.emit(q)


func _on_new() -> void:
	if not _confirm_new:
		_confirm_new = true
		_new_button.text = "Tap again: this deletes your world"
		return
	new_world_requested.emit()


func _label(text: String, fs: int) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", fs)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


func _button(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(200, 84)
	b.add_theme_font_size_override("font_size", 30)
	return b
