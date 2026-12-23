class_name Trees
extends RefCounted
## Grows the trees and bushes: a tapering trunk with roots, branches that fork, and sprays of leaves at their
## ends (cut out of LeafArt). Every kind comes in a few species, and each has a lighter version for far away.
## The whole plant is one surface, so all of one species in a chunk is a single draw.

## Species of each kind. The first is the everyday one.
const KINDS := {
	"oak": ["oak", "elm", "spreading", "birch", "maple"],
	"pine": ["spruce", "fir", "scots"],
	"palm": ["palm", "tall_palm", "bent_palm"],
	"dead_tree": ["bare", "broken"],
	"bush": ["bush", "wide_bush", "blossom_bush"],
	"berry_bush": ["berry_bush"],
}
const BARK := Color(0.54, 0.4, 0.27)

var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _c := PackedColorArray()
var _uv := PackedVector2Array()
var _rng := RandomNumberGenerator.new()
var _far := false


static func grow(kind: String, species: int, far: bool) -> Array:
	var t := Trees.new()
	t._far = far
	var name: String = KINDS[kind][species]
	t._rng.seed = hash(name)
	t.call("_" + name)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = t._v
	arr[Mesh.ARRAY_NORMAL] = t._n
	arr[Mesh.ARRAY_COLOR] = t._c
	arr[Mesh.ARRAY_TEX_UV] = t._uv
	return arr


# ---- Pieces ----

func _tri(a: Vector3, b: Vector3, c: Vector3, na: Vector3, nb: Vector3, nc: Vector3, ca: Color, cb: Color, cc: Color, ua := Vector2.ZERO, ub := Vector2.ZERO, uc := Vector2.ZERO) -> void:
	_v.append(a)
	_v.append(b)
	_v.append(c)
	_n.append(na)
	_n.append(nb)
	_n.append(nc)
	_c.append(ca)
	_c.append(cb)
	_c.append(cc)
	_uv.append(ua)
	_uv.append(ub)
	_uv.append(uc)


## A limb through a list of [place, thickness]. root is how far the bottom splays into roots.
func _limb(points: Array, c: Color, sides := 7, root := 0.0, rings := Color.TRANSPARENT) -> void:
	if _far:
		sides = 4
	var hoops := []
	for i in points.size():
		var p: Vector3 = points[i][0]
		var way: Vector3 = ((points[mini(i + 1, points.size() - 1)][0] as Vector3) - (points[maxi(i - 1, 0)][0] as Vector3)).normalized()
		var x := way.cross(Vector3(0.13, 0.05, 1.0)).normalized()
		var z := x.cross(way)
		var hoop := []
		for k in sides:
			var a := k * TAU / sides
			var r: float = points[i][1]
			if root > 0.0 and i == 0:
				r *= 1.0 + root * (0.55 + 0.45 * cos(k * PI))
			var out := x * cos(a) + z * sin(a)
			hoop.append([p + out * r, out])
		hoops.append(hoop)
	for i in hoops.size() - 1:
		var dark := c.darkened(0.12) if i == 0 else c
		var next := c
		if rings.a > 0.0:
			dark = rings if i % 2 == 0 else c
			next = dark
		for k in sides:
			var a: Array = hoops[i][k]
			var b: Array = hoops[i][(k + 1) % sides]
			var d: Array = hoops[i + 1][k]
			var e: Array = hoops[i + 1][(k + 1) % sides]
			_tri(a[0], b[0], d[0], a[1], b[1], d[1], dark, dark, next)
			_tri(b[0], e[0], d[0], b[1], e[1], d[1], dark, next, next)


## A curved branch from a to b, bowing by `bow`.
func _branch(a: Vector3, b: Vector3, ra: float, rb: float, bow: Vector3, c: Color, sides := 5) -> void:
	var mid := (a + b) * 0.5 + bow
	if _far:
		_limb([[a, ra], [b, rb]], c)
		return
	_limb([[a, ra], [a.lerp(mid, 0.6), lerpf(ra, rb, 0.35)], [mid.lerp(b, 0.4), lerpf(ra, rb, 0.7)], [b, rb]], c, sides)


