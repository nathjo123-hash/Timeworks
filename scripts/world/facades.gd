class_name Facades
extends RefCounted
## The outsides of buildings: the villagers' homes in every age's style, and the timber, stonework, tiles, ivy and
## flowers that dress the walls and roofs you build. Everything goes into one mesh with the rest of the piece.

const PLASTER := Color(0.9, 0.86, 0.77)
const DAUB := Color(0.72, 0.56, 0.38)
const OAK := Color(0.33, 0.22, 0.14)
const STRAW := Color(0.8, 0.66, 0.38)
const OLD_STRAW := Color(0.62, 0.53, 0.34)
const RUBBLE := Color(0.58, 0.55, 0.5)
const PALE := Color(0.8, 0.77, 0.7)
const BRICKS := [Color(0.62, 0.32, 0.23), Color(0.68, 0.42, 0.29), Color(0.54, 0.29, 0.24)]
const DOORS := [Color(0.2, 0.36, 0.3), Color(0.5, 0.16, 0.13), Color(0.17, 0.27, 0.42), Color(0.36, 0.24, 0.13)]
const WASHES := [Color(0.92, 0.88, 0.8), Color(0.9, 0.8, 0.62), Color(0.82, 0.7, 0.62), Color(0.78, 0.82, 0.76)]
const BLOOMS := [Color(0.88, 0.22, 0.25), Color(0.97, 0.78, 0.25), Color(0.86, 0.45, 0.72), Color(0.96, 0.94, 0.9), Color(0.5, 0.36, 0.82)]
const LEAF := Color(0.24, 0.42, 0.16)
const LIT := Color(1.0, 0.84, 0.52)
const IRON := Color(0.2, 0.2, 0.22)

var root: Node3D
var rng := RandomNumberGenerator.new()
## Everything is placed through this, so one front can be drawn facing any way.
var at := Transform3D.IDENTITY


func _init(r: Node3D, seed_: int) -> void:
	root = r
	rng.seed = seed_


# --- Building blocks ---

func box(size: Vector3, pos: Vector3, c: Color, kind := MeshKit.PLAIN, turn := Vector3.ZERO, glow := false) -> MeshInstance3D:
	var m := Parts.box(root, size, Vector3.ZERO, c, glow, kind)
	m.transform = at * Transform3D(Basis.from_euler(turn), pos)
	_trim(m, size, c)
	return m


func beam(a: Vector3, b: Vector3, thick: float, c: Color, kind := MeshKit.WOOD) -> void:
	var m := Parts.beam(root, at * a, at * b, thick, c, false, kind)
	_trim(m, (m.mesh as BoxMesh).size, c)


## Thin trim keeps its square edges: 12 triangles instead of 44, and nobody can see the difference.
func _trim(m: MeshInstance3D, size: Vector3, c: Color) -> void:
	if minf(size.x, minf(size.y, size.z)) > 0.15:
		return
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var idx := PackedInt32Array()
	var col := PackedColorArray()
	for axis in 3:
		for s in [-1.0, 1.0]:
			var d := Vector3.ZERO
			d[axis] = s
			var u := Vector3.ZERO
			u[(axis + 1) % 3] = 1.0
			var w := d.cross(u)
			var k := v.size()
			for q in [-u - w, u - w, u + w, -u + w]:
				v.append((d + q) * size * 0.5)
				n.append(d)
				col.append(c)
			idx.append_array([k, k + 2, k + 1, k, k + 3, k + 2])
	m.set_meta("loft", [v, n, idx, col])


func post(r: float, long: float, pos: Vector3, c: Color, top := -1.0, kind := MeshKit.PLAIN, axis := "y", glow := false) -> void:
	var m := Parts.tube(root, r, long, Vector3.ZERO, c, axis, top, kind, glow)
	m.transform = at * Transform3D(m.basis, pos)


func loft(rings: Array, pos: Vector3, c: Color, kind := MeshKit.PLAIN, sides := 14, lengthways := false, square := 2.1) -> MeshInstance3D:
	var m := Parts.loft(root, rings, c, lengthways, sides, kind, square)
	m.transform = at * Transform3D(Basis.IDENTITY, pos)
	return m


## Any triangles at all: [corners, normals, colours], three corners each, facing out.
func raw(v: PackedVector3Array, n: PackedVector3Array, c: PackedColorArray, kind := MeshKit.PLAIN) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.material_override = Humanoid._material(Color.WHITE, false)
	m.set_meta("kind", kind)
	var idx := PackedInt32Array()
	for t in range(0, v.size(), 3):
		if (v[t + 2] - v[t]).cross(v[t + 1] - v[t]).dot(n[t]) < 0.0:
			idx.append_array([t, t + 2, t + 1])
		else:
			idx.append_array([t, t + 1, t + 2])
	m.set_meta("loft", [v, n, idx, c])
	m.transform = at
	root.add_child(m)
	return m


## A shape drawn end-on as points [z, y] and pulled out along x. sag lets the middle dip, as old roofs do.
func pull(shape: PackedVector2Array, x0: float, x1: float, c: Color, kind: int, sag := 0.0, cuts := 5, under = null) -> MeshInstance3D:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var col := PackedColorArray()
	var mid := Vector2.ZERO
	for p in shape:
		mid += p / shape.size()
	var put := func(p: Vector3, d: Vector3, k: Color) -> void:
		v.append(p)
		n.append(d)
		col.append(k)
	var turned := Geometry2D.is_polygon_clockwise(shape)
	for i in shape.size():
		var a := shape[i]
		var b := shape[(i + 1) % shape.size()]
		var d2 := (b - a).orthogonal().normalized() * (1.0 if turned else -1.0)
		var d := Vector3(0, d2.y, d2.x)
		var k: Color = c if d.y > -0.2 or under == null else under
		for s in cuts:
			var u := float(s) / cuts
			var w := float(s + 1) / cuts
			var pa := lerpf(x0, x1, u)
			var pb := lerpf(x0, x1, w)
			var da := -sag * sin(u * PI)
			var db := -sag * sin(w * PI)
			for q in [[pa, a, da], [pa, b, da], [pb, b, db], [pa, a, da], [pb, b, db], [pb, a, db]]:
				put.call(Vector3(q[0], q[1].y + q[2], q[1].x), d, k)
	var tri := Geometry2D.triangulate_polygon(shape)
	for e in [[x0, -1.0], [x1, 1.0]]:
		for t in tri:
			put.call(Vector3(e[0], shape[t].y, shape[t].x), Vector3(e[1], 0, 0), c)
	return raw(v, n, col, kind)


## Leaves scattered on a surface: [where, which way it faces, size, colour].
func leaves(list: Array) -> void:
	if Grass.density <= 0:      # the lowest graphics setting goes without
		return
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	for l in list:
		var out: Vector3 = (l[1] as Vector3).normalized()
		var side := out.cross(Vector3.UP if absf(out.y) < 0.9 else Vector3.RIGHT).normalized()
		var up := side.cross(out)
		var a := rng.randf() * TAU
		var s := (side * cos(a) + up * sin(a)) * float(l[2])
		var t := (up * cos(a) - side * sin(a)) * float(l[2])
		var p: Vector3 = l[0]
		var lift := out * float(l[2]) * 0.35
		for q in [[p - t, p + s * 0.62 + lift, p + t], [p - t, p + t, p - s * 0.62 + lift]]:
			for k in 3:
				v.append(q[k])
				n.append((out + Vector3(0, 0.6, 0)).normalized())
				c.append((l[3] as Color).darkened(0.25 if k == 0 else 0.0))
	raw(v, n, c)


