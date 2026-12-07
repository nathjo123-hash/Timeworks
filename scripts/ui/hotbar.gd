class_name Hotbar
extends Control
## The first six bag slots along the bottom of the screen. Tap one to use it.

const SLOT := 112.0
const GAP := 10.0

var inventory: Inventory


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(Inventory.HOTBAR * SLOT + (Inventory.HOTBAR - 1) * GAP, SLOT)
	if inventory:
		inventory.changed.connect(queue_redraw)


func slot_at(global_pos: Vector2) -> int:
	if not get_global_rect().has_point(global_pos):
		return -1
	var x := global_pos.x - global_position.x
	var i := int(x / (SLOT + GAP))
	if i < 0 or i >= Inventory.HOTBAR or x - i * (SLOT + GAP) > SLOT:
		return -1
	return i


func _draw() -> void:
	var font := get_theme_default_font()
	for i in Inventory.HOTBAR:
		var r := Rect2(i * (SLOT + GAP), 0, SLOT, SLOT)
		draw_rect(r, Color(0, 0, 0, 0.45))
		draw_rect(r, Color(1, 1, 1, 0.6), false, 2.0)
		var s = inventory.slots[i] if inventory else null
		if s == null:
			continue
		ItemIcons.draw(self, s["id"], Rect2(r.position + Vector2(SLOT * 0.17, 8), Vector2(SLOT * 0.66, SLOT * 0.62)))
		var name := ItemDB.item_name(s["id"])
		var fs := 18
		var w := font.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(font, r.position + Vector2((SLOT - minf(w, SLOT - 6)) * 0.5, SLOT - 8), name,
			HORIZONTAL_ALIGNMENT_LEFT, SLOT - 6, fs, Color.WHITE)
		if s["count"] > 1:
			draw_string(font, r.position + Vector2(SLOT - 40, 26), str(s["count"]), HORIZONTAL_ALIGNMENT_RIGHT, 34, 22, Color.WHITE)
