class_name Outfits
extends RefCounted
## What villagers and foes wear over the plain body, the heads of monsters, and golems.


## The things that make an outfit: collars, buttons, aprons, straps and packs.
static func wear(h: Humanoid, st: Dictionary, chest: float, waist: float, fat: float, cloth: int, accent: Color) -> void:
	var top: Color = st["top"]
	match st.get("outfit", ""):
		"furs":
			# A pelt over one shoulder, and a string of teeth.
			h._loft(h._torso, [[0.3, chest * 1.08, 0.142, 0.0], [0.38, chest * 1.16, 0.142], [0.45, chest * 1.08, 0.125, 0.004], [0.49, chest * 0.7, 0.1, 0.008], [0.505, 0.09, 0.085, 0.01]], top.lightened(0.14), 2.3, 16, false, MeshKit.FUR)
			for i in 7:
				var a := (i - 3) * 0.27
				h._box(h._torso, Vector3(0.012, 0.034, 0.012), Vector3(sin(a) * 0.085, 0.435 - cos(a) * 0.045, -0.128 - cos(a) * 0.012), Color(0.93, 0.9, 0.8)).rotation.z = a * 0.6
		"tunic":
			if st.get("sash", false):
				var strap := h._box(h._torso, Vector3(0.05, 0.58, 0.275), Vector3(0, 0.23, -0.004), accent)
				strap.rotation.z = 0.62
			h._loft(h._torso, [[0.475, 0.115, 0.1, 0.006], [0.495, 0.105, 0.094, 0.008], [0.515, 0.078, 0.078, 0.01]], accent, 2.2, 14)
		"medieval", "workwear":
			if st.get("waistcoat", false) or st.get("woman", false):
				h._loft(h._torso, [[0.47, 0.105, 0.094, 0.006], [0.5, 0.082, 0.082, 0.006], [0.525, 0.068, 0.07, 0.004]], accent, 2.3, 14)
				for i in 4:
					h._box(h._torso, Vector3(0.016, 0.016, 0.012), Vector3(0, 0.1 + i * 0.085, -0.104 - 0.022 * sin(i * 0.9)), Color(0.8, 0.66, 0.35))
			if st.get("apron", false):
				h._loft(h._body, [[-0.6, 0.15 * fat, 0.02, -0.24], [-0.3, 0.13 * fat, 0.022, -0.19], [0.0, 0.11 * fat, 0.02, -0.128], [0.1, waist * 0.75, 0.018, -0.1]], Color(0.92, 0.89, 0.82), 2.6, 10, false, cloth)
			if st.get("hood", false):
				h._loft(h._torso, [[0.38, chest * 1.1, 0.135, 0.004], [0.43, chest * 1.12, 0.132, 0.01], [0.49, chest * 0.8, 0.115, 0.02], [0.53, 0.1, 0.1, 0.03], [0.56, 0.085, 0.088, 0.035]], top.darkened(0.28), 2.2, 16, false, cloth)
			if st.get("scarf", false):
				h._loft(h._torso, [[0.48, 0.1, 0.095, 0.0], [0.51, 0.095, 0.095, -0.004], [0.545, 0.075, 0.08, 0.0]], st["scarf_colour"], 2.0, 12, false, cloth)
				h._box(h._torso, Vector3(0.05, 0.16, 0.022), Vector3(0.04, 0.4, -0.13), st["scarf_colour"]).rotation.z = 0.15
		"modern":
			if st.get("jacket", false):
				var shell: Color = st["shell"]
				h._loft(h._torso, [[-0.03, waist * 1.17, 0.12, 0.012], [0.1, waist * 1.14, 0.118, 0.012], [0.28, chest * 1.07, 0.136, 0.008], [0.4, chest * 1.1, 0.126, 0.01], [0.48, chest * 0.76, 0.1, 0.014], [0.515, 0.09, 0.085, 0.016]], shell, 2.35, 16, false, cloth)
				h._box(h._torso, Vector3(0.075, 0.46, 0.02), Vector3(0, 0.24, -0.127), top)
				for x in [-1, 1]:
					h._box(h._torso, Vector3(0.05, 0.17, 0.016), Vector3(x * 0.056, 0.4, -0.13), shell.lightened(0.1)).rotation.z = -x * 0.35
			elif st.get("hoodie", false):
				h._loft(h._torso, [[0.44, 0.12, 0.05, 0.075], [0.49, 0.125, 0.065, 0.075], [0.54, 0.105, 0.05, 0.085], [0.565, 0.07, 0.03, 0.09]], top.darkened(0.1), 2.0, 12, false, cloth)
				h._box(h._torso, Vector3(0.17, 0.09, 0.02), Vector3(0, 0.12, -0.11), top.darkened(0.14))
				for x in [-0.03, 0.03]:
					h._box(h._torso, Vector3(0.008, 0.11, 0.008), Vector3(x, 0.4, -0.134), accent)
			else:
				h._loft(h._torso, [[0.485, 0.095, 0.086, 0.006], [0.505, 0.082, 0.08, 0.008], [0.518, 0.07, 0.072, 0.008]], accent, 2.2, 14)
	if st.has("glow"):
		var glow: Color = st["glow"]
		var suit: Color = st.get("trim", top.lightened(0.3))
		# A flight suit: chest plate with a power light, straps, collar and side stripes.
		h._loft(h._torso, [[0.2, chest * 0.5, 0.03, -0.115], [0.26, chest * 0.66, 0.034, -0.118], [0.36, chest * 0.68, 0.034, -0.108], [0.42, chest * 0.5, 0.03, -0.095]], top.darkened(0.25), 3.2, 12)
		h._loft(h._torso, [[0.475, 0.115, 0.1, 0.006], [0.5, 0.098, 0.09, 0.006], [0.54, 0.082, 0.082, 0.004], [0.545, 0.074, 0.074, 0.004]], suit, 2.3, 14)
		h._box(h._torso, Vector3(0.05, 0.05, 0.02), Vector3(0, 0.315, -0.15), glow, true)
		h._box(h._torso, Vector3(0.07, 0.04, 0.03), Vector3(0, 0.005, -0.115), glow, true)
		for x in [-1, 1]:
			h._box(h._torso, Vector3(0.034, 0.3, 0.02), Vector3(x * 0.115 * fat, 0.31, -0.112), Color(0.2, 0.21, 0.24)).rotation.x = -0.06
			h._box(h._torso, Vector3(0.012, 0.012, 0.012), Vector3(x * 0.075, 0.38, -0.142), glow, true)
	if st.get("pack", false):
		h._loft(h._torso, [[0.06, 0.12, 0.055, 0.18], [0.1, 0.15, 0.075, 0.185], [0.36, 0.15, 0.078, 0.185], [0.43, 0.13, 0.065, 0.18], [0.46, 0.08, 0.04, 0.175]], Color(0.55, 0.58, 0.62), 3.4, 14)
		h._box(h._torso, Vector3(0.24, 0.05, 0.17), Vector3(0, 0.42, 0.185), Color(0.3, 0.32, 0.36))
		h._box(h._torso, Vector3(0.036, 0.24, 0.02), Vector3(0, 0.23, 0.264), st.get("glow", Color.CYAN), true)
		for x in [-1, 1]:
			h._loft(h._torso, [[0.06, 0.03, 0.03, 0.2], [0.1, 0.04, 0.04, 0.2], [0.3, 0.04, 0.04, 0.2], [0.34, 0.025, 0.025, 0.2]], Color(0.3, 0.32, 0.36), 2.0, 10).position.x = x * 0.175