## Ivy climbing the front (the plane z) from the ground at x, up to `high`, spreading as it goes.
func ivy(x: float, z: float, high: float, wide: float, flowers := false) -> void:
	var list := []
	for stem in 4:
		var p := Vector3(x + (stem - 1.5) * 0.1, 0.0, z)
		var lean := rng.randf_range(-0.5, 0.5) * wide / high
		var line := [p]
		while p.y < high * rng.randf_range(0.75, 1.0):
			p += Vector3(lean * 0.22 + rng.randf_range(-0.09, 0.09), 0.22, 0)
			p.x = clampf(p.x, x - wide, x + wide)
			line.append(p)
			for k in 7:
				var spread := 0.1 + 0.16 * sin(clampf(p.y / high, 0.0, 1.0) * PI)
				var tint := LEAF.lightened(rng.randf() * 0.18).lerp(Color(0.45, 0.45, 0.14), rng.randf() * 0.25)
				list.append([p + Vector3(rng.randf_range(-spread, spread), rng.randf_range(-0.12, 0.12), 0.03 + rng.randf() * 0.05), Vector3(rng.randf_range(-0.5, 0.5), rng.randf_range(0.0, 0.6), 1), rng.randf_range(0.05, 0.085), tint])
			if flowers and rng.randf() < 0.7:
				list.append([p + Vector3(rng.randf_range(-0.16, 0.16), 0, 0.1), Vector3(0, 0.3, 1), 0.06, BLOOMS[2 if rng.randf() < 0.7 else 0]])
		if line.size() > 2:
			var world := line.map(func(q: Vector3) -> Vector3: return at * (q + Vector3(0, 0, 0.012)))
			Parts.sweep(root, world, at.basis.z, Vector2(0.014, 0.01), OAK.lightened(0.1), 4)
	leaves(list)


## A box of earth and flowers under a window.
func flower_box(pos: Vector3, wide: float, c: Color) -> void:
	box(Vector3(wide, 0.17, 0.2), pos, c, MeshKit.WOOD)
	for x in [-0.38, 0.38]:
		box(Vector3(0.05, 0.12, 0.16), pos + Vector3(x * wide, -0.13, -0.02), IRON)
	var list := []
	var a: Color = BLOOMS[rng.randi() % BLOOMS.size()]
	var b: Color = BLOOMS[rng.randi() % BLOOMS.size()]
	for i in int(wide * 34.0):
		var p := pos + Vector3(rng.randf_range(-0.47, 0.47) * wide, 0.1 + rng.randf() * 0.12, rng.randf_range(-0.05, 0.13))
		if i % 5 == 0:
			p += Vector3(0, -0.2, 0.06)       # some trail over the edge
		list.append([p, Vector3(rng.randf_range(-0.5, 0.5), 0.8, 0.7), 0.065, LEAF.lightened(0.05 + rng.randf() * 0.2)])
	for i in int(wide * 15.0):
		list.append([pos + Vector3(rng.randf_range(-0.46, 0.46) * wide, 0.19 + rng.randf() * 0.1, rng.randf_range(-0.02, 0.15)), Vector3(rng.randf_range(-0.4, 0.4), 0.7, 0.9), 0.055, a if i % 3 else b])
	leaves(list)


## A window standing on a wall whose face is at pos.z. lit ones shine after dark.
func window(pos: Vector3, w: float, h: float, frame: Color, lit := true, bars := Vector2i(2, 2), sill := true) -> void:
	box(Vector3(w, h, 0.04), pos + Vector3(0, 0, 0.0), LIT if lit else Color(0.2, 0.27, 0.34), MeshKit.WINDOW if lit else MeshKit.PLAIN, Vector3.ZERO, lit)
	for x in [-1.0, 1.0]:
		box(Vector3(0.08, h + 0.12, 0.11), pos + Vector3(x * (w * 0.5 + 0.02), 0, 0.02), frame, MeshKit.WOOD)
	box(Vector3(w + 0.2, 0.09, 0.12), pos + Vector3(0, h * 0.5 + 0.03, 0.02), frame, MeshKit.WOOD)
	for k in range(1, bars.x):
		box(Vector3(0.035, h, 0.035), pos + Vector3(w * (float(k) / bars.x - 0.5), 0, 0.035), frame)
	for k in range(1, bars.y):
		box(Vector3(w, 0.035, 0.035), pos + Vector3(0, h * (float(k) / bars.y - 0.5), 0.035), frame)
	if sill:
		box(Vector3(w + 0.26, 0.07, 0.18), pos + Vector3(0, -h * 0.5 - 0.03, 0.06), frame.lightened(0.08), MeshKit.WOOD)


func shutters(pos: Vector3, w: float, h: float, c: Color) -> void:
	for x in [-1.0, 1.0]:
		var p := pos + Vector3(x * (w * 0.5 + w * 0.25 + 0.07), 0, 0.045)
		box(Vector3(w * 0.5, h + 0.06, 0.045), p, c)
		for k in 5:
			box(Vector3(w * 0.42, 0.05, 0.02), p + Vector3(0, h * (k / 5.0 - 0.4), 0.028), c.darkened(0.22), MeshKit.PLAIN, Vector3(0.4, 0, 0))


## A plank door with strap hinges, a ring to pull, and a step.
func door(pos: Vector3, w: float, h: float, c: Color, frame: Color, panels := false) -> void:
	box(Vector3(w, h, 0.07), pos + Vector3(0, h * 0.5, 0), c)
	if panels:
		for q in [[-0.23, 0.24], [0.23, 0.24], [-0.23, 0.62], [0.23, 0.62]]:
			box(Vector3(w * 0.34, h * 0.26, 0.03), pos + Vector3(q[0] * w, h * q[1], 0.035), c.lightened(0.1))
		post(0.035, 0.06, pos + Vector3(w * 0.38, h * 0.45, 0.06), Color(0.85, 0.68, 0.3), -1.0, MeshKit.METAL, "z")
	else:
		for k in 4:
			box(Vector3(0.018, h, 0.012), pos + Vector3(w * (0.2 * (k + 1) - 0.5), h * 0.5, 0.037), c.darkened(0.4))
		for y in [0.2, 0.78]:
			box(Vector3(w * 0.72, 0.06, 0.02), pos + Vector3(-w * 0.12, h * y, 0.045), IRON, MeshKit.METAL)
		post(0.045, 0.03, pos + Vector3(w * 0.34, h * 0.48, 0.055), IRON, -1.0, MeshKit.METAL, "z")
	for x in [-1.0, 1.0]:
		box(Vector3(0.11, h + 0.08, 0.15), pos + Vector3(x * (w * 0.5 + 0.05), h * 0.5, 0.01), frame, MeshKit.WOOD)
	box(Vector3(w + 0.3, 0.13, 0.17), pos + Vector3(0, h + 0.05, 0.01), frame, MeshKit.WOOD)


func lantern(pos: Vector3) -> void:
	box(Vector3(0.04, 0.04, 0.24), pos + Vector3(0, 0.16, -0.08), IRON)
	box(Vector3(0.12, 0.17, 0.12), pos, LIT, MeshKit.WINDOW, Vector3.ZERO, true)
	for x in [-0.06, 0.06]:
		for z in [-0.06, 0.06]:
			box(Vector3(0.02, 0.19, 0.02), pos + Vector3(x, 0, z), IRON)
	post(0.11, 0.08, pos + Vector3(0, 0.13, 0), IRON, 0.02)


