class_name Traveller
extends RefCounted
## Builds the time traveller: a fitted flight jacket with harness and scarf, gauntlets with a wrist computer,
## layered boots, and a pack with a clock face on the back. Same joints as any other Humanoid, with some extra
## ones that swing or move by themselves: scarf, hair, pack, hands, eyelids, brows and mouth.

const LEATHER := Color(0.34, 0.22, 0.14)
const STEEL := Color(0.56, 0.6, 0.66)


static func build(h: Humanoid, st: Dictionary) -> void:
	var top: Color = st["top"]
	var legs: Color = st["legs"]
	var glow: Color = st["glow"]
	var trim: Color = st["trim"]
	var hands: Color = st["hands"]
	var woman: bool = st.get("woman", false)
	var dark := top.darkened(0.38)
	var cloth := MeshKit.CLOTH
	var hip := 0.172 if woman else 0.165
	var waist := 0.122 if woman else 0.143
	var chest := 0.162 if woman else 0.19
	h._body = h._node(h, Vector3(0, Humanoid.HIP_HEIGHT, 0))
	h._loft(h._body, [[-0.12, 0.09, 0.075], [-0.07, 0.152, 0.112], [0.0, hip, 0.122], [0.07, hip * 0.95, 0.11], [0.13, waist, 0.1]], legs, 2.3, 16, false, cloth)
	# The jacket flares out below the belt.
	h._loft(h._body, [[-0.055, hip * 1.17, 0.146], [-0.048, hip * 1.18, 0.148], [0.0, hip * 1.12, 0.136], [0.06, waist * 1.12, 0.114], [0.1, waist * 1.02, 0.103]], top, 2.3, 18, false, cloth)
	h._loft(h._body, [[-0.062, hip * 1.17, 0.147], [-0.056, hip * 1.195, 0.151], [-0.044, hip * 1.19, 0.15], [-0.038, hip * 1.16, 0.146]], dark, 2.3, 18)
	h._torso = h._node(h._body, Vector3(0, 0.08, 0))
	var tor := h._torso
	var bust := -0.02 if woman else -0.008
	var rings := [[-0.02, waist * 1.02, 0.1, 0.0], [0.07, waist, 0.099, 0.0], [0.18, lerpf(waist, chest, 0.6), 0.114, bust * 0.5], [0.28, chest, 0.128 + (0.012 if woman else 0.0), bust],
		[0.36, chest * 1.05, 0.123, bust * 0.5], [0.42, chest * 1.02, 0.108, 0.0], [0.46, chest * 0.86, 0.096, 0.004], [0.49, chest * 0.6, 0.086, 0.007], [0.52, 0.07, 0.072, 0.01]]
	h._loft(tor, rings, top, 2.35, 20, false, cloth)
	# A darker yoke over the shoulders, stitched along its edge.
	var yoke := rings.slice(4).map(func(r: Array) -> Array: return [r[0] + 0.004, r[1] + 0.005, r[2] + 0.005, r[3]])
	yoke.push_front([0.352, chest * 1.045 + 0.002, 0.1235, bust * 0.5])
	h._loft(tor, yoke, dark, 2.35, 20, false, cloth)
	_band(tor, rings, [[0.352, -PI], [0.352, -2.2], [0.352, -1.4], [0.345, -0.7], [0.335, 0.0], [0.345, 0.7], [0.352, 1.4], [0.352, 2.2], [0.352, PI]], 0.004, 0.005, trim)
	# Done up slantwise, with a line of snaps.
	_band(tor, rings, [[0.485, 0.05], [0.42, 0.3], [0.33, 0.42], [0.2, 0.42], [0.08, 0.36], [0.0, 0.34]], 0.015, 0.004, dark)
	for y in [0.3, 0.225, 0.15, 0.08]:
		h._loft(tor, [[-0.005, 0.0075, 0.0075], [0.0, 0.009, 0.009], [0.005, 0.0075, 0.0075]], STEEL, 2.0, 8, true).transform = _place(rings, y, 0.42 if y > 0.1 else 0.36, 0.005)
	for x in [-1.0, 1.0]:   # seams down the sides, and a pocket low on each
		_band(tor, rings, [[0.33, x * 1.45], [0.2, x * 1.3], [0.1, x * 1.35], [0.0, x * 1.4]], 0.014, 0.003, dark)
		var pocket := _place(rings, 0.1, x * 0.95, 0.003)
		_block(tor, Vector3(0.062, 0.016, 0.01), pocket, dark)
	# Belt with a buckle and pouches.
	h._loft(tor, [[-0.03, waist * 1.12, 0.113], [-0.024, waist * 1.16, 0.12], [0.028, waist * 1.14, 0.117], [0.034, waist * 1.09, 0.11]], LEATHER, 2.3, 18)
	_block(tor, Vector3(0.062, 0.05, 0.014), Transform3D(Basis.IDENTITY, Vector3(0, 0.002, -0.12)), STEEL)
	_block(tor, Vector3(0.036, 0.026, 0.01), Transform3D(Basis.IDENTITY, Vector3(0, 0.002, -0.128)), glow, true)
	var round_ := rings.map(func(r: Array) -> Array: return [r[0], r[1] + 0.016, r[2] + 0.016, r[3]])
	for q in [[-0.75, 0.05], [-1.25, 0.044], [1.05, 0.056], [2.3, 0.06], [-2.3, 0.06]]:
		var at := _place(round_, 0.0, q[0], 0.012)
		_block(tor, Vector3(q[1], 0.062, 0.034), at.translated_local(Vector3(0, -0.012, 0)), LEATHER.lightened(0.07))
		_block(tor, Vector3(q[1] + 0.005, 0.024, 0.039), at.translated_local(Vector3(0, 0.012, -0.001)), LEATHER.darkened(0.2))
		_block(tor, Vector3(0.01, 0.012, 0.006), at.translated_local(Vector3(0, 0.0, -0.021)), Color(0.8, 0.66, 0.36))
	# Straps over the shoulders to the pack, a strap across, and the time core in the middle of it.
	for x in [-1.0, 1.0]:
		var w := chest / 0.19
		var line := [Vector3(x * 0.112 * w, 0.36, 0.125), Vector3(x * 0.108 * w, 0.445, 0.092), Vector3(x * 0.1 * w, 0.485, 0.03), Vector3(x * 0.1 * w, 0.478, -0.045), Vector3(x * 0.106 * w, 0.43, -0.107), _place(rings, 0.35, x * 0.62, 0.008).origin,
			_place(rings, 0.26, x * 0.72, 0.008).origin, _place(rings, 0.18, x * 1.02, 0.007).origin, _place(rings, 0.14, x * 1.7, 0.006).origin, Vector3(x * 0.115 * w, 0.13, 0.118)]
		var outs := line.map(func(q: Vector3) -> Vector3: return Vector3(q.x * 0.35, maxf(0.0, q.y - 0.36) * 1.6, q.z - 0.0))
		outs[2] = Vector3(x * 0.25, 1, 0.1)
		outs[7] = Vector3(x * 0.8, 0, -0.6)
		outs[8] = Vector3(x, 0, 0.1)
		Parts.sweep(tor, Parts.curve(line), Parts.curve(outs), Vector2(0.019, 0.006), LEATHER.darkened(0.12), 8, 4.0)
		_block(tor, Vector3(0.05, 0.022, 0.014), _place(rings, 0.27, x * 0.71, 0.014), STEEL)
	_band(tor, rings, [[0.318, -0.68], [0.32, -0.35], [0.32, 0.0], [0.32, 0.35], [0.318, 0.68]], 0.0125, 0.006, LEATHER.darkened(0.12))
	var core := _place(rings, 0.32, 0.0, 0.01)
	h._loft(tor, [[-0.014, 0.036, 0.036], [-0.008, 0.04, 0.04], [0.004, 0.041, 0.041], [0.012, 0.036, 0.036]], STEEL, 2.0, 16, true, MeshKit.PLAIN).transform = core
	h._loft(tor, [[-0.0185, 0.022, 0.022], [-0.0165, 0.027, 0.027], [-0.012, 0.028, 0.028]], glow, 2.0, 14, true).transform = core
	tor.get_child(-1).material_override = Humanoid._material(glow, true)
	for i in 4:
		_block(tor, Vector3(0.01, 0.018, 0.008), core * Transform3D(Basis(Vector3.BACK, i * PI / 2.0), Vector3.ZERO).translated_local(Vector3(0, 0.033, -0.014)), STEEL.darkened(0.35))
	h._loft(tor, [[0.46, 0.082, 0.07, 0.008], [0.5, 0.06, 0.058, 0.006], [0.54, 0.05, 0.053, 0.002], [0.61, 0.052, 0.058, 0.0]], st["skin"], 2.1, 12)
	var scarf: Color = st.get("scarf_colour", Color.TRANSPARENT)
	if scarf.a > 0.0:
		_scarf(h, scarf)
	else:
		h._loft(tor, [[0.485, 0.1, 0.092, 0.006], [0.51, 0.087, 0.086, 0.008], [0.553, 0.078, 0.082, 0.008], [0.56, 0.072, 0.076, 0.008], [0.553, 0.066, 0.07, 0.008]], dark, 2.2, 16, false, cloth)
	h._head = h._node(tor, Vector3(0, 0.54, 0))
	h._head.scale = Vector3.ONE * 1.07
	Faces.face(h, st)
	Faces.hair(h, st)
	for side in 2:
		_arm(h, st, side, chest, top, dark, trim, hands, glow, woman)
	for side in 2:
		_leg(h, st, side, legs, trim, glow, woman)
	_pack(h, glow, trim)
	for l in h._lids:
		l.scale.y = 0.3
		l.position.y = 0.0165
	h._mouth.visible = false
	h.scale = Vector3.ONE * (0.97 if woman else 1.0)


