class_name Faces
extends RefCounted
## Heads: features, hair, hats and beards. The time traveller's eyelids, brows and mouth are separate so they move.


static func face(h: Humanoid, st: Dictionary) -> void:
	var skin: Color = st["skin"]
	var woman: bool = st.get("woman", false)
	var alive: bool = st.get("hero", false) or (st.get("folk", false) and not h._simple)
	var head := h._head
	var jaw := 0.88 if woman else 1.0
	h._loft(head, [[-0.006, 0.04 * jaw, 0.04, -0.054], [0.01, 0.067 * jaw, 0.068, -0.045], [0.045, 0.098 * jaw, 0.103, -0.023], [0.09, 0.114 * lerpf(1.0, jaw, 0.4), 0.122, -0.012], [0.15, 0.121, 0.132, -0.002],
		[0.21, 0.121, 0.134, 0.004], [0.265, 0.105, 0.118, 0.008], [0.3, 0.07, 0.08, 0.01], [0.318, 0.026, 0.03, 0.01]], skin, 2.25, 18)
	var brow: Color = (st["hair"] as Color).darkened(0.3)
	var iris: Color = st.get("eyes", Color(0.25, 0.16, 0.09))
	var lids := h._node(head, Vector3(0, 0.153, 0)) if alive else head
	var brows := h._node(head, Vector3.ZERO) if alive else head
	for x in [-1.0, 1.0]:
		_ball(h, head, Vector3(x * 0.047, 0.153, -0.1165), Vector3(0.0265, 0.0205, 0.0155), Color(0.96, 0.95, 0.93)).rotation.y = -x * 0.3
		_ball(h, head, Vector3(x * 0.0455, 0.152, -0.1295), Vector3(0.0135, 0.0155, 0.005), iris).rotation.y = -x * 0.2
		_ball(h, head, Vector3(x * 0.0452, 0.152, -0.1328), Vector3(0.0074, 0.009, 0.0035), Color(0.03, 0.02, 0.02))
		if not h._simple:
			h._box(head, Vector3(0.0055, 0.006, 0.003), Vector3(x * 0.0452 + 0.0045, 0.158, -0.1362), Color.WHITE)
			var lash := Color(0.1, 0.06, 0.05) if woman else skin.darkened(0.55)
			var edge := []
			for k in 7:
				var u := (k - 3) / 3.0
				edge.append(Vector3(x * 0.047 + u * 0.028, (0.0 if alive else 0.153) + 0.0205 * sqrt(maxf(0.0, 1.0 - u * u * 0.9)), -0.1315 + absf(u * x * 0.5 + 0.5 * u * u) * 0.012))
			Parts.sweep(head, edge.map(func(q: Vector3) -> Vector3: return q + Vector3(0, 0.153 if alive else 0.0, 0)), Vector3(0, 0, -1), Vector2(0.0032 if woman else 0.0024, 0.003), lash, 5)
		if alive:   # slides down over the eye to blink
			var lid := h._node(lids, Vector3(x * 0.047, 0.0, -0.1175))
			_ball(h, lid, Vector3.ZERO, Vector3(0.0285, 0.022, 0.0205), skin.darkened(0.04)).rotation.y = -x * 0.3
			h._lids.append(lid)
		else:
			_ball(h, head, Vector3(x * 0.047, 0.1725, -0.1135), Vector3(0.0285, 0.0065, 0.0165), skin.darkened(0.06))
		var arch := []
		for k in 5:
			var u := (k - 2) / 2.0
			arch.append(Vector3(x * (0.049 + u * 0.028), 0.1885 + (1.0 - u * u) * 0.005 - maxf(u, 0.0) * 0.004, -0.1325 + maxf(u + 0.4, 0.0) * 0.0085))
		if h._simple:
			h._box(brows, Vector3(0.05, 0.01, 0.01), Vector3(x * 0.048, 0.189, -0.128), brow)
		else:
			var thick := 0.0036 if woman else 0.0056
			Parts.sweep(brows, arch, Vector3(0, 0, -1), [Vector2(thick, 0.004), Vector2(thick * 1.15, 0.0045), Vector2(thick * 1.1, 0.004), Vector2(thick * 0.8, 0.004), Vector2(0.0012, 0.002)], brow, 6)
		h._loft(head, [[0.105, 0.008, 0.014, 0.004], [0.122, 0.013, 0.022, 0.004], [0.15, 0.014, 0.027, 0.006], [0.172, 0.009, 0.018, 0.01], [0.18, 0.004, 0.008, 0.012]], skin.darkened(0.08), 2.0, 8).position.x = x * 0.122
	h._loft(head, [[0.085, 0.01, 0.008, -0.128], [0.093, 0.0175, 0.018, -0.131], [0.106, 0.0145, 0.02, -0.131], [0.13, 0.0085, 0.013, -0.125], [0.16, 0.0075, 0.009, -0.119]], skin.darkened(0.05), 2.0, 10)
	# A mouth with a hint of a smile.
	var lip := skin.darkened(0.42).lerp(Color(0.6, 0.2, 0.18), 0.5 if woman else 0.25)
	if h._simple:
		h._box(head, Vector3(0.05, 0.008, 0.01), Vector3(0, 0.054, -0.124), lip)
	else:
		var smile := []
		for k in 7:
			var u := (k - 3) / 3.0
			smile.append(Vector3(u * 0.031, 0.0535 + u * u * 0.0075, -0.1282 + u * u * 0.0065))
		Parts.sweep(head, smile, Vector3(0, 0, -1), [Vector2(0.0016, 0.002), Vector2(0.0026, 0.003), Vector2(0.003, 0.003), Vector2(0.0032, 0.003), Vector2(0.003, 0.003), Vector2(0.0026, 0.003), Vector2(0.0016, 0.002)], lip, 6)
		_ball(h, head, Vector3(0, 0.0455, -0.1225), Vector3(0.017, 0.0045, 0.006), skin.lerp(lip, 0.35))
	if alive:   # opens in a yawn, a bite or a shout
		h._mouth = h._node(head, Vector3(0, 0.05, -0.1225))
		_ball(h, h._mouth, Vector3.ZERO, Vector3(0.02, 0.02, 0.0085), Color(0.22, 0.05, 0.05))
		_ball(h, h._mouth, Vector3(0, 0.0125, -0.0035), Vector3(0.014, 0.004, 0.0055), Color(0.95, 0.94, 0.9))
		h._brows = brows
	if st.get("tusks", false):
		for x in [-1.0, 1.0]:
			h._loft(head, [[0.03, 0.013, 0.013, -0.112], [0.06, 0.011, 0.011, -0.123], [0.105, 0.003, 0.003, -0.128]], Color(0.93, 0.89, 0.74), 2.0, 8).position.x = x * 0.05
			h._loft(head, [[-0.02, 0.028, 0.012], [0.04, 0.022, 0.009], [0.12, 0.003, 0.003]], skin.darkened(0.1), 2.0, 8).transform = Transform3D(Basis.from_euler(Vector3(0, 0, -x * 1.25)), Vector3(x * 0.13, 0.15, 0.0))
		_ball(h, head, Vector3(0, 0.09, -0.135), Vector3(0.032, 0.03, 0.036), skin.darkened(0.08))
		_ball(h, head, Vector3(0, 0.192, -0.095), Vector3(0.092, 0.02, 0.045), skin.darkened(0.1))


