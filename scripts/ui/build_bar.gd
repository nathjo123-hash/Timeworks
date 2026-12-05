class_name BuildBar
extends Control
## Bottom bar shown in build mode: one cell per piece, then Turn, Remove and Done.

signal pressed(action: String)

const SLOT := 112.0
const GAP := 8.0
const EXTRA := ["turn", "remove", "done"]
const EXTRA_LABELS := {"turn": "Turn", "remove": "Remove", "done": "Done"}

var inventory: Inventory
var research: Research
var selected := "foundation"
var removing := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	refit()
	if inventory:
		inventory.changed.connect(queue_redraw)


## Sizes the bar for the pieces research has opened.
func refit() -> void:
	var n := cells().size()
	size = Vector2(n * SLOT + (n - 1) * GAP, SLOT)
	queue_redraw()


func cells() -> Array:
	return BuildPieces.available(research) + EXTRA


func action_at(global_pos: Vector2) -> String:
	if not visible or not get_global_rect().has_point(global_pos):
		return ""
	var x := global_pos.x - global_position.x
	var i := int(x / (SLOT + GAP))
	var list := cells()
	if i < 0 or i >= list.size() or x - i * (SLOT + GAP) > SLOT:
		return ""
	return list[i]


func _draw() -> void:
	var font := get_theme_default_font()
	var list := cells()
	for i in list.size():
		var id: String = list[i]
		var r := Rect2(i * (SLOT + GAP), 0, SLOT, SLOT)
		var is_piece := BuildPieces.is_piece(id)
		var chosen := (is_piece and id == selected and not removing) or (id == "remove" and removing)
		draw_rect(r, Color(0.15, 0.35, 0.15, 0.75) if chosen else Color(0, 0, 0, 0.5))
		draw_rect(r, Color(1, 1, 1, 0.9 if chosen else 0.5), false, 3.0 if chosen else 2.0)
		var title: String = BuildPieces.PIECES[id]["name"] if is_piece else EXTRA_LABELS[id]
		_centered(font, title, r, 30.0, 19, Color.WHITE)
		if is_piece:
			var ok := BuildPieces.can_afford(id, inventory) if inventory else false
			var cost: Dictionary = BuildPieces.PIECES[id]["cost"]
			var y := 56.0
			for item in cost:
				var line := "%d %s" % [cost[item], ItemDB.item_name(item)]
				_centered(font, line, r, y, 15, Color(0.75, 1.0, 0.75) if ok else Color(1.0, 0.65, 0.6))
				y += 19.0


func _centered(font: Font, text: String, r: Rect2, y: float, fs: int, c: Color) -> void:
	var w := minf(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x, SLOT - 6)
	draw_string(font, r.position + Vector2((SLOT - w) * 0.5, y), text, HORIZONTAL_ALIGNMENT_LEFT, SLOT - 6, fs, c)
