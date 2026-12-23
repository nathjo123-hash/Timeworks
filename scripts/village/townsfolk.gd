class_name Townsfolk
extends RefCounted
## Builds a villager from their style (see Wardrobe). The same clothes are drawn simply for people further off
## (h._simple), so nobody seems to change as you walk up.

const STEEL := Color(0.6, 0.63, 0.69)
const BRASS := Color(0.82, 0.66, 0.34)
const LEATHER := Color(0.4, 0.27, 0.17)


static func _on(c) -> bool:
	return c is Color and c.a > 0.0


static func build(h: Humanoid, st: Dictionary) -> void:
	var near := not h._simple
	Traveller.lift = 0.0 if near else 0.014
	var skin: Color = st["skin"]
	var top: Color = st["top"]
	var legs: Color = st["legs"]
	var woman: bool = st["woman"]
	var fat: float = st["build"]
	var outfit: String = st["outfit"]
	var cloth := MeshKit.FUR if outfit == "furs" else MeshKit.CLOTH
	var hip := (0.176 if woman else 0.166) * fat
	var waist := (0.124 if woman else 0.147) * fat
	var chest := (0.163 if woman else 0.188) * lerpf(1.0, fat, 0.8)
	var belly := 0.012 * clampf((fat - 1.0) * 12.0, 0.0, 1.0)
	h._body = h._node(h, Vector3(0, Humanoid.HIP_HEIGHT, 0))
	var seat: Color = st.get("skirt", legs)
	h._loft(h._body, [[-0.115, 0.05, 0.06], [-0.085, 0.115 * fat, 0.094], [-0.02, hip * 0.985, 0.117, 0.004], [0.06, hip * 0.96, 0.111], [0.13, waist, 0.1]], seat, 2.3, 16, false, cloth)
	h._torso = h._node(h._body, Vector3(0, 0.08, 0))
	var tor := h._torso
	var bust := -0.02 if woman else -0.008
	var rings := [[-0.03, waist * 1.03, 0.101 + belly, -belly], [0.07, waist, 0.1 + belly, -belly], [0.18, lerpf(waist, chest, 0.6), 0.114 + belly * 0.5, bust * 0.5], [0.28, chest, 0.127 + (0.012 if woman else 0.0), bust],
		[0.36, chest * 1.05, 0.122, bust * 0.5], [0.42, chest * 1.02, 0.107, 0.0], [0.46, chest * 0.86, 0.095, 0.004], [0.49, chest * 0.6, 0.085, 0.007], [0.52, 0.07, 0.072, 0.01]]
	h._loft(tor, rings, top, 2.35, 18, false, cloth)
	h._loft(tor, [[0.46, 0.08, 0.07, 0.008], [0.5, 0.059, 0.057, 0.006], [0.54, 0.049, 0.052, 0.002], [0.61, 0.051, 0.057, 0.0]], skin, 2.1, 12)
	var skirt := _skirt(h, st, hip, waist, fat, cloth, near)
	_front(h, st, rings, skirt, near, chest, waist, cloth)
	h._head = h._node(tor, Vector3(0, 0.54, 0))
	h._head.scale = Vector3.ONE * 1.05
	Faces.face(h, st)
	Faces.hair(h, st)
	_head_things(h, st, near)
	for side in 2:
		_arm(h, st, side, chest, near, cloth)
	for side in 2:
		_leg(h, st, side, fat, near)
	_behind(h, st, rings, near, chest)
	for l in h._lids:
		l.scale.y = 0.3
		l.position.y = 0.0165
	if h._mouth:
		h._mouth.visible = false
	Traveller.lift = 0.0
	h.stoop = 1.0 if st["old"] else 0.0
	h.scale = Vector3.ONE * float(st["tall"])


## Cloth lying on the body over part of the way round. rows: [height, from, to] in angles from the front.
static func _panel(h: Humanoid, on: Node3D, rings: Array, rows: Array, out: float, c: Color, kind := MeshKit.CLOTH) -> void:
	var wide := 6 if h._simple else 12
	var steps := 1 if h._simple else 2
	var lines := []
	for i in rows.size() - 1:
		for s in steps:
			var u := float(s) / steps
			lines.append([lerpf(rows[i][0], rows[i + 1][0], u), lerpf(rows[i][1], rows[i + 1][1], u), lerpf(rows[i][2], rows[i + 1][2], u)])
	lines.append(rows[-1])
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var idx := PackedInt32Array()
	for r in lines.size():
		for k in wide + 1:
			var edge := k == 0 or k == wide or r == 0 or r == lines.size() - 1
			var q := Traveller._place(rings, lines[r][0], lerpf(lines[r][1], lines[r][2], float(k) / wide), out + Traveller.lift)
			v.append(q.origin)
			n.append(-q.basis.z)
			if edge:   # turned in at the edge, so it has some thickness
				v.append(q.origin + q.basis.z * (out + Traveller.lift + 0.004))
				n.append(-q.basis.z)
			else:
				v.append(q.origin)
				n.append(-q.basis.z)
	var tri := func(a: int, b: int, d: int) -> void:
		if (v[b] - v[a]).cross(v[d] - v[a]).dot(n[a] + n[b] + n[d]) > 0.0:
			idx.append_array([a, d, b])
		else:
			idx.append_array([a, b, d])
	var row := (wide + 1) * 2
	for r in lines.size() - 1:
		for k in wide:
			var a := r * row + k * 2
			tri.call(a, a + 2, a + row)
			tri.call(a + 2, a + row + 2, a + row)
	var side := func(a: int, b: int, away: Vector3) -> void:   # the turned-in edges
		var from := v.size()
		for q: int in [a, b, a + 1, b + 1]:
			v.append(v[q])
			n.append(away)
		tri.call(from, from + 1, from + 2)
		tri.call(from + 1, from + 3, from + 2)
	for r in lines.size() - 1:
		for e in [0, wide]:
			var a: int = r * row + e * 2
			side.call(a, a + row, (v[a] - v[r * row + (2 if e == 0 else (wide - 1) * 2)]).normalized())
	for k in wide:
		side.call(k * 2, k * 2 + 2, (v[k * 2] - v[row + k * 2]).normalized())
		var last := (lines.size() - 1) * row + k * 2
		side.call(last, last + 2, (v[last] - v[last - row]).normalized())
	var m := MeshInstance3D.new()
	m.material_override = Humanoid._material(c, false)
	m.set_meta("loft", [v, n, idx])
	m.set_meta("kind", kind)
	on.add_child(m)


## Rings let out by a bit, over part of the height.
static func _over(rings: Array, from: float, to: float, out: float) -> Array:
	var got := []
	for y in [from] + rings.map(func(r: Array) -> float: return r[0]).filter(func(y: float) -> bool: return y > from + 0.015 and y < to - 0.015) + [to]:
		var i := 0
		while i < rings.size() - 2 and y > float(rings[i + 1][0]):
			i += 1
		var u := clampf((y - rings[i][0]) / (rings[i + 1][0] - rings[i][0]), 0.0, 1.0)
		var r := [y]
		for k in [1, 2, 3]:
			var a: float = rings[i][k] if rings[i].size() > k else 0.0
			var b: float = rings[i + 1][k] if rings[i + 1].size() > k else 0.0
			r.append(lerpf(a, b, u) + (out if k < 3 else 0.0))
		got.append(r)
	return got


## Kilts are part of the body; anything longer hangs on a joint of its own, so it can swing and fold.
static func _skirt(h: Humanoid, st: Dictionary, hip: float, waist: float, fat: float, cloth: int, near: bool) -> Array:
	if not st.has("skirt"):
		return []
	var hem: float = st.get("hem", 0.0)
	var c: Color = st["skirt"]
	var on := h._body
	if hem > 0.3 or near:
		h._skirt = h._node(h._body, Vector3.ZERO)
		on = h._skirt
		h._skirt_long = hem > 0.3
	var low := lerpf(-0.24, -0.75, hem)
	var wide := lerpf(0.208, 0.3, hem) * lerpf(1.0, fat, 0.7)
	var deep := lerpf(0.166, 0.26, hem)
	if not near:
		wide *= 1.05
		deep *= 1.1
		hip *= 1.05
	var rings := [[low, wide, deep], [lerpf(low, -0.05, 0.35), lerpf(wide, hip * 1.1, 0.32), lerpf(deep, 0.14, 0.32)], [lerpf(low, -0.05, 0.7), lerpf(wide, hip * 1.12, 0.72), lerpf(deep, 0.142, 0.72)], [-0.04, hip * 1.09, 0.137], [0.04, hip * 1.02, 0.121], [0.1, waist * 1.04, 0.105]]
	rings = rings.map(func(r: Array) -> Array: return r + [0.0])
	h._loft(on, [[low + 0.012, wide * 0.93, deep * 0.93]] + rings, c, 2.15, 18, false, cloth)
	if st["outfit"] == "furs":
		for i in (18 if near else 9):   # a ragged hem
			var n := 18 if near else 9
			var q := Traveller._place(rings, low + 0.02, i * TAU / n, 0.002)
			var long := 0.05 + 0.035 * absf(sin(i * 2.3))
			Parts.sweep(on, [q.origin, q.origin + Vector3(0, -long * 0.6, 0) - q.basis.z * 0.004, q.origin + Vector3(0, -long, 0)], -q.basis.z, [Vector2(0.04 if near else 0.075, 0.01), Vector2(0.028 if near else 0.05, 0.009), Vector2(0.002, 0.003)], c.darkened(0.12 * (i % 2)), 6, 2.0, cloth)
		return rings
	if hem > 0.3 and near:   # folds
		for i in 14:
			var a := (i + 0.5) * TAU / 14.0
			var line := []
			var outs := []
			for y in [-0.06, lerpf(low, -0.05, 0.55), low + 0.004]:
				var q := Traveller._place(rings, y, a, -0.004)
				line.append(q.origin)
				outs.append(-q.basis.z)
			Parts.sweep(on, line, outs, [Vector2(0.004, 0.004), Vector2(0.019, 0.014), Vector2(0.032, 0.021)], c.lightened(0.035), 6, 2.0, cloth)
	if st.has("accent") and st["outfit"] in ["tunic", "medieval"]:
		h._loft(on, [[low - 0.002, wide * 1.012, deep * 1.015], [low + 0.004, wide * 1.02, deep * 1.025], [low + 0.028, wide * 1.008, deep * 1.01], [low + 0.034, wide * 0.99, deep * 0.99]], st["accent"].darkened(0.08), 2.15, 18)
	return rings


