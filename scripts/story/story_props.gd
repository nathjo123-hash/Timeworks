class_name StoryProps
extends RefCounted
## The things the story leaves about: a page of Ada's journal under a stone, and five ruins of the people who
## first used the ancient power.

const PAPER := Color(0.95, 0.9, 0.76)
const OLD := Color(0.56, 0.54, 0.5)
const RUNE := Color(0.6, 0.45, 1.0)


static func page() -> Node3D:
	var root := Node3D.new()
	var n := Node3D.new()
	root.add_child(n)
	Parts.loft(n, [[0.0, 0.42, 0.34], [0.16, 0.38, 0.31], [0.24, 0.26, 0.2]], Color(0.5, 0.49, 0.47), false, 10, MeshKit.ROCK)
	var sheet := Parts.box(n, Vector3(0.36, 0.015, 0.46), Vector3(0.02, 0.27, 0.02), PAPER)
	sheet.rotation = Vector3(0.12, 0.4, 0.05)
	for k in 5:
		var l := Parts.box(n, Vector3(0.26 if k < 4 else 0.14, 0.004, 0.018), Vector3(0.02, 0.284, -0.12 + k * 0.07), Color(0.25, 0.2, 0.3))
		l.rotation = sheet.rotation
	Parts.loft(n, [[0.0, 0.07, 0.06], [0.06, 0.05, 0.045], [0.08, 0.02, 0.02]], Color(0.4, 0.39, 0.38), false, 8, MeshKit.ROCK).position = Vector3(-0.12, 0.28, -0.1)
	MeshKit.bake(n, 0.2, 0.02, false)
	_beam(root, Color(1.0, 0.86, 0.5), 5.0, 0.12)
	return root


## A soft standing light, so it can be found from a way off.
static func _beam(root: Node3D, c: Color, tall: float, wide: float) -> void:
	var m := MeshInstance3D.new()
	var cy := CylinderMesh.new()
	cy.top_radius = wide * 0.4
	cy.bottom_radius = wide
	cy.height = tall
	cy.radial_segments = 8
	cy.cap_top = false
	cy.cap_bottom = false
	m.mesh = cy
	m.position.y = tall * 0.5
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = Color(c, 0.22)
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(m)


static func _block(n: Node3D, size: Vector3, at: Vector3, tilt := Vector3.ZERO, shade := 0.0) -> void:
	var m := Parts.box(n, size, at, OLD.darkened(shade), false, MeshKit.ROCK)
	m.rotation = tilt


static func _rune(n: Node3D, at: Vector3, big := 1.0, turn := 0.0) -> void:
	for q in [[Vector3(0.34, 0.07, 0.05), Vector3(0, 0.25, 0)], [Vector3(0.07, 0.55, 0.05), Vector3.ZERO], [Vector3(0.24, 0.07, 0.05), Vector3(0, -0.22, 0)]]:
		var m := Parts.box(n, q[0] * big, at + (q[1] * big).rotated(Vector3.UP, turn), RUNE, true)
		m.rotation.y = turn


static func _solid(root: Node3D, size: Vector3, at: Vector3) -> void:
	var b := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = size
	c.shape = s
	b.position = at
	b.add_child(c)
	root.add_child(b)