## A flat cut-out: tile t, centred at p, facing `face`, turned by `roll`.
func _card(t: int, p: Vector3, face: Vector3, size: float, roll: float, normal: Vector3, c: Color, tall := 1.0) -> void:
	var x := face.cross(Vector3(0.31, 1.0, 0.17)).normalized()
	var y := x.cross(face).normalized()
	var u := (x * cos(roll) + y * sin(roll)) * size * 0.5
	var w := (y * cos(roll) - x * sin(roll)) * size * 0.5 * tall
	# Dished a little, so it never vanishes edge on.
	var q := [p - u - w, p + u - w, p + u + w, p - u + w]
	var uvs := [LeafArt.uv(t, 0, 0), LeafArt.uv(t, 1, 0), LeafArt.uv(t, 1, 1), LeafArt.uv(t, 0, 1)]
	var ns := []
	for k in 4:
		ns.append((normal + (q[k] - p) * (0.55 / size)).normalized())
	_tri(q[0], q[1], q[2], ns[0], ns[1], ns[2], c, c, c, uvs[0], uvs[1], uvs[2])
	_tri(q[0], q[2], q[3], ns[0], ns[2], ns[3], c, c, c, uvs[0], uvs[2], uvs[3])


## A dark ball inside the leaves, so you can't see straight through.
func _core(p: Vector3, r: Vector3, c: Color) -> void:
	var sides := 5 if _far else 7
	var rows := 2 if _far else 4
	for j in rows:
		for k in sides:
			var q := []
			for m in [[k, j], [k + 1, j], [k + 1, j + 1], [k, j + 1]]:
				var a: float = (m[0] + 0.5 * (m[1] % 2)) * TAU / sides
				var b: float = m[1] * PI / rows
				q.append(Vector3(sin(b) * cos(a), cos(b), sin(b) * sin(a)))
			for f in [[0, 1, 2], [0, 2, 3]]:
				if (q[f[0]] - q[f[1]]).length() < 0.01 or (q[f[1]] - q[f[2]]).length() < 0.01 or (q[f[0]] - q[f[2]]).length() < 0.01:
					continue
				_tri(p + q[f[0]] * r, p + q[f[1]] * r, p + q[f[2]] * r, q[f[0]], q[f[1]], q[f[2]], c, c, c)


## Leaves massed in a ball round p. mid is the middle of the whole crown: light falls on the crown as one
## shape, brighter at the top and outside, dim underneath and within.
func _puff(p: Vector3, r: Vector3, c: Color, mid: Vector3, span: float, tile := LeafArt.BROAD, count := 24, size := 0.95, core := 0.74) -> void:
	if core > 0.0:
		_core(p, r * core * (1.3 if _far else 1.0), c.darkened(0.2 if _far or p.y > mid.y + span * 0.3 else 0.36))
	if _far:
		count = maxi(4, count / 5)
		size *= 1.35
	for i in count:
		# Spread evenly over the ball, with fewer underneath.
		var y := 1.0 - 1.75 * (i + 0.5) / count
		var a := i * 2.39996 + _rng.randf() * 0.5
		var flat := sqrt(maxf(0.0, 1.0 - y * y))
		var out := Vector3(cos(a) * flat, y, sin(a) * flat)
		var at := p + out * r * (_rng.randf_range(0.78, 1.02) if not _far else 0.74)
		var from := (at - mid) / span
		var light := clampf(0.8 + from.y * 0.34 + (from.length() - 0.7) * 0.25 + out.y * 0.1, 0.5, 1.25) * _rng.randf_range(0.9, 1.1)
		var tint := Color(minf(c.r * light * _rng.randf_range(0.92, 1.1), 1.0), minf(c.g * light, 1.0), minf(c.b * light, 1.0))
		var n := (out * 0.55 + from.normalized() * 0.6 + Vector3.UP * 0.18).normalized()
		var face := (out + Vector3(_rng.randf_range(-0.45, 0.45), _rng.randf_range(-0.3, 0.5), _rng.randf_range(-0.45, 0.45))).normalized()
		_card(tile, at, face, size * _rng.randf_range(0.82, 1.18), _rng.randf() * TAU, n, tint)


