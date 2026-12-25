class_name MapMarkers
extends RefCounted
## How each place is drawn on the map and the compass.

const COLOURS := {"home": Color(1.0, 0.85, 0.4), "totem": Color(1.0, 0.6, 0.3), "time_machine": Color(0.4, 0.82, 1.0),
	"grave": Color(0.95, 0.95, 1.0), "pin": Color(1.0, 0.35, 0.35), "trader": Color(0.6, 0.95, 0.6), "boss": Color(1.0, 0.3, 0.2), "raid": Color(1.0, 0.2, 0.15), "rocket": Color(0.95, 0.95, 1.0), "treasure_isle": Color(1.0, 0.82, 0.3), "page": Color(1.0, 0.92, 0.7), "old_ruin": Color(0.72, 0.6, 1.0), "rival": Color(0.9, 0.55, 1.0), "waystone": Color(0.45, 0.85, 1.0), "sunken": Color(0.4, 0.75, 0.9)}
const NAMES := {"home": "Bed", "totem": "Tribe", "time_machine": "Time machine", "grave": "Your things", "pin": "Pin", "trader": "Trader", "boss": "Great enemy", "raid": "Raiders", "rocket": "Rocket", "treasure_isle": "Treasure", "page": "Ada's page", "old_ruin": "Old ruin", "rival": "A stranger", "waystone": "Waystone", "sunken": "Sunken wreck"}