## Everything on the front and round the body: collars, belts, waistcoats, aprons, armour.
static func _front(h: Humanoid, st: Dictionary, rings: Array, skirt: Array, near: bool, chest: float, waist: float, cloth: int) -> void:
	var tor := h._torso
	var top: Color = st["top"]
	var accent: Color = st.get("accent", top.lightened(0.2))
	var woman: bool = st["woman"]
	var outfit: String = st["outfit"]
	var belt: Color = st["belt"]
	match outfit:
		"furs":
			if st.get("shawl", false):
				var fur: Color = accent
				h._loft(tor, _over(rings, 0.36, 0.505, 0.022), fur, 2.2, 18, false, cloth)
				for i in (16 if near else 8):   # tufts round the edge of the pelt
					var n := 16 if near else 8
					var q := Traveller._place(rings, 0.385, i * TAU / n, 0.016)
					Parts.sweep(tor, [q.origin + Vector3(0, 0.02, 0), q.origin + Vector3(0, -0.035, 0) - q.basis.z * 0.01, q.origin + Vector3(0, -0.085 - 0.02 * (i % 3), 0)], -q.basis.z, [Vector2(0.034 if near else 0.06, 0.016), Vector2(0.027 if near else 0.05, 0.013), Vector2(0.002, 0.003)], fur.darkened(0.1 * (i % 2)), 6, 2.0, cloth)
			else:      # one strap, the other shoulder bare
				_panel(h, tor, rings, [[0.345, 0.55, 2.6], [0.42, 0.75, 2.4], [0.47, 0.95, 2.2], [0.515, 1.0, 2.1]], 0.004, st["skin"], MeshKit.PLAIN)
				_panel(h, tor, rings, [[0.4, 0.0, 0.75], [0.45, 0.1, 0.9], [0.51, 0.2, 1.0]], 0.0035, st["skin"], MeshKit.PLAIN)
			var string := []
			for i in 9:
				string.append(Traveller._place(rings, 0.478 - 0.075 * cos((i - 4) * 0.35), (i - 4) * 0.26, 0.022 if st.get("shawl", false) else 0.006).origin)
			if near:
				Parts.sweep(tor, string, Vector3(0, 0, -1), Vector2(0.003, 0.003), Color(0.3, 0.2, 0.12), 5)
				for i in range(1, 8):
					var at: Vector3 = string[i]
					Parts.sweep(tor, [at, at + Vector3(0, -0.018, -0.005), at + Vector3(0, -0.04 - 0.012 * float(i == 4), -0.002)], Vector3(0, 0, -1), [Vector2(0.0065, 0.006), Vector2(0.0055, 0.005), Vector2(0.001, 0.001)], Color(0.93, 0.89, 0.78) if i % 2 == 0 else Color(0.75, 0.35, 0.22), 5)
		"tunic":
			h._loft(tor, [[0.468, 0.122, 0.1, 0.004], [0.48, 0.116, 0.1, 0.006], [0.505, 0.088, 0.088, 0.008], [0.512, 0.078, 0.08, 0.009]], accent, 2.2, 16)
			if near:
				Traveller._band(tor, rings, [[0.47, 0.0], [0.4, 0.0], [0.36, 0.0]], 0.011, 0.003, accent)
				for x in [-1.0, 1.0]:   # pins at the shoulders
					h._loft(tor, [[-0.006, 0.013, 0.013], [0.0, 0.017, 0.017], [0.006, 0.01, 0.01]], BRASS, 2.0, 10, true).transform = Traveller._place(rings, 0.445, x * 0.62, 0.01)
		"medieval":
			if woman and _on(st.get("bodice")):
				_panel(h, tor, rings, [[0.0, -PI, PI], [0.12, -PI, PI], [0.24, -PI, PI], [0.31, -PI, PI]], 0.007, st["bodice"])
				for x in [-1.0, 1.0]:
					Traveller._band(tor, rings, [[0.3, x * 0.75], [0.4, x * 0.62], [0.455, x * 0.75]], 0.017, 0.005, st["bodice"])
				if near:
					for i in 5:   # laced up the front
						var y := 0.045 + i * 0.052
						for x in [-1.0, 1.0]:
							Traveller._band(tor, rings, [[y, x * -0.13], [y + 0.045, x * 0.13]], 0.0035, 0.009, accent)
			if near:
				h._loft(tor, [[0.462, 0.128, 0.102, 0.004], [0.48, 0.113, 0.101, 0.006], [0.504, 0.088, 0.09, 0.008], [0.51, 0.076, 0.08, 0.009]], accent, 2.3, 16, false, cloth)
				if not woman and not st.get("hood", false) and not _on(st.get("plate")):
					_panel(h, tor, rings, [[0.36, -0.03, 0.03], [0.43, -0.11, 0.11], [0.49, -0.24, 0.24]], 0.004, accent)
					for y in [0.385, 0.415, 0.445]:
						Traveller._band(tor, rings, [[y, -0.12], [y + 0.012, 0.12]], 0.0028, 0.005, belt)
			if st.get("hood", false):
				var c: Color = top.darkened(0.3)
				h._loft(tor, _over(rings, 0.355, 0.5, 0.016), c, 2.2, 18, false, cloth)
				h._loft(tor, [[0.45, 0.12, 0.1, 0.01], [0.5, 0.108, 0.105, 0.022], [0.535, 0.1, 0.092, 0.036], [0.56, 0.078, 0.07, 0.045]], c.lightened(0.05), 2.1, 16, false, cloth)
				Parts.sweep(tor, Parts.curve([Vector3(0, 0.51, 0.1), Vector3(0, 0.44, 0.155), Vector3(0, 0.34, 0.16), Vector3(0, 0.25, 0.145)]), Vector3(0, 0, 1), [Vector2(0.075, 0.04), Vector2(0.07, 0.035), Vector2(0.055, 0.03), Vector2(0.04, 0.024), Vector2(0.028, 0.018), Vector2(0.016, 0.012), Vector2(0.004, 0.004)], c, 8, 2.0, cloth)
		"workwear":
			h._loft(tor, [[0.476, 0.1, 0.09, 0.006], [0.505, 0.079, 0.081, 0.006], [0.53, 0.067, 0.07, 0.004], [0.533, 0.06, 0.063, 0.004]], accent, 2.3, 16)
			if near and not st.get("scarf", false):
				for x in [-1.0, 1.0]:
					_panel(h, tor, rings, [[0.455, x * 0.12, x * 0.3], [0.485, x * 0.05, x * 0.6], [0.505, x * 0.02, x * 0.8]], 0.012, accent)
		"modern":
			if not st.get("hoodie", false):
				h._loft(tor, [[0.482, 0.1, 0.091, 0.006], [0.497, 0.09, 0.087, 0.008], [0.512, 0.078, 0.079, 0.008], [0.516, 0.068, 0.07, 0.008]], (accent if not _on(st.get("jacket")) else top.darkened(0.1)), 2.2, 16)
			else:
				var c: Color = top.darkened(0.1)
				h._loft(tor, [[0.455, 0.12, 0.1, 0.012], [0.495, 0.112, 0.108, 0.022], [0.535, 0.1, 0.092, 0.036], [0.56, 0.078, 0.068, 0.046]], c, 2.1, 16, false, cloth)
				_panel(h, tor, rings, [[0.04, -0.85, 0.85], [0.1, -0.85, 0.85], [0.16, -0.5, 0.5]], 0.009, c)
				if near:
					for x in [-1.0, 1.0]:
						Traveller._band(tor, rings, [[0.47, x * 0.2], [0.41, x * 0.19], [0.355, x * 0.2]], 0.0035, 0.004, accent)
			if _on(st.get("stripes")) and not _on(st.get("overalls")):
				for y in [0.14, 0.215, 0.29]:
					Traveller._band(tor, rings, [[y, -PI], [y, -2.0], [y, -1.0], [y, 0.0], [y, 1.0], [y, 2.0], [y, PI]], 0.014, 0.002, st["stripes"])
		"future":
			var neon: Color = st["neon"]
			h._loft(tor, [[0.475, 0.108, 0.097, 0.006], [0.505, 0.086, 0.086, 0.007], [0.545, 0.077, 0.08, 0.005], [0.549, 0.068, 0.071, 0.005]], accent, 2.2, 16)
			_panel(h, tor, rings, [[0.36, -PI, PI], [0.42, -PI, PI], [0.485, -PI, PI]], 0.006, accent)
			Traveller._band(tor, rings, [[0.355, -PI], [0.355, -2.2], [0.355, -1.3], [0.335, -0.6], [0.3, 0.0], [0.335, 0.6], [0.355, 1.3], [0.355, 2.2], [0.355, PI]], 0.004, 0.006, neon, true)
			if near:
				Traveller._band(tor, rings, [[0.29, 0.0], [0.15, 0.0], [0.05, 0.0]], 0.003, 0.004, neon, true)
	if _on(st.get("coat")):       # open down the front, with skirts to the knee
		var c: Color = st["coat"]
		_panel(h, tor, rings, [[-0.03, 0.42, TAU - 0.42], [0.12, 0.36, TAU - 0.36], [0.28, 0.4, TAU - 0.4], [0.42, 0.5, TAU - 0.5], [0.5, 0.9, TAU - 0.9]], 0.011, c)
		var tails := [[-0.46, 0.235, 0.18, 0.0], [-0.2, 0.215, 0.16, 0.0], [0.0, 0.19, 0.137, 0.0], [0.09, waist * 1.12, 0.116, 0.0]]
		_panel(h, h._body, tails, [[-0.46, 0.5, TAU - 0.5], [-0.2, 0.46, TAU - 0.46], [0.09, 0.42, TAU - 0.42]], 0.003, c)
		_lapels(h, rings, c.darkened(0.08), near)
	if _on(st.get("jacket")):
		var c: Color = st["jacket"]
		_panel(h, tor, rings, [[-0.045, 0.42, TAU - 0.42], [0.1, 0.36, TAU - 0.36], [0.28, 0.4, TAU - 0.4], [0.42, 0.5, TAU - 0.5], [0.5, 0.85, TAU - 0.85]], 0.012, c)
		_lapels(h, rings, c.lightened(0.07), near)
	if _on(st.get("vest")):
		var c: Color = st["vest"]
		var open := 0.02 if st.get("buttons", false) else 0.4
		_panel(h, tor, rings, [[-0.035, open + 0.12, TAU - open - 0.12], [0.06, open, TAU - open], [0.24, open, TAU - open], [0.34, open + 0.22, TAU - open - 0.22], [0.42, open + 0.4, TAU - open - 0.4], [0.485, 0.95, TAU - 0.95]], 0.009, c)
		if near and st.get("buttons", false):
			for y in [0.07, 0.125, 0.18, 0.235]:
				h._loft(tor, [[-0.004, 0.006, 0.006], [0.0, 0.0075, 0.0075], [0.004, 0.006, 0.006]], BRASS, 2.0, 8, true).transform = Traveller._place(rings, y, 0.05, 0.012)
			Traveller._band(tor, rings, [[0.15, 0.07], [0.118, 0.3], [0.13, 0.55]], 0.0025, 0.013, BRASS)     # a watch chain
			for x in [-1.0, 1.0]:
				Traveller._band(tor, rings, [[0.13, x * 0.5], [0.133, x * 0.85]], 0.006, 0.0125, c.darkened(0.3))
		if st.get("hivis", false):
			for y in [0.1, 0.2]:
				Traveller._band(tor, rings, [[y, open], [y, 1.0], [y, 2.0], [y, PI], [y, 4.2], [y, 5.2], [y, TAU - open]], 0.012, 0.011, Color(0.92, 0.94, 0.75))
	if _on(st.get("shoulders")):   # a shawl, crossed in front
		var c: Color = st["shoulders"]
		_panel(h, tor, rings, [[0.3, 0.35, TAU - 0.35], [0.38, 0.25, TAU - 0.25], [0.46, 0.25, TAU - 0.25], [0.51, 0.35, TAU - 0.35]], 0.016, c)
		for x in [-1.0, 1.0]:
			Traveller._band(tor, rings, [[0.42, x * 0.55], [0.3, x * 0.2], [0.2, x * -0.12]], 0.035, 0.013, c)
	if _on(st.get("overalls")):
		var c: Color = st["overalls"]
		_panel(h, tor, rings, [[-0.03, -PI, PI], [0.06, -PI, PI], [0.12, -PI, PI]], 0.008, c)
		_panel(h, tor, rings, [[0.1, -0.95, 0.95], [0.2, -0.75, 0.75], [0.31, -0.58, 0.58]], 0.01, c)
		for x in [-1.0, 1.0]:
			Traveller._band(tor, rings, [[0.3, x * 0.5], [0.4, x * 0.58], [0.46, x * 0.9], [0.485, x * 1.4], [0.47, x * 2.0], [0.4, x * 2.5], [0.25, x * 2.8], [0.1, x * 2.9]], 0.015, 0.009, c)
			if near:
				Traveller._block(tor, Vector3(0.026, 0.026, 0.008), Traveller._place(rings, 0.3, x * 0.5, 0.018), BRASS)
		if near:
			_panel(h, tor, rings, [[0.17, -0.38, 0.38], [0.26, -0.38, 0.38]], 0.016, c.darkened(0.14))
	if st.get("apron", false) and not skirt.is_empty():
		_panel(h, h._skirt if h._skirt else h._body, skirt, [[skirt[0][0] + 0.07, -0.72, 0.72], [-0.3, -0.72, 0.72], [-0.04, -0.72, 0.72], [0.09, -0.7, 0.7]], 0.024 if h._skirt else 0.012, Color(0.9, 0.87, 0.8))
	if _on(st.get("bib")):
		var c: Color = st["bib"]
		_panel(h, tor, rings, [[-0.03, -1.35, 1.35], [0.08, -1.2, 1.2], [0.2, -0.8, 0.8], [0.36, -0.55, 0.55]], 0.013, c)
		var fall: Array = skirt if not skirt.is_empty() else [[-0.42, 0.2, 0.17, 0.0], [-0.1, 0.19, 0.145, 0.0], [0.09, waist * 1.12, 0.117, 0.0]]
		_panel(h, h._skirt if h._skirt else h._body, fall, [[maxf(-0.44, float(fall[0][0]) + 0.05) if h._skirt else -0.4 if skirt.is_empty() else float(fall[0][0]) - 0.0, -1.0, 1.0], [-0.1, -1.1, 1.1], [0.09, -1.2, 1.2]], 0.02, c)
		for x in [-1.0, 1.0]:
			Traveller._band(tor, rings, [[0.35, x * 0.48], [0.43, x * 0.6], [0.48, x * 1.0], [0.505, x * 1.8]], 0.009, 0.012, c.darkened(0.1))
		if near:
			_panel(h, tor, rings, [[0.04, -0.4, 0.4], [0.12, -0.4, 0.4]], 0.019, c.darkened(0.1))
	if _on(st.get("plate")):
		_armour(h, st, rings, near)
	if st.get("sash", false):
		var c: Color = accent
		Traveller._band(tor, rings, [[0.47, 0.8], [0.4, 0.55], [0.25, 0.1], [0.1, -0.5], [0.0, -1.0], [0.05, -1.8], [0.2, -2.6], [0.36, -3.4], [0.45, -4.2], [0.48, -5.0]], 0.026, 0.006, c)
	if st.get("scarf", false):
		var c: Color = st["scarf_colour"]
		h._loft(tor, [[0.478, 0.1, 0.096, 0.0], [0.495, 0.106, 0.104, -0.003], [0.525, 0.092, 0.094, -0.002], [0.545, 0.074, 0.08, 0.0]], c, 2.0, 14, false, cloth)
		if near:
			Parts.sweep(tor, [Vector3(0.02, 0.5, -0.1), Vector3(0.035, 0.45, -0.128), Vector3(0.05, 0.39, -0.142)], Vector3(0, 0, -1), [Vector2(0.016, 0.012), Vector2(0.026, 0.009), Vector2(0.03, 0.006)], c, 8, 2.6, cloth)
			Parts.sweep(tor, [Vector3(0.015, 0.5, -0.102), Vector3(0.0, 0.46, -0.13), Vector3(-0.012, 0.42, -0.142)], Vector3(0, 0, -1), [Vector2(0.014, 0.012), Vector2(0.02, 0.009), Vector2(0.022, 0.006)], c.darkened(0.12), 8, 2.6, cloth)
	# A belt, and what hangs from it.
	if _on(st.get("overalls")) or st.get("hoodie", false) or (_on(st.get("vest")) and st.get("buttons", false) and not st.get("tools", false)):
		return
	var o := 0.0 if near else 0.009
	h._loft(tor, [[-0.028, waist * 1.1 + o, 0.117 + o], [-0.022, waist * 1.14 + o, 0.12 + o], [0.022, waist * 1.13 + o, 0.119 + o], [0.028, waist * 1.08 + o, 0.112 + o]], belt, 2.3, 18)
	if not near:
		return
	if outfit in ["furs", "tunic"]:   # knotted, with the ends hanging
		for x in [-1.0, 1.0]:
			Parts.sweep(tor, [Vector3(0.01 * x, 0.0, -0.124), Vector3(0.02 * x, -0.05, -0.143), Vector3(0.03 * x, -0.13 - 0.02 * x, -0.153)], Vector3(0, 0, -1), Vector2(0.009, 0.004), belt.darkened(0.1), 6)
		h._loft(tor, [[-0.016, 0.014, 0.01], [0.0, 0.019, 0.014], [0.016, 0.014, 0.01]], belt.darkened(0.1), 2.0, 8).position = Vector3(0, 0, -0.122)
	else:
		Traveller._block(tor, Vector3(0.05, 0.042, 0.012), Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.122)), BRASS if outfit != "future" else st["neon"], outfit == "future")
	var round_ := _over(rings, -0.03, 0.12, 0.014)
	if st.get("beltbag", false) or outfit == "furs":
		var at := Traveller._place(round_, -0.02, 1.2, 0.012)
		h._loft(tor, [[-0.075, 0.022, 0.016], [-0.05, 0.036, 0.024], [-0.01, 0.028, 0.02], [0.012, 0.016, 0.014], [0.022, 0.02, 0.016]], LEATHER.lightened(0.08), 2.2, 10).transform = at
	if st.get("tools", false):
		for q in [[-1.15, 0.07], [1.15, 0.07], [2.2, 0.06]]:
			var at := Traveller._place(round_, -0.03, q[0], 0.014)
			Traveller._block(tor, Vector3(q[1], 0.09, 0.04), at, LEATHER)
		for q in [[-1.0, Color(0.75, 0.2, 0.15)], [-1.25, STEEL], [1.1, Color(0.9, 0.75, 0.3)], [2.2, STEEL]]:
			var at := Traveller._place(round_, 0.035, q[0], 0.018)
			Traveller._block(tor, Vector3(0.013, 0.075, 0.013), at, q[1])