## A trunk that forks into boughs, each ending in a mass of leaves. puffs: [place, size].
func _broadleaf(fork: Vector3, thick: float, puffs: Array, c: Color, bark: Color, tile: int, count: int, size: float, bend := Vector3.ZERO) -> void:
	var rings := [[Vector3(0, -0.1, 0), thick * 1.15], [Vector3(0, 0.22, 0), thick * 0.86], [fork * 0.5 + bend, thick * 0.72], [fork, thick * 0.62]]
	var mid := Vector3.ZERO
	for q in puffs:
		mid += q[0]
	mid /= puffs.size()
	# From far off the trunk runs straight on up into the leaves.
	_limb(rings if not _far else [[rings[0][0], thick], [fork, thick * 0.65], [mid, thick * 0.4]], bark, 9, 0.5 if not _far else 0.0)
	var span := 0.6
	for q in puffs:
		span = maxf(span, (q[0] as Vector3).distance_to(mid) + (q[1] as Vector3).y)
	for q in puffs:
		var to: Vector3 = q[0]
		if not _far or q[1].x > 0.8:
			var side := Vector3(to.x, 0, to.z)
			_branch(fork - Vector3(0, 0.12, 0), to - Vector3(0, q[1].y * 0.2, 0), thick * 0.46, thick * 0.14, side * 0.16 - Vector3(0, 0.1, 0), bark)
		_puff(to, q[1], c, mid - Vector3(0, span * 0.25, 0), span, tile, count, size)


# ---- Broadleaved ----

func _oak() -> void:
	var g := Color(0.33, 0.54, 0.2)
	_broadleaf(Vector3(0.05, 1.55, 0.0), 0.27, [
		[Vector3(0.1, 3.55, 0.05), Vector3(1.0, 0.8, 1.0)], [Vector3(1.0, 2.75, 0.25), Vector3(0.82, 0.66, 0.82)], [Vector3(0.25, 2.8, -1.0), Vector3(0.84, 0.68, 0.8)],
		[Vector3(-0.95, 2.85, -0.35), Vector3(0.84, 0.7, 0.84)], [Vector3(-0.45, 2.65, 0.95), Vector3(0.82, 0.64, 0.8)], [Vector3(0.55, 3.0, 0.85), Vector3(0.7, 0.6, 0.7)]],
		g, BARK, LeafArt.BROAD, 25, 0.92, Vector3(-0.06, 0, 0.03))


func _elm() -> void:
	var g := Color(0.28, 0.5, 0.22)
	_broadleaf(Vector3(-0.04, 1.75, 0.03), 0.22, [
		[Vector3(0.0, 4.75, 0.0), Vector3(0.7, 0.78, 0.7)], [Vector3(0.45, 3.95, 0.25), Vector3(0.74, 0.7, 0.74)], [Vector3(-0.5, 3.8, -0.15), Vector3(0.74, 0.7, 0.74)],
		[Vector3(0.1, 3.1, -0.55), Vector3(0.76, 0.66, 0.74)], [Vector3(-0.15, 2.95, 0.55), Vector3(0.76, 0.64, 0.74)], [Vector3(0.62, 2.95, -0.1), Vector3(0.6, 0.55, 0.6)]],
		g, BARK.darkened(0.12), LeafArt.BROAD, 22, 0.84, Vector3(0.05, 0, 0))


