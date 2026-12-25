class_name JournalPanel
extends PanelContainer
## Your journal: the story so far, the mystery and its clues, Ada's pages, the ruins and the great enemies.

signal closed

const TABS := [["story", "Story"], ["mystery", "Mystery"], ["pages", "Ada's pages"], ["places", "Ruins"], ["bosses", "Great enemies"], ["trophies", "Trophies"]]

var story: Story
var _content: VBoxContainer
var _tab := "story"
var _buttons := {}


func _ready() -> void:
	visible = false
	var parts := UiKit.frame(self, func() -> void: closed.emit(), Vector2(1180, 560))
	parts[1].text = "Journal"
	_content = parts[2]
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	for t in TABS:
		var b := UiKit.button(t[1], Vector2(180, 72))
		b.toggle_mode = true
		b.pressed.connect(show_tab.bind(t[0]))
		row.add_child(b)
		_buttons[t[0]] = b
	parts[0].add_child(row)
	parts[0].move_child(row, 1)


func show_tab(t: String) -> void:
	_tab = t
	for k in _buttons:
		_buttons[k].button_pressed = k == t
	for c in _content.get_children():
		_content.remove_child(c)
		c.queue_free()
	call("_" + t)


func _entry(title: String, text: String, known := true) -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UiKit.row_style())
	var box := VBoxContainer.new()
	p.add_child(box)
	box.add_child(UiKit.label(title, 27, Color(1.0, 0.85, 0.45) if known else Color(0.6, 0.58, 0.55)))
	if text != "":
		box.add_child(UiKit.label(text, 23, Color(0.92, 0.9, 0.86) if known else Color(0.6, 0.58, 0.55)))
	_content.add_child(p)


func _story() -> void:
	for a in range(story.main.age, 0, -1):
		var said := []
		for m in ["start", "learned", "half", "done"]:
			if story.has_said(a, m):
				said.append(StoryText.CHAPTERS[a - 1]["beats"][m])
		if not said.is_empty():
			_entry("Chapter %d: %s" % [a, StoryText.CHAPTERS[a - 1]["title"]], "\n\n".join(said))
	for e in story.data()["endings"]:
		_entry(StoryText.ENDING_NAME[e], StoryText.ENDINGS[e][3][1])
	if _content.get_child_count() == 0:
		_entry("Your story starts here", "Get a fire going and gather your tribe. The power core has things to tell you.")


func _mystery() -> void:
	var have: Array = story.data()["clues"]
	_entry("Why did you crash?", StoryText.SOLVED if story.solved() else "%d of %d clues. Ada's pages, the old ruins, the people who help you and the great enemies all know a little." % [have.size(), StoryText.CLUES.size()])
	for c in StoryText.CLUES:
		var got: bool = have.has(c["id"])
		_entry(c["text"] if got else "A clue still to find", "" if got else _where(c.get("from", "")), got)


static func _where(from: String) -> String:
	if from.begins_with("page"):
		return "In one of Ada's pages"
	if from.begins_with("ruin"):
		return "Carved in an old ruin"
	if from.begins_with("family"):
		return "Talk to the one who helps you by the totem, as the ages go by"
	if from.begins_with("boss"):
		return "The greatest enemy knows it"
	return "The power core will work it out"


func _pages() -> void:
	var have: Array = story.data()["pages"]
	for i in StoryText.PAGES.size():
		if have.has(i):
			_entry(StoryText.PAGES[i]["title"], StoryText.PAGES[i]["text"])
	var left := StoryText.PAGES.size() - have.size()
	if left > 0:
		_entry("%d still to find" % left, "The power core marks the nearest one on your map, and feels for more in every new age.", false)


func _places() -> void:
	var have: Array = story.data()["ruins"]
	for i in StoryText.RUINS.size():
		if have.has(i):
			_entry(StoryText.RUINS[i]["name"], StoryText.RUINS[i]["text"])
		else:
			_entry("An old ruin", "On your map now" if story.ruin_open(i) else "The %s will bring you to it" % Ages.age_name(3 + i), false)


func _trophies() -> void:
	var m = story.main
	var facts: Dictionary = m._trophy_facts()
	_entry("%d of %d trophies" % [m.trophies.size(), Trophies.ALL.size()], "Put up a trophy shelf at home (Build, Home) and they'll stand on it.")
	for t in Trophies.ALL:
		var won: bool = m.trophies.has(t["id"])
		_entry("%s   ·   %s" % [t["name"], Trophies.TIER[t["tier"]]], t["text"] if won else "%s   (%d / %d)   ·   %d coins" % [t["text"], mini(int(facts.get(t["fact"], 0)), int(t["min"])), int(t["min"]), Trophies.PAY[t["tier"]]], won)


func _bosses() -> void:
	for id in Bosses.ORDER:
		if story.main.state.beaten.has(id):
			_entry("%s: %s" % [Bosses.ALL[id]["name"], StoryText.BOSSES[id]["guards"]], StoryText.BOSSES[id]["after"])
		elif int(Bosses.ALL[id]["age"]) <= story.main.age:
			_entry(Bosses.ALL[id]["name"], StoryText.BOSSES[id]["before"])
		else:
			_entry("Something waits in the %s" % Ages.age_name(int(Bosses.ALL[id]["age"])), "", false)