func stones(line: Array, big: float, c: Color) -> void:
	for p: Vector3 in line:
		var s := big * rng.randf_range(0.75, 1.25)
		loft([[-s * 0.6, s * 0.5, s * 0.45], [-s * 0.2, s * 0.95, s * 0.85], [s * 0.3, s * 0.85, s * 0.75], [s * 0.62, s * 0.4, s * 0.35]], p, c.darkened(rng.randf() * 0.2).lightened(rng.randf() * 0.1), MeshKit.ROCK, 7)


func barrel(pos: Vector3) -> void:
	loft([[0.0, 0.2, 0.2], [0.18, 0.255, 0.255], [0.38, 0.265, 0.265], [0.58, 0.25, 0.25], [0.74, 0.2, 0.2]], pos, OAK.lightened(0.18), MeshKit.WOOD, 14)
	for y in [0.14, 0.58]:
		post(0.262, 0.045, pos + Vector3(0, y, 0), IRON, -1.0, MeshKit.METAL)


func log_pile(pos: Vector3, along: int) -> void:
	for row in 3:
		for k in along - row:
			var p := pos + Vector3((k - (along - row - 1) * 0.5) * 0.2, 0.1 + row * 0.17, 0)
			post(0.1, 0.5, p, OAK.lightened(0.12 + 0.1 * rng.randf()), -1.0, MeshKit.WOOD, "z")
			post(0.085, 0.015, p + Vector3(0, 0, 0.253), Color(0.78, 0.62, 0.4), -1.0, MeshKit.PLAIN, "z")


func chimney(pos: Vector3, tall: float, wide: float, c: Color, kind: int, pots := 1) -> void:
	box(Vector3(wide, tall, wide), pos + Vector3(0, tall * 0.5, 0), c, kind)
	box(Vector3(wide + 0.12, 0.1, wide + 0.12), pos + Vector3(0, tall - 0.12, 0), c.lightened(0.1), kind)
	box(Vector3(wide + 0.06, 0.08, wide + 0.06), pos + Vector3(0, tall, 0), c.darkened(0.15), kind)
	for k in pots:
		post(0.09, 0.28, pos + Vector3((k - (pots - 1) * 0.5) * 0.24, tall + 0.16, 0), Color(0.68, 0.38, 0.26), 0.075)


# --- Homes: the door is on +z ---

func home(style: String) -> void:
	match style:
		"tent":
			_tent()
		"hut":
			_hut()
		"cottage":
			_cottage()
		"terrace":
			_terrace()
		_:
			_flats()


## Hides laced over poles, held down with stones.
func _tent() -> void:
	var hide := Color(0.66, 0.51, 0.35).lerp(Color(0.56, 0.42, 0.3), rng.randf())
	loft([[0.0, 1.72, 1.72], [0.12, 1.68, 1.68], [0.8, 1.22, 1.24], [1.5, 0.78, 0.8], [2.1, 0.42, 0.43], [2.5, 0.2, 0.2]], Vector3.ZERO, hide, MeshKit.FUR, 11, false, 2.0)
	for k in 7:       # the poles, and a seam of lacing by each
		var a := TAU * (k + 0.5) / 7.0
		var d := Vector3(sin(a), 0, cos(a))
		beam(d * 1.72 + Vector3(0, 0, 0), -d * 0.34 + Vector3(0, 3.05 + rng.randf() * 0.25, 0), 0.06, OAK.lightened(0.15))
		if k != 0:
			for q in 5:
				var u := 0.14 + q * 0.16
				var p := d * lerpf(1.74, 0.34, u) + Vector3(0, u * 2.5, 0)
				box(Vector3(0.16, 0.025, 0.03), p, Color(0.86, 0.78, 0.62), MeshKit.PLAIN, Vector3(0, a, 0.3 if q % 2 else -0.3))
	loft([[0.0, 1.4, 1.42], [0.09, 1.36, 1.38]], Vector3(0, 0.62, 0), Color(0.62, 0.2, 0.13), MeshKit.PLAIN, 11, false, 2.0)
	loft([[0.0, 0.96, 0.98], [0.07, 0.93, 0.95]], Vector3(0, 1.28, 0), Color(0.9, 0.82, 0.66), MeshKit.PLAIN, 11, false, 2.0)
	# The way in: dark inside, one flap tied back.
	raw(PackedVector3Array([Vector3(-0.42, 0.02, 1.72), Vector3(0.42, 0.02, 1.72), Vector3(0.0, 1.5, 0.92)]), PackedVector3Array([Vector3(0, 0.4, 1), Vector3(0, 0.4, 1), Vector3(0, 0.4, 1)]), PackedColorArray([Color(0.05, 0.035, 0.03), Color(0.05, 0.035, 0.03), Color(0.1, 0.07, 0.05)]))
	raw(PackedVector3Array([Vector3(0.36, 0.02, 1.74), Vector3(0.82, 0.05, 1.86), Vector3(0.0, 1.55, 0.95)]), PackedVector3Array([Vector3(0.2, 0.5, 1), Vector3(0.5, 0.4, 1), Vector3(0, 0.5, 1)]), PackedColorArray([hide.lightened(0.15), hide.darkened(0.1), hide.lightened(0.1)]), MeshKit.FUR)
	var ring := []
	for k in 15:
		var a := TAU * (k + 1.0) / 17.0 + 0.1
		ring.append(Vector3(sin(a) * 1.86, 0.05, cos(a) * 1.86))
	stones(ring, 0.17, RUBBLE)
	# A rack with a skin drying on it.
	for x in [-0.45, 0.45]:
		beam(Vector3(1.75, 0, 1.2 + x), Vector3(1.75, 1.15, 1.2 + x), 0.05, OAK.lightened(0.15))
	beam(Vector3(1.75, 1.1, 0.65), Vector3(1.75, 1.1, 1.75), 0.05, OAK.lightened(0.15))
	box(Vector3(0.03, 0.75, 0.66), Vector3(1.75, 0.68, 1.2), hide.lightened(0.25), MeshKit.FUR)