## A small rounded blob.
static func _ball(h: Humanoid, on: Node3D, at: Vector3, r: Vector3, c: Color) -> MeshInstance3D:
	if h._simple:
		return h._box(on, r * (1.7 if r.x > 0.01 else 0.6), at, c)
	var m := h._loft(on, [[-r.y, r.x * 0.35, r.z * 0.35], [-r.y * 0.6, r.x * 0.8, r.z * 0.8], [0.0, r.x, r.z], [r.y * 0.6, r.x * 0.8, r.z * 0.8], [r.y, r.x * 0.35, r.z * 0.35]], c, 2.0, 10)
	m.position = at
	return m


## A place on the head: az round from the front (right is +), el up from level, r how far out (1 = the scalp).
static func _on(az: float, el: float, r: float) -> Vector3:
	return Vector3(sin(az) * cos(el) * 0.126, sin(el) * 0.158, -cos(az) * cos(el) * 0.14) * r + Vector3(0, 0.168, 0.006)


## One lock of hair through places on the head, ending in a point.
static func _lock(on: Node3D, places: Array, wide: float, c: Color, shift := Vector3.ZERO) -> void:
	var pts := Parts.curve(places.map(func(q) -> Vector3: return (q if q is Vector3 else _on(q[0], q[1], q[2])) - shift))
	var outs := []
	var sizes := []
	for i in pts.size():
		var u := float(i) / (pts.size() - 1)
		outs.append((pts[i] as Vector3) + shift - Vector3(0, 0.13, 0.01))
		var w := wide * (0.55 + 0.45 * sin(minf(u * 1.9, 1.0) * PI * 0.5)) * (1.0 - pow(u, 3.0)) + 0.002
		sizes.append(Vector2(w, w * 0.42))
	Parts.sweep(on, pts, outs, sizes, c, 6, 2.0, MeshKit.HAIR)


