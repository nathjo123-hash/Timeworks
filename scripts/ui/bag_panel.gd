class_name BagPanel
extends PanelContainer
## Bag, crafting and skills, in three tabs.

signal use_slot(slot: int)
signal craft(recipe_id: String, times: int)
signal closed

var inventory: Inventory
var skills: Skills
var research: Research
## Returns true when the player stands by a campfire.
var near_campfire: Callable

var _tab := "bag"
## Move mode: tap a stack, then the slot it should go to (the first six are the hotbar).
var _moving := false
var _picked := -1
var _sure := false   # "Throw away" needs a second tap
var _content: VBoxContainer
var _tab_buttons := {}


func _ready() -> void:
	add_theme_stylebox_override("panel", UiKit.panel_style())
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	add_child(box)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 10)
	box.add_child(tabs)
	for t in ["bag", "craft", "skills"]:
		var b := _button(t.capitalize(), Vector2(200, 76))
		b.toggle_mode = true
		b.pressed.connect(show_tab.bind(t))
		tabs.add_child(b)
		_tab_buttons[t] = b
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tabs.add_child(spacer)
	var close := _button("Close", Vector2(160, 76))
	close.pressed.connect(func() -> void: closed.emit())
	tabs.add_child(close)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(1100, 560)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	_content = VBoxContainer.new()
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.add_theme_constant_override("separation", 12)
	scroll.add_child(_content)
	inventory.changed.connect(refresh)
	skills.xp_changed.connect(func(_s: String, _x: int) -> void: refresh())


func show_tab(t: String) -> void:
	_tab = t
	for k in _tab_buttons:
		_tab_buttons[k].button_pressed = k == t
	refresh()


func refresh() -> void:
	if not visible or _content == null:
		return
	for c in _content.get_children():
		c.queue_free()
	match _tab:
		"bag":
			_fill_bag()
		"craft":
			_fill_craft()
		"skills":
			_fill_skills()


func _fill_bag() -> void:
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 16)
	var hint := "Tap a stack, then the slot to move it to. The top six are your hotbar." if _moving \
		else "Tap food to eat it, or a campfire or farm plot to place it."
	if _moving and _picked >= 0:
		hint = "Now tap where the %s should go." % ItemDB.item_name(inventory.slots[_picked]["id"]).to_lower() if inventory.slots[_picked] != null else hint
	var l := _label(hint, 24, Color(1.0, 0.85, 0.4) if _moving else Color(0.8, 0.8, 0.8))
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(l)
	if _moving and _picked >= 0:
		var bin := _button("Tap again to\nthrow it away" if _sure else "Throw away", Vector2(210, 70))
		bin.add_theme_font_size_override("font_size", 22)
		bin.add_theme_color_override("font_color", Color(1.0, 0.6, 0.5))
		bin.pressed.connect(_throw_away)
		top.add_child(bin)
	elif not _moving:
		var tidy := _button("Sort", Vector2(140, 70))
		tidy.pressed.connect(func() -> void: inventory.sort())
		top.add_child(tidy)
	var mv := _button("Done" if _moving else "Move", Vector2(170, 70))
	mv.pressed.connect(func() -> void:
		_moving = not _moving
		_picked = -1
		_sure = false
		refresh())
	top.add_child(mv)
	_content.add_child(top)
	var grid := GridContainer.new()
	grid.columns = 6
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	_content.add_child(grid)
	for i in Inventory.SIZE:
		var s = inventory.slots[i]
		var b := _button("", Vector2(170, 110))
		b.add_theme_font_size_override("font_size", 22)
		if s != null:
			var sb := StyleBoxFlat.new()
			sb.bg_color = ItemIcons.SLOT_BG if i != _picked else Color(0.55, 0.45, 0.15)
			sb.set_corner_radius_all(10)
			if i < Inventory.HOTBAR:
				sb.border_color = Color(1, 1, 1, 0.35)
				sb.set_border_width_all(2)
			b.add_theme_stylebox_override("normal", sb)
			ItemIcons.fill_slot(b, s["id"], s["count"], 18)
		elif not _moving:
			b.disabled = true
		b.pressed.connect(_tap_slot.bind(i))
		grid.add_child(b)


