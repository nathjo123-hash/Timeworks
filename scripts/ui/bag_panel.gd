class_name BagPanel
extends PanelContainer
## Bag, crafting, skills and powers, with a fifth tab for supplies when the game has ads.

signal use_slot(slot: int)
signal craft(recipe_id: String, times: int)
signal closed
## A power was picked for the power button.
signal power_picked(id: String)
## Fill up on power by watching an ad (only offered when there are ads).
signal power_ad
signal perk_wanted(skill: String)
## Supplies to earn by watching an ad: a crate ("building", "goods", "food"), "plan" or "rush".
signal supply_ad(kind: String)

var inventory: Inventory
var skills: Skills
var research: Research
## Returns true when the player stands by a campfire.
var near_campfire: Callable

var powers: Powers
var age := 1
var plan := Callable()   # () -> the nearest unfinished building, or {}
var rush := Callable()   # () -> seconds of double speed left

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
	var names := ["bag", "craft", "skills", "powers"]
	if Ads.supported():
		names.append("supplies")
	for t in names:
		var b := _button(t.capitalize(), Vector2(200 if names.size() == 4 else 170, 76))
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
		"powers":
			_fill_powers()
		"supplies":
			_fill_supplies()


func _fill_bag() -> void:
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 16)
	var hint := "Tap a stack, then the slot to move it to. The top six are your hotbar." if _moving \
		else "Tap food to eat it, gear to put it on or take it off, and other things to place them."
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
	if not _moving:
		_content.add_child(_gear_row())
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
			var kind := Inventory.gear_slot(s["id"])
			if kind != "" and Combat.equipped(inventory, kind) == s["id"]:
				_mark_on(b)
		elif not _moving:
			b.disabled = true
		b.pressed.connect(_tap_slot.bind(i))
		grid.add_child(b)


## What you are using, one box for each kind. Tap a full one to take it off, an empty one to use your best.
func _gear_row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	for slot in Inventory.GEAR:
		var id := Combat.equipped(inventory, slot)
		var b := _button("", Vector2(170, 118))
		b.name = "Gear_" + slot
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.2, 0.27, 0.2) if id != "" else Color(0.15, 0.14, 0.13)
		sb.border_color = Color(0.45, 0.8, 0.45, 0.8) if id != "" else Color(1, 1, 1, 0.15)
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(10)
		for state in ["normal", "hover"]:
			b.add_theme_stylebox_override(state, sb)
		var title := _label(Inventory.GEAR[slot], 20, Color(0.75, 0.75, 0.72), false)
		title.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
		title.offset_top = 4
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(title)
		if id != "":
			var pic := ItemIcon.new()
			pic.id = id
			pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
			pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			pic.offset_top = 30
			pic.offset_bottom = -28
			b.add_child(pic)
		var note := _label("Take off" if id != "" else ("Put on best" if inventory.gear.get(slot, "?") == "" else "None"), 18, Color(1.0, 0.85, 0.4) if id != "" or inventory.gear.get(slot, "?") == "" else Color(0.5, 0.5, 0.48), false)
		note.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		note.offset_top = -28
		note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		note.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(note)
		b.pressed.connect(func() -> void:
			if id != "":
				inventory.take_off(slot)
			else:
				inventory.wear_best(slot))
		row.add_child(b)
	var total := _label("Armour\n%d" % Combat.armour(inventory), 24, Color.WHITE, false)
	total.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	total.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(total)
	return row


## A green edge and a tick word on gear in use.
func _mark_on(b: Button) -> void:
	var sb := (b.get_theme_stylebox("normal") as StyleBoxFlat).duplicate() as StyleBoxFlat
	sb.border_color = Color(0.45, 0.85, 0.45)
	sb.set_border_width_all(4)
	b.add_theme_stylebox_override("normal", sb)
	var l := _label("On", 20, Color(0.6, 1.0, 0.6), false)
	l.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	l.offset_left = -40
	l.offset_top = 4
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(l)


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


## Everything an ad can bring, each saying exactly what it gives.
func _fill_supplies() -> void:
	_content.add_child(_label("Want a hand? Watch a short ad and something turns up. It's always your choice, and you never need to. %d left today." % Ads.left_today(),
		24, Color(0.85, 0.85, 0.85)))
	var g: Dictionary = plan.call() if plan.is_valid() else {}
	if not g.is_empty():
		var help := AdRewards.building_help(g)
		_content.add_child(_offer("Help with your %s" % BuildPieces.PIECES[g["type"]]["name"].to_lower(),
			"Half of what it still needs: %s" % AdRewards.text(help), "plan", {}))
	for kind in AdRewards.CRATES:
		var items := AdRewards.crate(kind, age)
		_content.add_child(_offer(AdRewards.CRATES[kind], AdRewards.text(items), kind, items))
	var fast: float = rush.call() if rush.is_valid() else 0.0
	if fast > 0.0:
		_content.add_child(_label("Your workshops are at double speed for another %d min." % ceili(fast / 60.0), 24, Color(0.6, 0.9, 1.0)))
	else:
		_content.add_child(_offer("Busy workshops", "Every workshop at double speed for %d minutes" % int(AdRewards.RUSH / 60.0), "rush", {}))


func _offer(title: String, gives: String, kind: String, items: Dictionary) -> Control:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiKit.row_style())
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	panel.add_child(row)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(info)
	info.add_child(UiKit.label(title, 28, Color.WHITE, 640.0))
	info.add_child(UiKit.label(gives, 22, Color(1.0, 0.9, 0.55), 640.0))
	if not items.is_empty() and not inventory.fits(items):
		row.add_child(UiKit.label("Make room in\nyour bag first", 22, Color(1.0, 0.7, 0.5), 200.0))
	else:
		row.add_child(UiKit.ad_button("Get it", func() -> void: supply_ad.emit(kind)))
	return panel


