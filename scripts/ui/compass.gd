class_name Compass
extends Control
## A strip along the top: which way you're looking, and how far the places that matter are.

const VIEW := 2.2      # radians the strip covers
const POINTS := ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]

var yaw := 0.0         # the camera's
var from := Vector3.ZERO
var places: Array = []  # {kind, pos}
var _shown := INF


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(560, 86)


## The bearing of a direction on the ground: 0 is north (-z), a quarter turn is east (+x).
static func bearing(d: Vector3) -> float:
	return atan2(d.x, -d.z)


func show_from(p: Vector3, camera_yaw: float, list: Array) -> void:
	from = p
	yaw = camera_yaw
	places = list
	queue_redraw()


func _draw() -> void:
	var w := size.x
	var font := get_theme_default_font()
	draw_rect(Rect2(0, 0, w, 34), Color(0.08, 0.06, 0.05, 0.5))
	var ahead := -yaw
	for i in 24:
		var x := _x(i * TAU / 24.0 - ahead)
		if x < 0.0:
			continue
		var fade := clampf(1.0 - absf(x - w * 0.5) / (w * 0.5), 0.0, 1.0)
		if i % 3 == 0:
			var t: String = POINTS[i / 3]
			var fs := 26 if t.length() == 1 else 18
			var tw := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			draw_string(font, Vector2(x - tw * 0.5, 26), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs,
				Color(1.0, 0.6, 0.4, 0.3 + fade) if t == "N" else Color(1, 1, 1, 0.2 + fade * 0.8))
		else:
			draw_line(Vector2(x, 12), Vector2(x, 22), Color(1, 1, 1, 0.15 + fade * 0.4), 2.0)
	draw_colored_polygon(PackedVector2Array([Vector2(w * 0.5 - 7, 34), Vector2(w * 0.5 + 7, 34), Vector2(w * 0.5, 26)]), Color(1.0, 0.85, 0.4))
	var used := []
	for p in places:
		var d: Vector3 = p["pos"] - from
		d.y = 0.0
		if d.length() < 6.0:
			continue
		# Places off to the side or behind wait at the nearer end.
		var x := w * 0.5 + clampf(wrapf(bearing(d) - ahead, -PI, PI) / VIEW, -0.5, 0.5) * (w - 32.0)
		# Places in the same direction stand side by side.
		var push := 40.0 if x < w * 0.5 else -40.0
		while used.any(func(u: float) -> bool: return absf(u - x) < 38.0) and used.size() < 12:
			x += push
			used.append(x - push)
		used.append(x)
		MapMarkers.draw(self, p["kind"], Vector2(x, 50), 15.0)
		var t := "%d m" % int(d.length()) if d.length() < 1000.0 else "%.1f km" % (d.length() / 1000.0)
		var tw := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		draw_string_outline(font, Vector2(x - tw * 0.5, 82), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 5, Color(0, 0, 0, 0.8))
		draw_string(font, Vector2(x - tw * 0.5, 82), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)


func _x(a: float) -> float:
	var k := wrapf(a, -PI, PI) / VIEW
	return size.x * (0.5 + k) if absf(k) <= 0.5 else -1.0