static func hair(h: Humanoid, st: Dictionary) -> void:
	var c: Color = st["hair"]
	var head := h._head
	var style: String = st.get("hair_style", "short")
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var tint := func() -> Color: return c.lightened(rng.randf_range(0.0, 0.1)) if rng.randf() < 0.6 else c.darkened(rng.randf_range(0.0, 0.12))
	var cap := [[0.125, 0.1, 0.045, 0.088], [0.17, 0.127, 0.09, 0.052], [0.225, 0.131, 0.124, 0.03], [0.28, 0.117, 0.13, 0.008], [0.32, 0.076, 0.088, 0.008], [0.336, 0.026, 0.03, 0.008]]
	if style in ["short", "long", "ponytail", "bun"]:
		var worn := h._loft(head, cap, c.darkened(0.06), 2.2, 16, false, MeshKit.HAIR)
		if not st.get("hat", "") in ["", "band", "wreath", "goggles"]:   # flattened under a hat
			worn.scale = Vector3(0.985, 0.95, 0.975)
		if h._simple and st.get("hat", "") not in ["", "band", "wreath", "goggles"]:
			pass     # tucked up under the hat
		elif h._simple:
			h._loft(head, [[0.205, 0.07, 0.02, -0.118], [0.232, 0.1, 0.034, -0.108], [0.268, 0.104, 0.05, -0.085], [0.305, 0.075, 0.05, -0.052]], c.lightened(0.07), 2.2, 12).rotation.z = 0.12
		elif st.get("hat", "") in ["", "band", "wreath"]:
			# Swept across from a parting on one side.
			var brush := style != "short"
			for i in 8:
				var az := -1.15 + i * 0.29
				var low := 0.62 - 0.2 * absf(az) if not brush else 0.42 - 0.3 * absf(az + 0.35)
				_lock(head, [[0.55, 1.3, 1.03], [lerpf(0.55, az, 0.6), 1.0, 1.1], [az, 0.72, 1.12], [az - 0.16, low, 1.07]], 0.031, tint.call())
			_lock(head, [[0.5, 1.25, 1.02], [0.85, 0.9, 1.08], [1.2, 0.5, 1.08], [1.35, 0.15, 1.04]], 0.034, tint.call())
			for i in (5 if style == "short" else 0):   # a bit of height at the front
				var x := -0.55 + i * 0.25
				_lock(head, [[x * 0.6 + 0.15, 1.15, 1.0], [x * 0.8, 1.0, 1.14], [x, 0.78, 1.22], [x - 0.25, 0.62, 1.17]], 0.026, tint.call())
			var sides := 0.02 if style == "short" else 0.1
			for x in [-1.0, 1.0]:
				for i in 3:
					var az: float = x * (1.32 + i * 0.36)
					_lock(head, [[az * 0.9, 1.05, 1.04], [az, 0.65, 1.09], [az, 0.3, 1.07], [az + x * 0.08, sides - i * 0.12, 1.02]], 0.03, tint.call())
			for i in 5:   # the back
				var az := PI + (i - 2) * 0.36
				if style in ["ponytail", "bun"]:
					_lock(head, [[az, -0.38, 1.0], [az, 0.0, 1.05], [lerpf(PI, az, 0.6), 0.3, 1.07], [PI, 0.42, 1.08]], 0.03, tint.call())
				else:
					_lock(head, [[az, 1.1, 1.05], [az, 0.6, 1.09], [az, 0.1, 1.06], [az + rng.randf_range(-0.1, 0.1), -0.42 - rng.randf() * 0.16, 0.96]], 0.032, tint.call())
	match style:
		"long":
			var at := Vector3(0, 0.14, 0.07)
			var fall := h._node(head, at)
			h._hair_tail = fall
			if h._simple:
				h._loft(fall, [[-0.3, 0.05, 0.02, 0.03], [-0.25, 0.1, 0.038, 0.03], [-0.14, 0.128, 0.055, 0.022], [0.0, 0.133, 0.075, 0.0]], c, 2.2, 12)
			for i in (0 if h._simple else 9):
				var x := (i - 4) / 4.0
				var az := PI - x * 1.35
				var top := _on(az, 0.15, 1.05)
				_lock(fall, [top, _on(az, -0.35, 1.08), Vector3(x * 0.135, -0.02, 0.1 - absf(x) * 0.055), Vector3(x * 0.12, -0.13 - rng.randf() * 0.05 + absf(x) * 0.03, 0.105 - absf(x) * 0.05)], 0.036, tint.call(), at)
			for x in ([] if h._simple else [-1.0, 1.0]):   # locks in front of the ears
				_lock(head, [[x * 0.95, 0.75, 1.07], [x * 1.12, 0.3, 1.09], [x * 1.12, -0.25, 1.12], Vector3(x * 0.105, -0.05, -0.075)], 0.02, tint.call())
		"ponytail":
			h._box(head, Vector3(0.06, 0.045, 0.045), Vector3(0, 0.235, 0.15), c.darkened(0.4) if not st.has("glow") else st["glow"])
			var at := Vector3(0, 0.235, 0.16)
			var tail := h._node(head, at)
			h._hair_tail = tail
			if h._simple:
				h._loft(tail, [[-0.34, 0.01, 0.01, 0.05], [-0.25, 0.034, 0.03, 0.065], [-0.12, 0.046, 0.042, 0.055], [0.0, 0.03, 0.03, 0.0]], c, 2.0, 10)
			else:
				Parts.sweep(tail, Parts.curve([Vector3(0, 0, -0.02), Vector3(0, 0, 0.05), Vector3(0, -0.12, 0.075), Vector3(0, -0.28, 0.055)]), Vector3(0, 0, 1), [Vector2(0.018, 0.018), Vector2(0.03, 0.028), Vector2(0.037, 0.034), Vector2(0.038, 0.034), Vector2(0.034, 0.03), Vector2(0.022, 0.02), Vector2(0.004, 0.004)], c.darkened(0.08), 8, 2.0, MeshKit.HAIR)
			for i in (0 if h._simple else 6):
				var a := i * TAU / 6.0
				var o := Vector3(cos(a), sin(a) * 0.4, sin(a)) * 0.022
				_lock(tail, [at + o * 0.3, at + Vector3(0, 0.0, 0.05) + o, at + Vector3(0, -0.12, 0.075) + o * 1.3, at + Vector3(o.x, -0.3 - 0.03 * (i % 3), 0.055)], 0.026, tint.call(), at)
		"bun":
			h._loft(head, [[0.2, 0.025, 0.025, 0.15], [0.225, 0.052, 0.046, 0.158], [0.27, 0.06, 0.052, 0.156], [0.315, 0.048, 0.042, 0.148], [0.335, 0.018, 0.018, 0.144]], c.lightened(0.05), 2.0, 12, false, MeshKit.HAIR)
		"mohawk":
			h._loft(head, [[0.12, 0.1, 0.05, 0.08], [0.17, 0.122, 0.1, 0.038], [0.235, 0.1235, 0.1345, 0.007], [0.29, 0.087, 0.1, 0.01], [0.321, 0.03, 0.034, 0.01]], c.lerp(st["skin"], 0.75), 2.2, 16)
			for i in 11:
				var el := 0.72 + i * 0.2
				var way := _on(0.0, el, 1.0) - Vector3(0, 0.168, 0.006)
				var lift := 0.42 + 0.2 * sin(i / 10.0 * PI)
				var from := Vector3(0, 0.168, 0.006) + way
				for x in [-1.0, 1.0]:
					Parts.sweep(head, [from * 0.97 + Vector3(x * 0.012, 0, 0), from + way * lift * 0.6 + Vector3(x * 0.012, 0, 0.012), from + way * lift + Vector3(x * 0.002, 0.012, 0.045)], Vector3(x, 0, 0), [Vector2(0.026, 0.014), Vector2(0.024, 0.012), Vector2(0.003, 0.002)], tint.call(), 6, 2.0, MeshKit.HAIR)
		"buzz":
			h._loft(head, [[0.11, 0.1, 0.05, 0.08], [0.17, 0.123, 0.1, 0.038], [0.235, 0.1245, 0.1355, 0.007], [0.29, 0.088, 0.101, 0.01], [0.323, 0.03, 0.034, 0.01]], c.lerp(st["skin"], 0.25), 2.2, 16, false, MeshKit.HAIR)
	_hat(h, st)
	if st.get("beard", false):
		_beard(h, st)


