class_name WorkPanel
extends PanelContainer
## The screen for a kiln, furnace or anvil: pick what to make, watch it work, collect the result.

signal closed
signal start(recipe: String)
signal collect
## Double speed for every workshop by watching an ad (only offered when there are ads).
signal rush_ad

var machine: Dictionary
var inventory: Inventory
var skills: Skills
var rush := Callable()   # () -> seconds of double speed left

var _header: Label
var _content: VBoxContainer
var _tick := 0.0


func _ready() -> void:
	var parts := UiKit.frame(self, func() -> void: closed.emit())
	_header = parts[1]
	_content = parts[2]


func _process(delta: float) -> void:
	if not visible or not Machine.busy(machine):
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
	var out := Machine.waiting(machine)
	if not out.is_empty():
		var parts := []
		for id in out:
			parts.append("%d %s" % [out[id], ItemDB.item_name(id)])
		var row := HBoxContainer.new()
		row.add_child(UiKit.label("Finished: " + ", ".join(parts), 28, Color(0.6, 1.0, 0.6), 700.0))
		var b := UiKit.button("Collect", Vector2(200, 80))
		b.pressed.connect(func() -> void:
			collect.emit()
			refresh())
		row.add_child(b)
		_content.add_child(row)
	if Machine.busy(machine):
		var r := Smelting.find(Machine.job(machine))
		_content.add_child(UiKit.label("Working: %s  ·  %d s left" % [_name(r), ceili(float(machine.get("left", 0.0)))], 28, Color(1.0, 0.85, 0.4)))
		var bar := ProgressBar.new()
		bar.custom_minimum_size = Vector2(700, 28)
		bar.value = Machine.fraction(machine) * 100.0
		bar.show_percentage = false
		_content.add_child(bar)
	var fast: float = rush.call() if rush.is_valid() else 0.0
	if fast > 0.0:
		_content.add_child(UiKit.label("Double speed for another %d min" % ceili(fast / 60.0), 24, Color(0.6, 0.9, 1.0)))
	elif Ads.supported():
		var offer := HBoxContainer.new()
		offer.add_theme_constant_override("separation", 16)
		var said := UiKit.label("Every workshop at double speed for %d minutes" % int(AdRewards.RUSH / 60.0), 24, Color(0.85, 0.85, 0.85), 700.0)
		said.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		offer.add_child(said)
		offer.add_child(UiKit.ad_button("Double speed", func() -> void: rush_ad.emit()))
		_content.add_child(offer)
	_content.add_child(UiKit.label("Inputs come from your bag. You earn the skill XP when you collect.", 22, Color(0.75, 0.75, 0.75)))
	for id in Smelting.for_machine(type):
		_content.add_child(_row(id))


func _name(r: Dictionary) -> String:
	var parts := []
	for id in r.get("out", {}):
		parts.append("%d %s" % [int(r["out"][id]), ItemDB.item_name(id)])
	return ", ".join(parts)


func _row(id: String) -> Control:
	var r := Smelting.find(id)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiKit.row_style(Machine.job(machine) == id))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	panel.add_child(row)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(info)
	info.add_child(UiKit.label(_name(r), 28, Color.WHITE))
	var needs := []
	for item in r["in"]:
		needs.append("%d %s (%d)" % [int(r["in"][item]), ItemDB.item_name(item), inventory.count(item)])
	info.add_child(UiKit.label("Needs: %s  ·  %d s  ·  %s %d" % [", ".join(needs), int(r["time"]), str(r["skill"]).capitalize(), int(r["level"])],
		22, Color(0.85, 0.85, 0.85)))
	var why := Machine.why_not(machine, id, inventory, skills)
	var b := UiKit.button("Start", Vector2(170, 80))
	b.disabled = why != ""
	b.pressed.connect(func() -> void:
		start.emit(id)
		refresh())
	row.add_child(b)
	if why != "":
		info.add_child(UiKit.label(why, 20, Color(1.0, 0.7, 0.5)))
	return panel
