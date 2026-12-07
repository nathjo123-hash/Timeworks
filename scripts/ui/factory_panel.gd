class_name FactoryPanel
extends PanelContainer
## The screen for a miner, smelter, constructor or assembler: what it is doing, what stops it,
## pick what it makes, and take what it has made into your bag.

signal closed
signal pick(recipe: String)
signal take

var machine: Dictionary
var inventory: Inventory

var _header: Label
var _content: VBoxContainer
var _tick := 0.0


func _ready() -> void:
	var parts := UiKit.frame(self, func() -> void: closed.emit())
	_header = parts[1]
	_content = parts[2]


func _process(delta: float) -> void:
	if not visible:
		return
	_tick += delta
	if _tick >= 1.0:
		_tick = 0.0
		refresh()


func refresh() -> void:
	for c in _content.get_children():
		c.queue_free()
	var type: String = machine.get("type", "")
	_header.text = BuildPieces.PIECES.get(type, {}).get("name", "Machine")
	var why := Factory.problem(machine)
	var power := float(machine.get("power", 0.0))
	var power_name := "electric power, full speed" if power >= Factory.ELECTRIC else ("steam power" if power > 0.0 else "no power")
	if why == "":
		_content.add_child(UiKit.label("Working on %s" % power_name, 28, Color(0.6, 1.0, 0.6)))
	else:
		_content.add_child(UiKit.label(why, 28, Color(1.0, 0.7, 0.5)))
	if type == "miner":
		var ore := str(machine.get("ore", ""))
		if ore != "":
			_content.add_child(UiKit.label("Digs %s: one every %d s on steam, twice as fast on electricity." % [
				ItemDB.item_name(ore).to_lower(), int(Factory.MINE_TIME)], 24, Color(0.85, 0.85, 0.85)))
	var held := Factory.held(machine)
	if not held.is_empty():
		_content.add_child(UiKit.label("Holding: " + _list(held), 24, Color(0.85, 0.85, 0.85)))
	var made := Factory.made(machine)
	if not made.is_empty():
		var row := HBoxContainer.new()
		row.add_child(UiKit.label("Made, waiting to go out: " + _list(made), 26, Color(1.0, 0.85, 0.4), 700.0))
		var b := UiKit.button("Take", Vector2(200, 80))
		b.pressed.connect(func() -> void:
			take.emit()
			refresh())
		row.add_child(b)
		_content.add_child(row)
	_content.add_child(UiKit.label("Finished things leave by the front (the white arrow on top). Belts and containers feed it from the other sides.",
		22, Color(0.75, 0.75, 0.75)))
	for id in Factory.recipes_for(type):
		_content.add_child(_row(id))


func _list(d: Dictionary) -> String:
	var parts := []
	for id in d:
		parts.append("%d %s" % [int(d[id]), ItemDB.item_name(id)])
	return ", ".join(parts)


func _row(id: String) -> Control:
	var r := Factory.recipe(id)
	var chosen := str(machine.get("recipe", "")) == id
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiKit.row_style(chosen))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	panel.add_child(row)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(info)
	info.add_child(UiKit.label(Factory.text(r), 28, Color.WHITE))
	info.add_child(UiKit.label("From %s  ·  %d s on steam, %d s on electricity" % [Factory.text(r, "in"), int(r["time"]),
		int(ceilf(float(r["time"]) / Factory.ELECTRIC))], 22, Color(0.85, 0.85, 0.85)))
	if chosen:
		info.add_child(UiKit.label("Making this", 22, Color(1.0, 0.85, 0.4)))
	else:
		var b := UiKit.button("Make this", Vector2(200, 80))
		b.pressed.connect(func() -> void:
			pick.emit(id)
			refresh())
		row.add_child(b)
	return panel
