class_name Armour
extends RefCounted
## The armour you have on, shown on your body: helms, plates and greaves in their own metal or hide, a mammoth
## fur cloak, a crown. Each piece is hung on the joint it belongs to, so it moves with you.

const FUR := MeshKit.FUR
const METAL := MeshKit.METAL
const CLOTH := MeshKit.CLOTH


## Puts on {head, body, legs} (item ids, or ""). Returns what was added, to take off again later.
static func wear(h: Humanoid, on: Dictionary, woman := false) -> Array:
	var out := []
	for slot in ["head", "body", "legs"]:
		var id: String = on.get(slot, "")
		if id == "":
			continue
		var c := ItemIcons.material_colour(id)
		var kind := FUR if id.begins_with("hide") or id == "tusker_cloak" else (CLOTH if id in ["wool_coat", "lunar_suit", "weaver_boots"] else METAL)
		match slot:
			"head":
				_head(h, id, c, kind, out)
			"body":
				_body(h, id, c, kind, woman, out)
			"legs":
				_legs(h, id, c, kind, out)
	return out


## A new holder on a joint, so everything in it can be baked together and taken off in one go.
static func _on(j: Node3D, out: Array) -> Node3D:
	var n := Node3D.new()
	j.add_child(n)
	out.append(n)
	return n


static func _loft(h: Humanoid, n: Node3D, rings: Array, c: Color, square: float, sides: int, kind: int, lengthways := false) -> MeshInstance3D:
	return h._loft(n, rings, c, square, sides, lengthways, kind)


static func _head(h: Humanoid, id: String, c: Color, kind: int, out: Array) -> void:
	var n := _on(h._head, out)
	var dark := c.darkened(0.35)
	if id == "warden_crown":
		_loft(h, n, [[0.235, 0.146, 0.15, 0.008], [0.24, 0.153, 0.157, 0.008], [0.275, 0.154, 0.158, 0.008], [0.28, 0.147, 0.151, 0.008]], c, 2.1, 20, METAL)
		for k in 8:
			var a := k * TAU / 8.0
			var p := Vector3(cos(a) * 0.15, 0.3, sin(a) * 0.153 + 0.008)
			_loft(h, n, [[-0.03, 0.022, 0.012], [0.01, 0.018, 0.01], [0.055 if k % 2 == 0 else 0.03, 0.004, 0.004]], c, 2.0, 6, METAL).position = p
			h._box(n, Vector3(0.02, 0.02, 0.02), Vector3(cos(a) * 0.16, 0.257, sin(a) * 0.163 + 0.008), Color(0.8, 0.45, 1.0), true)
		MeshKit.bake(n, 0.2, 0.01, false)
		return
	if kind == FUR:       # a hood of hide with a furry edge round the face
		_loft(h, n, [[-0.06, 0.13, 0.105, 0.045], [0.0, 0.142, 0.115, 0.05], [0.1, 0.15, 0.125, 0.048], [0.2, 0.152, 0.13, 0.035], [0.28, 0.135, 0.135, 0.016], [0.335, 0.09, 0.1, 0.01], [0.365, 0.03, 0.035, 0.012]], c, 2.1, 16, FUR)
		for k in 9:
			var a := PI * k / 8.0
			_loft(h, n, [[-0.03, 0.02, 0.02], [0.0, 0.03, 0.028], [0.03, 0.02, 0.02]], c.lightened(0.28), 2.0, 7, FUR).position = Vector3(cos(a) * 0.138, 0.14 + sin(a) * 0.185, -0.078 + sin(a) * -0.018)
		MeshKit.bake(n, 0.2, 0.01, true)
		return
	# A metal helm: a skull cap, a brow band, cheek guards and a nose piece, more closed up as the metals get better.
	_loft(h, n, [[0.2, 0.147, 0.155, 0.004], [0.225, 0.153, 0.162, 0.004], [0.28, 0.143, 0.152, 0.006], [0.325, 0.11, 0.118, 0.008], [0.355, 0.055, 0.06, 0.008], [0.366, 0.015, 0.016, 0.008]], c, 2.1, 20, METAL)
	_loft(h, n, [[0.192, 0.15, 0.158, 0.004], [0.197, 0.158, 0.167, 0.004], [0.222, 0.159, 0.168, 0.004], [0.227, 0.152, 0.16, 0.004]], dark, 2.1, 20, METAL)
	_loft(h, n, [[0.0, 0.135, 0.075, 0.075], [0.02, 0.146, 0.085, 0.075], [0.2, 0.149, 0.095, 0.065]], c.darkened(0.08), 2.1, 16, METAL)     # down the back of the neck
	for x in [-1.0, 1.0]:
		_loft(h, n, [[0.02, 0.008, 0.022, -0.055], [0.05, 0.012, 0.045, -0.045], [0.2, 0.012, 0.06, -0.035]], c, 2.4, 10, METAL).position.x = x * 0.142
	h._box(n, Vector3(0.022, 0.11, 0.016), Vector3(0, 0.155, -0.166), dark)
	if id.begins_with("bronze"):     # a crest of dyed bristles
		_loft(h, n, [[0.33, 0.012, 0.13, 0.02], [0.4, 0.016, 0.15, 0.04], [0.45, 0.01, 0.12, 0.06]], Color(0.68, 0.16, 0.12), 2.0, 10, FUR)
	elif id.begins_with("steel"):
		_loft(h, n, [[0.35, 0.01, 0.1, 0.01], [0.378, 0.008, 0.08, 0.02]], c.lightened(0.15), 2.0, 8, METAL)
	MeshKit.bake(n, 0.2, 0.008, true)