static func _lapels(h: Humanoid, rings: Array, c: Color, near: bool) -> void:
	h._loft(h._torso, [[0.47, 0.122, 0.1, 0.014], [0.5, 0.104, 0.1, 0.02], [0.535, 0.09, 0.088, 0.02], [0.538, 0.08, 0.078, 0.02]], c, 2.2, 16, false, MeshKit.CLOTH)
	if near:
		for x in [-1.0, 1.0]:
			_panel(h, h._torso, rings, [[0.24, x * 0.4, x * 0.46], [0.36, x * 0.42, x * 0.72], [0.45, x * 0.5, x * 0.95], [0.5, x * 0.7, x * 1.15]], 0.018, c)


static func _armour(h: Humanoid, st: Dictionary, rings: Array, near: bool) -> void:
	var c: Color = st["plate"]
	var tor := h._torso
	if st["armoured"] and st["outfit"] != "furs":
		h._loft(tor, _over(rings, 0.055, 0.46, 0.014), c, 2.25, 18, false, MeshKit.PLAIN)
		h._loft(tor, [[0.44, 0.13, 0.11, 0.004], [0.465, 0.128, 0.112, 0.006], [0.485, 0.108, 0.1, 0.006], [0.488, 0.095, 0.09, 0.006]], c.lightened(0.15), 2.2, 16)
		if near:
			Traveller._band(tor, rings, [[0.42, 0.0], [0.28, 0.0], [0.08, 0.0]], 0.009, 0.019, c.lightened(0.15))
			for y in [0.075, 0.13]:
				Traveller._band(tor, rings, [[y, -PI], [y, -1.6], [y, 0.0], [y, 1.6], [y, PI]], 0.004, 0.018, c.darkened(0.35))
		for i in (12 if near else 8):   # a skirt of straps
			var n := 12 if near else 8
			var a := i * TAU / n
			var from := Vector3(sin(a) * 0.185, 0.02, -cos(a) * 0.142)
			Parts.sweep(h._body, [from, from * Vector3(1.12, 0, 1.12) + Vector3(0, -0.13, 0), from * Vector3(1.22, 0, 1.22) + Vector3(0, -0.24, 0)], Vector3(sin(a), 0, -cos(a)), Vector2(0.036 if near else 0.055, 0.007), LEATHER.darkened(0.1 * (i % 2)), 6, 3.5)
	elif st["outfit"] == "furs":       # ribs of bone across the chest
		for i in 4:
			var y := 0.14 + i * 0.062
			for x in [-1.0, 1.0]:
				Traveller._band(tor, rings, [[y, x * 0.12], [y + 0.018, x * 0.55], [y + 0.03, x * 1.0]], 0.012, 0.009, c)
		Traveller._band(tor, rings, [[0.36, 0.0], [0.22, 0.0], [0.11, 0.0]], 0.012, 0.007, LEATHER)
	else:                              # a uniform with a plated vest
		_panel(h, tor, rings, [[0.03, -PI, PI], [0.12, -PI, PI], [0.3, -PI, PI], [0.4, -0.7, 0.7]], 0.02, c.darkened(0.2))
		_panel(h, tor, rings, [[0.36, PI - 1.0, PI + 1.0], [0.44, PI - 0.8, PI + 0.8]], 0.02, c.darkened(0.2))
		for x in [-1.0, 1.0]:
			Traveller._band(tor, rings, [[0.38, x * 0.55], [0.45, x * 0.7], [0.485, x * 1.4], [0.45, x * 2.4]], 0.02, 0.012, c.darkened(0.3))
			if near:
				for a in [0.25, 0.72]:
					Traveller._block(tor, Vector3(0.05, 0.06, 0.026), Traveller._place(rings, 0.12, x * a, 0.028), c.darkened(0.35))