func _throw_away() -> void:
	if not _sure:
		_sure = true
		refresh()
		return
	var at := _picked
	_sure = false
	_picked = -1
	if at >= 0 and inventory.slots[at] != null:
		inventory.remove_at(at, int(inventory.slots[at]["count"]))
	refresh()


func _tap_slot(i: int) -> void:
	_sure = false
	if not _moving:
		if inventory.slots[i] != null:
			use_slot.emit(i)
		return
	if _picked < 0:
		if inventory.slots[i] != null:
			_picked = i
			refresh()
		return
	var from := _picked
	_picked = -1
	if from == i:
		refresh()
		return
	inventory.move(from, i)   # refreshes through inventory.changed


func _fill_craft() -> void:
	var by_fire: bool = near_campfire.call() if near_campfire.is_valid() else false
	for r in Recipes.ALL:
		if research != null and not research.recipe_unlocked(r["id"]):
			continue
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 16)
		var pic := ItemIcon.new()
		pic.id = r["out"]
		pic.custom_minimum_size = Vector2(72, 72)
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(pic)
		var needs := []
		for id in r["needs"]:
			needs.append("%d %s (%d)" % [r["needs"][id], ItemDB.item_name(id), inventory.count(id)])
		var extra := ""
		if r.has("tool"):
			extra += "  Needs %s." % Harvest.TOOL_NAMES.get(r["tool"], r["tool"])
		if r.has("skill"):
			extra += "  %s %d." % [r["skill"].capitalize(), r["level"]]
		var info := _label("%s\n%s%s" % [ItemDB.item_name(r["out"]), ", ".join(needs), extra], 24, Color.WHITE)
		info.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info)
		if r.get("station", "") == "campfire":
			row.add_child(_label("Cook at a\ncampfire", 22, Color(1, 0.7, 0.4), false))
		else:
			var b := _button("Craft", Vector2(170, 80))
			b.disabled = not Recipes.can_craft(r, inventory, by_fire, skills, research)
			b.pressed.connect(func() -> void: craft.emit(r["id"], 1))
			row.add_child(b)
			# Things that stack can be made in bulk.
			var many := mini(Recipes.times(r, inventory), 20)
			if ItemDB.stack(r["out"]) > 1:
				var all := _button("× %d" % many if many > 1 else "×", Vector2(120, 80))
				all.disabled = b.disabled or many < 2
				all.pressed.connect(func() -> void: craft.emit(r["id"], many))
				row.add_child(all)
		_content.add_child(row)


func _fill_skills() -> void:
	for n in Skills.NAMES:
		var lvl := skills.level(n)
		var xp := skills.xp(n)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 16)
		var name := _label("%s  %d" % [n.capitalize(), lvl], 30, Color.WHITE, false)
		name.custom_minimum_size = Vector2(340, 0)
		name.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		row.add_child(name)
		var bar := ProgressBar.new()
		bar.custom_minimum_size = Vector2(300, 34)
		bar.show_percentage = false
		var lo := Skills.xp_for_level(lvl)
		var hi := Skills.xp_for_level(lvl + 1)
		bar.min_value = lo
		bar.max_value = maxi(hi, lo + 1)
		bar.value = xp
		row.add_child(bar)
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var track := StyleBoxFlat.new()
		track.bg_color = Color(0.25, 0.23, 0.2)
		track.set_corner_radius_all(8)
		var fill := StyleBoxFlat.new()
		fill.bg_color = Color(1.0, 0.8, 0.3) if lvl >= Skills.MAX_LEVEL else Color(0.35, 0.75, 0.4)
		fill.set_corner_radius_all(8)
		bar.add_theme_stylebox_override("background", track)
		bar.add_theme_stylebox_override("fill", fill)
		var txt := "Max level" if lvl >= Skills.MAX_LEVEL else "%d / %d XP" % [xp, hi]
		var xl := _label(txt, 22, Color(0.8, 0.8, 0.8), false)
		xl.custom_minimum_size = Vector2(240, 0)
		xl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(xl)
		_content.add_child(row)


## Only labels that stretch to fill their row should wrap: a wrapping label with no width
## of its own breaks after every letter.
func _label(text: String, fs: int, c: Color, wrap := true) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", c)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func _button(text: String, min_size: Vector2) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.add_theme_font_size_override("font_size", 28)
	return b