static func _body(h: Humanoid, id: String, c: Color, kind: int, woman: bool, out: Array) -> void:
	var waist := 0.122 if woman else 0.143
	var chest := 0.162 if woman else 0.19
	var bust := -0.022 if woman else -0.01
	var dark := c.darkened(0.35)
	var n := _on(h._torso, out)
	var o := 0.022
	var plate := func(up: float, grow: float, colour: Color, how: int) -> void:
		_loft(h, n, [[0.02, waist * 1.06 + grow, 0.108 + grow], [0.08, waist + 0.006 + grow, 0.106 + grow], [0.18, lerpf(waist, chest, 0.6) + grow, 0.12 + grow, bust * 0.5], [0.28, chest + grow, 0.134 + grow, bust], [0.36, chest * 1.05 + grow, 0.129 + grow, bust * 0.5],
			[0.42, chest * 1.0 + grow, 0.113 + grow, 0.0], [up, chest * 0.78 + grow, 0.1 + grow, 0.004]], colour, 2.35, 20, how)
	if kind == METAL:
		plate.call(0.465, o, c, METAL)
		_loft(h, n, [[0.005, waist * 1.1 + o, 0.115 + o], [0.012, waist * 1.14 + o, 0.12 + o], [0.04, waist * 1.12 + o, 0.118 + o], [0.046, waist * 1.07 + o, 0.112 + o]], dark, 2.35, 18, METAL)
		_loft(h, n, [[0.2, 0.006, 0.01, -0.146], [0.3, 0.007, 0.012, -0.158], [0.4, 0.005, 0.008, -0.134]], c.lightened(0.18), 2.0, 8, METAL)      # the ridge down the front
		if id == "knight_shield":
			for k in 6:
				h._box(n, Vector3(0.05, 0.05, 0.012), Vector3(0, 0.29, -0.165), Color(0.95, 0.8, 0.4)).rotation.z = k * PI / 12.0
	elif id == "tusker_cloak":
		var back := _on(h._torso, out)
		_loft(h, back, [[-0.6, 0.27, 0.035, 0.27], [-0.58, 0.28, 0.05, 0.265], [-0.3, 0.26, 0.055, 0.26], [0.05, 0.225, 0.07, 0.25], [0.33, 0.21, 0.1, 0.2], [0.44, 0.2, 0.12, 0.1], [0.49, 0.15, 0.1, 0.05]], c, 2.3, 16, FUR)
		for k in 10:
			var a := lerpf(-2.4, 2.4, k / 9.0)
			_loft(h, n, [[-0.05, 0.035, 0.032], [0.0, 0.05, 0.045], [0.05, 0.03, 0.03]], c.lightened(0.2 if k % 2 else 0.1), 2.0, 8, FUR).position = Vector3(sin(a) * 0.17, 0.445, cos(a) * 0.12)
		for x in [-1.0, 1.0]:      # his tusks, as a clasp
			var t := _loft(h, n, [[-0.05, 0.004, 0.004], [0.0, 0.012, 0.012, -0.008], [0.05, 0.015, 0.015]], Color(0.94, 0.9, 0.8), 2.0, 8, MeshKit.PLAIN)
			t.position = Vector3(x * 0.035, 0.4, -0.135)
			t.rotation.z = x * 1.0
		MeshKit.bake(back, 0.2, 0.01, true)
	elif id == "lunar_suit" or id == "wool_coat":
		plate.call(0.48, 0.02, c, CLOTH)
		var low := 0.24 if id == "wool_coat" else 0.1
		var hem := _on(h._body, out)
		_loft(h, hem, [[-low, 0.215, 0.165], [-low + 0.02, 0.22, 0.17], [0.02, 0.198, 0.15], [0.11, waist * 1.1 + 0.02, 0.124]], c, 2.3, 18, CLOTH)
		_loft(h, hem, [[-low - 0.004, 0.218, 0.168], [-low + 0.03, 0.224, 0.173]], c.lightened(0.35), 2.3, 18, CLOTH)
		for k in 4:
			h._box(n, Vector3(0.024, 0.024, 0.012), Vector3(0.0, 0.06 + k * 0.1, -0.132 - 0.022 * sin(k * 0.8)), Color(0.4, 0.8, 1.0) if id == "lunar_suit" else Color(0.85, 0.75, 0.5), id == "lunar_suit")
		MeshKit.bake(hem, 0.2, 0.01, true)
	else:         # a hide vest, laced up the front, with fur at the neck
		plate.call(0.47, 0.014, c, FUR)
		for k in 4:
			h._box(n, Vector3(0.07, 0.01, 0.01), Vector3(0, 0.1 + k * 0.08, -0.13 - 0.02 * sin(k * 0.9)), Color(0.85, 0.72, 0.48)).rotation.z = 0.5 if k % 2 else -0.5
		_loft(h, n, [[0.44, chest * 0.92, 0.112, 0.004], [0.47, chest * 0.88, 0.115, 0.006], [0.5, chest * 0.66, 0.1, 0.008]], c.lightened(0.25), 2.2, 16, FUR)
	MeshKit.bake(n, 0.2, 0.01, true)
	# Shoulders, and guards on the forearms.
	for side in 2:
		var sx := -1.0 if side == 0 else 1.0
		if id != "tusker_cloak":
			var s := _on(h._shoulders[side], out)
			if kind == METAL:
				for k in 3:
					var y := 0.05 - k * 0.045
					_loft(h, s, [[y - 0.05, 0.078 - k * 0.003, 0.09 - k * 0.003], [y - 0.02, 0.083 - k * 0.003, 0.095 - k * 0.003], [y + 0.02, 0.06, 0.072], [y + 0.03, 0.02, 0.03]] if k == 0 else
						[[y - 0.05, 0.075 - k * 0.003, 0.087 - k * 0.003], [y - 0.02, 0.079 - k * 0.003, 0.091 - k * 0.003], [y, 0.072, 0.083]], c.darkened(0.08 * k), 2.1, 14, METAL)
			else:
				_loft(h, s, [[-0.12, 0.07, 0.076], [-0.05, 0.078, 0.086], [0.01, 0.072, 0.082], [0.045, 0.05, 0.06], [0.065, 0.015, 0.02]], c, 2.1, 14, kind)
			MeshKit.bake(s, 0.2, 0.008, true)
		if kind == METAL:
			var e := _on(h._elbows[side], out)
			_loft(h, e, [[-0.225, 0.045, 0.05], [-0.215, 0.05, 0.055], [-0.12, 0.062, 0.067], [-0.11, 0.057, 0.062]], c, 2.2, 14, METAL)
			_loft(h, e, [[-0.03, 0.045, 0.028, 0.03], [0.0, 0.055, 0.035, 0.032], [0.03, 0.04, 0.026, 0.028]], dark, 2.1, 10, METAL)
			MeshKit.bake(e, 0.2, 0.006, true)


