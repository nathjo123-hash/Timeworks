class_name VillagePanel
extends PanelContainer
## The tribe screen: who lives here, their jobs, food, happiness and what they ask of you.

signal closed
signal claim_quest(id: int)
## Claim it for twice the coins by watching an ad (only offered when there are ads).
signal double_quest(id: int)
signal skip_quest(id: int)
signal claim_tale(id: String)

var manager: VillageManager
var skills: Skills
var research: Research
var inventory: Inventory
var quests: Quests
var story: Story
var quest_ctx := Callable()   # () -> Dictionary, see Quests.context

const MAX_ROWS := 40

var _content: VBoxContainer
var _header: Label


func _ready() -> void:
	add_theme_stylebox_override("panel", UiKit.panel_style())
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
	_header.text = "%s  ·  %d people  ·  room for %d  ·  %d food in chests" % [
		Village.tier_name(v.villagers.size()), v.villagers.size(), Village.room(st, manager.age), Village.food_in_store(st)]
	if v.villagers.is_empty():
		_content.add_child(_label(
			"Nobody has joined yet. Someone new arrives in the morning when there is a free bed and at least 10 food in chests within 40 m of the totem.",
			24, Color(0.85, 0.85, 0.85)))
		return
	_add_quests()
	_add_job_board()
	_content.add_child(_label(
		"New people arrive in the morning when there is room and 10 food per newcomer in the chests. Make beds in the Stone Age; from the Bronze Age the homes your tribe builds count too. The bigger the tribe, the more come at once. Jobs open up once you reach level 5 in that skill yourself (Scholar comes from Storytelling). At job level 5 people become Experts and at level 10 Masters: they carry more and bring back more, and a Master teaches the others.",
		22, Color(0.75, 0.75, 0.75)))
	# Whoever wants something from you comes first; a big town's list is kept short.
	var waiting := v.villagers.filter(func(x): return not Village.can_work(x))
	var rest := v.villagers.filter(func(x): return Village.can_work(x))
	var shown := (waiting + rest).slice(0, MAX_ROWS)
	for vil in shown:
		_content.add_child(_row(vil))
	if shown.size() < v.villagers.size():
		_content.add_child(_label("...and %d more, all getting on with it." % (v.villagers.size() - shown.size()), 22, Color(0.75, 0.75, 0.75)))


## Every job with how many do it, and buttons to move people in and out without hunting through the list.
func _add_job_board() -> void:
	var counts := manager.village.job_counts()
	var idle: int = counts[""]
	_content.add_child(_label("Who does what   ·   %d without a job" % idle, 28, Color(1.0, 0.85, 0.4)))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 26)
	grid.add_theme_constant_override("v_separation", 10)
	_content.add_child(grid)
	for job in Village.JOB_ORDER:
		if job == "" or not Village.job_unlocked(job, skills, research):
			continue
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var l := _label(job.capitalize(), 26, Color.WHITE)
		l.custom_minimum_size.x = 190
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(l)
		var less := _button("−", Vector2(84, 72))
		less.disabled = int(counts[job]) == 0
		less.pressed.connect(_move_worker.bind(job, ""))
		row.add_child(less)
		var n := _label(str(counts[job]), 28, Color.WHITE)
		n.custom_minimum_size.x = 60
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		n.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(n)
		var more := _button("+", Vector2(84, 72))
		more.disabled = idle == 0
		more.pressed.connect(_move_worker.bind("", job))
		row.add_child(more)
		grid.add_child(row)


func _move_worker(from: String, to: String) -> void:
	var moved := manager.village.move_worker(from, to)
	if not moved.is_empty():
		var node := manager.node_for(moved["name"])
		if node:
			node.update_label()
	refresh()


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
	var title := "%s  —  %s" % [vil["name"], (Village.rank_name(vil) + (job.capitalize() if Village.rank(vil) == 0 else job) + ", level %d" % Village.job_level(vil)) if job != "" else "No job"]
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
			if manager.village.hand_in(vil, inventory, manager.state):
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


## Jobs for you: up to three at a time, new ones each morning.
func _add_quests() -> void:
	if quests == null or not quest_ctx.is_valid():
		return
	var ctx: Dictionary = quest_ctx.call()
	_content.add_child(_label("Jobs for you", 28, Color(1.0, 0.85, 0.4)))
	if quests.list.is_empty():
		_content.add_child(_label("No jobs right now. New ones come each morning.", 22, Color(0.75, 0.75, 0.75)))
	_add_tales(ctx)
	for q in quests.list:
		_content.add_child(_quest_row(q, ctx))


## A story somebody is telling you, one step at a time.
func _add_tales(ctx: Dictionary) -> void:
	if story == null:
		return
	var d: Dictionary = story.data()["tales"]
	for id in story.village_tales():
		var done := Tales.ready(d, id, ctx)
		var panel := PanelContainer.new()
		panel.add_theme_stylebox_override("panel", UiKit.row_style(done))
		var row := HBoxContainer.new()
		panel.add_child(row)
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info)
		info.add_child(_label("A story: %s" % Tales.title(d, id), 24, Color(0.75, 0.9, 1.0)))
		info.add_child(_label("%s: \"%s\"" % [d[id]["by"], Tales.words(d, id)], 24, Color.WHITE))
		info.add_child(_label("%s   ·   %s   ·   Reward: %s" % [Tales.describe(d, id), Tales.how_far(d, id, ctx), AdRewards.text(Tales.step(d, id)["reward"])], 22, Color(0.6, 1.0, 0.6) if done else Color(0.85, 0.85, 0.85)))
		var b := _button("Done!", Vector2(140, 76))
		b.disabled = not done
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.pressed.connect(func() -> void: claim_tale.emit(id))
		row.add_child(b)
		_content.add_child(panel)


func _quest_row(q: Dictionary, ctx: Dictionary) -> Control:
	var done := Quests.is_done(q, ctx)
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.3, 0.45, 0.2, 0.35) if done else Color(0.45, 0.35, 0.1, 0.25)
	sb.set_corner_radius_all(10)
	sb.set_content_margin_all(12)
	panel.add_theme_stylebox_override("panel", sb)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	panel.add_child(row)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(info)
	info.add_child(_label("%s: \"%s %s.\"" % [q["giver"], q["intro"], Quests.describe(q)], 24, Color.WHITE))
	var have := clampi(Quests.progress(q, ctx), 0, int(q["amount"]))
	var shown := "%d / %d" % [have, int(q["amount"])] if q["kind"] != "skill" else "Level %d / %d" % [Quests.progress(q, ctx), int(q["amount"])]
	info.add_child(_label("%s   ·   Reward: %d coins%s" % [shown, int(q["reward"]), "   ·   Ready!" if done else ""], 22,
		Color(0.6, 1.0, 0.6) if done else Color(0.85, 0.85, 0.85)))
	var claim := _button("Give" if q["kind"] == "fetch" else "Claim", Vector2(140, 76))
	claim.disabled = not done
	claim.pressed.connect(func() -> void: claim_quest.emit(int(q["id"])))
	if done and Ads.available():
		var twice := _button("×2 (ad)", Vector2(140, 76))
		twice.pressed.connect(func() -> void: double_quest.emit(int(q["id"])))
		row.add_child(twice)
	row.add_child(claim)
	var skip := _button("Skip", Vector2(120, 76))
	skip.pressed.connect(func() -> void: skip_quest.emit(int(q["id"])))
	row.add_child(skip)
	return panel