## Round, mud over woven sticks, under a deep thatch.
func _hut() -> void:
	var wall: Color = DAUB.lerp(Color(0.8, 0.68, 0.5), rng.randf() * 0.7)
	var foot := []
	for k in 22:
		var a := TAU * k / 22.0
		foot.append(Vector3(sin(a) * 1.84, 0.1, cos(a) * 1.84))
	stones(foot, 0.21, RUBBLE)
	loft([[0.0, 1.76, 1.76], [0.5, 1.8, 1.8], [1.2, 1.78, 1.78], [1.85, 1.72, 1.72]], Vector3.ZERO, wall, MeshKit.PLASTER, 22, false, 2.0)
	for k in 11:
		var a := TAU * (k + 0.5) / 11.0
		beam(Vector3(sin(a) * 1.79, 0, cos(a) * 1.79), Vector3(sin(a) * 1.76, 1.95, cos(a) * 1.76), 0.11, OAK.lightened(0.08))
	# Thatch in three skirts, tied down with hazel, with a topknot.
	loft([[1.42, 2.36, 2.36], [1.5, 2.42, 2.42], [1.72, 2.3, 2.3], [2.3, 1.62, 1.62], [2.42, 1.46, 1.46]], Vector3.ZERO, STRAW, MeshKit.THATCH, 24, false, 2.0)
	loft([[2.12, 1.76, 1.76], [2.2, 1.8, 1.8], [2.42, 1.64, 1.64], [3.0, 0.98, 0.98], [3.1, 0.84, 0.84]], Vector3.ZERO, STRAW.darkened(0.07), MeshKit.THATCH, 22, false, 2.0)
	loft([[2.82, 1.1, 1.1], [2.9, 1.14, 1.14], [3.1, 0.96, 0.96], [3.62, 0.34, 0.34], [3.78, 0.13, 0.13]], Vector3.ZERO, STRAW, MeshKit.THATCH, 18, false, 2.0)
	loft([[3.6, 0.2, 0.2], [3.74, 0.13, 0.13], [3.82, 0.12, 0.12], [4.06, 0.24, 0.24], [4.08, 0.05, 0.05]], Vector3.ZERO, OLD_STRAW, MeshKit.THATCH, 10, false, 2.0)
	for r in [[1.98, 2.06], [2.66, 1.4], [3.34, 0.7]]:
		post(r[1], 0.045, Vector3(0, r[0], 0), OAK.lightened(0.25), float(r[1]) - 0.05)
	var fringe := PackedVector3Array()
	var fn := PackedVector3Array()
	var fc := PackedColorArray()
	for k in 74:      # loose ends all round the eaves
		var a := TAU * k / 74.0
		var d := Vector3(sin(a), 0, cos(a))
		var s := Vector3(d.z, 0, -d.x) * 0.085
		for q in [d * 2.4 + Vector3(0, 1.52, 0) - s, d * 2.4 + Vector3(0, 1.52, 0) + s, d * 2.43 + Vector3(0, 1.52 - rng.randf_range(0.12, 0.24), 0)]:
			fringe.append(q)
			fn.append((d + Vector3(0, 0.3, 0)).normalized())
			fc.append(STRAW.darkened(rng.randf() * 0.25))
	raw(fringe, fn, fc)
	door(Vector3(0, 0.02, 1.8), 0.86, 1.42, DOORS[3].lightened(0.08), OAK)
	box(Vector3(1.1, 0.1, 0.5), Vector3(0, 0.02, 2.05), RUBBLE, MeshKit.ROCK)
	at = Transform3D(Basis(Vector3.UP, 1.15), Vector3.ZERO)
	window(Vector3(0, 1.12, 1.78), 0.5, 0.46, OAK, true, Vector2i(2, 1))
	at = Transform3D(Basis(Vector3.UP, -1.0), Vector3.ZERO)
	window(Vector3(0, 1.12, 1.78), 0.5, 0.46, OAK, true, Vector2i(2, 1))
	if rng.randf() < 0.6:
		flower_box(Vector3(0, 0.78, 1.95), 0.62, OAK.lightened(0.15))
	at = Transform3D.IDENTITY
	if rng.randf() < 0.5:
		log_pile(Vector3(-1.45, 0, 1.6), 4)
	else:
		loft([[0.0, 0.14, 0.14], [0.14, 0.23, 0.23], [0.3, 0.22, 0.22], [0.42, 0.11, 0.11], [0.48, 0.14, 0.14]], Vector3(-1.2, 0, 1.75), Color(0.7, 0.4, 0.27))
		loft([[0.0, 0.1, 0.1], [0.1, 0.16, 0.16], [0.22, 0.15, 0.15], [0.3, 0.08, 0.08], [0.34, 0.1, 0.1]], Vector3(-0.85, 0, 1.95), Color(0.62, 0.34, 0.24))


## Timber and plaster on a stone footing, with a heavy thatch, a stone chimney and roses round the door.
func _cottage() -> void:
	var wash: Color = WASHES[rng.randi() % WASHES.size()]
	var trim: Color = DOORS[rng.randi() % DOORS.size()]
	box(Vector3(3.76, 0.5, 3.16), Vector3(0, 0.2, 0), RUBBLE, MeshKit.STONE)
	box(Vector3(3.6, 2.2, 3.0), Vector3(0, 1.4, 0), wash, MeshKit.PLASTER)
	# The frame: posts, rails and braces, front and back, then the ends.
	for turn in 4:
		at = Transform3D(Basis(Vector3.UP, turn * PI / 2.0), Vector3.ZERO)
		var front := turn % 2 == 0
		var half := 1.8 if front else 1.5
		var z := 1.5 if front else 1.8
		for y in [0.5, 2.4]:
			box(Vector3(half * 2.0 + 0.08, 0.14, 0.1), Vector3(0, y, z + 0.01), OAK, MeshKit.WOOD)
		box(Vector3(half * 2.0, 0.1, 0.09), Vector3(0, 1.62, z), OAK, MeshKit.WOOD)
		for x in [-half + 0.03, -half * 0.36, half * 0.36, half - 0.03]:
			box(Vector3(0.14, 1.95, 0.1), Vector3(x, 1.45, z + 0.005), OAK.lightened(rng.randf() * 0.06), MeshKit.WOOD)
		for s in [-1.0, 1.0]:
			beam(Vector3(s * (half - 0.05), 0.6, z), Vector3(s * half * 0.42, 1.55, z), 0.09, OAK)
		if not front:       # the gable
			var g := PackedVector2Array([Vector2(-1.52, 2.4), Vector2(1.52, 2.4), Vector2(0, 4.0)])
			at = Transform3D(Basis(Vector3.UP, turn * PI / 2.0 - PI / 2.0), Vector3.ZERO)
			pull(g, 1.6 if turn == 1 else 1.6, 1.78, wash, MeshKit.PLASTER, 0.0, 1)
			at = Transform3D(Basis(Vector3.UP, turn * PI / 2.0), Vector3.ZERO)
			box(Vector3(0.13, 1.5, 0.1), Vector3(0, 3.1, 1.78), OAK, MeshKit.WOOD)
			for s in [-1.0, 1.0]:
				beam(Vector3(s * 1.0, 2.45, 1.78), Vector3(0, 3.35, 1.78), 0.09, OAK)
			window(Vector3(0, 1.35, 1.82), 0.62, 0.62, OAK, true, Vector2i(3, 3))
	at = Transform3D.IDENTITY
	# Thatch: thick, rounded at the ridge and rolled at the eaves.
	var shape := PackedVector2Array([Vector2(-2.12, 2.02), Vector2(-2.18, 2.2), Vector2(-2.0, 2.44), Vector2(-1.1, 3.42), Vector2(-0.5, 4.06), Vector2(-0.16, 4.3), Vector2(0.16, 4.3), Vector2(0.5, 4.06), Vector2(1.1, 3.42), Vector2(2.0, 2.44), Vector2(2.18, 2.2), Vector2(2.12, 2.02), Vector2(1.9, 2.1), Vector2(0.0, 3.92), Vector2(-1.9, 2.1)])
	var straw := STRAW.lerp(OLD_STRAW, rng.randf())
	pull(shape, -2.12, 2.12, straw, MeshKit.THATCH, 0.09, 8, straw.darkened(0.45))
	var ridge := PackedVector2Array([Vector2(-0.74, 3.86), Vector2(-0.7, 3.96), Vector2(-0.2, 4.38), Vector2(0.2, 4.38), Vector2(0.7, 3.96), Vector2(0.74, 3.86), Vector2(0.0, 4.2)])
	pull(ridge, -2.16, 2.16, straw.darkened(0.16), MeshKit.THATCH, 0.09, 8)
	for s in [-1.0, 1.0]:       # hazel pinned along the ridge in a zigzag
		for k in 10:
			var x := -2.0 + k * 0.4
			beam(Vector3(x, 4.02, s * 0.68), Vector3(x + 0.2, 4.24, s * 0.42), 0.03, OAK.lightened(0.2))
			beam(Vector3(x + 0.2, 4.24, s * 0.42), Vector3(x + 0.4, 4.02, s * 0.68), 0.03, OAK.lightened(0.2))
	chimney(Vector3(-1.35, 0.0, -1.2), 4.85, 0.6, RUBBLE, MeshKit.STONE)
	door(Vector3(0, 0.06, 1.53), 0.9, 1.68, trim, OAK)
	box(Vector3(1.3, 0.14, 0.5), Vector3(0, 0.0, 1.8), RUBBLE, MeshKit.STONE)
	# A little hood over the door, on brackets.
	for s in [-1.0, 1.0]:
		beam(Vector3(s * 0.58, 1.6, 1.56), Vector3(s * 0.58, 1.98, 2.0), 0.07, OAK)
	var hood := PackedVector2Array([Vector2(1.5, 2.2), Vector2(2.14, 1.94), Vector2(2.14, 2.03), Vector2(1.5, 2.32)])
	pull(hood, -0.75, 0.75, straw.darkened(0.08), MeshKit.THATCH, 0.0, 1)
	lantern(Vector3(0.72, 1.5, 1.72))
	for x in [-1.24, 1.24]:
		window(Vector3(x, 1.34, 1.52), 0.52, 0.62, OAK, true, Vector2i(3, 3))
		shutters(Vector3(x, 1.34, 1.52), 0.52, 0.62, trim)
		flower_box(Vector3(x, 0.92, 1.66), 0.7, OAK.lightened(0.12))
	ivy(-0.68, 1.56, 2.1, 0.3, true)
	if rng.randf() < 0.6:
		barrel(Vector3(1.55, 0, 1.95))
	else:
		log_pile(Vector3(-1.6, 0, 1.95), 4)


