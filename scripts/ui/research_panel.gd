class_name ResearchPanel
extends PanelContainer
## The fire circle screen: the research tree for your age, what each topic costs and unlocks.

signal closed
signal study(id: String)
## Halve the time left by watching an ad (only offered when there are ads).
signal hurry_ad

var research: Research
var inventory: Inventory
var state: WorldState
var scholars := Callable()       # () -> int
var age := 1
var title := "Fire circle"
var has_building := Callable()   # (type: String) -> bool

var _header: Label
var _content: VBoxContainer
var _tick := 0.0


func _ready() -> void:
	var parts := UiKit.frame(self, func() -> void: closed.emit())
	_header = parts[1]
	_content = parts[2]


func _process(delta: float) -> void:
	if not visible or research.current == "":
		return
	_tick += delta
	if _tick >= 1.0:
		_tick = 0.0
		refresh()


func refresh() -> void:
	for c in _content.get_children():
		c.queue_free()
	var n: int = scholars.call() if scholars.is_valid() else 0
	var studying := "nothing" if research.current == "" else "%s %d%%" % [Research.node(research.current)["name"], int(research.fraction() * 100.0)]
	_header.text = "%s  ·  %s  ·  Studying: %s" % [title, Ages.age_name(age), studying]
	_content.add_child(UiKit.label(
		"Costs come from your bag first, then the village chests. Research only moves while the right building stands. %s" % (
			"%d scholar%s helping (+%d%% speed)." % [n, "" if n == 1 else "s", int(Research.SCHOLAR_BONUS * 100.0 * n)] if n > 0
			else "Give villagers the Scholar job to study faster."),
		22, Color(0.75, 0.75, 0.75)))
	for id in Research.ORDER:
		if int(Research.node(id)["age"]) <= age:
			_content.add_child(_row(id))


func _row(id: String) -> Control:
	var node := Research.node(id)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiKit.row_style(research.current == id))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	panel.add_child(row)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(info)
	var status := ""
	var colour := Color.WHITE
	if research.is_done(id):
		status = "  ✓ Known"
		colour = Color(0.6, 1.0, 0.6)
	elif research.current == id:
		status = "  · Studying %d%%" % int(research.fraction() * 100.0)
		colour = Color(1.0, 0.85, 0.4)
	info.add_child(UiKit.label(node["name"] + status, 28, colour))
	info.add_child(UiKit.label(node["text"], 22, Color(0.85, 0.85, 0.85)))
	if research.is_done(id):
		return panel
	var needs := []
	for n in node["needs"]:
		if not research.is_done(n):
			needs.append(Research.node(n)["name"])
	var building := Research.building_for(id)
	var missing_building: bool = building != "" and has_building.is_valid() and not has_building.call(building)
	if missing_building:
		needs.append("a %s" % BuildPieces.PIECES[building]["name"].to_lower())
	var line := "Cost: %s  ·  %d min" % [Cost.text(node["cost"], inventory, state), ceili(float(node["time"]) / 60.0)]
	if not needs.is_empty():
		line += "  ·  Needs %s" % ", ".join(needs)
	info.add_child(UiKit.label(line, 22, Color(1.0, 0.9, 0.55) if needs.is_empty() else Color(0.7, 0.7, 0.7)))
	if research.current == id:
		var bar := ProgressBar.new()
		bar.custom_minimum_size = Vector2(600, 26)
		bar.value = research.fraction() * 100.0
		bar.show_percentage = false
		info.add_child(bar)
		var left := research.seconds_left(scholars.call() if scholars.is_valid() else 0)
		if Ads.supported() and left >= AdRewards.WORTH_IT and not missing_building:
			info.add_child(UiKit.label("About %d min left" % ceili(left / 60.0), 22, Color(0.75, 0.75, 0.75)))
			row.add_child(UiKit.ad_button("Halve the time left", func() -> void: hurry_ad.emit()))
		return panel
	var b := UiKit.button("Study", Vector2(170, 80))
	b.disabled = research.can_start(id) != "" or missing_building or not Cost.have(node["cost"], inventory, state)
	b.pressed.connect(func() -> void:
		study.emit(id)
		refresh())
	row.add_child(b)
	return panel
