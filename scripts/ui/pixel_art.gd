class_name PixelArt
extends RefCounted
## A tiny painter for pixel art. Shapes are laid down on a 32 x 32 grid; each knows how round it is, so light from the
## top left falls on it in six hard steps, dark tones lean to blue and light ones to yellow, and every shape
## gets a dark edge where it crosses another. finish() draws the outline. It only touches plain numbers and an Image,
## so it is safe on a worker thread.

const N := 32
const LIGHT := Vector3(-0.5, -0.62, 0.6)
const TONES := 6

var _col := PackedColorArray()
var _tone := PackedFloat32Array()     # -1 where nothing is painted yet
var _seed := 7


func _init() -> void:
	_col.resize(N * N)
	_tone.resize(N * N)
	_tone.fill(-1.0)


static func noise(x: int, y: int, s := 0) -> float:
	return float(absi((x * 374761393 + y * 668265263 + s * 974711) * 1274126177 >> 13) % 1000) / 1000.0


## One of the steps from dark to light of a colour: 0 darkest, 3 the colour itself, 5 brightest.
static func shade(c: Color, tone: float) -> Color:
	var t := clampf(tone, 0.0, TONES - 1.0)
	if t < 3.0:
		var u := (3.0 - t) / 3.0
		var dark := Color(c.r * 0.3, c.g * 0.28, c.b * 0.38 + 0.03)
		return c.lerp(dark, u * 0.92)
	return c.lerp(Color(minf(c.r * 1.3 + 0.3, 1.0), minf(c.g * 1.3 + 0.27, 1.0), minf(c.b * 1.25 + 0.17, 1.0)), (t - 3.0) / 2.0 * 0.8)


func _put(x: int, y: int, c: Color, tone: float) -> void:
	if x >= 0 and y >= 0 and x < N and y < N:
		_col[y * N + x] = c
		_tone[y * N + x] = tone


## Lit tone of a surface facing n. gloss sharpens the light, as on metal.
func _lit(n: Vector3, gloss: float) -> float:
	var l := n.normalized().dot(LIGHT.normalized())
	var t := 1.0 + 3.0 * maxf(l, 0.0) + minf(l, 0.0) * 0.8
	if gloss > 0.0:
		t += gloss * (2.4 * smoothstep(0.82, 0.97, l) - 1.3 * smoothstep(0.6, 0.1, l))
	return t


## Lays a shape down. far says how far inside a point is (in pixels, below 0 outside), facing which way it looks.
func _cover(x0: float, y0: float, x1: float, y1: float, c: Color, far: Callable, facing: Callable, gloss: float, rough: float, edge: bool) -> void:
	_seed += 1
	for y in range(maxi(0, floori(y0) - 1), mini(N, ceili(y1) + 2)):
		for x in range(maxi(0, floori(x0) - 1), mini(N, ceili(x1) + 2)):
			var p := Vector2(x + 0.5, y + 0.5)
			var d: float = far.call(p)
			if d >= 0.0:
				var t := _lit(facing.call(p, d), gloss)
				if rough > 0.0:
					t += (noise(x, y, _seed) - 0.5) * rough * 3.0
				_put(x, y, c, roundf(t))
			elif edge and d > -1.0 and _tone[y * N + x] >= 0.0:
				_tone[y * N + x] = maxf(0.0, _tone[y * N + x] - 2.0)      # a shadow on whatever is behind


## A ball or an egg: middle, half width, half height, and how far it leans.
func ball(x: float, y: float, rx: float, ry: float, c: Color, gloss := 0.0, rough := 0.0, lean := 0.0, edge := true) -> void:
	var m := Vector2(x, y)
	var r := maxf(rx, ry)
	_cover(x - r, y - r, x + r, y + r, c,
		func(p: Vector2) -> float: return (1.0 - ((p - m).rotated(-lean) / Vector2(rx, ry)).length()) * minf(rx, ry),
		func(p: Vector2, _d: float) -> Vector3:
			var q := (p - m).rotated(-lean) / Vector2(rx, ry)
			var out := q.rotated(lean)
			return Vector3(out.x, out.y, sqrt(maxf(0.0, 1.0 - q.length_squared()))),
		gloss, rough, edge)


## A round rod along points [x, y, x, y...], w0 thick at the start and w1 at the end.
func rod(points: Array, w0: float, w1: float, c: Color, gloss := 0.0, rough := 0.0, edge := true) -> void:
	var pts := _pairs(points)
	var lo := pts[0]
	var hi := pts[0]
	var total := 0.0
	for i in pts.size():
		lo = lo.min(pts[i])
		hi = hi.max(pts[i])
		if i > 0:
			total += pts[i].distance_to(pts[i - 1])
	var w := maxf(w0, w1) * 0.5
	var near := func(p: Vector2) -> Array:        # [how far inside, the way out from the middle]
		var best := [-99.0, Vector2.ZERO, 1.0]
		var gone := 0.0
		for i in pts.size() - 1:
			var q := Geometry2D.get_closest_point_to_segment(p, pts[i], pts[i + 1])
			var half := maxf(lerpf(w0, w1, (gone + q.distance_to(pts[i])) / maxf(total, 0.01)) * 0.5, 0.5)
			var d := half - p.distance_to(q)
			if d > best[0]:
				best = [d, p - q, half]
			gone += pts[i].distance_to(pts[i + 1])
		return best
	_cover(lo.x - w, lo.y - w, hi.x + w, hi.y + w, c,
		func(p: Vector2) -> float: return near.call(p)[0],
		func(p: Vector2, _d: float) -> Vector3:
			var b: Array = near.call(p)
			var o: Vector2 = b[1] / b[2]
			return Vector3(o.x, o.y, sqrt(maxf(0.05, 1.0 - o.length_squared()))),
		gloss, rough, edge)