static func _head_things(h: Humanoid, st: Dictionary, near: bool) -> void:
	var head := h._head
	var c: Color = st.get("hat_colour", Color(0.3, 0.25, 0.2))
	if st.get("paint", false) and near:   # stripes across the cheeks
		for x in [-1.0, 1.0]:
			for i in 2:
				Parts.sweep(head, [Vector3(x * 0.04, 0.112 - i * 0.017, -0.1275), Vector3(x * 0.066, 0.108 - i * 0.017, -0.118), Vector3(x * 0.088, 0.102 - i * 0.017, -0.1)], Vector3(x * 0.4, 0, -1), Vector2(0.0042, 0.0035), Color(0.62, 0.16, 0.1), 6)
	if st.get("glasses", false):
		for x in [-1.0, 1.0]:
			var ring := []
			for i in 13:
				ring.append(Vector3(x * 0.047 + cos(i * TAU / 12.0) * 0.03, 0.151 + sin(i * TAU / 12.0) * 0.026, -0.141 + absf(cos(i * TAU / 12.0) * 0.5 + 0.5 * x) * 0.004))
			if near:
				Parts.sweep(head, ring, Vector3(0, 0, -1), Vector2(0.0026, 0.0026), Color(0.13, 0.11, 0.1), 5)
			Parts.beam(head, Vector3(x * 0.078, 0.155, -0.137), Vector3(x * 0.127, 0.158, 0.0), 0.005, Color(0.13, 0.11, 0.1))
		Parts.beam(head, Vector3(-0.018, 0.155, -0.142), Vector3(0.018, 0.155, -0.142), 0.005, Color(0.13, 0.11, 0.1))
	match st.get("hat", ""):
		"band":
			h._loft(head, [[0.212, 0.134, 0.143, 0.006], [0.216, 0.1385, 0.1475, 0.006], [0.24, 0.137, 0.1465, 0.006], [0.244, 0.131, 0.14, 0.006]], c, 2.15, 18)
		"wreath":
			for i in (18 if near else 9):
				var a := i * TAU / (18.0 if near else 9.0)
				var from := Vector3(sin(a) * 0.135, 0.226 + 0.006 * (i % 2), -cos(a) * 0.144 + 0.006)
				var along := Vector3(cos(a), 0.25 if i % 2 else -0.15, sin(a))
				Parts.sweep(head, [from, from + along * 0.03 + Vector3(sin(a), 0, -cos(a)) * 0.012, from + along * 0.062], Vector3(sin(a), 0.1, -cos(a)), [Vector2(0.006, 0.004), Vector2(0.017 if near else 0.024, 0.005), Vector2(0.002, 0.002)], c.lightened(0.12 * (i % 3)), 6)
		"kerchief", "bonnet":
			h._loft(head, [[0.1, 0.1, 0.06, 0.092], [0.16, 0.133, 0.11, 0.045], [0.225, 0.139, 0.142, 0.016], [0.28, 0.124, 0.137, 0.008], [0.322, 0.082, 0.094, 0.008], [0.342, 0.028, 0.032, 0.008]], c, 2.15, 18, false, MeshKit.CLOTH)
			if near:
				h._loft(head, [[0.12, 0.022, 0.02, 0.155], [0.14, 0.03, 0.026, 0.158], [0.16, 0.022, 0.02, 0.15]], c.darkened(0.1), 2.0, 8)
				for x in [-1.0, 1.0]:
					Parts.sweep(head, [Vector3(x * 0.012, 0.135, 0.165), Vector3(x * 0.035, 0.08, 0.18), Vector3(x * 0.05, 0.02, 0.17)], Vector3(0, 0, 1), [Vector2(0.012, 0.007), Vector2(0.022, 0.006), Vector2(0.012, 0.004)], c, 6)
			if st["hat"] == "bonnet":
				Parts.sweep(head, Parts.curve([Vector3(-0.135, 0.1, -0.03), Vector3(-0.14, 0.23, -0.1), Vector3(0, 0.31, -0.135), Vector3(0.14, 0.23, -0.1), Vector3(0.135, 0.1, -0.03)]), Vector3(0, 0.3, -1), Vector2(0.022, 0.035), c.darkened(0.06), 8, 2.6, MeshKit.CLOTH)
		"felt":
			h._loft(head, [[0.222, 0.15, 0.16, 0.006], [0.232, 0.158, 0.17, 0.006], [0.252, 0.143, 0.153, 0.006], [0.27, 0.139, 0.149, 0.008], [0.32, 0.115, 0.125, 0.02], [0.362, 0.07, 0.075, 0.038], [0.385, 0.02, 0.022, 0.055]], c, 2.1, 18, false, MeshKit.CLOTH)
			if near:
				Parts.sweep(head, Parts.curve([Vector3(0.14, 0.25, 0.0), Vector3(0.155, 0.31, 0.05), Vector3(0.15, 0.36, 0.13)]), Vector3(1, 0, 0), [Vector2(0.004, 0.003), Vector2(0.014, 0.003), Vector2(0.018, 0.003), Vector2(0.013, 0.003), Vector2(0.002, 0.002)], Color(0.75, 0.2, 0.15), 6)
		"bucket":
			h._loft(head, [[0.196, 0.185, 0.2, 0.004], [0.204, 0.187, 0.202, 0.004], [0.245, 0.143, 0.153, 0.006], [0.3, 0.13, 0.14, 0.006], [0.34, 0.112, 0.122, 0.006], [0.347, 0.05, 0.055, 0.006]], c, 2.05, 18, false, MeshKit.CLOTH)
			h._loft(head, [[0.246, 0.145, 0.155, 0.006], [0.268, 0.1395, 0.1495, 0.006]], c.darkened(0.35), 2.05, 18)
		"beanie":
			h._loft(head, [[0.196, 0.137, 0.146, 0.008], [0.202, 0.142, 0.151, 0.008], [0.24, 0.142, 0.152, 0.008], [0.247, 0.137, 0.147, 0.008]], c.lightened(0.1), 2.15, 18, false, MeshKit.CLOTH)
			h._loft(head, [[0.245, 0.138, 0.147, 0.008], [0.29, 0.124, 0.134, 0.01], [0.335, 0.08, 0.09, 0.014], [0.36, 0.02, 0.022, 0.016]], c, 2.1, 18, false, MeshKit.CLOTH)
		"chef":
			h._loft(head, [[0.225, 0.136, 0.146, 0.006], [0.23, 0.14, 0.15, 0.006], [0.31, 0.138, 0.148, 0.006], [0.32, 0.148, 0.156, 0.006], [0.37, 0.168, 0.176, 0.008], [0.415, 0.15, 0.158, 0.008], [0.435, 0.07, 0.075, 0.008]], c, 2.05, 18, false, MeshKit.CLOTH)
		"bowler":
			h._loft(head, [[0.226, 0.178, 0.195, 0.006], [0.232, 0.182, 0.2, 0.006], [0.244, 0.146, 0.156, 0.006], [0.3, 0.14, 0.15, 0.006], [0.35, 0.105, 0.115, 0.006], [0.37, 0.035, 0.04, 0.006]], c, 2.05, 18)
			h._loft(head, [[0.245, 0.1475, 0.1575, 0.006], [0.27, 0.1465, 0.1565, 0.006]], c.lightened(0.18), 2.05, 18)
		"goggles":
			h._loft(head, [[0.222, 0.134, 0.143, 0.006], [0.226, 0.1385, 0.1475, 0.006], [0.246, 0.137, 0.1465, 0.006], [0.25, 0.131, 0.14, 0.006]], c, 2.15, 18)
			for x in [-1.0, 1.0]:
				h._loft(head, [[-0.028, 0.03, 0.03], [-0.02, 0.033, 0.033], [0.012, 0.033, 0.033], [0.018, 0.028, 0.028]], BRASS, 2.0, 12, true).transform = Transform3D(Basis(Vector3.RIGHT, 0.25), Vector3(x * 0.04, 0.238, -0.135))
				h._loft(head, [[-0.031, 0.022, 0.022], [-0.027, 0.026, 0.026]], Color(0.35, 0.55, 0.6), 2.0, 12, true).transform = Transform3D(Basis(Vector3.RIGHT, 0.25), Vector3(x * 0.04, 0.238, -0.135))
		"hardhat":
			h._loft(head, [[0.222, 0.146, 0.157, 0.004], [0.23, 0.149, 0.16, 0.004], [0.28, 0.144, 0.155, 0.006], [0.335, 0.108, 0.118, 0.006], [0.362, 0.035, 0.04, 0.006]], c, 2.1, 18)
			h._loft(head, [[-0.235, 0.06, 0.006, 0.222], [-0.2, 0.1, 0.008, 0.226], [-0.12, 0.14, 0.009, 0.23], [0.06, 0.155, 0.008, 0.228]], c.lightened(0.08), 2.1, 14, true)
			Parts.sweep(head, Parts.curve([Vector3(0, 0.285, -0.14), Vector3(0, 0.352, -0.07), Vector3(0, 0.37, 0.01), Vector3(0, 0.35, 0.09), Vector3(0, 0.28, 0.152)]), [Vector3(0, 0.3, -1), Vector3(0, 0.6, -0.7), Vector3(0, 1, -0.4), Vector3(0, 1, -0.2), Vector3(0, 1, 0), Vector3(0, 1, 0.2), Vector3(0, 1, 0.4), Vector3(0, 0.6, 0.7), Vector3(0, 0.3, 1)], Vector2(0.018, 0.008), c.lightened(0.08), 8, 3.0)
		"bone":
			h._loft(head, [[0.2, 0.139, 0.15, 0.006], [0.215, 0.145, 0.156, 0.006], [0.29, 0.128, 0.14, 0.006], [0.34, 0.075, 0.085, 0.006], [0.355, 0.02, 0.025, 0.006]], c, 2.1, 16)
			for x in [-1.0, 1.0]:
				Parts.sweep(head, Parts.curve([Vector3(x * 0.12, 0.26, -0.02), Vector3(x * 0.19, 0.3, -0.03), Vector3(x * 0.21, 0.38, -0.06)]), Vector3(0, 0, 1), [Vector2(0.026, 0.026), Vector2(0.023, 0.023), Vector2(0.017, 0.017), Vector2(0.01, 0.01), Vector2(0.002, 0.002)], c.darkened(0.12), 8)
		"helm":
			h._loft(head, [[0.1, 0.128, 0.09, 0.062], [0.17, 0.142, 0.125, 0.034], [0.215, 0.146, 0.156, 0.008], [0.28, 0.136, 0.148, 0.006], [0.34, 0.085, 0.095, 0.006], [0.365, 0.025, 0.03, 0.006]], c, 2.1, 18)
			h._loft(head, [[0.205, 0.147, 0.158, 0.006], [0.21, 0.152, 0.163, 0.006], [0.228, 0.151, 0.162, 0.006], [0.233, 0.146, 0.157, 0.006]], c.lightened(0.15), 2.1, 18)
			for x in [-1.0, 1.0]:   # cheek guards
				Parts.sweep(head, [Vector3(x * 0.137, 0.21, -0.055), Vector3(x * 0.129, 0.12, -0.075), Vector3(x * 0.104, 0.05, -0.085)], Vector3(x, 0, -0.2), [Vector2(0.034, 0.006), Vector2(0.032, 0.006), Vector2(0.014, 0.005)], c, 6, 3.0)
			Parts.sweep(head, Parts.curve([Vector3(0, 0.33, -0.12), Vector3(0, 0.41, -0.05), Vector3(0, 0.43, 0.04), Vector3(0, 0.36, 0.15), Vector3(0, 0.22, 0.2)]), Vector3(1, 0, 0), [Vector2(0.012, 0.01), Vector2(0.03, 0.012), Vector2(0.042, 0.013), Vector2(0.05, 0.013), Vector2(0.052, 0.013), Vector2(0.05, 0.013), Vector2(0.044, 0.012), Vector2(0.034, 0.011), Vector2(0.016, 0.008)], Color(0.62, 0.13, 0.11), 8, 2.0, MeshKit.FUR)
		"kettle":
			h._loft(head, [[0.21, 0.205, 0.22, 0.004], [0.216, 0.208, 0.223, 0.004], [0.245, 0.147, 0.158, 0.006], [0.3, 0.134, 0.145, 0.006], [0.35, 0.085, 0.095, 0.006], [0.372, 0.022, 0.026, 0.006]], c, 2.05, 20)
			h._loft(head, [[0.02, 0.105, 0.1, 0.014], [0.09, 0.129, 0.115, 0.03], [0.17, 0.133, 0.12, 0.035], [0.23, 0.135, 0.14, 0.012]], c.darkened(0.3), 2.15, 16)
		"kepi":
			h._loft(head, [[0.218, 0.135, 0.145, 0.006], [0.222, 0.139, 0.149, 0.006], [0.31, 0.128, 0.136, -0.002], [0.33, 0.122, 0.13, -0.006], [0.334, 0.05, 0.055, -0.006]], c, 2.1, 18, false, MeshKit.CLOTH)
			h._loft(head, [[-0.215, 0.05, 0.005, 0.214], [-0.185, 0.085, 0.007, 0.222], [-0.12, 0.105, 0.008, 0.234]], Color(0.08, 0.08, 0.09), 2.2, 12, true)
			h._loft(head, [[0.226, 0.1405, 0.1505, 0.006], [0.242, 0.1395, 0.1495, 0.006]], BRASS, 2.1, 18)
		"combat":
			h._loft(head, [[0.15, 0.138, 0.1, 0.055], [0.19, 0.15, 0.145, 0.02], [0.225, 0.153, 0.166, 0.004], [0.29, 0.143, 0.156, 0.004], [0.34, 0.1, 0.11, 0.004], [0.365, 0.032, 0.036, 0.004]], c, 2.2, 18)
			if st["outfit"] == "future":
				_panel(h, head, [[0.1, 0.13, 0.142, -0.004], [0.2, 0.14, 0.152, 0.0]], [[0.125, -1.0, 1.0], [0.192, -1.1, 1.1]], 0.006, st["neon"].darkened(0.4), MeshKit.PLAIN)
			elif near:
				Parts.sweep(head, [Vector3(-0.133, 0.17, -0.01), Vector3(-0.1, 0.04, -0.05), Vector3(0, -0.004, -0.085), Vector3(0.1, 0.04, -0.05), Vector3(0.133, 0.17, -0.01)], Vector3(0, -0.4, -1), Vector2(0.008, 0.004), Color(0.15, 0.15, 0.16), 6)