## A brick town house: sash windows, stone trim, a slate roof with a dormer, and a row of chimney pots.
func _terrace() -> void:
	var brick: Color = BRICKS[rng.randi() % BRICKS.size()]
	var trim: Color = DOORS[rng.randi() % DOORS.size()]
	var white := Color(0.93, 0.91, 0.86)
	box(Vector3(4.0, 4.5, 3.4), Vector3(0, 2.25, 0), brick, MeshKit.BRICK)
	box(Vector3(4.1, 0.55, 3.5), Vector3(0, 0.24, 0), PALE.darkened(0.15), MeshKit.STONE)
	for x in [-1.0, 1.0]:          # stone corners
		for z in [-1.0, 1.0]:
			for k in 9:
				var long := 0.34 if k % 2 == 0 else 0.22
				box(Vector3(long, 0.3, long), Vector3(x * (2.03 - long * 0.5), 0.72 + k * 0.42, z * (1.73 - long * 0.5)), PALE, MeshKit.PLASTER)
	for z in [-1.0, 1.0]:
		box(Vector3(4.12, 0.1, 0.12), Vector3(0, 2.38, z * 1.72), PALE, MeshKit.PLASTER)
		box(Vector3(4.3, 0.16, 0.3), Vector3(0, 4.5, z * 1.8), white)
		box(Vector3(4.2, 0.1, 0.18), Vector3(0, 4.36, z * 1.76), white)
		box(Vector3(4.24, 0.3, 0.12), Vector3(0, 4.66, z * 1.84), SLATE_BLUE.darkened(0.2), MeshKit.PLAIN, Vector3(z * 0.3, 0, 0))      # the gutter
		for k in 14:
			box(Vector3(0.12, 0.1, 0.1), Vector3(-1.95 + k * 0.3, 4.27, z * 1.78), white)
	# Slates in courses, a lead ridge, gable walls.
	var shape := PackedVector2Array([Vector2(-1.95, 4.55), Vector2(-1.85, 4.56), Vector2(0, 5.93), Vector2(1.85, 4.56), Vector2(1.95, 4.55)])
	pull(shape, -2.0, 2.0, brick, MeshKit.BRICK, 0.0, 1)
	var tilt := atan2(1.4, 1.95)
	for s in [-1.0, 1.0]:
		for k in 7:
			var d := 0.17 + k * 0.34
			box(Vector3(4.24, 0.055, 0.42), Vector3(0, 6.13 - sin(tilt) * d + 0.012 * k, s * cos(tilt) * d), SLATE_BLUE.darkened(0.06 * (k % 2)), MeshKit.BRICK, Vector3(s * (tilt - 0.07), 0, 0))
	box(Vector3(4.28, 0.1, 0.16), Vector3(0, 6.17, 0), Color(0.42, 0.44, 0.48))
	# A dormer looks out of the roof.
	box(Vector3(1.0, 0.95, 1.0), Vector3(0, 5.2, 0.98), white)
	window(Vector3(0, 5.2, 1.5), 0.62, 0.62, white.darkened(0.12), true, Vector2i(2, 2))
	for s in [-1.0, 1.0]:
		box(Vector3(0.78, 0.06, 1.25), Vector3(s * 0.31, 5.83, 0.95), SLATE_BLUE, MeshKit.BRICK, Vector3(0, 0, -s * 0.55))
	chimney(Vector3(1.62, 4.6, -0.7), 2.0, 0.56, brick.darkened(0.12), MeshKit.BRICK, 2)
	door(Vector3(-1.1, 0.28, 1.73), 0.92, 1.86, trim, white, true)
	box(Vector3(0.92, 0.26, 0.05), Vector3(-1.1, 2.4, 1.75), LIT, MeshKit.WINDOW, Vector3.ZERO, true)      # a light over the door
	box(Vector3(1.4, 0.1, 0.42), Vector3(-1.1, 2.62, 1.88), white)
	for s in [-1.0, 1.0]:
		box(Vector3(0.1, 0.28, 0.28), Vector3(-1.1 + s * 0.58, 2.44, 1.84), white)
	for k in 2:
		box(Vector3(1.3, 0.16, 0.36), Vector3(-1.1, 0.2 - k * 0.16, 1.9 + k * 0.3), PALE, MeshKit.PLASTER)
	for q in [Vector3(0.9, 1.35, 1.72), Vector3(-1.1, 3.38, 1.72), Vector3(0.9, 3.38, 1.72)]:
		window(q, 0.86, 1.08, white, true, Vector2i(2, 4))
		box(Vector3(1.16, 0.2, 0.08), q + Vector3(0, 0.72, 0.01), PALE, MeshKit.PLASTER)
		box(Vector3(0.18, 0.27, 0.12), q + Vector3(0, 0.72, 0.02), PALE.lightened(0.1), MeshKit.PLASTER)
		if rng.randf() < 0.65:
			flower_box(q + Vector3(0, -0.62, 0.16), 0.9, IRON.lightened(0.08))
	at = Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
	for q in [Vector3(-0.95, 1.4, 1.72), Vector3(0.95, 1.4, 1.72), Vector3(-0.95, 3.38, 1.72), Vector3(0.95, 3.38, 1.72)]:
		window(q, 0.8, 1.0, white, true, Vector2i(2, 2))
	at = Transform3D.IDENTITY
	post(0.05, 4.2, Vector3(1.88, 2.35, 1.8), IRON.lightened(0.1), -1.0, MeshKit.METAL)
	box(Vector3(0.24, 0.16, 0.16), Vector3(1.88, 4.18, 1.8), IRON.lightened(0.1))
	lantern(Vector3(-0.36, 2.0, 1.92))
	if rng.randf() < 0.55:
		ivy(1.45, 1.74, 3.6, 0.5)