func _fill_powers() -> void:
	if powers == null:
		return
	var arcana := skills.level("arcana")
	_content.add_child(_label("Power %d of %d. It fills slowly by itself, or tap an ember shard (+%d) or rune shard (+%d) in your bag. Pick one for the round power button." % [
		int(powers.power), int(powers.full(arcana)), int(Powers.SHARDS["ember_shard"]), int(Powers.SHARDS["rune_shard"])], 24, Color(0.85, 0.8, 1.0)))
	if Ads.available() and powers.power < powers.full(arcana) - 1.0:
		var fill := _button("Fill up (watch an ad)", Vector2(360, 72))
		fill.pressed.connect(func() -> void: power_ad.emit())
		_content.add_child(fill)
	for id in Powers.ORDER:
		var p: Dictionary = Powers.ALL[id]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 16)
		var why := ""
		if not research.is_done(p["needs"]):
			why = "Learn %s" % Research.node(p["needs"])["name"]
		elif arcana < int(p["level"]):
			why = "Needs Arcana %d" % p["level"]
		var spot := PowerSpot.new()
		spot.colour = p["colour"] if why == "" else Color(0.35, 0.33, 0.32)
		spot.kind = id
		spot.custom_minimum_size = Vector2(72, 72)
		row.add_child(spot)
		var info := _label("%s   %d power\n%s" % [Powers.title(id, age), p["cost"], p["text"]], 24, Color.WHITE if why == "" else Color(0.65, 0.62, 0.58))
		info.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info)
		if why != "":
			row.add_child(_label(why, 22, Color(1, 0.7, 0.4), false))
		else:
			var mine: bool = powers.picked == id
			var b := _button("Picked" if mine else "Pick", Vector2(170, 80))
			b.disabled = mine
			b.pressed.connect(func() -> void:
				power_picked.emit(id)
				refresh())
			row.add_child(b)
		_content.add_child(row)


## A little picture for each power, drawn in its own colour.
class PowerSpot extends Control:
	var colour := Color.WHITE
	var kind := "bolt"

	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.48
		draw_circle(c, r, Color(0.1, 0.08, 0.07), true, -1.0, true)
		draw_arc(c, r - 2.0, 0.0, TAU, 36, colour, 3.0, true)
		var k := r * 0.5
		match kind:
			"bolt":
				draw_circle(c + Vector2(k * 0.3, -k * 0.2), k * 0.6, colour, true, -1.0, true)
				for i in 3:
					draw_line(c + Vector2(-k * 1.1, -k * 0.2 + i * k * 0.5), c + Vector2(-k * 0.3, -k * 0.35 + i * k * 0.4), colour, 3.0, true)
			"mend":
				draw_rect(Rect2(c + Vector2(-k * 0.28, -k), Vector2(k * 0.56, k * 2.0)), colour)
				draw_rect(Rect2(c + Vector2(-k, -k * 0.28), Vector2(k * 2.0, k * 0.56)), colour)
			"quake":
				for i in 3:
					draw_arc(c + Vector2(0, k * 0.8), k * (0.5 + i * 0.5), PI * 1.1, PI * 1.9, 16, colour, 4.0, true)
			"ward":
				draw_colored_polygon(PackedVector2Array([c + Vector2(-k * 0.9, -k), c + Vector2(k * 0.9, -k), c + Vector2(k * 0.8, k * 0.3), c + Vector2(0, k * 1.15), c + Vector2(-k * 0.8, k * 0.3)]), colour)
			"growth":
				draw_line(c + Vector2(0, k), c + Vector2(0, -k * 0.4), colour, 4.0, true)
				draw_circle(c + Vector2(-k * 0.55, -k * 0.2), k * 0.42, colour, true, -1.0, true)
				draw_circle(c + Vector2(k * 0.55, -k * 0.55), k * 0.48, colour, true, -1.0, true)
			"recall":
				draw_colored_polygon(PackedVector2Array([c + Vector2(-k * 1.1, 0), c + Vector2(0, -k), c + Vector2(k * 1.1, 0)]), colour)
				draw_rect(Rect2(c + Vector2(-k * 0.7, 0), Vector2(k * 1.4, k * 0.9)), colour)
			_:
				draw_colored_polygon(PackedVector2Array([c + Vector2(k * 0.3, -k * 1.1), c + Vector2(-k * 0.6, k * 0.2), c + Vector2(-k * 0.05, k * 0.2)]), colour)
				draw_colored_polygon(PackedVector2Array([c + Vector2(-k * 0.3, k * 1.1), c + Vector2(k * 0.6, -k * 0.2), c + Vector2(k * 0.05, -k * 0.2)]), colour)


func _fill_skills() -> void:
	for n in Skills.NAMES:
		var lvl := skills.level(n)
		var xp := skills.xp(n)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 16)
		var have := Perks.text(skills, n)
		var name := _label("%s  %d%s" % [n.capitalize(), lvl, "\n" + have if have != "" else ""], 30 if have == "" else 25, Color.WHITE, false)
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
		if Perks.waiting(skills, n) > 0:
			var pick := _button("Choose a perk", Vector2(240, 66))
			pick.add_theme_font_size_override("font_size", 24)
			pick.add_theme_color_override("font_color", Color(1.0, 0.85, 0.4))
			pick.pressed.connect(func() -> void: perk_wanted.emit(n))
			row.add_child(pick)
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