static func _arm(h: Humanoid, st: Dictionary, side: int, chest: float, near: bool, cloth: int) -> void:
	var sx := -1.0 if side == 0 else 1.0
	var th := (0.86 if st["woman"] else 1.0) * lerpf(1.0, float(st["build"]), 0.6)
	var skin: Color = st["skin"]
	var cut: String = st.get("arms", "short")
	var sleeve: Color = st.get("sleeve", st["top"])
	var long := cut in ["long", "puff", "wide"]
	var sh := h._node(h._torso, Vector3(sx * (chest + 0.012), 0.425, 0.004))
	var bare := cut in ["bare", "short"]
	h._loft(sh, [[-0.315, 0.036 * th, 0.039 * th], [-0.24, 0.045 * th, 0.049 * th], [-0.14, 0.053 * th, 0.06 * th, -0.004], [-0.05, 0.056 * th, 0.065 * th], [0.0, 0.055 * th, 0.065 * th], [0.035, 0.042 * th, 0.052 * th], [0.056, 0.015, 0.02]], skin if bare else sleeve, 2.05, 14, false, MeshKit.PLAIN if bare else cloth)
	match cut:
		"short":
			h._loft(sh, [[-0.142, 0.057 * th, 0.063 * th], [-0.145, 0.068 * th, 0.074 * th], [-0.135, 0.07 * th, 0.076 * th], [-0.05, 0.063 * th, 0.073 * th], [0.0, 0.0605 * th, 0.071 * th], [0.036, 0.047 * th, 0.057 * th], [0.06, 0.018, 0.023]], st["top"] if not _on(st.get("jacket")) else sleeve, 2.05, 14, false, cloth)
			if near and st["outfit"] == "tunic":
				h._loft(sh, [[-0.148, 0.067 * th, 0.073 * th], [-0.144, 0.0725 * th, 0.0785 * th], [-0.126, 0.072 * th, 0.078 * th], [-0.122, 0.067 * th, 0.073 * th]], st["accent"], 2.05, 14)
		"puff":
			h._loft(sh, [[-0.17, 0.05 * th, 0.055 * th], [-0.15, 0.064 * th, 0.069 * th], [-0.08, 0.082 * th, 0.088 * th], [0.0, 0.074 * th, 0.082 * th], [0.042, 0.05 * th, 0.058 * th], [0.062, 0.018, 0.022]], sleeve, 2.0, 14, false, cloth)
	if _on(st.get("plate")) and st["armoured"]:
		var c: Color = st["plate"] if st["outfit"] != "furs" else Color(0.5, 0.38, 0.25)
		for q in [[-0.07, 0.006], [-0.03, 0.012]]:
			h._loft(sh, [[q[0] - 0.004, 0.062 * th, 0.07 * th], [q[0], 0.07 * th + q[1], 0.078 * th + q[1]], [q[0] + 0.045, 0.067 * th + q[1], 0.077 * th + q[1]], [q[0] + 0.082, 0.05 * th + q[1], 0.059 * th + q[1]], [q[0] + 0.1, 0.02 + q[1], 0.024 + q[1]]], c if q[1] > 0.01 else c.darkened(0.15), 2.1, 14, false, MeshKit.PLAIN if st["outfit"] != "furs" else MeshKit.FUR)
	var el := h._node(sh, Vector3(0, -0.28, 0))
	var low: Color = sleeve if long else skin
	h._loft(el, [[-0.25, 0.027 * th, 0.031 * th], [-0.2, 0.032 * th, 0.036 * th], [-0.09, 0.044 * th, 0.048 * th, 0.002], [-0.02, 0.042 * th, 0.0455 * th], [0.02, 0.036 * th, 0.04 * th], [0.045, 0.02, 0.022]], low, 2.05, 14, false, cloth if long else MeshKit.PLAIN)
	if long and cut != "wide":
		h._loft(el, [[-0.236, 0.034 * th, 0.038 * th], [-0.23, 0.04 * th, 0.044 * th], [-0.2, 0.0405 * th, 0.0445 * th], [-0.193, 0.036 * th, 0.04 * th]], sleeve.darkened(0.16) if st["outfit"] != "future" else st["accent"], 2.1, 12)
	elif cut == "wide":        # hanging sleeves
		h._loft(el, [[-0.222, 0.05 * th, 0.06 * th, 0.012], [-0.226, 0.066 * th, 0.092 * th, 0.022], [-0.21, 0.066 * th, 0.09 * th, 0.02], [-0.1, 0.054 * th, 0.062 * th, 0.008], [0.0, 0.046 * th, 0.05 * th]], sleeve, 2.05, 14, false, cloth)
		h._loft(el, [[-0.23, 0.064 * th, 0.09 * th, 0.022], [-0.226, 0.0685 * th, 0.0945 * th, 0.022], [-0.206, 0.068 * th, 0.0925 * th, 0.02], [-0.202, 0.064 * th, 0.087 * th, 0.02]], st["accent"], 2.05, 14)
	elif cut == "rolled":
		h._loft(el, [[-0.075, 0.047 * th, 0.051 * th], [-0.068, 0.055 * th, 0.059 * th], [-0.035, 0.057 * th, 0.061 * th], [-0.022, 0.05 * th, 0.054 * th], [0.03, 0.04 * th, 0.045 * th]], sleeve, 2.05, 14, false, cloth)
	elif near and cut == "bare" and side == 0:     # a thong round the wrist
		h._loft(el, [[-0.215, 0.034 * th, 0.038 * th], [-0.21, 0.038 * th, 0.042 * th], [-0.17, 0.041 * th, 0.045 * th], [-0.165, 0.037 * th, 0.041 * th]], LEATHER, 2.05, 12)
	var hand: Color = st.get("gloves", skin)
	if st.has("gloves") and hand != skin:
		h._loft(el, [[-0.24, 0.031 * th, 0.035 * th], [-0.2, 0.04 * th, 0.044 * th], [-0.15, 0.05 * th, 0.054 * th], [-0.145, 0.046 * th, 0.05 * th]], hand, 2.1, 12)
	if near:
		var wrist := h._node(el, Vector3(0, -0.235, 0))
		h._loft(wrist, [[-0.012, 0.025, 0.031], [0.0, 0.026, 0.031], [0.014, 0.019, 0.025]], hand, 2.2, 10)
		var open := h._node(wrist, Vector3.ZERO)
		var fist := h._node(wrist, Vector3.ZERO)
		Traveller._hand(h, open, sx, hand, 0.86 if st["woman"] else 0.98, false, false)
		Traveller._hand(h, fist, sx, hand, 0.86 if st["woman"] else 0.98, true, false)
		fist.visible = false
		h._wrists.append(wrist)
		h._palms.append([open, fist])
	else:
		h._loft(el, [[-0.35, 0.012, 0.03, -0.004], [-0.31, 0.021, 0.038, -0.004], [-0.25, 0.023, 0.035, -0.002], [-0.225, 0.021, 0.028]], hand, 2.3, 10)
		Parts.beam(el, Vector3(-sx * 0.012, -0.26, -0.034), Vector3(-sx * 0.014, -0.312, -0.05), 0.02, hand)
	h._shoulders.append(sh)
	h._elbows.append(el)
	if side == 1:
		h._grip = h._node(el, Vector3(0, -0.315, -0.012))
		h._grip.rotation.x = -0.6


