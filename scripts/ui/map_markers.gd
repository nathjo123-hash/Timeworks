class_name MapMarkers
extends RefCounted
## How each place is drawn on the map and the compass.

const COLOURS := {"home": Color(1.0, 0.85, 0.4), "totem": Color(1.0, 0.6, 0.3), "time_machine": Color(0.4, 0.82, 1.0),
	"grave": Color(0.95, 0.95, 1.0), "pin": Color(1.0, 0.35, 0.35), "trader": Color(0.6, 0.95, 0.6)}
const NAMES := {"home": "Bed", "totem": "Tribe", "time_machine": "Time machine", "grave": "Your things", "pin": "Pin", "trader": "Trader"}


static func draw(on: CanvasItem, kind: String, at: Vector2, r: float) -> void:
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
		"grave":
			on.draw_rect(Rect2(at + Vector2(-k * 0.2, -k), Vector2(k * 0.4, k * 2.0)), c)
			on.draw_rect(Rect2(at + Vector2(-k * 0.7, -k * 0.55), Vector2(k * 1.4, k * 0.4)), c)
		_:
			on.draw_circle(at, k * 0.7, c, true, -1.0, true)