## An upright cylinder, a little domed at top and bottom.
func drum(x0: float, y0: float, x1: float, y1: float, c: Color, gloss := 0.0, dome := 1.6, edge := true) -> void:
	var m := (x0 + x1) * 0.5
	var w := (x1 - x0) * 0.5
	_cover(x0, y0 - dome, x1, y1 + dome, c,
		func(p: Vector2) -> float:
			var o := absf(p.x - m) / w
			var bulge := dome * sqrt(maxf(0.0, 1.0 - o * o))
			return minf(w - absf(p.x - m), minf(p.y - (y0 - bulge), y1 + bulge - p.y)),
		func(p: Vector2, _d: float) -> Vector3:
			var o := (p.x - m) / w
			return Vector3(o, -0.35 if p.y > y0 else -0.8, sqrt(maxf(0.05, 1.0 - o * o))),
		gloss, 0.0, edge)


## A flat-topped piece with bevelled edges, any outline.
func slab(points: Array, c: Color, bevel := 1.6, gloss := 0.0, rough := 0.0, edge := true) -> void:
	var pts := _pairs(points)
	var box := _box(pts)
	_cover(box.position.x, box.position.y, box.end.x, box.end.y, c,
		func(p: Vector2) -> float: return _inside(p, pts),
		func(p: Vector2, d: float) -> Vector3:
			if d >= bevel:
				return Vector3(-0.12, -0.2, 1.0)
			var out := Vector2.ZERO
			var best := 99.0
			for i in pts.size():
				var q := Geometry2D.get_closest_point_to_segment(p, pts[i], pts[(i + 1) % pts.size()])
				if p.distance_to(q) < best:
					best = p.distance_to(q)
					out = q - p
			out = out.normalized()
			return Vector3(out.x, out.y, 0.55),
		gloss, rough, edge)


## A piece all of one tone (0 dark to 5 light): the facet of a crystal, the side of a block.
func face(points: Array, c: Color, tone := 3.0, rough := 0.0, edge := false) -> void:
	var pts := _pairs(points)
	var box := _box(pts)
	_seed += 1
	for y in range(maxi(0, floori(box.position.y) - 1), mini(N, ceili(box.end.y) + 2)):
		for x in range(maxi(0, floori(box.position.x) - 1), mini(N, ceili(box.end.x) + 2)):
			var d := _inside(Vector2(x + 0.5, y + 0.5), pts)
			if d >= 0.0:
				_put(x, y, c, roundf(tone + (noise(x, y, _seed) - 0.5) * rough * 3.0))
			elif edge and d > -1.0 and _tone[y * N + x] >= 0.0:
				_tone[y * N + x] = maxf(0.0, _tone[y * N + x] - 2.0)


## A line one pixel wide.
func line(points: Array, c: Color, tone := 3.0) -> void:
	for i in range(0, points.size() - 2, 2):
		var a := Vector2(points[i], points[i + 1])
		var b := Vector2(points[i + 2], points[i + 3])
		var steps := int(maxf(absf(b.x - a.x), absf(b.y - a.y)))
		for k in steps + 1:
			var p := a.lerp(b, float(k) / maxi(steps, 1))
			_put(roundi(p.x), roundi(p.y), c, tone)


## Single pixels: [x, y, x, y...].
func dots(points: Array, c: Color, tone := 3.0) -> void:
	for i in range(0, points.size(), 2):
		_put(points[i], points[i + 1], c, tone)


## Makes what is already painted under a line darker or lighter: creases, seams, grain.
func crease(points: Array, by := -1.0) -> void:
	for i in range(0, points.size() - 2, 2):
		var a := Vector2(points[i], points[i + 1])
		var b := Vector2(points[i + 2], points[i + 3])
		var steps := int(maxf(absf(b.x - a.x), absf(b.y - a.y)))
		for k in steps + 1:
			var p := a.lerp(b, float(k) / maxi(steps, 1))
			var at := roundi(p.y) * N + roundi(p.x)
			if p.x >= 0.0 and p.y >= 0.0 and p.x < N - 0.5 and p.y < N - 0.5 and _tone[at] >= 0.0:
				_tone[at] = clampf(_tone[at] + by, 0.0, TONES - 1.0)


## The finished picture, with a dark outline in the colours it surrounds.
func finish() -> Image:
	var img := Image.create(N, N, false, Image.FORMAT_RGBA8)
	for y in N:
		for x in N:
			var i := y * N + x
			if _tone[i] >= 0.0:
				img.set_pixel(x, y, shade(_col[i], _tone[i]))
				continue
			for q in [[0, -1], [-1, 0], [1, 0], [0, 1]]:
				var a: int = x + q[0]
				var b: int = y + q[1]
				if a >= 0 and b >= 0 and a < N and b < N and _tone[b * N + a] >= 0.0:
					var c := _col[b * N + a]
					img.set_pixel(x, y, Color(c.r * 0.2 + 0.03, c.g * 0.17 + 0.025, c.b * 0.22 + 0.05))
					break
	return img


static func _pairs(points: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(0, points.size(), 2):
		out.append(Vector2(points[i], points[i + 1]))
	return out


static func _box(pts: PackedVector2Array) -> Rect2:
	var r := Rect2(pts[0], Vector2.ZERO)
	for p in pts:
		r = r.expand(p)
	return r


static func _inside(p: Vector2, pts: PackedVector2Array) -> float:
	var best := 99.0
	for i in pts.size():
		best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, pts[i], pts[(i + 1) % pts.size()])))
	return best if Geometry2D.is_point_in_polygon(p, pts) else -best
