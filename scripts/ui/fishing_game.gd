class_name FishingGame
extends Control
## Catching a fish: wait for the bite, tap to strike, then hold and let go of the button to keep the marker on
## the fish until it's landed. The rules are in step(), away from the drawing, so they can be tested.

signal landed(fish: String, size: float)
signal lost(why: String)

const RARE := [["coelacanth", 0.01, 25], ["golden_carp", 0.03, 15], ["river_salmon", 0.1, 8], ["silver_trout", 0.2, 3]]    # item, chance, Fishing level
const BITE := 1.1          # how long you have to strike

var stage := ""            # "", "wait", "bite" or "reel"
var fish := "raw_fish"
var steady := 0            # ranks of the Steady hand perk
var held := Callable()     # () -> bool: is the button down?
var mark := 0.2            # you, 0 to 1
var spot := 0.5            # the fish
var caught := 0.35
var _speed := 0.0
var _goal := 0.5
var _left := 0.0
var _t := 0.0
var _rng := RandomNumberGenerator.new()


static func pick(rng: RandomNumberGenerator, level: int, luck: float) -> String:
	for r in RARE:
		if level >= int(r[2]) and rng.randf() < float(r[1]) * luck:
			return r[0]
	return "raw_fish"


## How hard this one fights, and how wide your marker is.
static func fight(id: String) -> float:
	return {"silver_trout": 1.25, "river_salmon": 1.5, "golden_carp": 1.8, "coelacanth": 2.1}.get(id, 1.0)


func width() -> float:
	return clampf(0.27 - 0.035 * (fight(fish) - 1.0) * 2.0 + 0.03 * steady, 0.16, 0.42)


func cast(level: int, luck: float) -> void:
	fish = pick(_rng, level, luck)
	stage = "wait"
	_left = _rng.randf_range(1.2, 3.2)
	mark = 0.2
	spot = 0.45
	caught = 0.35
	_speed = 0.0
	visible = true


func stop() -> void:
	stage = ""
	visible = false


## The button was pressed. Returns false when there is nothing going on.
func tap() -> bool:
	match stage:
		"wait":
			stop()
			lost.emit("Too soon! Wait for the bite")
		"bite":
			stage = "reel"
			_t = 0.0
		"reel":
			pass
		_:
			return false
	return true


func step(delta: float, down: bool) -> void:
	_t += delta
	match stage:
		"wait":
			_left -= delta
			if _left <= 0.0:
				stage = "bite"
				_left = BITE
		"bite":
			_left -= delta
			if _left <= 0.0:
				stop()
				lost.emit("It got away. Tap as soon as it bites")
		"reel":
			_speed += (1.9 if down else -1.7) * delta
			_speed = clampf(_speed, -0.85, 0.85)
			mark += _speed * delta
			if mark < 0.0 or mark > 1.0:
				mark = clampf(mark, 0.0, 1.0)
				_speed = -_speed * 0.25
			_left -= delta
			if _left <= 0.0:
				_goal = _rng.randf_range(0.1, 0.9)
				_left = _rng.randf_range(0.7, 1.7) / fight(fish)
			spot = move_toward(spot, _goal, 0.34 * fight(fish) * delta)
			var on := absf(mark - spot) < width() * 0.5
			caught += (0.3 if on else -0.17) * delta
			if caught >= 1.0:
				var f := fish
				stop()
				landed.emit(f, _rng.randf())
			elif caught <= 0.0:
				stop()
				lost.emit("It slipped the hook")


func _process(delta: float) -> void:
	if stage == "":
		return
	step(delta, held.is_valid() and held.call())
	queue_redraw()


func _draw() -> void:
	var font := ThemeDB.fallback_font
	var w := size.x
	if stage == "wait" or stage == "bite":
		var bite := stage == "bite"
		var c := Vector2(w * 0.5, size.y * 0.42)
		draw_circle(c, 62.0 + (6.0 * sin(_t * 26.0) if bite else 0.0), Color(0.05, 0.09, 0.14, 0.85), true, -1.0, true)
		draw_arc(c, 62.0, 0.0, TAU, 40, Color(1.0, 0.75, 0.25) if bite else Color(0.5, 0.75, 0.95, 0.8), 4.0, true)
		var dip := 14.0 if bite else 5.0 * sin(_t * 2.4)
		draw_line(c + Vector2(-34, 16), c + Vector2(34, 16), Color(0.5, 0.75, 0.95), 3.0)
		draw_circle(c + Vector2(0, 6 + dip), 13.0, Color(0.9, 0.25, 0.2), true, -1.0, true)
		draw_circle(c + Vector2(0, -1 + dip), 9.0, Color(0.97, 0.95, 0.9), true, -1.0, true)
		var words := "Strike!" if bite else "Wait for the bite..."
		draw_string_outline(font, Vector2(0, size.y - 14), words, HORIZONTAL_ALIGNMENT_CENTER, w, 34, 10, Color(0, 0, 0, 0.8))
		draw_string(font, Vector2(0, size.y - 14), words, HORIZONTAL_ALIGNMENT_CENTER, w, 34, Color(1.0, 0.8, 0.35) if bite else Color.WHITE)
		return
	var bar := Rect2(30, size.y * 0.36, w - 60, 62)
	draw_rect(bar.grow(8), Color(0.05, 0.07, 0.1, 0.88))
	draw_rect(bar, Color(0.13, 0.3, 0.42))
	var on := absf(mark - spot) < width() * 0.5
	var ww := width() * bar.size.x
	var m := Rect2(bar.position.x + mark * bar.size.x - ww * 0.5, bar.position.y, ww, bar.size.y).intersection(bar)
	draw_rect(m, Color(0.4, 0.9, 0.5, 0.55) if on else Color(0.95, 0.85, 0.5, 0.4))
	draw_rect(m, Color(1, 1, 1, 0.8), false, 3.0)
	var at := Vector2(bar.position.x + spot * bar.size.x, bar.get_center().y)
	var way := -1.0 if _goal < spot else 1.0
	var c: Color = ItemDB.colour(fish)
	draw_colored_polygon(PackedVector2Array([at + Vector2(-20 * way, 0), at + Vector2(-36 * way, -13), at + Vector2(-36 * way, 13)]), c.darkened(0.2))
	draw_set_transform(at, 0.0, Vector2(1.0, 0.55))
	draw_circle(Vector2.ZERO, 25.0, c, true, -1.0, true)
	draw_set_transform(Vector2.ZERO)
	draw_circle(at + Vector2(13 * way, -4), 3.5, Color(0.05, 0.05, 0.08))
	var p := Rect2(bar.position.x, bar.end.y + 18, bar.size.x, 16)
	draw_rect(p, Color(0.05, 0.07, 0.1, 0.88))
	draw_rect(Rect2(p.position, Vector2(p.size.x * clampf(caught, 0.0, 1.0), p.size.y)), Color(0.95, 0.35, 0.25).lerp(Color(0.4, 0.9, 0.5), caught))
	var words := "Hold to pull right, let go to drift left"
	draw_string_outline(font, Vector2(0, bar.position.y - 18), words, HORIZONTAL_ALIGNMENT_CENTER, w, 28, 8, Color(0, 0, 0, 0.8))
	draw_string(font, Vector2(0, bar.position.y - 18), words, HORIZONTAL_ALIGNMENT_CENTER, w, 28, Color.WHITE)