static func draw(on: CanvasItem, kind: String, at: Vector2, r: float) -> void:
	if kind == "cave":   # a dark arch
		on.draw_circle(at, r + 2.0, Color(0.15, 0.11, 0.08, 0.85), true, -1.0, true)
		on.draw_circle(at, r, Color(0.62, 0.6, 0.58), true, -1.0, true)
		on.draw_circle(at + Vector2(0, -r * 0.05), r * 0.55, Color(0.08, 0.07, 0.09), true, -1.0, true)
		on.draw_rect(Rect2(at + Vector2(-r * 0.55, -r * 0.05), Vector2(r * 1.1, r * 0.65)), Color(0.08, 0.07, 0.09))
		on.draw_arc(at, r, 0.0, TAU, 24, Color(0.97, 0.93, 0.82), 2.5, true)
		return
	if WorldMap.SITE_ITEM.has(kind):
		on.draw_circle(at, r + 2.0, Color(0.15, 0.11, 0.08, 0.85), true, -1.0, true)
		on.draw_circle(at, r, ItemDB.colour(WorldMap.SITE_ITEM[kind]), true, -1.0, true)
		on.draw_arc(at, r, 0.0, TAU, 24, Color(0.97, 0.93, 0.82), 2.5, true)
		if kind == "rift":
			on.draw_arc(at, r, 0.0, TAU, 24, Color(0.75, 0.4, 1.0), 3.0, true)
		return
	var c: Color = COLOURS.get(kind, Color.WHITE)
	var dark := Color(0.08, 0.06, 0.05, 0.9)
	on.draw_circle(at, r, dark, true, -1.0, true)
	on.draw_arc(at, r - 1.0, 0.0, TAU, 28, c, 2.5, true)
	var k := r * 0.55
	match kind:
		"home":
			on.draw_colored_polygon(PackedVector2Array([at + Vector2(-k, 0), at + Vector2(0, -k), at + Vector2(k, 0)]), c)
			on.draw_rect(Rect2(at + Vector2(-k * 0.7, 0), Vector2(k * 1.4, k * 0.9)), c)
		"totem":
			on.draw_rect(Rect2(at + Vector2(-k * 0.35, -k), Vector2(k * 0.7, k * 2.0)), c)
			on.draw_rect(Rect2(at + Vector2(-k, -k * 0.7), Vector2(k * 2.0, k * 0.5)), c)
		"time_machine":
			on.draw_arc(at, k, 0.0, TAU, 20, c, 2.5, true)
			on.draw_line(at, at + Vector2(0, -k * 0.8), c, 2.5)
			on.draw_line(at, at + Vector2(k * 0.55, k * 0.3), c, 2.5)
		"rocket":
			on.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -k * 1.1), at + Vector2(k * 0.5, 0), at + Vector2(k * 0.8, k), at + Vector2(-k * 0.8, k), at + Vector2(-k * 0.5, 0)]), c)
			on.draw_circle(at + Vector2(0, -k * 0.1), k * 0.22, dark, true, -1.0, true)
		"raid":
			on.draw_line(at + Vector2(-k, -k), at + Vector2(k, k), c, 4.0)
			on.draw_line(at + Vector2(k, -k), at + Vector2(-k, k), c, 4.0)
			on.draw_line(at + Vector2(-k, k * 0.45), at + Vector2(-k * 0.45, k), c, 3.0)
			on.draw_line(at + Vector2(k, k * 0.45), at + Vector2(k * 0.45, k), c, 3.0)
		"treasure_isle":
			on.draw_line(at + Vector2(-k * 0.8, -k * 0.8), at + Vector2(k * 0.8, k * 0.8), Color(0.95, 0.25, 0.2), 5.0)
			on.draw_line(at + Vector2(k * 0.8, -k * 0.8), at + Vector2(-k * 0.8, k * 0.8), Color(0.95, 0.25, 0.2), 5.0)
		"boss":
			on.draw_circle(at + Vector2(0, -k * 0.15), k * 0.85, c, true, -1.0, true)
			on.draw_rect(Rect2(at + Vector2(-k * 0.45, k * 0.4), Vector2(k * 0.9, k * 0.5)), c)
			for x in [-1.0, 1.0]:
				on.draw_circle(at + Vector2(x * k * 0.33, -k * 0.1), k * 0.22, dark, true, -1.0, true)
		"page":
			on.draw_rect(Rect2(at + Vector2(-k * 0.65, -k * 0.85), Vector2(k * 1.3, k * 1.7)), c)
			for y in 3:
				on.draw_line(at + Vector2(-k * 0.4, -k * 0.45 + y * k * 0.45), at + Vector2(k * (0.4 if y < 2 else 0.1), -k * 0.45 + y * k * 0.45), dark, 2.0)
		"old_ruin":
			for x in [-1.0, 1.0]:
				on.draw_rect(Rect2(at + Vector2(x * k * 0.65 - k * 0.2, -k * 0.35), Vector2(k * 0.4, k * 1.2)), c)
			on.draw_rect(Rect2(at + Vector2(-k, -k * 0.8), Vector2(k * 2.0, k * 0.4)), c)
		"waystone":
			on.draw_colored_polygon(PackedVector2Array([at + Vector2(-k * 0.45, k), at + Vector2(-k * 0.35, -k * 0.7), at + Vector2(0, -k), at + Vector2(k * 0.35, -k * 0.7), at + Vector2(k * 0.45, k)]), c)
			on.draw_line(at + Vector2(0, -k * 0.5), at + Vector2(0, k * 0.5), dark, 2.0)
		"sunken":
			on.draw_colored_polygon(PackedVector2Array([at + Vector2(-k, 0), at + Vector2(k, 0), at + Vector2(k * 0.5, k * 0.6), at + Vector2(-k * 0.6, k * 0.6)]), c)
			on.draw_line(at + Vector2(0, 0), at + Vector2(-k * 0.35, -k), c, 3.0)
			on.draw_line(at + Vector2(-k, k * 0.9), at + Vector2(k, k * 0.9), c, 2.0)
		"rival":
			on.draw_circle(at + Vector2(0, -k * 0.35), k * 0.42, c, true, -1.0, true)
			on.draw_rect(Rect2(at + Vector2(-k * 0.8, -k * 0.6), Vector2(k * 1.6, k * 0.2)), c)
			on.draw_rect(Rect2(at + Vector2(-k * 0.55, k * 0.2), Vector2(k * 1.1, k * 0.7)), c)
		"grave":
			on.draw_rect(Rect2(at + Vector2(-k * 0.2, -k), Vector2(k * 0.4, k * 2.0)), c)
			on.draw_rect(Rect2(at + Vector2(-k * 0.7, -k * 0.55), Vector2(k * 1.4, k * 0.4)), c)
		_:
			on.draw_circle(at, k * 0.7, c, true, -1.0, true)
