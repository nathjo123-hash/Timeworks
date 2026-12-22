class_name ChestPanel
extends PanelContainer
## Move items between your bag and a chest. Tap a stack to move all of it across.

signal closed

var bag: Inventory
var chest: Inventory

var _bag_grid: GridContainer
var _chest_grid: GridContainer


func _ready() -> void:
	add_theme_stylebox_override("panel", UiKit.panel_style())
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
	top.add_theme_constant_override("separation", 10)
	for t in [["Add to stacks", _add_to_stacks], ["Put all in", _put_all_in], ["Take all", _take_all]]:
		var q := UiKit.button(t[0], Vector2(190, 70))
		q.pressed.connect(t[1])
		top.add_child(q)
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
			var sb := StyleBoxFlat.new()
			sb.bg_color = ItemIcons.SLOT_BG
			sb.set_corner_radius_all(8)
			b.add_theme_stylebox_override("normal", sb)
			ItemIcons.fill_slot(b, s["id"], s["count"], 15)
			b.pressed.connect(_move.bind(from, to, i))
		grid.add_child(b)


## Puts away anything the chest already holds some of.
func _add_to_stacks() -> void:
	for i in Inventory.SIZE:
		if bag.slots[i] != null and chest.count(bag.slots[i]["id"]) > 0:
			_send(bag, chest, i)
	refresh()


## Everything except your hotbar and the gear you use from the bag.
func _put_all_in() -> void:
	for i in range(Inventory.HOTBAR, Inventory.SIZE):
		if bag.slots[i] != null and not is_gear(bag.slots[i]["id"]):
			_send(bag, chest, i)
	refresh()


func _take_all() -> void:
	for i in Inventory.SIZE:
		if chest.slots[i] != null:
			_send(chest, bag, i)
	refresh()


## Tools, weapons, armour and ammo work from the bag, so "Put all in" leaves them there.
static func is_gear(id: String) -> bool:
	var item := ItemDB.get_item(id)
	for k in ["tool", "weapon", "ranged", "armour"]:
		if item.has(k):
			return true
	for other in ItemDB.ITEMS:
		if ItemDB.ITEMS[other].get("ranged", {}).get("ammo", "") == id:
			return true
	return false


func _send(from: Inventory, to: Inventory, slot: int) -> void:
	var s = from.slots[slot]
	var left := to.add(s["id"], s["count"])
	if left < int(s["count"]):
		from.remove_at(slot, s["count"] - left)


func _move(from: Inventory, to: Inventory, slot: int) -> void:
	var s = from.slots[slot]
	if s == null:
		return
	var left := to.add(s["id"], s["count"])
	from.remove_at(slot, s["count"] - left)
	refresh()
