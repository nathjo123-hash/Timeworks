class_name BuildBar
extends Control
## Bottom bar shown in build mode: tabs along the top, one page of pieces under them, then Turn and Remove.
## Colours are swatches; everything else shows its name and what it costs.

signal pressed(action: String)

const SLOT := 112.0
const GAP := 8.0
const TAB := 58.0
const ARROW := 56.0
const EXTRA := ["turn", "remove", "undo", "copy", "paste"]
const COLUMNS := 4         # copy and paste share the last one, one above the other
const EXTRA_LABELS := {"turn": "Turn", "remove": "Remove", "undo": "Undo", "copy": "Copy", "paste": "Paste"}

var inventory: Inventory
var research: Research
var age := 1
var selected := "foundation"
var removing := false
var copying := ""
var can_undo := false
var has_copy := false
var tab := 0
var page := 0
## A line above the tabs (how comfortable your home is).
var note := ""


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	refit()
	if inventory:
		inventory.changed.connect(queue_redraw)


## How many pieces fit on a page.
func per_page() -> int:
	return 6 if get_viewport_rect().size.x >= 2100.0 else 4


## Sizes the bar, and moves off a tab or page that no longer has anything on it.
func refit() -> void:
	size = Vector2(per_page() * (SLOT + GAP) + (ARROW + GAP) * 2.0 + COLUMNS * (SLOT + GAP) - GAP, SLOT + TAB + GAP)
	tab = clampi(tab, 0, tabs().size() - 1)
	page = clampi(page, 0, pages() - 1)
	queue_redraw()


## The tabs with something on them: [[name, pieces], ...].
func tabs() -> Array:
	var open := BuildPieces.available(research, age)
	var out := []
	for g in BuildPieces.GROUPS:
		var here: Array = g[1].filter(func(id: String) -> bool: return open.has(id))
		if g[0] == "Colours":
			here = range(BuildPieces.PAINTS.size()).map(func(i: int) -> String: return "paint:%d" % i)
		if not here.is_empty():
			out.append([g[0], here])
	return out


func pages() -> int:
	return maxi(1, ceili(float(tabs()[tab][1].size()) / per_page()))


## The pieces on the page in view.
func cells() -> Array:
	return tabs()[tab][1].slice(page * per_page(), (page + 1) * per_page())


## Handles "tab:2" and "page:1".
func turn_to(action: String) -> void:
	var n := int(action.get_slice(":", 1))
	if action.begins_with("tab:"):
		tab = n
		page = 0
	else:
		page = n
	refit()


func _tab_rects() -> Array:
	var out := []
	var n := tabs().size()
	var w := minf(170.0, (size.x - (n - 1) * GAP) / n)
	for i in n:
		out.append(Rect2(i * (w + GAP), 0, w, TAB))
	return out


func _cell_rect(i: int) -> Rect2:
	return Rect2(ARROW + GAP + i * (SLOT + GAP), TAB + GAP, SLOT, SLOT)


func _arrow_rect(right: bool) -> Rect2:
	return Rect2(ARROW + GAP + per_page() * (SLOT + GAP) if right else 0.0, TAB + GAP, ARROW, SLOT)


func _extra_rect(i: int) -> Rect2:
	if i >= COLUMNS - 1:
		var half := (SLOT - GAP) * 0.5
		return Rect2(size.x - SLOT, TAB + GAP + (i - COLUMNS + 1) * (half + GAP), SLOT, half)
	return Rect2(size.x - (COLUMNS - i) * (SLOT + GAP) + GAP, TAB + GAP, SLOT, SLOT)


func action_at(global_pos: Vector2) -> String:
	if not visible or not get_global_rect().has_point(global_pos):
		return ""
	var p := global_pos - global_position
	var tr := _tab_rects()
	for i in tr.size():
		if tr[i].has_point(p):
			return "tab:%d" % i
	if page > 0 and _arrow_rect(false).has_point(p):
		return "page:%d" % (page - 1)
	if page < pages() - 1 and _arrow_rect(true).has_point(p):
		return "page:%d" % (page + 1)
	var list := cells()
	for i in list.size():
		if _cell_rect(i).has_point(p):
			return list[i]
	for i in EXTRA.size():
		if _extra_rect(i).has_point(p):
			return EXTRA[i]
	return ""