func _spreading() -> void:
	var g := Color(0.38, 0.55, 0.19)
	_broadleaf(Vector3(0.0, 1.25, 0.05), 0.32, [
		[Vector3(0.05, 2.9, 0.0), Vector3(1.05, 0.62, 1.05)], [Vector3(1.35, 2.45, 0.1), Vector3(0.88, 0.5, 0.88)], [Vector3(0.45, 2.5, -1.3), Vector3(0.88, 0.5, 0.85)],
		[Vector3(-1.1, 2.55, -0.75), Vector3(0.88, 0.52, 0.86)], [Vector3(-1.05, 2.35, 0.8), Vector3(0.88, 0.48, 0.86)], [Vector3(0.45, 2.4, 1.3), Vector3(0.88, 0.5, 0.85)]],
		g, BARK.lightened(0.05), LeafArt.BROAD, 22, 0.92, Vector3(0.1, 0, -0.05))


func _maple() -> void:
	var g := Color(0.42, 0.56, 0.2)
	_broadleaf(Vector3(0.03, 1.35, 0.0), 0.2, [
		[Vector3(0.0, 3.75, 0.0), Vector3(0.72, 0.7, 0.72)], [Vector3(0.6, 3.0, 0.3), Vector3(0.78, 0.66, 0.78)], [Vector3(-0.5, 3.05, 0.4), Vector3(0.76, 0.66, 0.76)],
		[Vector3(0.0, 2.95, -0.65), Vector3(0.78, 0.66, 0.76)], [Vector3(0.3, 2.3, 0.45), Vector3(0.74, 0.5, 0.72)], [Vector3(-0.5, 2.3, -0.25), Vector3(0.74, 0.5, 0.74)]],
		g, BARK.lightened(0.12), LeafArt.BROAD, 22, 0.8, Vector3(-0.03, 0, 0.04))


## White bark with dark bands, and small bright leaves that hang.
func _birch() -> void:
	var white := Color(0.98, 0.93, 0.82)
	var stem := []
	var n := 4 if _far else 15
	for i in n:
		var u := float(i) / (n - 1)
		stem.append([Vector3(sin(u * 2.2) * 0.16, -0.1 + u * 4.5, cos(u * 1.7) * 0.08 - 0.08), lerpf(0.14, 0.03, u)])
	for i in stem.size() - 1:     # bands of different heights
		var band := not _far and i % 3 == 1
		_limb([stem[i], stem[i + 1]], white if not band else white.lerp(Color(0.25, 0.23, 0.22), 0.55), 7, 0.3 if i == 0 else 0.0)
	var g := Color(0.47, 0.63, 0.24)
	var mid := Vector3(0.1, 3.0, 0)
	for q in [[0.0, 4.55, 0.0, 0.42, 0.5], [0.4, 3.95, 0.2, 0.46, 0.5], [-0.3, 3.7, -0.3, 0.5, 0.52], [0.25, 3.25, -0.42, 0.5, 0.55], [-0.35, 2.95, 0.38, 0.52, 0.56], [0.55, 2.7, 0.1, 0.46, 0.56], [-0.25, 2.3, -0.25, 0.46, 0.5]]:
		var to := Vector3(q[0] + 0.1, q[1], q[2])
		_branch(Vector3(0.1, q[1] - 0.55, 0), to, 0.045, 0.012, Vector3(0, 0.12, 0), white.darkened(0.25), 4)
		_puff(to, Vector3(q[3], q[4], q[3]), g, mid, 1.9, LeafArt.SPRIG, 17, 0.72, 0.6)


# ---- Conifers ----