## A spot on the outside of the body at height y, a round from the front, turned to lie flat on it (-z outward).
static func _place(rings: Array, y: float, a: float, out: float) -> Transform3D:
	var i := 0
	while i < rings.size() - 2 and y > float(rings[i + 1][0]):
		i += 1
	var u := clampf((y - rings[i][0]) / (rings[i + 1][0] - rings[i][0]), 0.0, 1.0)
	var w := lerpf(rings[i][1], rings[i + 1][1], u)
	var d := lerpf(rings[i][2], rings[i + 1][2], u)
	var z := lerpf(rings[i][3], rings[i + 1][3], u)
	var s := sin(a)
	var c := cos(a)
	var p := Vector3(signf(s) * pow(absf(s), 0.85) * w, y, z - signf(c) * pow(absf(c), 0.85) * d)
	var n := Vector3(s / w, -(float(rings[i + 1][1]) - float(rings[i][1])) / (float(rings[i + 1][0]) - float(rings[i][0])) * 6.0, -c / d).normalized()
	var x := Vector3.UP.cross(-n).normalized()
	return Transform3D(Basis(x, (-n).cross(x), -n), p + n * out)


## A strip lying on the body through spots [height, angle].
## Clothes on simply drawn bodies stand off a little further, so the flats underneath don't show through.
static var lift := 0.0