## A bull's head over the face: muzzle, ring and a wide spread of horns.
static func bull(h: Humanoid, skin: Color) -> void:
	h._loft(h._head, [[-0.1, 0.1, 0.1, 0.08], [-0.2, 0.088, 0.078, 0.06], [-0.27, 0.075, 0.06, 0.05], [-0.3, 0.04, 0.035, 0.05]], skin.lightened(0.08), 2.2, 14, true, MeshKit.FUR)
	h._loft(h._head, [[-0.27, 0.06, 0.03, 0.03], [-0.315, 0.05, 0.028, 0.035], [-0.325, 0.02, 0.012, 0.035]], Color(0.2, 0.12, 0.1), 2.4, 10, true)
	h._box(h._head, Vector3(0.06, 0.012, 0.012), Vector3(0, 0.005, -0.33), Color(0.95, 0.75, 0.3))
	for x in [-1.0, 1.0]:
		h._loft(h._head, [[0.0, 0.045, 0.045], [0.08, 0.042, 0.042, -0.005], [0.2, 0.03, 0.03, -0.03], [0.3, 0.016, 0.016, -0.09], [0.36, 0.003, 0.003, -0.15]], Color(0.9, 0.85, 0.7), 2.0, 12).transform = Transform3D(Basis.from_euler(Vector3(0, 0, -x * 1.2)), Vector3(x * 0.1, 0.23, 0.0))
		h._box(h._head, Vector3(0.03, 0.025, 0.02), Vector3(x * 0.07, 0.16, -0.135), Color(1.0, 0.4, 0.15), true)
		h._loft(h._head, [[-0.02, 0.03, 0.014], [0.05, 0.035, 0.014], [0.13, 0.006, 0.006]], skin.darkened(0.15), 2.0, 8).transform = Transform3D(Basis.from_euler(Vector3(0, 0, -x * 1.75)), Vector3(x * 0.12, 0.15, 0.03))
	h._loft(h._head, [[0.22, 0.1, 0.12, -0.02], [0.3, 0.12, 0.13, 0.0], [0.36, 0.05, 0.06, 0.0]], skin.darkened(0.45), 2.0, 12, false, MeshKit.FUR)


