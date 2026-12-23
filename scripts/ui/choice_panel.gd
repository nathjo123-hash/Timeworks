class_name ChoicePanel
extends PanelContainer
## A short list to pick from: which seeds, which ride, what to build on the Moon.

signal closed
signal picked(id: String)

var _header: Label
var _content: VBoxContainer


func _ready() -> void:
	visible = false
	var parts := UiKit.frame(self, func() -> void: closed.emit())
	_header = parts[1]
	_content = parts[2]


## list holds {id, name, text, button?, off?}.
func show_choices(title: String, list: Array) -> void:
	for c in _content.get_children():
		_content.remove_child(c)
		c.queue_free()
	_header.text = title
	for o in list:
		var panel := PanelContainer.new()
		panel.add_theme_stylebox_override("panel", UiKit.row_style())
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 16)
		panel.add_child(row)
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info)
		info.add_child(UiKit.label(o["name"], 28, Color.WHITE))
		if o.get("text", "") != "":
			info.add_child(UiKit.label(o["text"], 22, Color(0.85, 0.85, 0.85)))
		if not o.get("plain", false):
			var b := UiKit.button(o.get("button", "Pick"), Vector2(170, 80))
			b.disabled = o.get("off", false)
			var id: String = o["id"]
			b.pressed.connect(func() -> void: picked.emit(id))
			row.add_child(b)
		_content.add_child(panel)