static func _band(on: Node3D, rings: Array, spots: Array, half: float, thick: float, c: Color, glow := false) -> void:
	var pts := []
	var outs := []
	for i in spots.size() - 1:
		for s in 3:
			var q := _place(rings, lerpf(spots[i][0], spots[i + 1][0], s / 3.0), lerpf(spots[i][1], spots[i + 1][1], s / 3.0), thick * 0.4 + lift)
			pts.append(q.origin)
			outs.append(-q.basis.z)
	var last := _place(rings, spots[-1][0], spots[-1][1], thick * 0.4 + lift)
	Parts.sweep(on, pts + [last.origin], outs + [-last.basis.z], Vector2(half, thick), c, 8, 3.5, MeshKit.PLAIN, glow)


static func _block(on: Node3D, size: Vector3, at: Transform3D, c: Color, glow := false) -> void:
	Parts.box(on, size, Vector3.ZERO, c, glow).transform = at


## Wound twice round the neck, with two ends that hang down behind and fly when you run.
static func _scarf(h: Humanoid, c: Color) -> void:
	for q in [[0.487, 0.104, 0.1, 0.03, 0.05], [0.522, 0.088, 0.088, 0.026, -0.12]]:
		var loop := []
		var outs := []
		var fat := []
		for i in 17:
			var a := i * TAU / 16.0
			loop.append(Vector3(sin(a) * q[1], q[0] - cos(a) * 0.014 + sin(a) * q[4] * 0.1, -cos(a) * q[2] + 0.004))
			outs.append(Vector3(sin(a), 0.25, -cos(a)))
			fat.append(Vector2(q[3] * (0.92 + 0.12 * sin(i * 2.7)), 0.016 + 0.003 * sin(i * 1.9)))
		Parts.sweep(h._torso, loop, outs, fat, c.darkened(0.06) if q[4] > 0 else c, 8, 2.0, MeshKit.CLOTH)
	for t in 2:
		var joint: Node3D = h._node(h._torso, Vector3(-0.052 if t == 0 else -0.098, 0.505, 0.085))
		var chain := []
		var long := 0.135 if t == 0 else 0.115
		for i in 5:
			var w0 := lerpf(0.028, 0.044, i / 5.0)
			var w1 := lerpf(0.028, 0.044, (i + 1) / 5.0)
			var shade := c.darkened(0.05 + 0.08 * t)
			Parts.sweep(joint, [Vector3(0, 0.008, 0), Vector3(0, -long * 0.5, 0.002), Vector3(0, -long - 0.008, 0)], Vector3(0, 0, 1), [Vector2(w0, 0.0065), Vector2((w0 + w1) * 0.5, 0.0065), Vector2(w1, 0.006)], shade, 8, 3.0, MeshKit.CLOTH)
			if i == 4:
				for k in 2:
					_block(joint, Vector3(w1 * 1.94, 0.011, 0.015), Transform3D(Basis.IDENTITY, Vector3(0, -long + 0.018 - k * -0.024, 0)), c.lightened(0.45))
				for k in 5:   # a fringe
					Parts.sweep(joint, [Vector3((k - 2) * 0.018, -long, 0), Vector3((k - 2) * 0.019, -long - 0.035, 0.002)], Vector3(0, 0, 1), [Vector2(0.006, 0.004), Vector2(0.004, 0.003)], c.lightened(0.25), 5)
			chain.append(joint)
			if i < 4:
				joint = h._node(joint, Vector3(0, -long, 0))
		h._tails.append({"chain": chain, "a": [0.0, 0.0, 0.0, 0.0, 0.0], "v": [0.0, 0.0, 0.0, 0.0, 0.0], "off": t * 1.7})