static func _leg(h: Humanoid, st: Dictionary, side: int, fat: float, near: bool) -> void:
	var sx := -1.0 if side == 0 else 1.0
	var legs: Color = st["legs"]
	var bare: bool = legs == st["skin"]
	var kind := MeshKit.PLAIN if bare else MeshKit.CLOTH
	var th := (0.95 if st["woman"] else 1.0) * lerpf(1.0, fat, 0.6)
	var loose := 0.0 if bare or st["outfit"] in ["medieval", "future"] else 0.006
	var boot: Color = st["boots"]
	var hp := h._node(h._body, Vector3(sx * 0.09 * lerpf(1.0, fat, 0.7), -0.05, 0))
	h._loft(hp, [[-0.45, 0.044 + loose, 0.047 + loose], [-0.38, 0.054 * th + loose, 0.057 * th + loose, -0.002], [-0.24, 0.07 * th + loose, 0.076 * th + loose], [-0.1, 0.083 * th, 0.1, 0.004], [-0.01, 0.084 * th, 0.114, 0.006], [0.06, 0.074, 0.1, 0.005], [0.09, 0.05, 0.07, 0.004]], legs, 2.15, 16, false, kind)
	var kn := h._node(hp, Vector3(0, -0.4, 0))
	h._loft(kn, [[-0.38, 0.036 + loose * 1.6, 0.04 + loose * 1.6, 0.004], [-0.28, 0.041 + loose * 1.4, 0.048 + loose * 1.4, 0.008], [-0.15, 0.053 * th + loose, 0.063 * th + loose, 0.013], [-0.05, 0.051 * th + loose, 0.055 * th + loose, 0.003], [0.0, 0.05 * th + loose, 0.053 * th + loose, -0.002], [0.04, 0.036, 0.04]], legs, 2.05, 16, false, kind)
	if near and st.get("jeans", false) and not bare:
		Parts.sweep(hp, [Vector3(sx * 0.0865 * th, -0.03, 0.0), Vector3(sx * 0.088 * th, -0.12, 0.0), Vector3(sx * 0.0765 * th + sx * loose, -0.25, 0.0), Vector3(sx * 0.06 * th + sx * loose, -0.38, 0.0)], Vector3(sx, 0, 0), Vector2(0.003, 0.003), legs.lightened(0.18), 5)
	if near and _on(st.get("overalls")):
		h._loft(kn, [[-0.05, 0.034, 0.008, -0.06], [-0.045, 0.038, 0.01, -0.06], [0.035, 0.038, 0.01, -0.056], [0.04, 0.034, 0.008, -0.056]], legs.lightened(0.12), 3.2, 10)     # a patch
	var foot := kn
	var drop := 0.0
	if near:
		foot = h._node(kn, Vector3(0, -Humanoid.LEG, 0))
		h._ankles.append(foot)
		drop = Humanoid.LEG
	var sole := Color(0.14, 0.11, 0.09)
	var shoe := [[-0.178, 0.03, 0.021, -0.417], [-0.153, 0.046, 0.032, -0.41], [-0.08, 0.053, 0.044, -0.4], [0.0, 0.05, 0.058, -0.387], [0.055, 0.048, 0.053, -0.391], [0.08, 0.034, 0.039, -0.4]]
	match st["foot"]:
		"wraps":     # fur bound on with thongs
			h._loft(kn, [[-0.42, 0.05, 0.062, 0.008], [-0.33, 0.052, 0.059, 0.006], [-0.24, 0.058, 0.066, 0.01], [-0.2, 0.066, 0.076, 0.012], [-0.185, 0.055, 0.064, 0.012]], boot, 2.1, 14, false, MeshKit.FUR)
			if near:
				for i in 4:
					var y := -0.37 + i * 0.045
					h._loft(kn, [[y - 0.006, 0.054, 0.063, 0.008], [y, 0.06, 0.069, 0.008], [y + 0.006, 0.054, 0.063, 0.008]], LEATHER, 2.1, 12).rotation.x = 0.16 if i % 2 else -0.16
		"sandals":
			boot = st["skin"]
			shoe = [[-0.168, 0.034, 0.012, -0.424], [-0.14, 0.044, 0.02, -0.418], [-0.08, 0.044, 0.03, -0.41], [-0.02, 0.038, 0.044, -0.396], [0.045, 0.038, 0.044, -0.396], [0.068, 0.026, 0.03, -0.405]]
			sole = LEATHER.darkened(0.15)
			h._loft(foot, [[-0.11, 0.045, 0.026, -0.414], [-0.105, 0.05, 0.031, -0.413], [-0.08, 0.05, 0.035, -0.41], [-0.075, 0.045, 0.031, -0.409]], LEATHER, 2.4, 12, true).position.y = drop
			for i in (4 if near else 1):
				var y := -0.35 + i * 0.05
				h._loft(kn, [[y - 0.007, 0.038 + i * 0.003, 0.043 + i * 0.003, 0.005 + i * 0.001], [y, 0.045 + i * 0.0035, 0.051 + i * 0.0035, 0.006 + i * 0.001], [y + 0.007, 0.038 + i * 0.003, 0.043 + i * 0.003, 0.005 + i * 0.001]], LEATHER, 2.05, 12).rotation.x = 0.14 if i % 2 else -0.14
		"trainers":
			sole = Color(0.93, 0.93, 0.92) if boot.get_luminance() < 0.7 else Color(0.75, 0.75, 0.76)
			h._loft(kn, [[-0.42, 0.045, 0.052, 0.006], [-0.36, 0.046, 0.052, 0.006], [-0.335, 0.049, 0.055, 0.006], [-0.33, 0.044, 0.05, 0.006]], boot, 2.1, 12)
			if not bare:   # turned up at the bottom
				h._loft(kn, [[-0.352, 0.046, 0.051, 0.004], [-0.348, 0.055, 0.06, 0.004], [-0.322, 0.056, 0.061, 0.005], [-0.316, 0.05, 0.055, 0.005]], legs.lightened(0.16), 2.05, 14)
			if near:
				for i in 3:
					Traveller._block(foot, Vector3(0.05, 0.006, 0.009), Transform3D(Basis(Vector3.RIGHT, 0.45), Vector3(0, drop - 0.355 - i * 0.009, -0.052 - i * 0.026)), Color.WHITE if boot.get_luminance() < 0.7 else Color(0.5, 0.55, 0.65))
		"space":
			h._loft(kn, [[-0.42, 0.05, 0.062, 0.008], [-0.33, 0.052, 0.06, 0.007], [-0.24, 0.056, 0.065, 0.01], [-0.232, 0.05, 0.058, 0.01]], boot, 2.2, 14)
			h._loft(kn, [[-0.262, 0.057, 0.066, 0.01], [-0.252, 0.058, 0.067, 0.01]], st["neon"], 2.2, 14).material_override = Humanoid._material(st["neon"], true)
		_:
			var high := -0.2 if st["foot"] == "boots" else -0.26
			h._loft(kn, [[-0.42, 0.049, 0.062, 0.008], [-0.35, 0.05, 0.058, 0.006], [high - 0.03, 0.057, 0.066, 0.01], [high, 0.06, 0.07, 0.011], [high + 0.008, 0.053, 0.062, 0.011]], boot, 2.2, 14)
			if st["foot"] == "boots":     # a turned-down top
				h._loft(kn, [[high - 0.034, 0.056, 0.065, 0.011], [high - 0.028, 0.064, 0.074, 0.011], [high + 0.006, 0.066, 0.076, 0.012], [high + 0.012, 0.06, 0.07, 0.012]], boot.lightened(0.13), 2.2, 14)
			elif near:
				for i in 3:
					Traveller._block(kn, Vector3(0.036, 0.005, 0.008), Transform3D(Basis.IDENTITY, Vector3(0, -0.355 + i * 0.03, -0.056)), LEATHER.lightened(0.2))
	h._loft(foot, shoe, boot, 2.5, 14, true, MeshKit.FUR if st["foot"] == "wraps" else MeshKit.PLAIN).position.y = drop
	h._loft(foot, [[-0.184, 0.028, 0.011, -0.438], [-0.155, 0.05, 0.0125, -0.4375], [-0.05, 0.056, 0.0125, -0.4375], [0.0, 0.052, 0.0125, -0.4375], [0.062, 0.052, 0.0125, -0.4375], [0.086, 0.034, 0.011, -0.4375]], sole, 2.7, 14, true).position.y = drop
	h._hips.append(hp)
	h._knees.append(kn)