const SLATE_BLUE := Color(0.32, 0.35, 0.41)


## Modern flats: render and cedar, deep balconies with plants, and a garden and solar panels on the roof.
func _flats() -> void:
	var wash: Color = [Color(0.9, 0.9, 0.88), Color(0.84, 0.86, 0.88), Color(0.88, 0.84, 0.78)][rng.randi() % 3]
	var cedar := Color(0.62, 0.4, 0.24)
	var dark := Color(0.2, 0.22, 0.25)
	var deck := Color(0.66, 0.67, 0.68)
	box(Vector3(4.0, 6.0, 3.6), Vector3(0, 3.0, 0), wash, MeshKit.PLASTER)
	box(Vector3(4.06, 0.36, 3.66), Vector3(0, 0.16, 0), dark.lightened(0.15), MeshKit.STONE)
	box(Vector3(1.42, 5.7, 0.08), Vector3(-1.2, 3.15, 1.82), cedar, MeshKit.WOOD)
	for k in 9:
		box(Vector3(0.03, 5.7, 0.05), Vector3(-1.86 + k * 0.165, 3.15, 1.87), cedar.darkened(0.3))
	for side in [-1.0, 1.0]:
		box(Vector3(0.08, 5.6, 1.1), Vector3(side * 2.02, 3.2, -0.6), dark.lightened(0.25), MeshKit.METAL)
	box(Vector3(4.24, 0.2, 3.84), Vector3(0, 6.08, 0), dark)
	box(Vector3(4.1, 0.34, 0.1), Vector3(0, 6.3, 1.82), wash, MeshKit.PLASTER)
	box(Vector3(4.1, 0.34, 0.1), Vector3(0, 6.3, -1.82), wash, MeshKit.PLASTER)
	for side in [-1.0, 1.0]:
		box(Vector3(0.1, 0.34, 3.6), Vector3(side * 2.0, 6.3, 0), wash, MeshKit.PLASTER)
	# The way in: a glazed door under a canopy.
	box(Vector3(0.98, 2.1, 0.06), Vector3(-1.2, 1.1, 1.88), LIT, MeshKit.WINDOW, Vector3.ZERO, true)
	for x in [-0.5, 0.0, 0.5]:
		box(Vector3(0.07, 2.16, 0.09), Vector3(-1.2 + x, 1.1, 1.9), dark, MeshKit.METAL)
	box(Vector3(1.08, 0.08, 0.09), Vector3(-1.2, 2.16, 1.9), dark, MeshKit.METAL)
	box(Vector3(1.5, 0.09, 0.8), Vector3(-1.2, 2.4, 2.2), dark, MeshKit.METAL)
	box(Vector3(1.1, 0.02, 0.5), Vector3(-1.2, 2.345, 2.2), Color(1.0, 0.95, 0.85), MeshKit.PLAIN, Vector3.ZERO, true)
	box(Vector3(1.5, 0.12, 0.6), Vector3(-1.2, 0.02, 2.1), deck, MeshKit.PLASTER)
	# Big windows, and balconies to sit out on.
	for up in 2:
		var y := 1.55 + up * 2.9
		var glow := rng.randf() < 0.7
		box(Vector3(1.9, 1.75, 0.05), Vector3(0.75, y, 1.82), LIT if glow else Color(0.3, 0.42, 0.52), MeshKit.WINDOW if glow else MeshKit.PLAIN, Vector3.ZERO, glow)
		for x in [-0.97, 0.0, 0.97]:
			box(Vector3(0.07, 1.85, 0.1), Vector3(0.75 + x, y, 1.84), dark, MeshKit.METAL)
		for q in [-0.9, 0.9]:
			box(Vector3(2.0, 0.07, 0.1), Vector3(0.75, y + q, 1.84), dark, MeshKit.METAL)
	window(Vector3(-1.2, 4.45, 1.87), 0.8, 1.2, dark, true, Vector2i(1, 1), false)
	box(Vector3(2.4, 0.13, 0.92), Vector3(0.75, 3.28, 2.24), deck, MeshKit.PLASTER)
	for k in 13:
		box(Vector3(0.025, 0.78, 0.025), Vector3(-0.42 + k * 0.195, 3.72, 2.67), dark, MeshKit.METAL)
	box(Vector3(2.42, 0.05, 0.06), Vector3(0.75, 4.12, 2.67), cedar, MeshKit.WOOD)
	for x in [-0.44, 1.94]:
		box(Vector3(0.04, 0.05, 0.88), Vector3(x, 4.12, 2.26), dark, MeshKit.METAL)
		box(Vector3(0.03, 0.78, 0.03), Vector3(x, 3.72, 2.3), dark, MeshKit.METAL)
	flower_box(Vector3(1.35, 3.46, 2.52), 0.9, dark.lightened(0.2))
	at = Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
	for up in 2:
		for x in [-1.05, 1.05]:
			window(Vector3(x, 1.6 + up * 2.9, 1.82), 1.1, 1.2, dark, rng.randf() < 0.6, Vector2i(2, 1))
	box(Vector3(0.66, 0.5, 0.3), Vector3(0, 3.3, 1.95), Color(0.82, 0.83, 0.84), MeshKit.METAL)
	post(0.17, 0.03, Vector3(0, 3.3, 2.11), dark, -1.0, MeshKit.PLAIN, "z")
	at = Transform3D.IDENTITY
	# On the roof.
	for k in 2:
		box(Vector3(1.0, 0.04, 1.3), Vector3(-1.2 + k * 1.1, 6.5, -0.7), Color(0.1, 0.17, 0.36), MeshKit.METAL, Vector3(0.35, 0, 0))
		box(Vector3(1.04, 0.03, 1.34), Vector3(-1.2 + k * 1.1, 6.48, -0.71), Color(0.8, 0.82, 0.85), MeshKit.METAL, Vector3(0.35, 0, 0))
	box(Vector3(1.5, 0.3, 0.5), Vector3(1.0, 6.33, 1.1), cedar, MeshKit.WOOD)
	var list := []
	for i in 60:
		list.append([Vector3(1.0 + rng.randf_range(-0.72, 0.72), 6.5 + rng.randf() * 0.5, 1.1 + rng.randf_range(-0.22, 0.22)), Vector3(rng.randf_range(-1, 1), 1, rng.randf_range(-0.3, 1)), 0.1, LEAF.lightened(rng.randf() * 0.25)])
	leaves(list)
	if rng.randf() < 0.5:
		ivy(-1.75, 1.92, 3.4, 0.24)


# --- The pieces you build ---