static func _hat(h: Humanoid, st: Dictionary) -> void:
	var head := h._head
	var hat: Color = st.get("hat_colour", Color(0.2, 0.2, 0.2))
	match st.get("hat", ""):
		"cap":
			h._loft(head, [[0.225, 0.137, 0.147, 0.006], [0.25, 0.147, 0.158, 0.004], [0.3, 0.145, 0.157, 0.0], [0.335, 0.1, 0.11, -0.004], [0.35, 0.03, 0.035, -0.004]], hat, 2.2, 16, false, MeshKit.CLOTH)
			h._loft(head, [[-0.225, 0.05, 0.007, 0.236], [-0.19, 0.092, 0.009, 0.24], [-0.12, 0.112, 0.01, 0.25]], hat.darkened(0.2), 2.2, 12, true)
		"baseball":
			h._loft(head, [[0.22, 0.133, 0.142, 0.008], [0.26, 0.137, 0.146, 0.008], [0.31, 0.105, 0.115, 0.008], [0.345, 0.03, 0.035, 0.008]], hat, 2.1, 16)
			h._loft(head, [[-0.26, 0.05, 0.006, 0.222], [-0.22, 0.085, 0.008, 0.23], [-0.12, 0.1, 0.01, 0.238]], hat.lightened(0.12), 2.2, 12, true)
		"straw":
			h._loft(head, [[0.232, 0.235, 0.245, 0.004], [0.24, 0.24, 0.25, 0.004], [0.252, 0.14, 0.15, 0.004], [0.3, 0.125, 0.135, 0.004], [0.345, 0.09, 0.1, 0.004], [0.355, 0.03, 0.03, 0.004]], Color(0.85, 0.7, 0.38), 2.0, 18)
			h._loft(head, [[0.255, 0.142, 0.152, 0.004], [0.28, 0.135, 0.146, 0.004]], Color(0.5, 0.2, 0.15), 2.0, 16)
		"horns":
			h._loft(head, [[0.215, 0.135, 0.145, 0.006], [0.26, 0.136, 0.147, 0.006], [0.31, 0.1, 0.11, 0.006], [0.345, 0.03, 0.03, 0.006]], hat, 2.1, 16, false, MeshKit.PLAIN)
			for x in [-1, 1]:
				h._loft(head, [[0.0, 0.032, 0.032], [0.06, 0.028, 0.028, -0.01], [0.13, 0.017, 0.017, -0.035], [0.18, 0.004, 0.004, -0.065]], Color(0.9, 0.86, 0.72), 2.0, 10).transform = Transform3D(Basis.from_euler(Vector3(0, 0, -x * 0.95)), Vector3(x * 0.115, 0.265, 0.0))
		"crown":
			h._loft(head, [[0.245, 0.135, 0.145, 0.006], [0.25, 0.14, 0.15, 0.006], [0.3, 0.144, 0.154, 0.006], [0.305, 0.138, 0.148, 0.006]], Color(0.95, 0.76, 0.25), 2.1, 16)
			for i in 8:
				var a := i * TAU / 8.0
				h._box(head, Vector3(0.026, 0.06, 0.026), Vector3(sin(a) * 0.14, 0.33, cos(a) * 0.15 + 0.006), Color(0.95, 0.76, 0.25)).rotation.y = a


