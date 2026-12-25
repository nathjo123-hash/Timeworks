class_name MenuPanel
extends PanelContainer
## The menu, in two columns: settings on the left, the game itself on the right. The world waits while it's open.

signal view_changed(quality: String)
signal volume_changed(level: String)
## One of Settings.CHOICES was picked.
signal choice_changed(id: String, value: String)
signal save_requested
signal new_world_requested
signal look_requested
signal edit_requested
signal closed
signal journal_requested
signal photo_requested
## The player wants to change their ad privacy choice.
signal choices_requested

const ROWS := [["music", "Music"], ["fps", "Frames a second"], ["look_speed", "Look speed"], ["vibrate", "Vibration"], ["raids", "Raids on the village"], ["fishing", "Fishing"], ["show_fps", "Show the frame counter"]]

var _view_buttons := {}
var _volume_buttons := {}
var _status: Label
var _confirm_new := false
var _new_button: Button
var _choices: Button

const PRIVACY := "https://github.com/nathjo123-hash/Timeworks/blob/main/docs/playstore/PRIVACY.md"


func _ready() -> void:
	add_theme_stylebox_override("panel", UiKit.panel_style())
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 44)
	add_child(cols)
	var left := _column(cols, 760)
	var right := _column(cols, 420)
	left.add_child(_label("Settings", 38))
	_view_buttons = _row(left, "Graphics", ["low", "medium", "high"], Settings.view_quality(), _on_view)
	_volume_buttons = _row(left, "Sound", Settings.AUDIO_LEVELS, Settings.audio_level(), _on_volume)
	for r in ROWS:
		var id: String = r[0]
		_row(left, r[1], Settings.CHOICES[id]["options"], Settings.choice(id), func(v: String) -> void: choice_changed.emit(id, v))
	right.add_child(_label("Game", 38))
	var pair := HBoxContainer.new()
	pair.add_theme_constant_override("separation", 12)
	right.add_child(pair)
	for q in [["Journal", func() -> void: journal_requested.emit()], ["Photo", func() -> void: photo_requested.emit()]]:
		var b := _button(q[0])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(q[1])
		pair.add_child(b)
	_action(right, "Change look", func() -> void: look_requested.emit())
	_action(right, "Move the buttons", func() -> void: edit_requested.emit())
	_action(right, "Save now", func() -> void: save_requested.emit())
	_new_button = _action(right, "New world", _on_new)
	_action(right, "Privacy policy", func() -> void: OS.shell_open(PRIVACY))
	_choices = _action(right, "Ad choices", func() -> void: choices_requested.emit())
	_choices.visible = false
	_status = _label("", 26)
	_status.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(_status)
	var close := _action(right, "Back to the game", func() -> void: closed.emit())
	close.custom_minimum_size.y = 100


func _column(cols: HBoxContainer, width: float) -> VBoxContainer:
	var c := VBoxContainer.new()
	c.custom_minimum_size.x = width
	c.add_theme_constant_override("separation", 12)
	cols.add_child(c)
	return c


## A setting's name with its choices beside it. Returns {choice: button}.
func _row(box: VBoxContainer, title: String, options: Array, now: String, picked: Callable) -> Dictionary:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	box.add_child(row)
	var l := _label(title, 26)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(l)
	var out := {}
	for o in options:
		var b := _button(str(o).capitalize())
		b.custom_minimum_size = Vector2(112 if options.size() > 3 else 140, 78)
		b.add_theme_font_size_override("font_size", 25)
		b.toggle_mode = true
		b.pressed.connect(func() -> void:
			_show(out, o)
			picked.call(o))
		row.add_child(b)
		out[o] = b
	_show(out, now)
	return out


func _action(box: VBoxContainer, text: String, action: Callable) -> Button:
	var b := _button(text)
	b.pressed.connect(action)
	box.add_child(b)
	return b


static func _show(buttons: Dictionary, now: String) -> void:
	for k in buttons:
		buttons[k].button_pressed = k == now


func show_quality(q: String) -> void:
	_show(_view_buttons, q)


func show_volume(q: String) -> void:
	_show(_volume_buttons, q)


## Shown only where the law gives the player a choice to change.
func offer_choices(on: bool) -> void:
	_choices.visible = on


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
		_new_button.text = "Tap again: this deletes\nyour world for good"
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
	b.add_theme_font_size_override("font_size", 28)
	return b