## Dresses one side of a wall: side is +1 or -1, the way it faces. outside gets the weather and the plants.
func wall(type: String, side: float, outside: bool) -> void:
	at = Transform3D(Basis(Vector3.UP, 0.0 if side > 0.0 else PI), Vector3.ZERO)
	var gap := 0.7 if type == "doorway" else (0.95 if type == "window_wall" else 0.0)
	match type:
		"wall", "doorway", "window_wall":
			var z := 0.155
			for y in [0.1, 2.9]:
				if gap == 0.7 and y < 1.0:
					for s in [-1.0, 1.0]:
						box(Vector3(1.3, 0.2, 0.07), Vector3(s * 1.35, y, z), OAK, MeshKit.WOOD)
				else:
					box(Vector3(4.0, 0.2, 0.07), Vector3(0, y, z), OAK, MeshKit.WOOD)
			for x in [-1.92, 1.92] if gap > 0.0 else [-1.92, -0.66, 0.66, 1.92]:
				box(Vector3(0.16, 2.7, 0.07), Vector3(x, 1.5, z), OAK.lightened(rng.randf() * 0.07), MeshKit.WOOD)
			if gap == 0.0:
				for s in [-1.0, 1.0]:
					beam(Vector3(s * 1.85, 0.25, z), Vector3(s * 0.74, 1.55, z), 0.1, OAK)
				box(Vector3(1.2, 0.12, 0.06), Vector3(-1.28, 1.62, z), OAK, MeshKit.WOOD)
				box(Vector3(1.2, 0.12, 0.06), Vector3(1.28, 1.62, z), OAK, MeshKit.WOOD)
			elif gap == 0.7:
				for s in [-1.0, 1.0]:
					box(Vector3(0.14, 2.4, 0.09), Vector3(s * 0.77, 1.2, z), OAK, MeshKit.WOOD)
				box(Vector3(1.8, 0.18, 0.1), Vector3(0, 2.47, z), OAK, MeshKit.WOOD)
			if outside:
				var line := []
				for k in 11:
					var x := -1.9 + k * 0.38
					if absf(x) > gap - 0.05 or gap != 0.7:
						line.append(Vector3(x, 0.02, z + 0.05))
				stones(line, 0.16, RUBBLE)
		"stone_wall", "stone_window":
			var z := 0.2
			for k in 17:      # stones that stand a little proud of the rest
				var p := Vector3(rng.randf_range(-1.75, 1.75), rng.randf_range(0.35, 2.8), z)
				if type == "stone_window" and absf(p.x) < 1.05 and absf(p.y - 1.65) < 0.85:
					continue
				box(Vector3(rng.randf_range(0.28, 0.5), rng.randf_range(0.16, 0.26), 0.05), p, Structures.STONE.lerp(PALE, rng.randf() * 0.4).darkened(rng.randf() * 0.16), MeshKit.PLASTER)
			box(Vector3(4.04, 0.26, 0.09), Vector3(0, 0.13, z), Structures.STONE_DARK, MeshKit.STONE)
			box(Vector3(4.04, 0.14, 0.1), Vector3(0, 2.93, z), PALE.darkened(0.1), MeshKit.PLASTER)
		"concrete_wall", "modern_window":
			var z := 0.15
			box(Vector3(4.0, 0.2, 0.05), Vector3(0, 0.1, z), Color(0.36, 0.37, 0.39), MeshKit.PLASTER)
			box(Vector3(4.0, 0.08, 0.05), Vector3(0, 2.95, z), Color(0.5, 0.51, 0.52), MeshKit.METAL)
			if type == "concrete_wall":
				for x in [-1.75, -0.92, 0.92, 1.75]:
					for y in [0.55, 2.55]:
						post(0.045, 0.02, Vector3(x, y, z + 0.005), Color(0.42, 0.42, 0.42), -1.0, MeshKit.PLAIN, "z")
				if outside and rng.randf() < 0.45:       # warm boards between the joints
					box(Vector3(1.24, 2.62, 0.05), Vector3(0, 1.56, z + 0.01), Color(0.6, 0.4, 0.25), MeshKit.WOOD)
					for k in 7:
						box(Vector3(0.025, 2.62, 0.03), Vector3(-0.54 + k * 0.18, 1.56, z + 0.04), Color(0.4, 0.26, 0.16))
				elif outside and rng.randf() < 0.5:
					post(0.045, 2.9, Vector3(1.62, 1.5, z + 0.07), Color(0.4, 0.42, 0.45), -1.0, MeshKit.METAL)
		"castle_wall":
			var z := 0.41
			for k in 22:
				box(Vector3(rng.randf_range(0.36, 0.62), rng.randf_range(0.2, 0.32), 0.05), Vector3(rng.randf_range(-1.65, 1.65), rng.randf_range(0.6, 4.4), z), Structures.STONE.lerp(PALE, rng.randf() * 0.35).darkened(rng.randf() * 0.18), MeshKit.PLASTER)
			pull(PackedVector2Array([Vector2(z - 0.02, 0.0), Vector2(z + 0.2, 0.0), Vector2(z + 0.02, 0.6)]), -2.0, 2.0, Structures.STONE_DARK, MeshKit.STONE, 0.0, 1)
			for k in 7:
				box(Vector3(0.22, 0.24, 0.22), Vector3(-1.72 + k * 0.575, 4.72, z + 0.04), Structures.STONE_DARK, MeshKit.PLASTER)
			box(Vector3(4.0, 0.16, 0.26), Vector3(0, 4.92, z + 0.05), PALE.darkened(0.14), MeshKit.PLASTER)
			box(Vector3(0.12, 1.0, 0.03), Vector3(0, 2.9, z), Color(0.04, 0.04, 0.05))
			box(Vector3(0.42, 0.12, 0.03), Vector3(0, 3.0, z), Color(0.04, 0.04, 0.05))
	if outside:
		var z: float = {"stone_wall": 0.23, "stone_window": 0.23, "castle_wall": 0.44, "concrete_wall": 0.2}.get(type, 0.2)
		var luck := rng.randf()
		if type == "castle_wall" and luck < 0.5:
			ivy(rng.randf_range(-1.2, 1.2), z, 4.2, 0.6)
		elif type in ["wall", "stone_wall"] and luck < 0.42:
			ivy(rng.randf_range(-1.3, 1.3), z, rng.randf_range(1.8, 2.8), 0.5, type == "wall" and luck < 0.18)
		elif type == "doorway" and luck < 0.6:
			lantern(Vector3(1.12, 1.9, 0.3))
			if luck < 0.3:
				ivy(-1.0, z, 2.5, 0.25, true)
		elif type == "stone_window":
			flower_box(Vector3(0, 0.86, 0.34), 1.3, OAK.lightened(0.1))
	at = Transform3D.IDENTITY