static func _arm(h: Humanoid, _st: Dictionary, side: int, chest: float, top: Color, dark: Color, trim: Color, hands: Color, glow: Color, woman: bool) -> void:
	var sx := -1.0 if side == 0 else 1.0
	var th := 0.86 if woman else 1.0
	var cloth := MeshKit.CLOTH
	var sh := h._node(h._torso, Vector3(sx * (chest + 0.014), 0.425, 0.004))
	h._loft(sh, [[-0.32, 0.041 * th, 0.044 * th], [-0.24, 0.048 * th, 0.052 * th], [-0.14, 0.057 * th, 0.063 * th, -0.004], [-0.06, 0.06 * th, 0.068 * th, 0.0], [0.0, 0.058 * th, 0.068 * th], [0.035, 0.045 * th, 0.054 * th], [0.056, 0.016, 0.02]], top, 2.05, 14, false, cloth)
	# Shoulder plates, one lapped over the next.
	for q in [[-0.068, -0.001, trim], [-0.034, 0.002, dark]]:
		var y: float = q[0]
		var o: float = q[1]
		h._loft(sh, [[y - 0.004, 0.056 * th, 0.063 * th], [y, 0.0645 * th + o, 0.0725 * th + o], [y + 0.04, 0.0625 * th + o, 0.0725 * th + o], [y + 0.078, 0.047 * th + o, 0.056 * th + o], [y + 0.097, 0.018 + o, 0.022 + o]], q[2], 2.2, 14).position.x = sx * 0.003
	var el := h._node(sh, Vector3(0, -0.28, 0))
	h._loft(el, [[-0.16, 0.04 * th, 0.044 * th], [-0.09, 0.047 * th, 0.051 * th, 0.002], [-0.02, 0.046 * th, 0.05 * th], [0.02, 0.04 * th, 0.044 * th], [0.05, 0.02, 0.022]], top, 2.05, 14, false, cloth)
	h._loft(el, [[-0.045, 0.026, 0.012, 0.043], [-0.02, 0.034, 0.016, 0.043], [0.02, 0.032, 0.016, 0.04], [0.04, 0.02, 0.01, 0.034]], dark, 2.6, 10)   # elbow patch
	# Gauntlet with a flared cuff.
	h._loft(el, [[-0.24, 0.029 * th, 0.034 * th], [-0.215, 0.034 * th, 0.038 * th], [-0.15, 0.048 * th, 0.052 * th], [-0.105, 0.056 * th, 0.06 * th], [-0.098, 0.052 * th, 0.056 * th]], hands, 2.2, 14)
	h._loft(el, [[-0.12, 0.057 * th, 0.061 * th], [-0.114, 0.06 * th, 0.064 * th], [-0.1, 0.06 * th, 0.064 * th], [-0.094, 0.055 * th, 0.059 * th]], LEATHER, 2.2, 14)
	if side == 0:   # a little computer on the left wrist
		_block(el, Vector3(0.018, 0.085, 0.062), Transform3D(Basis(Vector3.BACK, 0.12), Vector3(-0.05 * th, -0.165, -0.004)), STEEL.darkened(0.35))
		_block(el, Vector3(0.008, 0.062, 0.044), Transform3D(Basis(Vector3.BACK, 0.12), Vector3(-0.0595 * th, -0.165, -0.004)), glow, true)
	else:
		h._loft(el, [[-0.198, 0.042 * th, 0.046 * th], [-0.193, 0.045 * th, 0.049 * th], [-0.183, 0.046 * th, 0.05 * th], [-0.178, 0.043 * th, 0.047 * th]], glow, 2.2, 14)
		el.get_child(-1).material_override = Humanoid._material(glow, true)
	var wrist := h._node(el, Vector3(0, -0.235, 0))
	h._loft(wrist, [[-0.012, 0.026, 0.032], [0.0, 0.027, 0.032], [0.014, 0.02, 0.026]], hands, 2.2, 10)
	var open := h._node(wrist, Vector3.ZERO)
	var fist := h._node(wrist, Vector3.ZERO)
	_hand(h, open, sx, hands, 0.85 if woman else 1.0, false)
	_hand(h, fist, sx, hands, 0.85 if woman else 1.0, true)
	fist.visible = false
	h._wrists.append(wrist)
	h._palms.append([open, fist])
	h._shoulders.append(sh)
	h._elbows.append(el)
	if side == 1:
		h._grip = h._node(el, Vector3(0, -0.315, -0.012))
		h._grip.rotation.x = -0.6