## Set close to the jaw, with its edges tucked into the cheeks and the mouth left clear.
static func _beard(h: Humanoid, st: Dictionary) -> void:
	var head := h._head
	var c: Color = st["hair"]
	var style: String = st.get("beard_style", "beard")
	if style == "stubble":
		h._loft(head, [[-0.0085, 0.042, 0.042, -0.0545], [0.009, 0.069, 0.07, -0.0455], [0.03, 0.092, 0.083, -0.037], [0.06, 0.107, 0.075, -0.035], [0.1, 0.1165, 0.05, -0.03]], c.darkened(0.45).lerp(st["skin"], 0.78), 2.25, 18)
		return
	h._loft(head, [[-0.05, 0.03, 0.026, -0.092], [-0.02, 0.068, 0.056, -0.072], [0.012, 0.092, 0.077, -0.052], [0.033, 0.104, 0.077, -0.043], [0.07, 0.114, 0.06, -0.038], [0.12, 0.119, 0.035, -0.026]], c.darkened(0.04), 2.1, 16, false, MeshKit.HAIR)
	if h._simple:
		return
	var long := 0.15 if style == "long" else 0.0
	for i in 7:
		var x := (i - 3) / 3.0
		var z := -0.122 + absf(x) * 0.055
		Parts.sweep(head, Parts.curve([Vector3(x * 0.088, 0.036 + absf(x) * 0.03, z + 0.006), Vector3(x * 0.08, -0.005, z - 0.014), Vector3(x * 0.055, -0.045 - long * 0.5, z - 0.006), Vector3(x * 0.02, -0.07 - long + absf(x) * 0.03, -0.112)]),
			Vector3(x * 0.8, 0, -1), [Vector2(0.012, 0.006), Vector2(0.02, 0.011), Vector2(0.022, 0.013), Vector2(0.021, 0.013), Vector2(0.018, 0.011), Vector2(0.012, 0.008), Vector2(0.002, 0.002)], c.lightened(0.06 * (i % 2)), 6, 2.0, MeshKit.HAIR)
	for x in [-1.0, 1.0]:   # moustache
		Parts.sweep(head, Parts.curve([Vector3(0, 0.076, -0.1335), Vector3(x * 0.024, 0.072, -0.1325), Vector3(x * 0.046, 0.052, -0.121)]), Vector3(0, 0, -1), [Vector2(0.008, 0.006), Vector2(0.009, 0.007), Vector2(0.0085, 0.007), Vector2(0.006, 0.005), Vector2(0.002, 0.002)], c, 6, 2.0, MeshKit.HAIR)
