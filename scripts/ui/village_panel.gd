class_name VillagePanel
extends PanelContainer
## The tribe screen: who lives here, their jobs, food, happiness and what they ask of you.

signal closed

var manager: VillageManager
var skills: Skills
var research: Research
var inventory: Inventory

var _content: VBoxContainer
var _header: Label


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
	_header = _label("", 30, Color.WHITE)
	_header.autowrap_mode = TextServer.AUTOWRAP_OFF
	_header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_header)
	var close := _button("Close", Vector2(160, 70))
	close.pressed.connect(func() -> void: closed.emit())
	top.add_child(close)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(1180, 600)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	_content = VBoxContainer.new()
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.add_theme_constant_override("separation", 14)
	scroll.add_child(_content)


func refresh() -> void:
	for c in _content.get_children():
		c.queue_free()
	var v := manager.village
	var st := manager.state
	var beds := Village.structures_of(st, "bed").size()
	_header.text = "%s  ·  %d people  ·  %d beds  ·  %d food in chests" % [
		Village.tier_name(v.villagers.size()), v.villagers.size(), beds, Village.food_in_store(st)]
	if v.villagers.is_empty():
		_content.add_child(_label(
			"Nobody has joined yet. Someone new arrives in the morning when there is a free bed and at least 10 food in chests within 40 m of the totem.",
			24, Color(0.85, 0.85, 0.85)))
		return
	_content.add_child(_label(
		"New people arrive in the morning when there are free beds and 10 food per newcomer in the chests; the bigger the tribe, the more come at once. Jobs open up once you reach level 5 in that skill yourself (Scholar comes from Storytelling).",
		22, Color(0.75, 0.75, 0.75)))
	for vil in v.villagers:
		_content.add_child(_row(vil))


func _row(vil: Dictionary) -> Control:
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1, 1, 1, 0.06)
	sb.set_corner_radius_all(10)
	sb.set_content_margin_all(12)
	panel.add_theme_stylebox_override("panel", sb)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	panel.add_child(row)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(info)
	var job: String = vil["job"]
	var title := "%s  —  %s" % [vil["name"], (job.capitalize() + " level %d" % Village.job_level(vil)) if job != "" else "No job"]
	info.add_child(_label(title, 28, Color.WHITE))
	info.add_child(_label("Food %d%%   Happiness %d%%%s" % [int(vil["food"]), int(vil["happiness"]),
		"   (too unhappy to work)" if float(vil["happiness"]) < 25.0 else ""], 22, Color(0.8, 0.85, 0.8)))
	if not Village.can_work(vil):
		var q: Dictionary = Village.QUESTS[vil["quest"]]
		var needs := Village.quest_needs(vil)
		var parts := []
		for id in needs:
			parts.append("%d %s (you have %d)" % [needs[id], ItemDB.item_name(id), inventory.count(id)])
		var step := "Step %d of %d" % [int(vil["quest_step"]) + 1, q["steps"].size()]
		info.add_child(_label("\"%s\"" % q["intro"] if int(vil["quest_step"]) == 0 else "\"Thank you. One more thing...\"", 22, Color(1.0, 0.9, 0.55)))
		info.add_child(_label("%s: bring %s" % [step, ", ".join(parts)], 22, Color(1.0, 0.9, 0.55)))
		var give := _button("Give", Vector2(150, 80))
		give.pressed.connect(func() -> void:
			if manager.village.hand_in(vil, inventory):
				manager.message.emit("%s thanks you" % vil["name"])
			else:
				manager.message.emit("You don't have everything yet")
			refresh())
		row.add_child(give)
	else:
		var change := _button("Change job", Vector2(200, 80))
		change.pressed.connect(func() -> void:
			Village.retrain(vil, _next_job(job))
			manager.village.release(vil["name"])
			var node := manager.node_for(vil["name"])
			if node:
				node.update_label()
			refresh())
		row.add_child(change)
	return panel


func _next_job(current: String) -> String:
	var order := Village.JOB_ORDER
	var i := order.find(current)
	for k in range(1, order.size() + 1):
		var j: String = order[(i + k) % order.size()]
		if j == "" or Village.job_unlocked(j, skills, research):
			return j
	return ""


func _label(text: String, fs: int, c: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", c)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 820
	return l


func _button(text: String, min_size: Vector2) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.add_theme_font_size_override("font_size", 26)
	return b
