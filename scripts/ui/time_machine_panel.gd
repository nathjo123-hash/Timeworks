class_name TimeMachinePanel
extends PanelContainer
## The wreck screen: build this age's time machine part step by step, then move to the next age.

signal closed
signal give_step
signal age_up
signal go_home

var research: Research
var inventory: Inventory
var state: WorldState
var villagers := Callable()      # () -> int
var age := 1
var machine: Dictionary
var been_home := false

var _header: Label
var _content: VBoxContainer


func _ready() -> void:
	var parts := UiKit.frame(self, func() -> void: closed.emit())
	_header = parts[1]
	_content = parts[2]


func refresh() -> void:
	for c in _content.get_children():
		c.queue_free()
	_header.text = "Time machine  ·  %s" % Ages.age_name(age)
	var part := Ages.part_for(age)
	var steps := Ages.steps(part)
	if steps.is_empty():
		_content.add_child(UiKit.label(
			"The %s isn't buildable yet. It arrives in a future update. The Ember Core hums happily inside the machine." % Ages.part_name(part),
			26, Color(1.0, 0.85, 0.5)))
		return
	_content.add_child(UiKit.label(
		"Each age needs a new part for the machine, the research behind it, and a big enough tribe. Items come from your bag first, then the village chests.",
		22, Color(0.75, 0.75, 0.75)))
	var done := Ages.part_step(machine, part)
	for i in steps.size():
		_content.add_child(_step_row(part, i, done))
	if Ages.is_last(age):
		_content.add_child(_home_row())
		return
	var info := Ages.info(age)
	var people: int = villagers.call() if villagers.is_valid() else 0
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", UiKit.row_style(Ages.can_age_up(machine, people, age)))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	box.add_child(row)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(col)
	var next_name := Ages.age_name(age + 1)
	col.add_child(UiKit.label("Into the %s" % next_name, 28, Color.WHITE))
	col.add_child(UiKit.label("%s %s   ·   Tribe: %d / %d people" % [
		Ages.part_name(part), "built ✓" if Ages.part_complete(machine, part) else "not built yet",
		people, int(info["village"])], 22, Color(0.85, 0.85, 0.85)))
	var go := UiKit.button("Go!", Vector2(170, 80))
	go.disabled = not Ages.can_age_up(machine, people, age)
	go.pressed.connect(func() -> void: age_up.emit())
	row.add_child(go)
	_content.add_child(box)


func _step_row(part: String, i: int, done: int) -> Control:
	var st: Dictionary = Ages.steps(part)[i]
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiKit.row_style(i == done))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	panel.add_child(row)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(col)
	var title := "%s %d of %d: %s" % [Ages.part_name(part), i + 1, Ages.steps(part).size(), st["name"]]
	col.add_child(UiKit.label(title + ("  ✓" if i < done else ""), 26, Color(0.6, 1.0, 0.6) if i < done else Color.WHITE))
	if i < done:
		return panel
	col.add_child(UiKit.label(st["text"], 22, Color(0.85, 0.85, 0.85)))
	col.add_child(UiKit.label("Needs: " + Cost.text(st["needs"], inventory, state), 22,
		Color(1.0, 0.9, 0.55) if i == done else Color(0.7, 0.7, 0.7)))
	if i == done:
		var problem := Ages.hand_in_problem(machine, part, inventory, state, research)
		if problem.begins_with("Research"):
			col.add_child(UiKit.label(problem, 22, Color(1.0, 0.6, 0.5)))
		var give := UiKit.button("Give", Vector2(150, 80))
		give.disabled = problem != ""
		give.pressed.connect(func() -> void: give_step.emit())
		row.add_child(give)
	return panel


## The last age has no next age: once its part is built, the machine can carry you home.
func _home_row() -> Control:
	var ready := Ages.can_go_home(machine, age)
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", UiKit.row_style(ready))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	box.add_child(row)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(col)
	col.add_child(UiKit.label("Home", 28, Color.WHITE))
	var text := "The machine is whole again. Go home, or stay: the door is always open." if been_home \
		else ("The machine is whole again. It's time to choose." if ready
		else "Build the %s and the machine can carry you home." % Ages.part_name(Ages.part_for(age)))
	col.add_child(UiKit.label(text, 22, Color(0.85, 0.85, 0.85)))
	var go := UiKit.button("Step up to it", Vector2(210, 80))
	go.disabled = not ready
	go.pressed.connect(func() -> void: go_home.emit())
	row.add_child(go)
	return box