## Cloaks, baskets, bags and packs.
static func _behind(h: Humanoid, st: Dictionary, rings: Array, near: bool, chest: float) -> void:
	var tor := h._torso
	if st.get("cloak", false):
		var c: Color = st["cloak_colour"]
		_panel(h, tor, rings, [[0.38, 0.75, TAU - 0.75], [0.44, 0.5, TAU - 0.5], [0.5, 0.45, TAU - 0.45], [0.518, 0.5, TAU - 0.5]], 0.02, c)
		var hang := h._node(tor, Vector3(0, 0.44, 0.105))
		h._cloak = hang
		var w := chest / 0.188
		var shape := [[-0.8, 0.27 * w, 0.05, 0.05], [-0.5, 0.235 * w, 0.045, 0.035], [-0.2, 0.205 * w, 0.04, 0.02], [0.0, 0.17 * w, 0.03, 0.0], [0.03, 0.13 * w, 0.02, -0.012]]
		h._loft(hang, shape, c, 2.2, 18, false, MeshKit.CLOTH)
		if near:
			for i in 5:
				var x := (i - 2) * 0.085 * w
				Parts.sweep(hang, [Vector3(x * 0.7, -0.05, 0.036), Vector3(x * 0.95, -0.4, 0.073), Vector3(x * 1.18, -0.8, 0.095 - absf(x) * 0.12)], Vector3(0, 0, 1), [Vector2(0.004, 0.004), Vector2(0.02, 0.012), Vector2(0.03, 0.018)], c.lightened(0.05), 6, 2.0, MeshKit.CLOTH)
			h._loft(tor, [[-0.007, 0.016, 0.016], [0.0, 0.021, 0.021], [0.007, 0.012, 0.012]], BRASS, 2.0, 12, true).transform = Traveller._place(rings, 0.44, 0.5, 0.03)
	match st.get("back", ""):
		"basket":
			var wick := Color(0.7, 0.54, 0.32)
			h._loft(tor, [[0.0, 0.09, 0.055, 0.19], [0.02, 0.115, 0.075, 0.195], [0.2, 0.135, 0.09, 0.205], [0.36, 0.15, 0.1, 0.21], [0.365, 0.135, 0.085, 0.21], [0.3, 0.12, 0.075, 0.21]], wick, 2.3, 16, false, MeshKit.THATCH)
			for y in ([0.05, 0.13, 0.21, 0.29] if near else []):
				h._loft(tor, [[y - 0.008, 0.112 + y * 0.11, 0.074 + y * 0.075, 0.197 + y * 0.03], [y, 0.122 + y * 0.11, 0.084 + y * 0.075, 0.197 + y * 0.03], [y + 0.008, 0.112 + y * 0.11, 0.074 + y * 0.075, 0.197 + y * 0.03]], wick.darkened(0.22), 2.3, 16)
			for q in [[0.05, 0.2, 0.05], [-0.06, 0.22, 0.045], [0.0, 0.17, 0.045], [-0.02, 0.245, 0.04]]:   # greens and berries on top
				h._loft(tor, [[0.3, q[2] * 0.6, q[2] * 0.6, q[1]], [0.35, q[2], q[2], q[1]], [0.39, q[2] * 0.6, q[2] * 0.6, q[1]]], [Color(0.32, 0.5, 0.2), Color(0.42, 0.56, 0.22)][int(q[0] > 0)], 2.0, 8).position.x = q[0]
		"rucksack":
			var c: Color = st["accent"].darkened(0.3) if st["outfit"] == "future" else Color(0.32, 0.4, 0.28)
			h._loft(tor, [[0.03, 0.1, 0.045, 0.165], [0.06, 0.125, 0.065, 0.17], [0.3, 0.125, 0.07, 0.172], [0.4, 0.1, 0.055, 0.165], [0.43, 0.06, 0.03, 0.155]], c, 2.8, 16, false, MeshKit.CLOTH)
			h._loft(tor, [[0.06, 0.09, 0.03, 0.235], [0.08, 0.1, 0.038, 0.235], [0.2, 0.1, 0.038, 0.235], [0.22, 0.085, 0.028, 0.232]], c.darkened(0.15), 2.8, 14, false, MeshKit.CLOTH)
	if st.get("back", "") != "":
		for x in [-1.0, 1.0]:
			Traveller._band(tor, rings, [[0.42, x * 2.6], [0.475, x * 1.9], [0.475, x * 1.0], [0.4, x * 0.68], [0.28, x * 0.8], [0.17, x * 1.3], [0.12, x * 2.2]], 0.016, 0.012, LEATHER)
	for bag in ["satchel", "creel"]:
		if st.get(bag, false):
			var c := LEATHER.lightened(0.05) if bag == "satchel" else Color(0.68, 0.53, 0.32)
			Traveller._band(tor, rings, [[0.47, -0.85], [0.38, -0.5], [0.24, 0.05], [0.1, 0.7], [0.0, 1.2], [0.06, 1.9], [0.22, 2.6], [0.38, 3.4], [0.47, 4.3], [0.485, 5.1]], 0.012, 0.013, LEATHER.darkened(0.15))
			var bagged := h._node(h._body, Vector3(0.0, 0, 0))
			if bag == "satchel":
				h._loft(bagged, [[-0.19, 0.025, 0.07], [-0.18, 0.032, 0.085], [-0.05, 0.032, 0.088], [-0.03, 0.022, 0.08]], c, 3.2, 12).position = Vector3(0.222, 0.02, 0.0)
				h._loft(bagged, [[-0.13, 0.034, 0.086], [-0.12, 0.037, 0.091], [-0.045, 0.036, 0.091], [-0.025, 0.024, 0.082]], c.darkened(0.2), 3.2, 12).position = Vector3(0.222, 0.02, 0.0)
			else:
				h._loft(bagged, [[-0.17, 0.035, 0.06], [-0.14, 0.055, 0.085], [-0.05, 0.05, 0.09], [-0.03, 0.055, 0.095], [-0.015, 0.03, 0.07]], c, 2.4, 14, false, MeshKit.THATCH).position = Vector3(0.232, 0.02, 0.0)