## A thatched roof over one square, ridge along z as the old one was: soft, thick, and rolled at the eaves.
func thatch() -> void:
	at = Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3.ZERO)
	var straw := STRAW.lerp(OLD_STRAW, 0.2)       # the same on every piece, so a long roof reads as one
	var shape := PackedVector2Array([Vector2(-2.46, 2.86), Vector2(-2.52, 3.02), Vector2(-2.3, 3.24), Vector2(-1.2, 4.08), Vector2(-0.5, 4.6), Vector2(-0.16, 4.78), Vector2(0.16, 4.78), Vector2(0.5, 4.6), Vector2(1.2, 4.08), Vector2(2.3, 3.24), Vector2(2.52, 3.02), Vector2(2.46, 2.86), Vector2(2.2, 2.94), Vector2(0.0, 4.5), Vector2(-2.2, 2.94)])
	pull(shape, -2.3, 2.3, straw, MeshKit.THATCH, 0.0, 4, straw.darkened(0.4)).set_meta("tint", 1)
	var ridge := PackedVector2Array([Vector2(-0.8, 4.36), Vector2(-0.76, 4.47), Vector2(-0.2, 4.87), Vector2(0.2, 4.87), Vector2(0.76, 4.47), Vector2(0.8, 4.36), Vector2(0.0, 4.72)])
	pull(ridge, -2.34, 2.34, straw.darkened(0.15), MeshKit.THATCH, 0.0, 1).set_meta("tint", 1)
	for s in [-1.0, 1.0]:
		for k in 10:
			var x := -2.1 + k * 0.42
			beam(Vector3(x, 4.52, s * 0.72), Vector3(x + 0.21, 4.72, s * 0.45), 0.032, OAK.lightened(0.2))
			beam(Vector3(x + 0.21, 4.72, s * 0.45), Vector3(x + 0.42, 4.52, s * 0.72), 0.032, OAK.lightened(0.2))
	at = Transform3D.IDENTITY


## Clay tiles in rows, rounded like the real thing, with a row of ridge tiles on top.
func tiles(c: Color) -> void:
	at = Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3.ZERO)
	var tilt := atan2(1.55, 2.1)
	var down := Vector2(1.55, 2.1).length() + 0.46
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var col := PackedColorArray()
	var rows := 7
	for s in [-1.0, 1.0]:
		var along := Vector3(0, -sin(tilt), s * cos(tilt))
		var out := Vector3(0, cos(tilt), s * sin(tilt))
		for r in rows:
			for k in 13:
				var x0 := -2.32 + k * 0.357
				var tone := c.darkened(rng.randf() * 0.16).lightened(rng.randf() * 0.08)
				if rng.randf() < 0.06:
					tone = tone.lerp(Color(0.4, 0.42, 0.24), 0.5)     # a mossy one
				var top := Vector3(0, 4.62, 0) + along * (down * r / rows) + out * 0.05
				var low := Vector3(0, 4.62, 0) + along * (down * (r + 1) / rows + 0.05) + out * 0.1
				for q in 3:      # each tile is a shallow arch
					var a := PI * q / 3.0
					var b := PI * (q + 1) / 3.0
					var pa := Vector3(x0 + 0.1785 - cos(a) * 0.1785, 0, 0) + out * sin(a) * 0.07
					var pb := Vector3(x0 + 0.1785 - cos(b) * 0.1785, 0, 0) + out * sin(b) * 0.07
					var face := (out + Vector3(-cos((a + b) * 0.5), 0, 0) * 0.7).normalized()
					for p in [top + pa, top + pb, low + pb, top + pa, low + pb, low + pa]:
						v.append(p)
						n.append(face)
						col.append(tone)
					if r % 2 == 0 and r < rows - 1:
						continue
					for p in [low + pa, low + pb, low + Vector3(x0 + 0.1785, 0, 0)]:
						v.append(p)
						n.append(along)
						col.append(tone.darkened(0.45))
	raw(v, n, col).set_meta("tint", 1)
	for s in [-1.0, 1.0]:
		var slab := PackedVector2Array([Vector2(0, 4.6), Vector2(s * 2.48, 2.78), Vector2(s * 2.48, 2.68), Vector2(0, 4.46)])
		pull(slab, -2.3, 2.3, OAK.lightened(0.05), MeshKit.WOOD, 0.0, 1)
	for k in 12:
		post(0.13, 0.4, Vector3(-2.18 + k * 0.396, 4.66, 0), c.darkened(0.1 + 0.05 * (k % 2)), 0.115, MeshKit.PLAIN, "x")
	at = Transform3D.IDENTITY


## The triangles under a pitched roof, front and back, and the boards along their edges.
func gables(fill: Color, frame: Color) -> void:
	for e in [-1.0, 1.0]:
		at = Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3.ZERO)
		pull(PackedVector2Array([Vector2(-2.0, 3.0), Vector2(2.0, 3.0), Vector2(0, 4.48)]), e * 1.9, e * 2.06, fill, MeshKit.PLASTER, 0.0, 1)
		at = Transform3D(Basis(Vector3.UP, 0.0 if e > 0.0 else PI), Vector3.ZERO)
		for s in [-1.0, 1.0]:
			beam(Vector3(s * 2.42, 2.86, 2.28), Vector3(0, 4.58, 2.28), 0.13, frame)
			beam(Vector3(s * 1.2, 3.08, 2.09), Vector3(0, 3.95, 2.09), 0.09, frame)
		box(Vector3(0.13, 1.35, 0.08), Vector3(0, 3.7, 2.08), frame, MeshKit.WOOD)
		box(Vector3(4.0, 0.15, 0.1), Vector3(0, 3.05, 2.08), frame, MeshKit.WOOD)
	at = Transform3D.IDENTITY


## What stands on a flat roof.
func roof_garden() -> void:
	var list := []
	box(Vector3(1.5, 0.32, 0.56), Vector3(-0.95, 3.42, -1.45), Color(0.6, 0.4, 0.25), MeshKit.WOOD)
	for i in 55:
		list.append([Vector3(-0.95 + rng.randf_range(-0.7, 0.7), 3.6 + rng.randf() * 0.45, -1.45 + rng.randf_range(-0.24, 0.24)), Vector3(rng.randf_range(-1, 1), 1, rng.randf_range(-1, 1)), 0.1, LEAF.lightened(rng.randf() * 0.25) if i % 6 else BLOOMS[i % 5]])
	leaves(list)


## The keep of a castle, one side at a time.
func tower() -> void:
	for turn in 4:
		at = Transform3D(Basis(Vector3.UP, turn * PI / 2.0), Vector3.ZERO)
		var z := 1.81
		for k in 26:
			box(Vector3(rng.randf_range(0.34, 0.6), rng.randf_range(0.2, 0.32), 0.05), Vector3(rng.randf_range(-1.45, 1.45), rng.randf_range(0.8, 7.5), z), Structures.STONE.lerp(PALE, rng.randf() * 0.35).darkened(rng.randf() * 0.18), MeshKit.PLASTER)
		pull(PackedVector2Array([Vector2(z - 0.02, 0.0), Vector2(z + 0.26, 0.0), Vector2(z + 0.02, 0.9)]), -1.9, 1.9, Structures.STONE_DARK, MeshKit.STONE, 0.0, 1)
		for k in 6:
			box(Vector3(0.24, 0.34, 0.3), Vector3(-1.5 + k * 0.6, 7.84, z + 0.06), Structures.STONE_DARK, MeshKit.PLASTER)
		for y in [2.6, 5.4]:
			box(Vector3(0.14, 1.0, 0.03), Vector3(0, y, z + 0.01), Color(0.04, 0.04, 0.05))
			box(Vector3(0.5, 0.14, 0.09), Vector3(0, y - 0.6, z + 0.03), PALE, MeshKit.PLASTER)
			box(Vector3(0.5, 0.16, 0.09), Vector3(0, y + 0.6, z + 0.03), PALE, MeshKit.PLASTER)
		if turn == 1 or (turn == 3 and rng.randf() < 0.5):
			ivy(rng.randf_range(-0.8, 0.8), z + 0.03, 5.6, 0.7)
	at = Transform3D.IDENTITY