## A gloved hand hanging from the wrist, thumb forward, the back of it facing out. Relaxed, or closed.
static func _hand(h: Humanoid, on: Node3D, sx: float, c: Color, th: float, closed: bool, plated := true) -> void:
	h._loft(on, [[-0.092, 0.015 * th, 0.034 * th, -0.002], [-0.075, 0.0185 * th, 0.04 * th, -0.003], [-0.04, 0.02 * th, 0.038 * th, -0.003], [-0.01, 0.021 * th, 0.031 * th], [0.006, 0.02, 0.027]], c, 2.5, 12)
	if plated:
		_block(on, Vector3(0.012, 0.03, 0.058 * th), Transform3D(Basis.IDENTITY, Vector3(sx * 0.017 * th, -0.072, -0.003)), c.lightened(0.18))   # knuckle plate
	for f in 4:
		var z := (-0.031 + f * 0.0195) * th
		var long: float = [0.92, 1.0, 0.95, 0.78][f]
		var line := []
		var at := Vector3(sx * 0.004, -0.084, z)
		var bend := 0.12 + f * 0.05
		line.append(at)
		for k in 3:
			bend += (1.35 if closed else 0.2 + 0.03 * f)
			var seg: float = [0.036, 0.026, 0.02][k] * long * th
			at += Vector3(-sx * sin(bend), -cos(bend), 0.0) * seg
			line.append(at)
		Parts.sweep(on, Parts.curve(line) if not closed else line, Vector3(0, 0, 1), Vector2(0.0098 * th, 0.0092 * th), c.darkened(0.05 * (f % 2)), 7)
	var thumb := [Vector3(-sx * 0.006, -0.022, -0.026 * th), Vector3(-sx * 0.014, -0.045, -0.046 * th), Vector3(-sx * 0.02, -0.07, -0.05 * th), Vector3(-sx * 0.024, -0.09, -0.045 * th)]
	if closed:
		thumb = [Vector3(-sx * 0.008, -0.03, -0.03 * th), Vector3(-sx * 0.026, -0.055, -0.042 * th), Vector3(-sx * 0.044, -0.08, -0.028 * th), Vector3(-sx * 0.048, -0.09, -0.006 * th)]
	Parts.sweep(on, thumb, Vector3(1, 0, 0), [Vector2(0.013, 0.012), Vector2(0.013, 0.012), Vector2(0.011, 0.0105), Vector2(0.007, 0.007)], c.darkened(0.08), 8)