func _draw() -> void:
	var font := get_theme_default_font()
	var names := tabs()
	var tr := _tab_rects()
	for i in names.size():
		_plate(tr[i], i == tab, 0.6)
		_centered(font, names[i][0], tr[i], 38.0, 23, Color.WHITE if i == tab else Color(0.85, 0.82, 0.76))
	if note != "" and names[tab][0] in ["Home", "Furniture", "Colours"]:
		var w := font.get_string_size(note, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
		draw_string_outline(font, Vector2((size.x - w) * 0.5, -14), note, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, 8, Color(0, 0, 0, 0.7))
		draw_string(font, Vector2((size.x - w) * 0.5, -14), note, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(0.75, 1.0, 0.8))
	for right in [false, true]:
		if (page < pages() - 1) if right else (page > 0):
			var r := _arrow_rect(right)
			_plate(r, false, 0.55)
			var c := r.get_center()
			var d := 12.0 if right else -12.0
			draw_colored_polygon(PackedVector2Array([c + Vector2(d, 0), c + Vector2(-d, -20), c + Vector2(-d, 20)]), Color(1, 1, 1, 0.9))
	var list := cells()
	for i in list.size():
		var id: String = list[i]
		var r := _cell_rect(i)
		_plate(r, id == selected and not removing and copying == "", 0.55)
		if id.begins_with("paint:"):
			var paint: Array = BuildPieces.PAINTS[int(id.substr(6))]
			draw_rect(Rect2(r.position + Vector2(16, 12), Vector2(SLOT - 32, 58)), paint[1])
			draw_rect(Rect2(r.position + Vector2(16, 12), Vector2(SLOT - 32, 58)), Color(1, 1, 1, 0.35), false, 2.0)
			_centered(font, paint[0], r, 96.0, 19, Color.WHITE)
			continue
		var piece: Dictionary = BuildPieces.PIECES[id]
		var y := _wrapped(font, piece["name"], r)
		var cost: Dictionary = piece["cost"]
		for item in cost:
			var enough := inventory != null and inventory.count(item) >= int(cost[item])
			_centered(font, "%d %s" % [cost[item], ItemDB.item_name(item)], r, y, 15, Color(0.75, 1.0, 0.75) if enough else Color(1.0, 0.65, 0.6))
			y += 18.0
		if piece.has("comfort") and y < 108.0:
			_centered(font, "+%d comfort" % piece["comfort"], r, y, 15, Color(1.0, 0.85, 0.5))
	for i in EXTRA.size():
		var r := _extra_rect(i)
		_plate(r, (EXTRA[i] == "remove" and removing) or (EXTRA[i] == "copy" and copying == "mark") or (EXTRA[i] == "paste" and copying == "paste"), 0.55)
		var able: bool = EXTRA[i] not in ["undo", "paste"] or (can_undo if EXTRA[i] == "undo" else has_copy)
		_centered(font, EXTRA_LABELS[EXTRA[i]], r, r.size.y * 0.5 + 8.0, 22, Color.WHITE if able else Color(1, 1, 1, 0.4))


func _plate(r: Rect2, chosen: bool, dark: float) -> void:
	draw_rect(r, Color(0.45, 0.31, 0.1, 0.9) if chosen else Color(0.08, 0.065, 0.05, dark + 0.12))
	draw_rect(r, Color(0.98, 0.78, 0.4, 0.95) if chosen else Color(0.7, 0.6, 0.45, 0.55), false, 3.0 if chosen else 2.0)


## Draws a name over one or two lines; returns where the next line goes.
func _wrapped(font: Font, text: String, r: Rect2) -> float:
	var words := text.split(" ")
	if words.size() < 2 or font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x <= SLOT - 8:
		_centered(font, text, r, 28.0, 18, Color.WHITE)
		return 52.0
	_centered(font, " ".join(words.slice(0, words.size() - 1)), r, 22.0, 18, Color.WHITE)
	_centered(font, words[-1], r, 41.0, 18, Color.WHITE)
	return 60.0


func _centered(font: Font, text: String, r: Rect2, y: float, fs: int, c: Color) -> void:
	while fs > 11 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > r.size.x - 6:
		fs -= 1
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	draw_string(font, r.position + Vector2(maxf(3.0, (r.size.x - w) * 0.5), y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, c)