static func _legs(h: Humanoid, id: String, c: Color, kind: int, out: Array) -> void:
	var dark := c.darkened(0.35)
	for side in 2:
		var t := _on(h._hips[side], out)
		if kind == METAL:
			_loft(h, t, [[-0.35, 0.066, 0.05, -0.022], [-0.33, 0.072, 0.056, -0.024], [-0.16, 0.088, 0.075, -0.026], [-0.04, 0.09, 0.08, -0.028], [-0.02, 0.084, 0.074, -0.026]], c, 2.2, 14, METAL)
		else:
			_loft(h, t, [[-0.36, 0.065, 0.07], [-0.34, 0.07, 0.075], [-0.16, 0.086, 0.094], [-0.02, 0.094, 0.11, 0.006], [0.0, 0.09, 0.106, 0.006]], c, 2.15, 14, kind)
		MeshKit.bake(t, 0.2, 0.008, true)
		var k := _on(h._knees[side], out)
		if kind == METAL:
			_loft(h, k, [[-0.33, 0.06, 0.068, 0.0], [-0.32, 0.066, 0.075, 0.0], [-0.12, 0.073, 0.082, 0.008], [-0.06, 0.068, 0.076, 0.004]], c, 2.2, 14, METAL)
			_loft(h, k, [[-0.3, 0.008, 0.01, -0.072], [-0.18, 0.01, 0.012, -0.078], [-0.09, 0.007, 0.01, -0.07]], c.lightened(0.18), 2.0, 8, METAL)
			_loft(h, k, [[-0.05, 0.045, 0.024, -0.052], [0.0, 0.062, 0.034, -0.052], [0.045, 0.045, 0.024, -0.046]], dark, 2.2, 12, METAL)
		else:
			_loft(h, k, [[-0.24, 0.058, 0.066, 0.008], [-0.1, 0.066, 0.075, 0.01], [0.02, 0.062, 0.068]], c, 2.1, 14, kind)
			for q in 3:
				_loft(h, k, [[-0.21 + q * 0.07, 0.064, 0.072, 0.009], [-0.2 + q * 0.07, 0.068, 0.076, 0.009], [-0.19 + q * 0.07, 0.064, 0.072, 0.009]], Color(0.7, 0.58, 0.38) if kind == FUR else c.lightened(0.3), 2.1, 12, MeshKit.PLAIN)
		MeshKit.bake(k, 0.2, 0.008, true)