## Boughs in tiers, longest at the bottom, each drooping and turned up at the tip.
func _tiers(low: float, high: float, wide: float, tiers: int, most: int, droop: float, c: Color) -> void:
	# A dark heart, in steps.
	for i in (3 if not _far else 2):
		var a := float(i) / 3.0
		var sides := 6 if _far else 8
		var y0 := lerpf(low + 0.1, high, a)
		var y1 := lerpf(low, high + 0.1, minf(1.0, a + (0.55 if not _far else 0.75)))
		var r := wide * (1.0 - a * 0.86) * (0.5 if not _far else 0.8)
		for k in sides:
			var u := k * TAU / sides
			var w := (k + 1) * TAU / sides
			var p := Vector3(cos(u) * r, y0, sin(u) * r)
			var q := Vector3(cos(w) * r, y0, sin(w) * r)
			var dark := c.darkened(0.3 if not _far else 0.18)
			_tri(p, Vector3(0, y1, 0), q, p.normalized(), Vector3.UP, q.normalized(), dark, dark, dark)
	if _far:
		tiers = maxi(4, tiers / 2)
	for i in tiers:
		var up := float(i) / (tiers - 1)
		var y := lerpf(low, high, pow(up, 0.92))
		var long := wide * (1.0 - up * 0.86) * (1.0 + 0.09 * (i % 2))
		var n := maxi(4, int(lerpf(most, 4.0, up)))
		if _far:
			n = maxi(3, n / 2)
		for k in n:
			var a := (k + 0.5 * (i % 2)) * TAU / n + _rng.randf_range(-0.16, 0.16)
			var out := Vector3(cos(a), 0, sin(a))
			var across := Vector3(-out.z, 0, out.x)
			var l := long * _rng.randf_range(0.88, 1.1)
			var half := l * (0.4 if not _far else 0.62) + 0.1
			var light := lerpf(0.82, 1.2, up) * _rng.randf_range(0.88, 1.12)
			var inner := c.darkened(0.25)
			var outer := Color(c.r * light * 1.1, minf(1.0, c.g * light * 1.08), c.b * light)
			var a0 := Vector3(0, y + 0.1, 0) + out * 0.04
			var a1 := a0 + out * l * 0.55 + Vector3(0, -droop * l * 0.5, 0)
			var a2 := a0 + out * l + Vector3(0, -droop * l * 0.85, 0)
			var nr := (out * 0.75 + Vector3.UP * 0.65).normalized()
			# Each half of the bough hangs a little lower than its stem.
			for side in [-1.0, 1.0]:
				var hang: Vector3 = across * side * half + Vector3(0, -half * 0.8, 0)
				var nn: Vector3 = (nr + across * side * 0.45).normalized()
				var x0 := 0.5
				var x1: float = 0.5 + side * 0.5
				if _far:
					_tri(a0, a2, a1 + hang, nr, nr, nn, inner, outer, outer, LeafArt.uv(LeafArt.BOUGH, x0, 0), LeafArt.uv(LeafArt.BOUGH, x0, 1), LeafArt.uv(LeafArt.BOUGH, x1, 0.55))
					continue
				_strip(a0, a1, a0 + hang * 0.8, a1 + hang, nr, nn, inner, outer, x0, x1, 0.0, 0.55)
				_strip(a1, a2, a1 + hang, a2 + hang * 0.75, nr, nn, outer, outer, x0, x1, 0.55, 1.0)


func _strip(a: Vector3, b: Vector3, c: Vector3, d: Vector3, na: Vector3, nb: Vector3, ca: Color, cb: Color, x0: float, x1: float, y0: float, y1: float, t := LeafArt.BOUGH) -> void:
	_tri(a, b, d, na, na, nb, ca, cb, cb, LeafArt.uv(t, x0, y0), LeafArt.uv(t, x0, y1), LeafArt.uv(t, x1, y1))
	_tri(a, d, c, na, nb, nb, ca, cb, ca, LeafArt.uv(t, x0, y0), LeafArt.uv(t, x1, y1), LeafArt.uv(t, x1, y0))


func _spruce() -> void:
	_limb([[Vector3(0, -0.1, 0), 0.24], [Vector3(0, 0.3, 0), 0.17], [Vector3(0, 4.5, 0), 0.02]], BARK.darkened(0.1), 8, 0.45)
	_tiers(1.15, 4.45, 1.5, 12, 9, 0.75, Color(0.23, 0.5, 0.26))
	_top(4.3, Color(0.22, 0.46, 0.26))


func _fir() -> void:
	_limb([[Vector3(0, -0.1, 0), 0.21], [Vector3(0, 0.3, 0), 0.15], [Vector3(0, 5.5, 0), 0.02]], BARK.darkened(0.18), 8, 0.4)
	_tiers(1.05, 5.4, 1.12, 15, 8, 1.0, Color(0.19, 0.47, 0.33))
	_top(5.25, Color(0.2, 0.44, 0.32))


