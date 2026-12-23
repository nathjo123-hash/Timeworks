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


static var _style: StyleBoxFlat


static func _slot_style() -> StyleBoxFlat:
	if _style == null:
		_style = StyleBoxFlat.new()
		_style.bg_color = Color(0.13, 0.11, 0.09, 0.72)
		_style.border_color = Color(0.62, 0.51, 0.35, 0.9)
		_style.set_border_width_all(3)
		_style.set_corner_radius_all(14)
	return _style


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
		draw_style_box(_slot_style(), r)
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
			draw_string(font, r.position + Vector2(SLOT - 66, 26), str(s["count"]), HORIZONTAL_ALIGNMENT_RIGHT, 60, 22, Color.WHITE)