## A knight's helm, shut, with light behind the slit.
static func helm(h: Humanoid, c: Color, glow: Color) -> void:
	h._loft(h._head, [[-0.02, 0.09, 0.1, -0.01], [0.03, 0.13, 0.15, -0.012], [0.14, 0.145, 0.165, -0.01], [0.24, 0.14, 0.155, 0.0], [0.31, 0.09, 0.1, 0.005], [0.345, 0.025, 0.03, 0.005]], c, 2.3, 18, false, MeshKit.METAL)
	h._box(h._head, Vector3(0.2, 0.024, 0.06), Vector3(0, 0.165, -0.155), glow, true)
	h._box(h._head, Vector3(0.022, 0.24, 0.03), Vector3(0, 0.11, -0.178), c.lightened(0.2))
	h._loft(h._head, [[0.32, 0.018, 0.05, 0.02], [0.4, 0.022, 0.11, 0.05], [0.47, 0.018, 0.12, 0.1], [0.5, 0.006, 0.05, 0.14]], Color(0.65, 0.15, 0.13), 2.0, 10, false, MeshKit.FUR)


## A golem: boulders held together by the light between them.
static func golem(h: Humanoid, st: Dictionary) -> void:
	var c: Color = st["skin"]
	var glow: Color = st["glow"]
	var moss := Color(0.33, 0.45, 0.24)
	var stone := func(parent: Node3D, rings: Array, shade: float, sides := 7) -> MeshInstance3D:
		return h._loft(parent, rings, c.lightened(shade) if shade > 0.0 else c.darkened(-shade), 3.0, sides, false, MeshKit.METAL if st.get("metal", false) else MeshKit.ROCK)
	h._body = h._node(h, Vector3(0, Humanoid.HIP_HEIGHT, 0))
	stone.call(h._body, [[-0.14, 0.12, 0.1], [-0.08, 0.19, 0.15], [0.04, 0.2, 0.15], [0.1, 0.13, 0.11]], -0.12)
	h._torso = h._node(h._body, Vector3(0, 0.08, 0))
	h._loft(h._torso, [[0.0, 0.1, 0.09], [0.06, 0.13, 0.12], [0.12, 0.1, 0.1]], glow, 2.0, 10).material_override = Humanoid._material(glow, true)
	stone.call(h._torso, [[0.08, 0.15, 0.12], [0.14, 0.24, 0.18, 0.01], [0.3, 0.32, 0.22, 0.02], [0.44, 0.33, 0.2, 0.03], [0.54, 0.22, 0.15, 0.04]], 0.0, 9)
	stone.call(h._torso, [[0.2, 0.1, 0.05, -0.18], [0.28, 0.14, 0.06, -0.19], [0.38, 0.11, 0.05, -0.17]], 0.1)
	if st.get("metal", false):   # chimneys, or coils that spark
		for x in [-0.2, 0.2]:
			h._loft(h._torso, [[0.4, 0.07, 0.07, 0.16], [0.75, 0.075, 0.075, 0.16], [0.76, 0.095, 0.095, 0.16], [0.86, 0.095, 0.095, 0.16]], Color(0.2, 0.2, 0.22), 2.0, 12, false, MeshKit.METAL).position.x = x
			if st.get("coils", false):
				for k in 4:
					h._loft(h._torso, [[0.5 + k * 0.08, 0.11, 0.11, 0.16], [0.53 + k * 0.08, 0.11, 0.11, 0.16]], glow, 2.0, 12).position.x = x
				h._loft(h._torso, [[0.86, 0.05, 0.05, 0.16], [0.93, 0.12, 0.12, 0.16], [1.0, 0.05, 0.05, 0.16]], glow, 2.0, 12).position.x = x
	for p in ([] if st.get("metal", false) else [[-0.16, 0.5, 0.05, 0.13], [0.2, 0.47, 0.08, 0.1], [0.02, 0.55, 0.1, 0.12]]):
		h._loft(h._torso, [[p[1], p[3], p[3], p[2]], [p[1] + 0.03, p[3] * 0.9, p[3] * 0.9, p[2]], [p[1] + 0.055, p[3] * 0.4, p[3] * 0.4, p[2]]], moss, 2.0, 8, false, MeshKit.FUR).position.x = p[0]
	for a in [0.7, -0.5]:   # light in the cracks
		h._box(h._torso, Vector3(0.02, 0.2, 0.02), Vector3(a * 0.16, 0.34, -0.215), glow, true).rotation.z = a
	h._head = h._node(h._torso, Vector3(0, 0.52, -0.09))
	stone.call(h._head, [[-0.02, 0.08, 0.08, -0.03], [0.03, 0.13, 0.12, -0.03], [0.14, 0.145, 0.13, -0.02], [0.22, 0.1, 0.1, 0.0], [0.25, 0.04, 0.05, 0.0]], 0.06, 8)
	stone.call(h._head, [[0.135, 0.13, 0.03, -0.13], [0.16, 0.15, 0.04, -0.13], [0.19, 0.12, 0.03, -0.12]], -0.15)
	for x in [-1, 1]:
		h._box(h._head, Vector3(0.05, 0.028, 0.03), Vector3(x * 0.06, 0.112, -0.143), glow, true)
	for side in 2:
		var sx := -1.0 if side == 0 else 1.0
		var sh := h._node(h._torso, Vector3(sx * 0.37, 0.42, 0.02))
		stone.call(sh, [[-0.13, 0.08, 0.09], [-0.05, 0.14, 0.15], [0.06, 0.15, 0.16], [0.14, 0.08, 0.1]], 0.05, 8)
		stone.call(sh, [[-0.3, 0.07, 0.07], [-0.24, 0.09, 0.09], [-0.14, 0.09, 0.095], [-0.08, 0.07, 0.07]], -0.1)
		var el := h._node(sh, Vector3(0, -0.3, 0))
		h._loft(el, [[-0.03, 0.055, 0.055], [0.0, 0.06, 0.06], [0.03, 0.055, 0.055]], glow, 2.0, 8).material_override = Humanoid._material(glow, true)
		stone.call(el, [[-0.42, 0.09, 0.1], [-0.36, 0.14, 0.15], [-0.2, 0.135, 0.145], [-0.06, 0.1, 0.1], [-0.02, 0.06, 0.06]], 0.02, 8)
		for f in 3:
			stone.call(el, [[-0.5, 0.025, 0.028, -0.07 + f * 0.07], [-0.45, 0.036, 0.034, -0.07 + f * 0.07], [-0.38, 0.034, 0.034, -0.07 + f * 0.07]], -0.08, 6)
		h._shoulders.append(sh)
		h._elbows.append(el)
		if side == 1:
			h._grip = h._node(el, Vector3(0, -0.45, -0.02))
	for side in 2:
		var hp := h._node(h._body, Vector3(-0.13 if side == 0 else 0.13, -0.05, 0))
		stone.call(hp, [[-0.36, 0.07, 0.08], [-0.28, 0.1, 0.11], [-0.1, 0.115, 0.13], [0.0, 0.08, 0.09]], 0.0, 8)
		var kn := h._node(hp, Vector3(0, -0.4, 0))
		h._loft(kn, [[-0.03, 0.05, 0.05], [0.0, 0.055, 0.055], [0.03, 0.05, 0.05]], glow, 2.0, 8).material_override = Humanoid._material(glow, true)
		stone.call(kn, [[-0.36, 0.1, 0.11], [-0.25, 0.115, 0.125], [-0.1, 0.095, 0.1], [-0.03, 0.06, 0.07]], -0.06, 8)
		stone.call(kn, [[-0.45, 0.12, 0.16, -0.04], [-0.4, 0.125, 0.165, -0.04], [-0.34, 0.09, 0.11, -0.01]], -0.18, 8)
		h._hips.append(hp)
		h._knees.append(kn)