func _top(y: float, c: Color) -> void:
	for k in 2:
		_card(LeafArt.BOUGH, Vector3(0, y + 0.18, 0), Vector3(cos(k * PI / 2.0), 0, sin(k * PI / 2.0)), 0.34, PI, Vector3.UP, c, 1.7)


## A tall bare trunk, orange higher up, with clouds of needles at the top.
func _scots() -> void:
	var low := BARK.darkened(0.15)
	var high := Color(0.62, 0.36, 0.2)
	_limb([[Vector3(0, -0.1, 0), 0.25], [Vector3(0.02, 0.3, 0), 0.18], [Vector3(0.12, 1.6, 0.04), 0.15]], low, 8, 0.45)
	_limb([[Vector3(0.12, 1.6, 0.04), 0.15], [Vector3(0.05, 3.0, 0.0), 0.11], [Vector3(0.0, 4.3, 0.0), 0.05]], high, 7)
	var c := Color(0.22, 0.44, 0.27)
	for q in [[0.0, 4.65, 0.0, 0.85], [0.85, 4.0, 0.25, 0.75], [-0.75, 4.05, -0.3, 0.75], [0.05, 3.8, 0.85, 0.7], [0.1, 3.85, -0.85, 0.7], [-0.75, 3.1, 0.35, 0.55]]:
		var to := Vector3(q[0], q[1], q[2])
		_branch(Vector3(0.04, q[1] - 0.6, 0), to - Vector3(0, 0.1, 0), 0.07, 0.025, Vector3(0, -0.06, 0), high, 5)
		_puff(to, Vector3(q[3], 0.38, q[3]), c, Vector3(0, 3.4, 0), 1.6, LeafArt.BOUGH, 26, 0.6, 0.72)


# ---- Palms ----

func _palm_tree(tall: float, lean: float, long: float, fronds: int) -> void:
	var stem := []
	var n := 4 if _far else 13
	for i in n:
		var u := float(i) / (n - 1)
		stem.append([Vector3(lean * u * u, -0.1 + u * (tall + 0.1), lean * 0.25 * u), lerpf(0.23, 0.11, sqrt(u)) + (0.018 if i % 2 == 0 and i > 0 else 0.0)])
	var bark := Color(0.66, 0.51, 0.33)
	_limb(stem, bark, 8, 0.25, bark.darkened(0.3) if not _far else Color.TRANSPARENT)
	var head: Vector3 = stem[-1][0]
	_core(head + Vector3(0, 0.02, 0), Vector3(0.2, 0.17, 0.2), Color(0.42, 0.34, 0.18))
	if not _far:
		for k in 5:
			var a := k * TAU / 5.0
			_core(head + Vector3(cos(a) * 0.2, -0.14, sin(a) * 0.2), Vector3.ONE * 0.11, Color(0.36, 0.22, 0.12) if k % 2 == 0 else Color(0.4, 0.44, 0.16))
		fronds += 4
	var steps := 2 if _far else 5
	for f in fronds:
		var a := f * 2.39996
		var old := f >= fronds - 4 and not _far           # the last few hang brown against the trunk
		var rise := 0.15 if old else lerpf(1.25, 0.25, float(f) / fronds)
		var out := Vector3(cos(a), 0, sin(a))
		var across := Vector3(-out.z, 0, out.x)
		var l := long * _rng.randf_range(0.9, 1.08) * (0.7 if old else 1.0)
		var c := Color(0.6, 0.47, 0.26) if old else Color(0.3, 0.55, 0.2).lerp(Color(0.42, 0.62, 0.22), _rng.randf())
		var p := head
		var way := (out + Vector3.UP * rise).normalized()
		var last := {}
		for s in steps + 1:
			var u := float(s) / steps
			var half := l * 0.3 * (0.9 if u < 0.05 else 1.0)
			var spine := {"p": p, "u": u, "l": p - across * half - Vector3(0, half * 0.55, 0), "r": p + across * half - Vector3(0, half * 0.55, 0), "n": way.cross(across).normalized()}
			if spine["n"].y < 0.0:
				spine["n"] = -spine["n"]
			if s > 0:
				var shade := lerpf(0.85, 1.12, u)
				var cc := Color(c.r * shade, c.g * shade, c.b * shade)
				for side in [["l", 0.0, -1.0], ["r", 1.0, 1.0]]:
					_strip(last["p"], spine["p"], last[side[0]], spine[side[0]], spine["n"], (spine["n"] + across * side[2] * 0.5).normalized(), cc, cc, 0.5, side[1], last["u"], u, LeafArt.FROND)
			last = spine
			p += way * l / steps
			way = (way + Vector3(0, -(0.95 if old else 0.52) * (5.0 / steps) * (0.55 + u * 0.7), 0)).normalized()