static func ruin(i: int) -> Node3D:
	var root := Node3D.new()
	var n := Node3D.new()
	root.add_child(n)
	for k in 7:   # a broken floor
		var a := k * TAU / 7.0 + i
		_block(n, Vector3(1.5, 0.24, 1.3), Vector3(cos(a) * (1.7 + 0.5 * (k % 2)), 0.02, sin(a) * (1.7 + 0.5 * (k % 2))), Vector3(0.05 * sin(k * 2.0), a * 0.7, 0.05 * cos(k * 3.0)), 0.06 * (k % 3))
	match i:
		0:   # an arch
			for x in [-1.7, 1.7]:
				_block(n, Vector3(0.9, 3.4, 0.9), Vector3(x, 1.7, -0.6))
				_block(n, Vector3(1.1, 0.35, 1.1), Vector3(x, 3.5, -0.6), Vector3.ZERO, 0.1)
				_rune(n, Vector3(x, 1.9, -0.13))
				_solid(root, Vector3(0.9, 3.4, 0.9), Vector3(x, 1.7, -0.6))
			for k in 7:
				var a := PI * (k + 0.5) / 7.0
				_block(n, Vector3(0.95, 0.62, 0.85), Vector3(cos(a) * 1.75, 3.65 + sin(a) * 1.35, -0.6), Vector3(0, 0, a - PI * 0.5), 0.05 * (k % 2))
		1:   # a hall wall of niches
			for k in 5:
				_block(n, Vector3(0.5, 2.7 - 0.5 * absi(k - 1) * 0.5, 0.8), Vector3(-2.6 + k * 1.3, 1.25, -1.6), Vector3(0, 0, 0.02 * k), 0.04 * (k % 2))
			for q in [[0.25, 0.14], [1.2, 0.05], [2.2, 0.0]]:
				_block(n, Vector3(5.4 - q[0], 0.28, 0.7), Vector3(-0.2 - q[0] * 0.2, q[0], -1.65), Vector3.ZERO, q[1])
			for k in 4:
				for y in [0.75, 1.65]:
					if (k + int(y * 2)) % 4 != 3:
						Parts.loft(n, [[0.0, 0.1, 0.1], [0.16, 0.13, 0.11], [0.34, 0.02, 0.02]], Color(1.0, 0.55, 0.2)).position = Vector3(-1.95 + k * 1.3, y - 0.18, -1.5)
						n.get_child(n.get_child_count() - 1).material_override = Humanoid._material(Color(1.0, 0.55, 0.2), true)
			_solid(root, Vector3(5.6, 2.6, 0.9), Vector3(0, 1.3, -1.6))
		2:   # the wheel
			for k in 16:
				if k in [2, 3]:
					continue
				var a := k * TAU / 16.0
				_block(n, Vector3(1.05, 0.7, 0.6), Vector3(cos(a) * 2.1, 2.4 + sin(a) * 2.1, -0.9), Vector3(0, 0, a - PI * 0.5), 0.05 * (k % 3))
			for k in 4:
				_block(n, Vector3(0.32, 3.6, 0.34), Vector3(0, 2.4, -0.9), Vector3(0, 0, k * PI / 4.0 + 0.2), 0.12)
			_block(n, Vector3(1.0, 0.7, 0.6), Vector3(2.5, 0.35, 0.9), Vector3(0.3, 0.8, 0.2))
			_rune(n, Vector3(0, 2.4, -0.55), 1.3)
			_solid(root, Vector3(4.6, 4.6, 0.7), Vector3(0, 2.4, -0.9))
		3:   # tally walls and a crowned figure
			for x in [-2.3, 2.3]:
				_block(n, Vector3(0.5, 2.4, 3.2), Vector3(x, 1.2, -0.6), Vector3.ZERO, 0.04)
				_solid(root, Vector3(0.5, 2.4, 3.2), Vector3(x, 1.2, -0.6))
				for r in 4:
					for k in 10:
						Parts.box(n, Vector3(0.03, 0.3, 0.03), Vector3(x - signf(x) * 0.26, 0.6 + r * 0.45, -1.9 + k * 0.28), RUNE.darkened(0.2), true)
			_block(n, Vector3(1.5, 0.5, 1.2), Vector3(0, 0.25, -1.9), Vector3.ZERO, 0.1)
			var st := Parts.joint(n, Vector3(0, 0.5, -1.9))
			Parts.loft(st, [[0.0, 0.5, 0.4], [0.9, 0.36, 0.28], [1.5, 0.44, 0.28], [1.75, 0.16, 0.15], [1.85, 0.2, 0.2], [2.15, 0.21, 0.21], [2.3, 0.06, 0.06]], OLD, false, 12, MeshKit.ROCK)
			for k in 6:
				var a := k * TAU / 6.0
				Parts.box(st, Vector3(0.07, 0.24, 0.05), Vector3(cos(a) * 0.2, 2.3, sin(a) * 0.2), Color(0.85, 0.65, 0.3))
			Parts.tube(st, 0.04, 2.7, Vector3(0.6, 1.3, 0.15), OLD.darkened(0.2))
			_solid(root, Vector3(1.4, 2.8, 1.1), Vector3(0, 1.4, -1.9))
		4:   # a garden wall of handprints, and a bench
			_block(n, Vector3(4.4, 1.9, 0.45), Vector3(0, 0.95, -1.8))
			_solid(root, Vector3(4.4, 1.9, 0.45), Vector3(0, 0.95, -1.8))
			for k in 14:
				var hp := Vector3(-1.8 + (k % 7) * 0.6, 0.55 + float(k / 7) * 0.75, -1.56)
				var big := 0.75 if k < 7 else 1.1
				var c := Color(0.75, 0.3, 0.2) if k % 3 else Color(0.85, 0.7, 0.4)
				Parts.box(n, Vector3(0.15, 0.15, 0.02) * big, hp, c)
				for f in 4:
					Parts.box(n, Vector3(0.03, 0.14, 0.02) * big, hp + Vector3(-0.06 + f * 0.04, 0.14, 0) * big, c)
			_block(n, Vector3(2.0, 0.18, 0.6), Vector3(0, 0.5, 0.2))
			for x in [-0.8, 0.8]:
				_block(n, Vector3(0.25, 0.45, 0.5), Vector3(x, 0.22, 0.2), Vector3.ZERO, 0.1)
			for k in 12:
				var a := k * TAU / 12.0
				var f := Vector3(cos(a) * 2.7, 0.0, sin(a) * 2.2 + 0.4)
				Parts.tube(n, 0.015, 0.4, f + Vector3(0, 0.2, 0), Color(0.3, 0.55, 0.25))
				Parts.loft(n, [[0.0, 0.04, 0.04], [0.06, 0.1, 0.1], [0.1, 0.05, 0.05]], [Color(0.95, 0.5, 0.55), Color(0.95, 0.85, 0.4), Color(0.7, 0.6, 0.95)][k % 3]).position = f + Vector3(0, 0.4, 0)
	MeshKit.bake(n, 0.25, 0.06, false)
	_beam(root, RUNE, 9.0, 0.3)
	return root
