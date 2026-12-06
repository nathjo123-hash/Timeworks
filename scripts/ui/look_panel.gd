class_name LookPanel
extends PanelContainer
## "Change look": step through skin, hair, beard, suit and glow colour with big arrow buttons.
## Every change shows straight away on the time traveller.

signal changed(look: Dictionary)
signal closed

var look: Dictionary = Look.DEFAULT.duplicate()
var _values := {}         # option key -> Label
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	add_theme_stylebox_override("panel", UiKit.panel_style())
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	add_child(box)
	box.add_child(UiKit.label("Your time traveller", 34, Color.WHITE, 560.0))
	for key in Look.ORDER:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		box.add_child(row)
		var title := UiKit.label(Look.TITLES[key], 26, Color(0.85, 0.85, 0.85), 170.0)
		title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(title)
		var left := UiKit.button("◀", Vector2(84, 72))
		left.pressed.connect(_step.bind(key, -1))
		row.add_child(left)
		var value := UiKit.label("", 26, Color(1.0, 0.85, 0.45), 190.0)
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(value)
		_values[key] = value
		var right := UiKit.button("▶", Vector2(84, 72))
		right.pressed.connect(_step.bind(key, 1))
		row.add_child(right)
	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 12)
	box.add_child(bottom)
	var random := UiKit.button("Random", Vector2(260, 76))
	random.pressed.connect(func() -> void: _apply(Look.random(_rng)))
	bottom.add_child(random)
	var done := UiKit.button("Done", Vector2(260, 76))
	done.pressed.connect(func() -> void: closed.emit())
	bottom.add_child(done)
	refresh()


func open(current: Dictionary) -> void:
	look = Look.normalize(current)
	refresh()


func refresh() -> void:
	for key in _values:
		_values[key].text = Look.value_name(look, key)


func _step(key: String, by: int) -> void:
	_apply(Look.step(look, key, by))


func _apply(l: Dictionary) -> void:
	look = Look.normalize(l)
	refresh()
	changed.emit(look)