func _palm() -> void:
	_palm_tree(3.4, 0.55, 1.75, 12)


func _tall_palm() -> void:
	_palm_tree(4.5, 0.95, 1.7, 11)


func _bent_palm() -> void:
	_palm_tree(2.7, -0.9, 1.7, 12)


# ---- Bare ----

func _fork(p: Vector3, way: Vector3, long: float, thick: float, depth: int, c: Color) -> void:
	var end := p + way * long
	_branch(p, end, thick, thick * 0.55, Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-0.3, 0.6), _rng.randf_range(-1, 1)) * long * 0.09, c, 6 if depth > 1 else 4)
	if depth == 0:
		return
	var n := 3 if depth > 1 else 2
	var x := way.cross(Vector3(0.2, 0.1, 1)).normalized()
	var turn := _rng.randf() * TAU
	for i in n:
		var side := x.rotated(way, turn + i * TAU / n)
		_fork(end - way * 0.03, (way + side * _rng.randf_range(0.75, 1.2) + Vector3.UP * 0.12).normalized(), long * _rng.randf_range(0.58, 0.78), thick * 0.55, depth - 1, c)


func _bare() -> void:
	var c := Color(0.62, 0.51, 0.39)
	_limb([[Vector3(0, -0.1, 0), 0.24], [Vector3(0, 0.25, 0), 0.17], [Vector3(0.05, 0.9, 0.02), 0.14]], c, 8, 0.6)
	_fork(Vector3(0.05, 0.85, 0.02), Vector3(0.08, 1, 0.03).normalized(), 0.8, 0.14, 2 if _far else 3, c)


func _broken() -> void:
	var c := Color(0.64, 0.54, 0.42)
	_limb([[Vector3(0, -0.1, 0), 0.27], [Vector3(0, 0.25, 0), 0.19], [Vector3(-0.06, 1.3, 0), 0.15], [Vector3(-0.05, 2.3, 0.04), 0.12]], c, 8, 0.6)
	for k in 5:   # splinters where the top came off
		var a := k * TAU / 5.0
		_limb([[Vector3(-0.05 + cos(a) * 0.07, 2.2, 0.04 + sin(a) * 0.07), 0.05], [Vector3(-0.05 + cos(a) * 0.1, 2.55 + 0.12 * (k % 3), 0.04 + sin(a) * 0.1), 0.004]], c.lightened(0.15), 4)
	_fork(Vector3(-0.05, 1.55, 0), Vector3(0.85, 0.55, 0.2).normalized(), 0.62, 0.075, 2, c)
	_fork(Vector3(-0.05, 1.95, 0), Vector3(-0.7, 0.7, -0.35).normalized(), 0.5, 0.06, 1 if _far else 2, c)


# ---- Bushes ----

func _shrub(puffs: Array, c: Color, count: int, size: float) -> void:
	for q in puffs:
		if not _far:
			_branch(Vector3(q[0] * 0.15, -0.08, q[2] * 0.15), Vector3(q[0], q[1], q[2]), 0.035, 0.012, Vector3(0, -0.05, 0), BARK, 4)
	for q in puffs:
		_puff(Vector3(q[0], q[1], q[2]), Vector3(q[3], q[4], q[3]), c, Vector3(0, 0.2, 0), 1.0, LeafArt.SPRIG, count, size, 0.8)