static func _leg(h: Humanoid, st: Dictionary, side: int, legs: Color, trim: Color, glow: Color, woman: bool) -> void:
	var sx := -1.0 if side == 0 else 1.0
	var th := 0.95 if woman else 1.0
	var cloth := MeshKit.CLOTH
	var dark := legs.darkened(0.35)
	var hp := h._node(h._body, Vector3(sx * 0.092, -0.05, 0))
	h._loft(hp, [[-0.45, 0.048, 0.052], [-0.38, 0.058 * th, 0.062 * th, -0.002], [-0.24, 0.073 * th, 0.08 * th], [-0.1, 0.084 * th, 0.096, 0.004], [0.0, 0.082, 0.102, 0.008], [0.06, 0.055, 0.07, 0.006]], legs, 2.15, 16, false, cloth)
	Parts.sweep(hp, [Vector3(sx * 0.083 * th, -0.02, 0.0), Vector3(sx * 0.084 * th, -0.12, 0.0), Vector3(sx * 0.073 * th, -0.25, 0.0), Vector3(sx * 0.056 * th, -0.385, 0.0)], Vector3(sx, 0, 0), Vector2(0.015, 0.004), dark, 8, 3.5)
	if side == 1:   # a case strapped to the thigh
		h._loft(hp, [[-0.245, 0.075 * th, 0.082 * th], [-0.24, 0.079 * th, 0.086 * th], [-0.215, 0.08 * th, 0.088 * th], [-0.21, 0.077 * th, 0.084 * th]], LEATHER, 2.15, 14)
		_block(hp, Vector3(0.03, 0.12, 0.075), Transform3D(Basis(Vector3.BACK, 0.05), Vector3(0.094 * th, -0.2, 0.0)), LEATHER.lightened(0.07))
		_block(hp, Vector3(0.034, 0.045, 0.08), Transform3D(Basis(Vector3.BACK, 0.05), Vector3(0.096 * th, -0.158, 0.0)), LEATHER.darkened(0.2))
	var kn := h._node(hp, Vector3(0, -0.4, 0))
	h._loft(kn, [[-0.3, 0.043, 0.05, 0.008], [-0.15, 0.057 * th, 0.067 * th, 0.014], [-0.05, 0.056 * th, 0.061 * th, 0.004], [0.0, 0.054 * th, 0.058 * th, -0.002], [0.045, 0.036, 0.04]], legs, 2.05, 16, false, cloth)
	# Knee guard: a cup, a plate under it and a strap behind.
	h._loft(kn, [[-0.085, 0.034, 0.014, -0.05], [-0.06, 0.046, 0.022, -0.05], [0.015, 0.05, 0.027, -0.047], [0.045, 0.042, 0.022, -0.042], [0.062, 0.022, 0.012, -0.036]], trim, 2.8, 12)
	h._loft(kn, [[-0.045, 0.024, 0.012, -0.068], [-0.02, 0.03, 0.014, -0.068], [0.01, 0.026, 0.012, -0.066]], trim.darkened(0.25), 2.6, 10)
	h._loft(kn, [[-0.03, 0.056 * th, 0.062 * th, 0.004], [-0.026, 0.059 * th, 0.065 * th, 0.004], [-0.012, 0.059 * th, 0.065 * th, 0.003], [-0.008, 0.056 * th, 0.062 * th, 0.002]], LEATHER.darkened(0.2), 2.05, 14)
	# Boots: a shaft with a turned cuff and two straps, then the foot on a thick sole.
	var boot: Color = st["boots"]
	h._loft(kn, [[-0.42, 0.05, 0.062, 0.008], [-0.35, 0.052, 0.06, 0.006], [-0.26, 0.059, 0.068, 0.01], [-0.18, 0.066, 0.076, 0.013], [-0.17, 0.06, 0.07, 0.013]], boot, 2.2, 16)
	h._loft(kn, [[-0.215, 0.064, 0.074, 0.012], [-0.208, 0.07, 0.081, 0.012], [-0.17, 0.072, 0.083, 0.013], [-0.163, 0.066, 0.077, 0.013]], boot.lightened(0.14), 2.2, 16)
	for y in [-0.27, -0.335]:
		h._loft(kn, [[y - 0.012, 0.057, 0.066, 0.009], [y - 0.008, 0.061, 0.07, 0.009], [y + 0.008, 0.061, 0.071, 0.009], [y + 0.012, 0.057, 0.067, 0.009]], boot.darkened(0.35), 2.2, 14)
		_block(kn, Vector3(0.012, 0.022, 0.024), Transform3D(Basis.IDENTITY, Vector3(sx * 0.0625, y, 0.0)), STEEL)
	var foot := h._node(kn, Vector3(0, -Humanoid.LEG, 0))
	h._ankles.append(foot)
	var l := Humanoid.LEG
	h._loft(foot, [[-0.182, 0.03, 0.022, l - 0.415], [-0.158, 0.047, 0.034, l - 0.409], [-0.08, 0.055, 0.046, l - 0.398], [0.0, 0.052, 0.06, l - 0.384], [0.055, 0.05, 0.055, l - 0.388], [0.08, 0.035, 0.04, l - 0.396]], boot, 2.5, 14, true)
	h._loft(foot, [[-0.188, 0.026, 0.016, l - 0.418], [-0.172, 0.044, 0.028, l - 0.413], [-0.125, 0.0535, 0.037, l - 0.406], [-0.115, 0.05, 0.034, l - 0.405]], boot.darkened(0.3), 2.5, 14, true)   # toe cap
	h._loft(foot, [[-0.192, 0.026, 0.012, l - 0.436], [-0.175, 0.046, 0.0145, l - 0.4355], [-0.13, 0.058, 0.0145, l - 0.4355], [-0.05, 0.057, 0.0145, l - 0.4355], [0.0, 0.053, 0.0145, l - 0.4355], [0.065, 0.055, 0.0145, l - 0.4355], [0.092, 0.036, 0.013, l - 0.4355]], Color(0.09, 0.08, 0.08), 2.8, 14, true)
	_block(foot, Vector3(0.03, 0.01, 0.012), Transform3D(Basis.IDENTITY, Vector3(0, l - 0.405, 0.088)), glow, true)
	h._hips.append(hp)
	h._knees.append(kn)