## Something in the arms on the way home: "log", "fish", "basket" (of whatever it is) or a "book" to read.
static func load_of(what: String, id: String) -> Node3D:
	var n := Node3D.new()
	n.name = "Load"
	match what:
		"log":
			for q in [[0.0, 0.0, 0.062], [0.05, 0.09, 0.05]]:
				Parts.loft(n, [[-0.52, q[2] * 0.96, q[2] * 0.96, q[1]], [-0.5, q[2], q[2], q[1]], [0.0, q[2] * 1.05, q[2] * 1.02, q[1]], [0.5, q[2], q[2], q[1]], [0.52, q[2] * 0.96, q[2] * 0.96, q[1]]], Color(0.43, 0.3, 0.19), true, 10).position.x = q[0]
				for e in [-1.0, 1.0]:
					Parts.loft(n, [[e * 0.518, q[2] * 0.86, q[2] * 0.86, q[1]], [e * 0.524, q[2] * 0.8, q[2] * 0.8, q[1]]], Color(0.8, 0.64, 0.42), true, 10).position.x = q[0]
		"fish":
			Parts.beam(n, Vector3(0, 0, 0), Vector3(0, -0.1, 0), 0.006, Color(0.8, 0.74, 0.55))
			for i in 3:
				var c: Color = [Color(0.5, 0.6, 0.68), Color(0.62, 0.62, 0.55), Color(0.45, 0.55, 0.6)][i]
				var at := Vector3((i - 1) * 0.035, -0.09 - (i % 2) * 0.03, (i - 1) * 0.02)
				Parts.loft(n, [[-0.3, 0.004, 0.045], [-0.26, 0.006, 0.012], [-0.17, 0.02, 0.036], [-0.08, 0.024, 0.042], [-0.02, 0.014, 0.024], [0.0, 0.004, 0.008]], c, false, 8).position = at
		"book":
			var tablet := id == "tablet"
			if id == "scroll":
				Parts.box(n, Vector3(0.2, 0.004, 0.15), Vector3(0, 0, 0), Color(0.9, 0.83, 0.66))
				for z in [-0.08, 0.08]:
					Parts.tube(n, 0.014, 0.24, Vector3(0, 0.006, z), Color(0.5, 0.34, 0.2), "x")
			elif tablet:
				Parts.box(n, Vector3(0.24, 0.012, 0.17), Vector3.ZERO, Color(0.15, 0.16, 0.19))
				Parts.box(n, Vector3(0.215, 0.004, 0.145), Vector3(0, 0.007, 0), Color(0.45, 0.8, 0.95), true)
			else:
				for x in [-1.0, 1.0]:
					Parts.box(n, Vector3(0.12, 0.01, 0.17), Vector3(x * 0.061, 0.0, 0), Color(0.42, 0.16, 0.13)).rotation.z = x * 0.16
					Parts.box(n, Vector3(0.11, 0.014, 0.155), Vector3(x * 0.059, 0.012, 0), Color(0.93, 0.89, 0.78)).rotation.z = x * 0.16
		_:
			var wick := Color(0.72, 0.56, 0.34)
			Parts.loft(n, [[-0.09, 0.12, 0.09], [-0.07, 0.145, 0.11], [0.03, 0.17, 0.13], [0.07, 0.18, 0.14], [0.075, 0.165, 0.125], [0.03, 0.15, 0.11]], wick, false, 16, MeshKit.THATCH)
			for y in [-0.04, 0.015]:
				Parts.loft(n, [[y - 0.008, 0.155 + y * 0.25, 0.117 + y * 0.2], [y, 0.166 + y * 0.25, 0.127 + y * 0.2], [y + 0.008, 0.158 + y * 0.25, 0.12 + y * 0.2]], wick.darkened(0.22), false, 16)
			var c := ItemDB.colour(id)
			for i in 9:
				var a := i * 2.4
				var r := 0.03 + 0.028 * sqrt(float(i)) * 1.1
				Parts.loft(n, [[-0.035, 0.024, 0.022], [0.0, 0.042, 0.038], [0.032, 0.022, 0.02]], c.lightened(0.1 * (i % 3)), false, 8).position = Vector3(cos(a) * r * 1.25, 0.062 + 0.012 * (i % 2) + (0.02 if i < 3 else 0.0), sin(a) * r * 0.85)
	MeshKit.bake(n, 0.3, 0.03, false)
	return n
