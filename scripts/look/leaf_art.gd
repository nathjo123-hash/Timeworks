class_name LeafArt
extends RefCounted
## The picture every tree and bush cuts its leaves from, drawn once when the game starts: four squares holding
## a spray of broad leaves, a pine bough, a palm frond and a sprig of small leaves. Light is how bright each
## bit of leaf is; the rest is see-through.

const TILE := 256
const WIDE := TILE * 2
enum {BROAD, BOUGH, FROND, SPRIG}

static var _tex: ImageTexture


static func texture() -> ImageTexture:
	if _tex == null:
		var px := PackedByteArray()
		px.resize(WIDE * WIDE * 2)
		for i in WIDE * WIDE:
			px[i * 2] = 150          # so the edges of leaves never bleed dark
		_broad(px)
		_bough(px)
		_frond(px)
		_sprig(px)
		var im := Image.create_from_data(WIDE, WIDE, false, Image.FORMAT_LA8, px)
		im.generate_mipmaps()
		_tex = ImageTexture.create_from_image(im)
	return _tex


## Where a corner of tile t is on the picture. Cut-outs are marked by being 2 further along (see FOLIAGE).
static func uv(t: int, x: float, y: float) -> Vector2:
	return Vector2(2.0 + (float(t % 2) + clampf(x, 0.01, 0.99)) * 0.5, (float(t / 2) + clampf(y, 0.01, 0.99)) * 0.5)


## One leaf: from `at` along `way`, both in tile units (0 to 1).
static func _leaf(px: PackedByteArray, t: int, at: Vector2, way: Vector2, long: float, half: float, tone: float, blunt := 1.0) -> void:
	way = way.normalized()
	var side := Vector2(-way.y, way.x)
	var tip := at + way * long
	var lo := (Vector2(minf(at.x, tip.x), minf(at.y, tip.y)) - Vector2.ONE * half) * TILE
	var hi := (Vector2(maxf(at.x, tip.x), maxf(at.y, tip.y)) + Vector2.ONE * half) * TILE
	var ox := (t % 2) * TILE
	var oy := (t / 2) * TILE
	for y in range(clampi(int(lo.y), 1, TILE - 2), clampi(int(hi.y) + 1, 1, TILE - 2) + 1):
		for x in range(clampi(int(lo.x), 1, TILE - 2), clampi(int(hi.x) + 1, 1, TILE - 2) + 1):
			var d := Vector2(x + 0.5, y + 0.5) / TILE - at
			var u := d.dot(way) / long
			if u < 0.0 or u > 1.0:
				continue
			var s := d.dot(side)
			var w := half * pow(sin(PI * pow(u, 0.75)), blunt)
			if absf(s) > w:
				continue
			# A pale rib, one half lighter than the other, darker towards the stalk.
			var rib := smoothstep(0.012, 0.0, absf(s)) * (1.0 - u) * 0.22
			var light := tone * (0.46 + 0.62 * u) * (1.07 if s > 0.0 else 0.9) + rib
			var i := ((oy + y) * WIDE + ox + x) * 2
			px[i] = clampi(int(light * 200.0), 0, 255)
			px[i + 1] = 255


static func _broad(px: PackedByteArray) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	# From the outside in, so the leaves in the middle lie on top.
	for ring in 4:
		var n: int = [17, 14, 10, 6][ring]
		var r: float = [0.27, 0.19, 0.1, 0.02][ring]
		for i in n:
			var a := (i + rng.randf() * 0.7) * TAU / n + ring
			var out := Vector2(cos(a), sin(a))
			_leaf(px, BROAD, Vector2(0.5, 0.5) + out * r, out.rotated(rng.randf_range(-0.55, 0.55)), rng.randf_range(0.17, 0.235), rng.randf_range(0.048, 0.062), rng.randf_range(0.72, 1.12) * (0.82 + ring * 0.07), 0.8)


static func _bough(px: PackedByteArray) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 23
	# A stem up the middle with side shoots, each a narrow brush of needles with daylight between it and the next.
	for i in 9:
		var y := 0.0 + i * 0.094
		for side in [-1.0, 1.0]:
			var long := (0.47 - 0.4 * pow(y, 1.6)) * rng.randf_range(0.88, 1.08)
			var from := Vector2(0.5, y)
			var way := Vector2(side, 0.62).normalized()
			var count := int(long * 60.0)
			for k in count:
				var u := float(k) / count
				for turn in [-0.8, 0.8, 0.0]:
					_leaf(px, BOUGH, from + way * long * u, way.rotated(turn + rng.randf_range(-0.2, 0.2)), 0.066 * (1.0 - u * 0.35), 0.0115, (0.62 + 0.5 * u) * rng.randf_range(0.85, 1.15), 0.5)
	for k in 26:
		_leaf(px, BOUGH, Vector2(0.5, 0.05 + k * 0.034), Vector2(rng.randf_range(-0.7, 0.7), 1), 0.07, 0.012, rng.randf_range(0.8, 1.15), 0.5)


static func _frond(px: PackedByteArray) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 17:
		var y := 0.03 + i * 0.053
		for side in [-1.0, 1.0]:
			var long := 0.46 * pow(sin(PI * clampf(0.16 + y * 0.8, 0.0, 1.0)), 0.7)
			_leaf(px, FROND, Vector2(0.5, y), Vector2(side, 0.62 + y * 0.8), long, 0.021, rng.randf_range(0.75, 1.1), 0.6)
	_leaf(px, FROND, Vector2(0.5, 0.0), Vector2(0, 1), 0.98, 0.013, 1.2, 0.3)


static func _sprig(px: PackedByteArray) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	for i in 11:
		var a := i * TAU / 11.0 + rng.randf() * 0.35
		var way := Vector2(cos(a), sin(a))
		for k in 5:
			var p := Vector2(0.5, 0.5) + way * (0.06 + k * 0.075)
			for side in [-1.0, 1.0]:
				_leaf(px, SPRIG, p, way.rotated(side * rng.randf_range(0.6, 1.0)), rng.randf_range(0.085, 0.115), rng.randf_range(0.027, 0.034), rng.randf_range(0.7, 1.12), 0.75)
		_leaf(px, SPRIG, Vector2(0.5, 0.5) + way * 0.36, way, 0.11, 0.032, 1.08, 0.75)
	for i in 9:
		_leaf(px, SPRIG, Vector2(0.5, 0.5), Vector2(cos(i * 2.4), sin(i * 2.4)), 0.11, 0.035, rng.randf_range(0.85, 1.12), 0.75)
