class_name ChestPanel
extends PanelContainer
## Move items between your bag and a chest. Tap a stack to move all of it across.

signal closed

var bag: Inventory
var chest: Inventory

var _bag_grid: GridContainer
var _chest_grid: GridContainer


func _ready() -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.07, 0.06, 0.94)
	style.set_corner_radius_all(18)
	style.set_content_margin_all(22)
	add_theme_stylebox_override("panel", style)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	add_child(box)
	var top := HBoxContainer.new()
	box.add_child(top)
	var title := Label.new()
	title.text = "Tap a stack to move it across"
	title.add_theme_font_size_override("font_size", 26)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	var close := Button.new()
	close.text = "Close"
	close.custom_minimum_size = Vector2(160, 70)
	close.add_theme_font_size_override("font_size", 28)
	close.pressed.connect(func() -> void: closed.emit())
	top.add_child(close)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 30)
	box.add_child(row)
	_bag_grid = _side(row, "Bag")
	_chest_grid = _side(row, "Chest")


func open(bag_inv: Inventory, chest_inv: Inventory) -> void:
	if bag and bag.changed.is_connected(refresh):
		bag.changed.disconnect(refresh)
	bag = bag_inv
	chest = chest_inv
	bag.changed.connect(refresh)
	refresh()


func refresh() -> void:
	if bag == null or chest == null:
		return
	_fill(_bag_grid, bag, chest)
	_fill(_chest_grid, chest, bag)


func _side(row: HBoxContainer, name: String) -> GridContainer:
	var col := VBoxContainer.new()
	row.add_child(col)
	var l := Label.new()
	l.text = name
	l.add_theme_font_size_override("font_size", 30)
	col.add_child(l)
	var g := GridContainer.new()
	g.columns = 4
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 8)
	col.add_child(g)
	return g


func _fill(grid: GridContainer, from: Inventory, to: Inventory) -> void:
	for c in grid.get_children():
		c.queue_free()
	for i in Inventory.SIZE:
		var s = from.slots[i]
		var b := Button.new()
		b.custom_minimum_size = Vector2(128, 74)
		b.add_theme_font_size_override("font_size", 18)
		if s == null:
			b.disabled = true
		else:
			b.text = "%s\n%d" % [ItemDB.item_name(s["id"]), s["count"]]
			var sb := StyleBoxFlat.new()
			sb.bg_color = ItemDB.colour(s["id"]).darkened(0.45)
			sb.set_corner_radius_all(8)
			b.add_theme_stylebox_override("normal", sb)
			b.pressed.connect(_move.bind(from, to, i))
		grid.add_child(b)


func _move(from: Inventory, to: Inventory, slot: int) -> void:
	var s = from.slots[slot]
	if s == null:
		return
	var left := to.add(s["id"], s["count"])
	from.remove_at(slot, s["count"] - left)
	refresh()