const _CLUMP := [[0.0, 0.72, 0.0, 0.5, 0.45], [0.48, 0.45, 0.12, 0.42, 0.38], [-0.42, 0.48, 0.25, 0.44, 0.4], [-0.1, 0.42, -0.48, 0.44, 0.38], [0.2, 0.4, 0.5, 0.38, 0.34]]


func _bush() -> void:
	_shrub(_CLUMP, Color(0.29, 0.5, 0.2), 20, 0.56)


func _wide_bush() -> void:
	_shrub([[0.0, 0.5, 0.0, 0.52, 0.38], [0.68, 0.36, 0.1, 0.44, 0.32], [-0.66, 0.38, 0.05, 0.46, 0.33], [0.2, 0.34, -0.5, 0.42, 0.3], [-0.2, 0.33, 0.5, 0.42, 0.3]], Color(0.36, 0.53, 0.2), 19, 0.54)


## Dots over the outside of a clump: flowers or fruit. shape 0 is a flower, 1 a berry.
func _dots(puffs: Array, n: int, colours: Array, r: float, berry: bool) -> void:
	for i in n:
		var q: Array = puffs[i % puffs.size()]
		var a := i * 2.39996
		var y := _rng.randf_range(0.0, 0.95)
		var out := Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y))
		var p := Vector3(q[0], q[1], q[2]) + out * Vector3(q[3], q[4], q[3]) * 1.12
		if Vector2(p.x, p.z).length() < 0.3 and p.y < 0.7:
			continue
		var c: Color = colours[i % colours.size()]
		var x := out.cross(Vector3(0.2, 1, 0.1)).normalized()
		var z := x.cross(out)
		if berry:      # three together, each a little gem
			for k in (3 if not _far else 1):
				var o := p + (x * cos(k * 2.1) + z * sin(k * 2.1)) * r * 1.05
				var rr := r * (1.0 if not _far else 1.9)
				for s in 4:
					var u: Vector3 = [x, z, -x, -z][s]
					var w: Vector3 = [z, -x, -z, x][s]
					_tri(o + u * rr, o + w * rr, o + out * rr, u, w, out, c, c, c.lightened(0.25))
					_tri(o + w * rr, o + u * rr, o - out * rr, w, u, -out, c, c, c.darkened(0.35))
		else:          # five petals round a yellow eye
			for k in (5 if not _far else 3):
				var u := k * TAU / (5.0 if not _far else 3.0)
				var w := u + 1.0
				_tri(p, p + (x * cos(u) + z * sin(u)) * r + out * r * 0.25, p + (x * cos(w) + z * sin(w)) * r + out * r * 0.25, out, out, out, c.darkened(0.12), c, c)
			if not _far:
				_tri(p + out * 0.02 + x * r * 0.3, p + out * 0.02 - x * r * 0.2 + z * r * 0.28, p + out * 0.02 - x * r * 0.2 - z * r * 0.28, out, out, out, Color(0.98, 0.8, 0.2), Color(0.98, 0.8, 0.2), Color(0.98, 0.8, 0.2))


func _blossom_bush() -> void:
	_shrub(_CLUMP, Color(0.27, 0.47, 0.22), 18, 0.56)
	_dots(_CLUMP, 40 if not _far else 14, [Color(0.95, 0.55, 0.72), Color(0.98, 0.78, 0.86), Color(0.9, 0.42, 0.62)], 0.085 if not _far else 0.12, false)


func _berry_bush() -> void:
	_shrub(_CLUMP, Color(0.25, 0.46, 0.18), 19, 0.56)
	_dots(_CLUMP, 34 if not _far else 12, [Color(0.85, 0.1, 0.14), Color(0.72, 0.06, 0.12)], 0.045, true)