## The pack: a rounded case with a clock of light on the back, a canister each side and a bedroll on top.
static func _pack(h: Humanoid, glow: Color, trim: Color) -> void:
	var pk := h._node(h._torso, Vector3(0, 0.25, 0.115))
	h._pack = pk
	var shell := trim.darkened(0.12)
	h._loft(pk, [[-0.185, 0.1, 0.035, 0.055], [-0.165, 0.13, 0.058, 0.062], [-0.1, 0.142, 0.068, 0.066], [0.06, 0.142, 0.069, 0.066], [0.125, 0.128, 0.06, 0.06], [0.145, 0.1, 0.04, 0.055]], shell, 3.6, 18)
	h._loft(pk, [[-0.165, 0.132, 0.06, 0.063], [-0.155, 0.137, 0.066, 0.065], [-0.105, 0.146, 0.073, 0.067], [-0.095, 0.143, 0.07, 0.067]], LEATHER, 3.6, 18)
	for x in [-0.075, 0.075]:   # straps down over it
		Parts.sweep(pk, Parts.curve([Vector3(x, 0.142, 0.03), Vector3(x, 0.146, 0.08), Vector3(x, 0.1, 0.13), Vector3(x, 0.0, 0.139), Vector3(x, -0.1, 0.141), Vector3(x, -0.165, 0.125)]), [Vector3(0, 1, 0), Vector3(0, 1, 0), Vector3(0, 1, 0.3), Vector3(0, 0.8, 0.8), Vector3(0, 0.4, 1), Vector3(0, 0, 1), Vector3(0, 0, 1), Vector3(0, 0, 1), Vector3(0, 0, 1), Vector3(0, -0.2, 1), Vector3(0, -0.4, 1)], Vector2(0.011, 0.005), LEATHER.darkened(0.15), 8, 4.0)
		_block(pk, Vector3(0.032, 0.026, 0.012), Transform3D(Basis.IDENTITY, Vector3(x, -0.075, 0.146)), Color(0.8, 0.66, 0.36))
	# The clock: a steel rim, a ring of light, twelve marks and two hands.
	var face := Transform3D(Basis.IDENTITY, Vector3(0, 0.02, 0.134))
	h._loft(pk, [[-0.01, 0.062, 0.062], [0.006, 0.064, 0.064], [0.013, 0.06, 0.06], [0.0145, 0.052, 0.052]], STEEL.darkened(0.25), 2.0, 24, true).transform = face
	h._loft(pk, [[0.0135, 0.05, 0.05], [0.0165, 0.049, 0.049]], Color(0.07, 0.09, 0.13), 2.0, 20, true).transform = face
	var ring := []
	var out := []
	for i in 25:
		var a := i * TAU / 24.0
		ring.append(face * Vector3(sin(a) * 0.053, cos(a) * 0.053, 0.0165))
		out.append(Vector3(0, 0, 1))
	Parts.sweep(pk, ring, out, Vector2(0.0042, 0.003), glow, 5, 2.0, MeshKit.PLAIN, true)
	for i in 12:
		_block(pk, Vector3(0.004, 0.011 if i % 3 == 0 else 0.006, 0.003), face * Transform3D(Basis(Vector3.BACK, i * TAU / 12.0), Vector3.ZERO).translated_local(Vector3(0, 0.04, 0.018)), glow, true)
	h._hand_of_clock = h._node(pk, face * Vector3(0, 0, 0.019))
	_block(h._hand_of_clock, Vector3(0.0045, 0.04, 0.003), Transform3D(Basis.IDENTITY, Vector3(0, 0.017, 0)), glow, true)
	_block(pk, Vector3(0.006, 0.024, 0.003), face * Transform3D(Basis(Vector3.BACK, -1.0), Vector3.ZERO).translated_local(Vector3(0, 0.011, 0.018)), Color.WHITE)
	for x in [-1.0, 1.0]:
		h._loft(pk, [[-0.15, 0.022, 0.022, 0.06], [-0.14, 0.034, 0.034, 0.06], [0.03, 0.034, 0.034, 0.06], [0.045, 0.022, 0.022, 0.06], [0.06, 0.012, 0.012, 0.06], [0.07, 0.014, 0.014, 0.06]], STEEL.darkened(0.3), 2.0, 14).position.x = x * 0.163
		h._loft(pk, [[-0.06, 0.0345, 0.0345, 0.06], [-0.055, 0.0365, 0.0365, 0.06], [-0.035, 0.0365, 0.0365, 0.06], [-0.03, 0.0345, 0.0345, 0.06]], glow, 2.0, 14).position.x = x * 0.163
		pk.get_child(-1).material_override = Humanoid._material(glow, true)
	var roll := Color(0.62, 0.5, 0.33)
	var bed := h._loft(pk, [[-0.155, 0.03, 0.03], [-0.15, 0.044, 0.044], [0.0, 0.047, 0.047], [0.15, 0.044, 0.044], [0.155, 0.03, 0.03]], roll, 2.0, 14, true, MeshKit.CLOTH)
	bed.transform = Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(0, 0.186, 0.066))
	for x in [-0.085, 0.085]:
		var tie := h._loft(pk, [[-0.011, 0.047, 0.047], [-0.008, 0.05, 0.05], [0.008, 0.05, 0.05], [0.011, 0.047, 0.047]], LEATHER, 2.0, 14, true)
		tie.transform = Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(x, 0.186, 0.066))
