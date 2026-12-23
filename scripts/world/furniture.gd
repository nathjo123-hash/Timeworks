class_name Furniture
extends RefCounted
## The furniture models, built from simple parts. Fronts face +z. Parts marked "tint" take the paint
## colour; a part's "kind" tells MeshKit which material pattern it gets.

const WOOD := Color(0.5, 0.33, 0.18)
const DARK := Color(0.3, 0.18, 0.1)
const PALE := Color(0.72, 0.56, 0.36)
const CLAY := Color(0.72, 0.42, 0.28)
const FUR := Color(0.62, 0.5, 0.36)
const IRON := Color(0.25, 0.26, 0.29)
const STEEL := Color(0.66, 0.69, 0.74)
const BRASS := Color(0.82, 0.62, 0.28)
const CLOTH := Color(0.55, 0.2, 0.18)
const LEATHER := Color(0.42, 0.22, 0.13)
const STONE := Color(0.55, 0.55, 0.57)
const LEAF := Color(0.3, 0.52, 0.24)
const PAPER := Color(0.93, 0.89, 0.78)
const FLAME := Color(1.0, 0.62, 0.22)


static func _part(root: Node3D, mesh: Mesh, at: Vector3, c: Color, kind := MeshKit.PLAIN, turn := Vector3.ZERO, tint := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = Player._flat(c)
	mi.position = at
	mi.rotation = turn
	mi.set_meta("kind", kind)
	if tint:
		mi.set_meta("tint", true)
	root.add_child(mi)
	return mi


static func _box(root: Node3D, size: Vector3, at: Vector3, c: Color, kind := MeshKit.PLAIN, tint := false, turn := Vector3.ZERO) -> void:
	_part(root, Structures._box(size), at, c, kind, turn, tint)


static func _rod(root: Node3D, r: float, h: float, at: Vector3, c: Color, kind := MeshKit.PLAIN, tint := false, top := -1.0) -> void:
	var m := Structures._cylinder(r, h)
	m.radial_segments = 10
	if top >= 0.0:
		m.top_radius = top
	_part(root, m, at, c, kind, Vector3.ZERO, tint)


static func _ball(root: Node3D, r: float, at: Vector3, c: Color, tint := false, flat := 1.0) -> void:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0 * flat
	m.radial_segments = 8
	m.rings = 4
	_part(root, m, at, c, MeshKit.PLAIN, Vector3.ZERO, tint)


static func _lit(root: Node3D, size: Vector3, at: Vector3, c: Color, energy: float, turn := Vector3.ZERO) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = Structures._box(size)
	mi.material_override = Structures._glow(c, energy)
	mi.position = at
	mi.rotation = turn
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)


## A soft light that fades out with distance, so a full house stays cheap.
static func _light(root: Node3D, at: Vector3, c: Color, energy := 1.0, reach := 5.5) -> void:
	var l := OmniLight3D.new()
	l.light_color = c
	l.light_energy = energy
	l.omni_range = reach
	l.distance_fade_enabled = true
	l.distance_fade_begin = 20.0
	l.distance_fade_length = 6.0
	l.position = at
	root.add_child(l)


static func _solid(root: Node3D, size: Vector3) -> void:
	var body := StaticBody3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.position.y = size.y * 0.5
	body.add_child(cs)
	root.add_child(body)


static func _legs(root: Node3D, w: float, d: float, h: float, thick: float, c: Color) -> void:
	for x in [-1, 1]:
		for z in [-1, 1]:
			_box(root, Vector3(thick, h, thick), Vector3(x * (w * 0.5 - thick), h * 0.5, z * (d * 0.5 - thick)), c, MeshKit.WOOD)


static func _flame(root: Node3D, at: Vector3, tall := 0.35) -> void:
	var f := PixelFx.make("fire", tall)
	f.position = at
	root.add_child(f)


## A bed grows up with the age: skins on the floor, a timber frame, a four-poster, brass, a modern double, a pod.
static func bed(root: Node3D, age: int) -> void:
	var white := Color(0.94, 0.92, 0.88)
	if age <= 1:
		for k in 4:
			_part(root, Structures._cylinder(0.09, 1.1), Vector3(0, 0.08, -0.75 + k * 0.5), Color(0.42, 0.28, 0.17), MeshKit.WOOD, Vector3(0, 0, PI / 2.0))
		_box(root, Vector3(1.1, 0.1, 1.85), Vector3(0, 0.2, 0), Color(0.72, 0.62, 0.36), MeshKit.THATCH)
		_box(root, Vector3(1.16, 0.1, 1.3), Vector3(0.02, 0.28, 0.25), FUR, MeshKit.FUR, true, Vector3(0, 0.05, 0.02))
		_box(root, Vector3(0.7, 0.14, 0.32), Vector3(0, 0.31, -0.7), FUR.lightened(0.2), MeshKit.FUR)
		return
	if age >= 9:
		_box(root, Vector3(1.24, 0.28, 2.0), Vector3(0, 0.2, 0), Color(0.9, 0.92, 0.95), MeshKit.PLAIN, true)
		_lit(root, Vector3(1.28, 0.03, 2.04), Vector3(0, 0.1, 0), Color(0.4, 0.9, 1.0), 2.2)
		_box(root, Vector3(1.05, 0.14, 1.8), Vector3(0, 0.4, 0), Color(0.55, 0.62, 0.72), MeshKit.CLOTH, true)
		_box(root, Vector3(0.75, 0.12, 0.34), Vector3(0, 0.5, -0.66), white, MeshKit.CLOTH)
		var hood := MeshInstance3D.new()
		hood.name = "Hood"
		var dome := CylinderMesh.new()
		dome.top_radius = 0.64
		dome.bottom_radius = 0.64
		dome.height = 0.9
		dome.cap_top = false
		dome.cap_bottom = false
		hood.mesh = dome
		hood.rotation.x = PI / 2.0
		hood.scale = Vector3(1.0, 1.0, 1.15)
		hood.position = Vector3(0, 0.42, -0.6)
		hood.material_override = Structures._glass()
		root.add_child(hood)
		return
	var frame := WOOD if age <= 3 else (DARK if age <= 5 else (BRASS if age <= 7 else PALE))
	var cover: Color = [Color(0.6, 0.42, 0.3), Color(0.62, 0.18, 0.18), Color(0.36, 0.42, 0.55), Color(0.3, 0.45, 0.5)][0 if age <= 3 else (1 if age <= 5 else (2 if age <= 7 else 3))]
	_box(root, Vector3(1.2, 0.2, 2.0), Vector3(0, 0.24, 0), frame if frame != BRASS else DARK, MeshKit.WOOD)
	_legs(root, 1.18, 1.98, 0.2, 0.1, frame if frame != BRASS else DARK)
	_box(root, Vector3(1.12, 0.18, 1.9), Vector3(0, 0.42, 0), white, MeshKit.CLOTH)
	_box(root, Vector3(1.2, 0.14, 1.32), Vector3(0, 0.48, 0.3), cover, MeshKit.CLOTH, true)
	_box(root, Vector3(1.22, 0.08, 0.2), Vector3(0, 0.53, -0.3), cover.lightened(0.25), MeshKit.CLOTH, true)
	for x in ([-0.28, 0.28] if age >= 6 else [0.0]):
		_box(root, Vector3(0.5 if age >= 6 else 0.8, 0.14, 0.34), Vector3(x, 0.56, -0.72), white, MeshKit.CLOTH, false, Vector3(0.12, 0, 0))
	if age <= 3:
		_box(root, Vector3(1.2, 0.6, 0.08), Vector3(0, 0.55, -0.98), frame, MeshKit.WOOD)
	elif age <= 5:   # four posts and hangings
		for x in [-0.56, 0.56]:
			for z in [-0.95, 0.95]:
				_rod(root, 0.05, 2.0, Vector3(x, 1.0, z), frame)
				_ball(root, 0.07, Vector3(x, 2.05, z), BRASS)
			_box(root, Vector3(0.05, 1.5, 0.4), Vector3(x, 1.2, -0.72), cover, MeshKit.CLOTH, true)
		_box(root, Vector3(1.24, 0.12, 2.02), Vector3(0, 1.98, 0), cover, MeshKit.CLOTH, true)
		_box(root, Vector3(1.26, 0.2, 0.04), Vector3(0, 1.85, 1.0), cover.lightened(0.15), MeshKit.CLOTH, true)
		_box(root, Vector3(1.1, 0.8, 0.06), Vector3(0, 0.75, -0.97), frame, MeshKit.WOOD)
	elif age <= 7:   # brass rails
		for z in [-0.97, 0.97]:
			var tall := 1.15 if z < 0.0 else 0.8
			for x in [-0.56, 0.56]:
				_rod(root, 0.035, tall, Vector3(x, tall * 0.5, z), BRASS)
				_ball(root, 0.06, Vector3(x, tall + 0.03, z), BRASS)
			_box(root, Vector3(1.1, 0.04, 0.04), Vector3(0, tall - 0.08, z), BRASS)
			for k in 5:
				_rod(root, 0.014, tall - 0.45, Vector3(-0.36 + k * 0.18, 0.35 + (tall - 0.45) * 0.5, z), BRASS)
	else:
		_box(root, Vector3(1.3, 0.85, 0.12), Vector3(0, 0.6, -1.0), Color(0.4, 0.42, 0.46), MeshKit.CLOTH, true)
		for x in [-0.32, 0.0, 0.32]:
			_box(root, Vector3(0.02, 0.6, 0.02), Vector3(x, 0.7, -0.93), Color(0.3, 0.32, 0.35))


static func build(root: Node3D, id: String) -> void:
	match id:
		"curtains":
			_part(root, Structures._cylinder(0.025, 1.9), Vector3(0, 2.42, 0.1), BRASS, MeshKit.PLAIN, Vector3(0, 0, PI / 2.0))
			for x in [-0.98, 0.98]:
				_ball(root, 0.05, Vector3(x, 2.42, 0.1), BRASS)
			for side in [-1.0, 1.0]:
				for k in 4:   # folds
					_part(root, Structures._cylinder(0.062, 1.55), Vector3(side * (0.93 - k * 0.095), 1.62, 0.09 + 0.02 * (k % 2)), CLOTH.lightened(0.08 * (k % 2)), MeshKit.CLOTH, Vector3.ZERO, true)
				_box(root, Vector3(0.42, 0.06, 0.16), Vector3(side * 0.79, 1.35, 0.1), BRASS)
		"fur_rug":
			_box(root, Vector3(1.3, 0.05, 1.05), Vector3(0, 0.03, 0), FUR, MeshKit.PLAIN, true)
			_box(root, Vector3(1.05, 0.055, 0.75), Vector3(0, 0.035, 0), FUR.lightened(0.18), MeshKit.PLAIN, true)
			for x in [-1, 1]:
				for z in [-1, 1]:
					_box(root, Vector3(0.42, 0.045, 0.24), Vector3(x * 0.68, 0.027, z * 0.44), FUR, MeshKit.PLAIN, true, Vector3(0, -x * z * 0.6, 0))
			_box(root, Vector3(0.4, 0.06, 0.34), Vector3(0, 0.035, -0.66), FUR.darkened(0.12), MeshKit.PLAIN, true)
			_box(root, Vector3(0.1, 0.045, 0.45), Vector3(0, 0.027, 0.7), FUR.darkened(0.12), MeshKit.PLAIN, true)
		"log_stool":
			_rod(root, 0.27, 0.46, Vector3(0, 0.23, 0), Color(0.4, 0.27, 0.16), MeshKit.WOOD, true)
			_rod(root, 0.24, 0.03, Vector3(0, 0.47, 0), PALE, MeshKit.PLAIN)
			_solid(root, Vector3(0.5, 0.46, 0.5))
		"low_table":
			_box(root, Vector3(1.2, 0.1, 0.75), Vector3(0, 0.42, 0), WOOD, MeshKit.WOOD, true)
			for x in [-0.4, 0.4]:
				_rod(root, 0.14, 0.38, Vector3(x, 0.19, 0), Color(0.4, 0.27, 0.16), MeshKit.WOOD)
			_rod(root, 0.11, 0.07, Vector3(0.25, 0.5, 0.1), CLAY, MeshKit.PLAIN, false, 0.15)
			_solid(root, Vector3(1.2, 0.47, 0.75))
		"wall_torch":
			_box(root, Vector3(0.16, 0.3, 0.05), Vector3(0, 1.55, 0.03), DARK, MeshKit.WOOD)
			_part(root, Structures._cylinder(0.045, 0.55), Vector3(0, 1.68, 0.17), WOOD, MeshKit.PLAIN, Vector3(0.35, 0, 0), true)
			_rod(root, 0.08, 0.12, Vector3(0, 1.93, 0.26), Color(0.2, 0.15, 0.1))
			_flame(root, Vector3(0, 1.94, 0.27), 0.5)
			_light(root, Vector3(0, 2.0, 0.5), FLAME, 1.3, 6.5)
		"cave_painting":
			_box(root, Vector3(1.15, 0.85, 0.07), Vector3(0, 1.65, 0.035), Color(0.68, 0.6, 0.48), MeshKit.STONE, true)
			var ink := Color(0.45, 0.17, 0.1)   # a bull and two hunters
			_box(root, Vector3(0.42, 0.2, 0.02), Vector3(0.12, 1.72, 0.08), ink)
			_box(root, Vector3(0.14, 0.14, 0.02), Vector3(0.38, 1.82, 0.08), ink)
			_box(root, Vector3(0.03, 0.14, 0.02), Vector3(0.43, 1.94, 0.08), ink, MeshKit.PLAIN, false, Vector3(0, 0, -0.5))
			for x in [-0.04, 0.06, 0.2, 0.29]:
				_box(root, Vector3(0.035, 0.17, 0.02), Vector3(x, 1.56, 0.08), ink)
			for x in [-0.4, -0.24]:
				_box(root, Vector3(0.04, 0.2, 0.02), Vector3(x, 1.6, 0.08), Color(0.2, 0.14, 0.1))
				_box(root, Vector3(0.07, 0.07, 0.02), Vector3(x, 1.75, 0.08), Color(0.2, 0.14, 0.1))
				_box(root, Vector3(0.24, 0.02, 0.02), Vector3(x + 0.05, 1.65, 0.085), Color(0.2, 0.14, 0.1), MeshKit.PLAIN, false, Vector3(0, 0, 0.3))
		"house_plant":
			_rod(root, 0.15, 0.32, Vector3(0, 0.16, 0), CLAY, MeshKit.PLAIN, true, 0.21)
			_rod(root, 0.18, 0.02, Vector3(0, 0.32, 0), Color(0.25, 0.17, 0.1))
			for k in 7:
				var a := k * TAU / 7.0
				var lean := 0.35 + 0.25 * float(k % 3)
				_box(root, Vector3(0.12, 0.6, 0.025), Vector3(cos(a) * 0.14, 0.62 - lean * 0.1, sin(a) * 0.14), LEAF.lightened(0.08 * float(k % 3)), MeshKit.PLAIN, false,
					Vector3(sin(a) * lean, -a + PI / 2.0, -cos(a) * lean))
			_solid(root, Vector3(0.4, 0.6, 0.4))
		"clay_pots":
			for p in [[Vector3(-0.17, 0, -0.08), 0.2, 0.62, CLAY], [Vector3(0.2, 0, -0.1), 0.15, 0.4, CLAY.darkened(0.2)], [Vector3(0.05, 0, 0.2), 0.12, 0.26, CLAY.lightened(0.15)]]:
				var at: Vector3 = p[0]
				var r: float = p[1]
				var h: float = p[2]
				_rod(root, r * 0.65, h * 0.55, at + Vector3(0, h * 0.275, 0), p[3], MeshKit.PLAIN, true, r)
				_rod(root, r, h * 0.3, at + Vector3(0, h * 0.7, 0), p[3], MeshKit.PLAIN, true, r * 0.55)
				_rod(root, r * 0.62, h * 0.12, at + Vector3(0, h * 0.9, 0), PAPER.darkened(0.1), MeshKit.PLAIN, false, r * 0.7)
			_solid(root, Vector3(0.75, 0.6, 0.6))
		"dining_table":
			_box(root, Vector3(1.6, 0.08, 0.8), Vector3(0, 0.76, 0), WOOD, MeshKit.WOOD, true)
			_box(root, Vector3(1.4, 0.08, 0.62), Vector3(0, 0.69, 0), DARK, MeshKit.WOOD)
			_legs(root, 1.55, 0.76, 0.72, 0.09, DARK)
			_rod(root, 0.16, 0.05, Vector3(-0.4, 0.825, 0.05), CLAY, MeshKit.PLAIN, false, 0.2)
			for k in 3:
				_ball(root, 0.055, Vector3(-0.45 + k * 0.05, 0.87, 0.02 + 0.05 * (k % 2)), Color(0.75, 0.2, 0.15))
			_rod(root, 0.05, 0.12, Vector3(0.35, 0.86, -0.1), PALE)
			_solid(root, Vector3(1.6, 0.8, 0.8))
		"chair":
			_box(root, Vector3(0.5, 0.06, 0.5), Vector3(0, 0.45, 0), WOOD, MeshKit.WOOD, true)
			_box(root, Vector3(0.44, 0.05, 0.42), Vector3(0, 0.5, 0.02), FUR)
			_legs(root, 0.5, 0.5, 0.45, 0.06, DARK)
			for x in [-0.2, 0.2]:
				_box(root, Vector3(0.06, 0.55, 0.06), Vector3(x, 0.73, -0.21), DARK, MeshKit.WOOD)
			for y in [0.72, 0.92]:
				_box(root, Vector3(0.44, 0.11, 0.035), Vector3(0, y, -0.21), WOOD, MeshKit.PLAIN, true)
			_solid(root, Vector3(0.5, 0.5, 0.5))
		"oil_lamp":
			_box(root, Vector3(0.36, 0.06, 0.36), Vector3(0, 0.03, 0), DARK, MeshKit.PLAIN, true)
			_rod(root, 0.05, 0.72, Vector3(0, 0.4, 0), WOOD, MeshKit.PLAIN, true)
			_box(root, Vector3(0.3, 0.04, 0.3), Vector3(0, 0.77, 0), DARK, MeshKit.PLAIN, true)
			_rod(root, 0.07, 0.08, Vector3(0, 0.83, 0), CLAY, MeshKit.PLAIN, false, 0.13)
			_box(root, Vector3(0.08, 0.05, 0.12), Vector3(0, 0.86, 0.14), CLAY)
			_flame(root, Vector3(0, 0.88, 0.17), 0.22)
			_light(root, Vector3(0, 1.1, 0.2), FLAME, 0.9)
		"candle_stand":
			for k in 3:
				var a := k * TAU / 3.0
				_box(root, Vector3(0.05, 0.05, 0.3), Vector3(sin(a) * 0.13, 0.05, cos(a) * 0.13), IRON, MeshKit.PLAIN, true, Vector3(0, a, 0))
			_rod(root, 0.03, 1.15, Vector3(0, 0.6, 0), IRON, MeshKit.PLAIN, true)
			_box(root, Vector3(0.5, 0.04, 0.04), Vector3(0, 1.17, 0), IRON, MeshKit.PLAIN, true)
			for x in [-0.23, 0.0, 0.23]:
				_rod(root, 0.07, 0.03, Vector3(x, 1.2, 0), IRON, MeshKit.PLAIN, true)
				_rod(root, 0.035, 0.18, Vector3(x, 1.3, 0), PAPER)
				_lit(root, Vector3(0.03, 0.07, 0.03), Vector3(x, 1.43, 0), FLAME, 3.0)
			_light(root, Vector3(0, 1.6, 0.1), FLAME, 1.1)
		"shelf":
			for x in [-0.45, 0.45]:
				_box(root, Vector3(0.05, 0.22, 0.22), Vector3(x, 1.4, 0.11), IRON)
			_box(root, Vector3(1.2, 0.06, 0.28), Vector3(0, 1.54, 0.14), WOOD, MeshKit.WOOD, true)
			_rod(root, 0.08, 0.2, Vector3(-0.4, 1.67, 0.14), CLAY, MeshKit.PLAIN, false, 0.05)
			_box(root, Vector3(0.24, 0.13, 0.17), Vector3(0.0, 1.635, 0.14), PALE, MeshKit.PLAIN)
			for k in 3:
				_box(root, Vector3(0.05, 0.2 + 0.03 * k, 0.15), Vector3(0.28 + k * 0.07, 1.67 + 0.015 * k, 0.13), [CLOTH, LEAF, BRASS][k])
		"tapestry":
			_part(root, Structures._cylinder(0.03, 1.5), Vector3(0, 2.45, 0.06), BRASS, MeshKit.PLAIN, Vector3(0, 0, PI / 2.0))
			_box(root, Vector3(1.3, 1.7, 0.04), Vector3(0, 1.58, 0.05), CLOTH, MeshKit.PLAIN, true)
			_box(root, Vector3(1.14, 1.5, 0.045), Vector3(0, 1.6, 0.052), CLOTH.lightened(0.12), MeshKit.PLAIN, true)
			for k in 3:   # a golden tower and stars
				_box(root, Vector3(0.52 - k * 0.12, 0.26, 0.05), Vector3(0, 1.2 + k * 0.26, 0.055), BRASS)
			for p in [Vector2(-0.38, 2.1), Vector2(0.38, 2.1), Vector2(0, 2.18)]:
				_box(root, Vector3(0.1, 0.1, 0.05), Vector3(p.x, p.y, 0.055), BRASS, MeshKit.PLAIN, false, Vector3(0, 0, PI / 4.0))
			for k in 7:
				_box(root, Vector3(0.05, 0.12, 0.03), Vector3(-0.55 + k * 0.183, 0.68, 0.05), BRASS)
		"fireplace":
			_box(root, Vector3(1.8, 0.14, 0.78), Vector3(0, 0.07, 0), STONE, MeshKit.STONE, true)
			for x in [-0.68, 0.68]:
				_box(root, Vector3(0.44, 1.05, 0.66), Vector3(x, 0.65, -0.05), STONE, MeshKit.BRICK, true)
			_box(root, Vector3(1.8, 0.24, 0.66), Vector3(0, 1.26, -0.05), STONE, MeshKit.BRICK, true)
			_box(root, Vector3(0.95, 1.05, 0.1), Vector3(0, 0.65, -0.33), Color(0.1, 0.09, 0.09))
			_box(root, Vector3(1.9, 0.09, 0.78), Vector3(0, 1.43, -0.02), WOOD, MeshKit.WOOD)
			_box(root, Vector3(1.05, 1.6, 0.5), Vector3(0, 2.25, -0.13), STONE, MeshKit.BRICK, true)
			for k in 3:
				_part(root, Structures._cylinder(0.07, 0.62), Vector3(-0.08 + k * 0.08, 0.2 + 0.08 * (k % 2), 0.02), Color(0.32, 0.2, 0.12), MeshKit.PLAIN, Vector3(0, 0.3 * k, PI / 2.0))
			_rod(root, 0.06, 0.16, Vector3(-0.6, 1.55, 0.0), BRASS)
			_rod(root, 0.09, 0.18, Vector3(0.55, 1.56, 0.0), CLAY, MeshKit.PLAIN, false, 0.05)
			_flame(root, Vector3(0, 0.24, 0.02), 0.85)
			_light(root, Vector3(0, 0.7, 0.75), FLAME, 1.8, 7.0)
			_solid(root, Vector3(1.8, 3.0, 0.7))
		"wardrobe":
			_box(root, Vector3(1.4, 1.9, 0.62), Vector3(0, 1.02, 0), WOOD, MeshKit.WOOD, true)
			_box(root, Vector3(1.5, 0.12, 0.7), Vector3(0, 2.0, 0), DARK, MeshKit.WOOD)
			_box(root, Vector3(1.46, 0.12, 0.66), Vector3(0, 0.08, 0), DARK, MeshKit.WOOD)
			for x in [-0.34, 0.34]:
				_box(root, Vector3(0.58, 1.6, 0.04), Vector3(x, 1.04, 0.32), WOOD.lightened(0.1), MeshKit.WOOD, true)
				_ball(root, 0.035, Vector3(x * 0.25, 1.05, 0.36), BRASS)
			_solid(root, Vector3(1.4, 2.0, 0.65))
		"bookcase":
			_box(root, Vector3(1.6, 2.1, 0.06), Vector3(0, 1.05, -0.2), DARK, MeshKit.WOOD, true)
			for x in [-0.77, 0.77]:
				_box(root, Vector3(0.07, 2.1, 0.45), Vector3(x, 1.05, 0), WOOD, MeshKit.WOOD, true)
			for y in [0.05, 0.55, 1.05, 1.55, 2.08]:
				_box(root, Vector3(1.55, 0.06, 0.45), Vector3(0, y, 0), WOOD, MeshKit.WOOD, true)
			var bind := [CLOTH, Color(0.2, 0.32, 0.5), LEAF.darkened(0.2), BRASS, Color(0.35, 0.2, 0.4), PAPER, LEATHER]
			for row in 4:
				var x := -0.68
				var k := row
				while x < 0.62:
					var w := 0.07 + 0.025 * float((k * 5) % 3)
					var h := 0.3 + 0.04 * float((k * 7) % 4)
					_box(root, Vector3(w, h, 0.28), Vector3(x + w * 0.5, 0.09 + row * 0.5 + h * 0.5, 0.0), bind[(k * 3 + row) % bind.size()])
					x += w + (0.012 if k % 6 != 5 else 0.16)
					k += 1
			_solid(root, Vector3(1.6, 2.1, 0.45))
		"grand_clock":
			_box(root, Vector3(0.56, 0.35, 0.42), Vector3(0, 0.175, 0), DARK, MeshKit.WOOD, true)
			_box(root, Vector3(0.42, 1.1, 0.34), Vector3(0, 0.9, 0), WOOD, MeshKit.WOOD, true)
			_box(root, Vector3(0.54, 0.55, 0.42), Vector3(0, 1.7, 0), DARK, MeshKit.WOOD, true)
			_box(root, Vector3(0.62, 0.08, 0.48), Vector3(0, 2.0, 0), DARK, MeshKit.WOOD, true)
			_box(root, Vector3(0.24, 0.8, 0.03), Vector3(0, 0.9, 0.175), Color(0.12, 0.09, 0.07))
			_box(root, Vector3(0.03, 0.55, 0.03), Vector3(0, 0.98, 0.195), BRASS)
			_part(root, Structures._cylinder(0.08, 0.03), Vector3(0, 0.68, 0.2), BRASS, MeshKit.PLAIN, Vector3(PI / 2.0, 0, 0))
			_part(root, Structures._cylinder(0.2, 0.03), Vector3(0, 1.72, 0.215), PAPER, MeshKit.PLAIN, Vector3(PI / 2.0, 0, 0))
			_box(root, Vector3(0.02, 0.14, 0.02), Vector3(0, 1.78, 0.235), IRON)
			_box(root, Vector3(0.1, 0.02, 0.02), Vector3(0.045, 1.72, 0.235), IRON)
			_solid(root, Vector3(0.55, 2.0, 0.42))
		"framed_picture":
			_box(root, Vector3(1.2, 0.9, 0.05), Vector3(0, 1.7, 0.025), BRASS, MeshKit.PLAIN, true)
			_box(root, Vector3(1.02, 0.72, 0.05), Vector3(0, 1.7, 0.035), Color(0.55, 0.74, 0.86))
			_box(root, Vector3(1.02, 0.26, 0.052), Vector3(0, 1.47, 0.036), Color(0.36, 0.52, 0.28))
			for p in [[-0.28, 0.3], [0.1, 0.42], [0.36, 0.26]]:   # hills, a sun and a cottage
				_box(root, Vector3(p[1], p[1], 0.05), Vector3(p[0], 1.6, 0.036), Color(0.42, 0.5, 0.56), MeshKit.PLAIN, false, Vector3(0, 0, PI / 4.0))
			_box(root, Vector3(1.02, 0.2, 0.056), Vector3(0, 1.44, 0.037), Color(0.42, 0.58, 0.3))
			_box(root, Vector3(0.1, 0.1, 0.056), Vector3(-0.35, 1.94, 0.037), Color(0.98, 0.85, 0.4))
			_box(root, Vector3(0.13, 0.1, 0.058), Vector3(0.25, 1.5, 0.038), Color(0.8, 0.72, 0.58))
		"armchair":
			_box(root, Vector3(0.7, 0.26, 0.62), Vector3(0, 0.32, 0.04), LEATHER, MeshKit.PLAIN, true)
			_box(root, Vector3(0.66, 0.14, 0.58), Vector3(0, 0.5, 0.06), LEATHER.lightened(0.1), MeshKit.PLAIN, true)
			_box(root, Vector3(0.98, 0.8, 0.2), Vector3(0, 0.66, -0.3), LEATHER, MeshKit.PLAIN, true, Vector3(-0.12, 0, 0))
			for x in [-0.45, 0.45]:
				_box(root, Vector3(0.2, 0.5, 0.7), Vector3(x, 0.42, 0.02), LEATHER, MeshKit.PLAIN, true)
				_part(root, Structures._cylinder(0.11, 0.7), Vector3(x, 0.68, 0.02), LEATHER.lightened(0.06), MeshKit.PLAIN, Vector3(PI / 2.0, 0, 0), true)
			for p in [Vector2(-0.2, 0.75), Vector2(0.2, 0.75), Vector2(0, 0.9)]:
				_ball(root, 0.025, Vector3(p.x, p.y, -0.2), BRASS)
			_legs(root, 0.95, 0.7, 0.18, 0.07, DARK)
			_solid(root, Vector3(1.05, 0.62, 0.75))
		"gas_lamp":
			_box(root, Vector3(0.12, 0.22, 0.04), Vector3(0, 1.7, 0.02), BRASS, MeshKit.PLAIN, true)
			_box(root, Vector3(0.035, 0.035, 0.2), Vector3(0, 1.72, 0.13), BRASS, MeshKit.PLAIN, true)
			_rod(root, 0.05, 0.06, Vector3(0, 1.78, 0.22), BRASS, MeshKit.PLAIN, true, 0.09)
			_lit(root, Vector3(0.13, 0.2, 0.13), Vector3(0, 1.91, 0.22), Color(1.0, 0.88, 0.6), 2.0)
			_rod(root, 0.1, 0.07, Vector3(0, 2.05, 0.22), BRASS, MeshKit.PLAIN, true, 0.02)
			_light(root, Vector3(0, 1.95, 0.5), Color(1.0, 0.85, 0.6), 1.3, 6.5)
		"floor_lamp":
			_rod(root, 0.19, 0.05, Vector3(0, 0.025, 0), IRON)
			_rod(root, 0.025, 1.4, Vector3(0, 0.72, 0), IRON)
			_lit(root, Vector3(0.12, 0.14, 0.12), Vector3(0, 1.5, 0), Color(1.0, 0.92, 0.75), 2.4)
			var shade := Structures._cylinder(0.29, 0.34)
			shade.top_radius = 0.17
			shade.radial_segments = 14
			shade.cap_top = false
			shade.cap_bottom = false
			_part(root, shade, Vector3(0, 1.58, 0), PAPER, MeshKit.PLAIN, Vector3.ZERO, true)
			_light(root, Vector3(0, 1.75, 0), Color(1.0, 0.9, 0.7), 1.5, 7.0)
			_solid(root, Vector3(0.3, 1.6, 0.3))
		"radio":
			_box(root, Vector3(0.85, 0.06, 0.44), Vector3(0, 0.5, 0), DARK, MeshKit.WOOD)
			_legs(root, 0.82, 0.42, 0.48, 0.06, DARK)
			_box(root, Vector3(0.74, 0.46, 0.34), Vector3(0, 0.76, 0), WOOD, MeshKit.WOOD, true)
			_part(root, Structures._cylinder(0.17, 0.74), Vector3(0, 0.95, 0), WOOD, MeshKit.PLAIN, Vector3(0, 0, PI / 2.0), true)
			for k in 5:
				_box(root, Vector3(0.025, 0.28, 0.02), Vector3(-0.28 + k * 0.07, 0.76, 0.18), BRASS)
			_lit(root, Vector3(0.24, 0.1, 0.02), Vector3(0.2, 0.86, 0.175), Color(1.0, 0.75, 0.35), 1.6)
			for x in [0.12, 0.28]:
				_ball(root, 0.04, Vector3(x, 0.64, 0.19), BRASS)
			_solid(root, Vector3(0.8, 1.05, 0.42))
		"sofa":
			_box(root, Vector3(1.78, 0.28, 0.72), Vector3(0, 0.26, 0.02), Color(0.32, 0.42, 0.5), MeshKit.PLAIN, true)
			_box(root, Vector3(1.78, 0.62, 0.2), Vector3(0, 0.58, -0.28), Color(0.32, 0.42, 0.5), MeshKit.PLAIN, true)
			for x in [-0.36, 0.36]:
				_box(root, Vector3(0.69, 0.16, 0.56), Vector3(x, 0.46, 0.08), Color(0.38, 0.48, 0.56), MeshKit.PLAIN, true)
				_box(root, Vector3(0.67, 0.4, 0.14), Vector3(x, 0.7, -0.14), Color(0.38, 0.48, 0.56), MeshKit.PLAIN, true, Vector3(-0.15, 0, 0))
			for x in [-0.81, 0.81]:
				_box(root, Vector3(0.17, 0.52, 0.76), Vector3(x, 0.36, 0.0), Color(0.29, 0.38, 0.46), MeshKit.PLAIN, true)
			_box(root, Vector3(0.32, 0.3, 0.1), Vector3(-0.5, 0.68, 0.0), Color(0.95, 0.7, 0.3), MeshKit.PLAIN, false, Vector3(-0.3, 0, 0.25))
			_legs(root, 1.7, 0.7, 0.13, 0.06, DARK)
			_solid(root, Vector3(1.8, 0.6, 0.8))
		"tv":
			_box(root, Vector3(1.55, 0.42, 0.44), Vector3(0, 0.25, 0), PALE, MeshKit.WOOD, true)
			for x in [-0.38, 0.38]:
				_box(root, Vector3(0.68, 0.32, 0.02), Vector3(x, 0.25, 0.225), PALE.lightened(0.12), MeshKit.PLAIN, true)
			_box(root, Vector3(0.4, 0.04, 0.24), Vector3(0, 0.48, 0), IRON)
			_box(root, Vector3(0.1, 0.12, 0.06), Vector3(0, 0.54, 0), IRON)
			_box(root, Vector3(1.4, 0.82, 0.06), Vector3(0, 1.0, 0), Color(0.07, 0.07, 0.08))
			_lit(root, Vector3(1.32, 0.42, 0.01), Vector3(0, 1.18, 0.035), Color(0.35, 0.62, 0.95), 1.1)
			_lit(root, Vector3(1.32, 0.34, 0.01), Vector3(0, 0.8, 0.035), Color(0.3, 0.68, 0.36), 1.0)
			_lit(root, Vector3(0.2, 0.2, 0.01), Vector3(0.42, 1.24, 0.042), Color(1.0, 0.9, 0.5), 1.4)
			_lit(root, Vector3(0.26, 0.3, 0.01), Vector3(-0.3, 0.98, 0.042), Color(0.85, 0.35, 0.25), 1.1)
			_light(root, Vector3(0, 1.0, 0.8), Color(0.55, 0.75, 1.0), 0.8, 4.5)
			_solid(root, Vector3(1.55, 1.4, 0.44))
		"fridge":
			_box(root, Vector3(0.76, 1.8, 0.7), Vector3(0, 0.93, -0.02), Color(0.9, 0.91, 0.92), MeshKit.PLAIN, true)
			_box(root, Vector3(0.72, 0.52, 0.05), Vector3(0, 1.53, 0.34), Color(0.95, 0.96, 0.97), MeshKit.PLAIN, true)
			_box(root, Vector3(0.72, 1.14, 0.05), Vector3(0, 0.67, 0.34), Color(0.95, 0.96, 0.97), MeshKit.PLAIN, true)
			for p in [[1.45, 0.22], [1.0, 0.35]]:
				_box(root, Vector3(0.035, p[1], 0.05), Vector3(-0.28, p[0], 0.385), STEEL)
			_box(root, Vector3(0.12, 0.15, 0.01), Vector3(0.12, 1.0, 0.37), Color(1.0, 0.85, 0.4))
			_box(root, Vector3(0.05, 0.05, 0.015), Vector3(0.12, 1.07, 0.375), CLOTH)
			_solid(root, Vector3(0.76, 1.85, 0.72))
		"neon_sign":
			_box(root, Vector3(1.35, 0.7, 0.05), Vector3(0, 1.75, 0.025), Color(0.09, 0.08, 0.11))
			var pink := Color(1.0, 0.25, 0.6)
			var blue := Color(0.25, 0.85, 1.0)
			for side in [[Vector3(1.24, 0.03, 0.03), 0.31], [Vector3(1.24, 0.03, 0.03), -0.31]]:
				_lit(root, side[0], Vector3(0, 1.75 + side[1], 0.07), blue, 3.0)
			for x in [-0.62, 0.62]:
				_lit(root, Vector3(0.03, 0.62, 0.03), Vector3(x, 1.75, 0.07), blue, 3.0)
			# A lightning bolt between two gears of light.
			_lit(root, Vector3(0.04, 0.28, 0.03), Vector3(0.05, 1.86, 0.07), Color(1.0, 0.9, 0.35), 3.4, Vector3(0, 0, -0.5))
			_lit(root, Vector3(0.2, 0.04, 0.03), Vector3(0.0, 1.75, 0.07), Color(1.0, 0.9, 0.35), 3.4)
			_lit(root, Vector3(0.04, 0.28, 0.03), Vector3(-0.05, 1.64, 0.07), Color(1.0, 0.9, 0.35), 3.4, Vector3(0, 0, -0.5))
			for x in [-0.36, 0.36]:
				for k in 6:
					var a := k * TAU / 6.0
					_lit(root, Vector3(0.12, 0.03, 0.03), Vector3(x + cos(a) * 0.13, 1.75 + sin(a) * 0.13, 0.07), pink, 3.2, Vector3(0, 0, a + PI / 2.0))
			_light(root, Vector3(0, 1.75, 0.6), Color(0.95, 0.4, 0.85), 1.4, 6.0)
		"arcade":
			_box(root, Vector3(0.74, 0.85, 0.7), Vector3(0, 0.425, 0), Color(0.18, 0.2, 0.42), MeshKit.PLAIN, true)
			_box(root, Vector3(0.74, 1.0, 0.42), Vector3(0, 1.35, -0.14), Color(0.18, 0.2, 0.42), MeshKit.PLAIN, true)
			_box(root, Vector3(0.7, 0.05, 0.3), Vector3(0, 0.88, 0.2), Color(0.1, 0.1, 0.12), MeshKit.PLAIN, false, Vector3(0.18, 0, 0))
			_box(root, Vector3(0.62, 0.5, 0.03), Vector3(0, 1.32, 0.08), Color(0.05, 0.05, 0.07))
			_lit(root, Vector3(0.52, 0.4, 0.01), Vector3(0, 1.32, 0.1), Color(0.08, 0.12, 0.3), 1.0)
			for k in 8:   # little invaders on the screen
				_lit(root, Vector3(0.05, 0.045, 0.01), Vector3(-0.18 + 0.12 * (k % 4), 1.44 - 0.1 * (k / 4), 0.108), Color(0.4, 1.0, 0.5) if k < 4 else Color(1.0, 0.45, 0.7), 2.6)
			_lit(root, Vector3(0.07, 0.035, 0.01), Vector3(0.02, 1.17, 0.108), Color(0.4, 0.9, 1.0), 2.6)
			_lit(root, Vector3(0.66, 0.16, 0.02), Vector3(0, 1.75, 0.08), Color(1.0, 0.7, 0.25), 1.8)
			_rod(root, 0.015, 0.1, Vector3(-0.2, 0.96, 0.2), STEEL)
			_ball(root, 0.035, Vector3(-0.2, 1.02, 0.2), Color(0.9, 0.2, 0.2))
			for x in [0.05, 0.16, 0.27]:
				_rod(root, 0.028, 0.03, Vector3(x, 0.92, 0.2), [Color(0.95, 0.8, 0.2), Color(0.3, 0.8, 0.4), Color(0.3, 0.6, 0.95)][int(x * 9.0)])
			_light(root, Vector3(0, 1.4, 0.7), Color(0.6, 0.6, 1.0), 0.8, 4.0)
			_solid(root, Vector3(0.74, 1.85, 0.7))
		"hologram":
			_rod(root, 0.4, 0.16, Vector3(0, 0.08, 0), IRON, MeshKit.PLAIN, true, 0.34)
			_rod(root, 0.24, 0.5, Vector3(0, 0.4, 0), STEEL, MeshKit.PLAIN, true, 0.3)
			_lit(root, Vector3(0.36, 0.03, 0.36), Vector3(0, 0.66, 0), Color(0.4, 0.95, 1.0), 2.4)
			var globe := MeshInstance3D.new()
			globe.name = "Globe"
			var sm := SphereMesh.new()
			sm.radius = 0.4
			sm.height = 0.8
			sm.radial_segments = 16
			sm.rings = 8
			globe.mesh = sm
			var g := StandardMaterial3D.new()
			g.albedo_color = Color(0.3, 0.85, 1.0, 0.3)
			g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			g.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			globe.material_override = g
			globe.position.y = 1.25
			globe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(globe)
			for p in [[Vector3(0.25, 0.2, 0.22), 0.13], [Vector3(-0.2, 0.05, 0.3), 0.16], [Vector3(0.05, -0.22, 0.27), 0.12], [Vector3(-0.28, -0.1, -0.2), 0.17], [Vector3(0.22, 0.02, -0.28), 0.15], [Vector3(-0.05, 0.33, -0.1), 0.12]]:
				_lit(root, Vector3.ONE * float(p[1]), Vector3(0, 1.25, 0) + p[0], Color(0.45, 1.0, 0.75), 1.4, Vector3(0.5, 0.6, 0.2))
			_light(root, Vector3(0, 1.4, 0), Color(0.45, 0.9, 1.0), 1.2, 6.0)
			_solid(root, Vector3(0.7, 0.7, 0.7))


## Paints the parts that take colour, keeping their light and dark. Pieces without marked parts are
## painted by their main colour: the one with the most volume.
static func paint(root: Node3D, index: int) -> void:
	if index <= 0 or index >= BuildPieces.PAINTS.size():
		return
	var to: Color = BuildPieces.PAINTS[index][1]
	var parts := root.get_children().filter(func(n: Node) -> bool:
		return n is MeshInstance3D and n.material_override is StandardMaterial3D and not n.material_override.emission_enabled \
			and n.material_override.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED)
	if parts.is_empty():
		return
	var marked := parts.filter(func(n: Node) -> bool: return n.has_meta("tint"))
	var main := Color.WHITE
	var most := -1.0
	for n: MeshInstance3D in (marked if not marked.is_empty() else parts):
		var v := n.mesh.get_aabb().get_volume() if n.mesh != null else 1.0
		if v > most:
			most = v
			main = n.material_override.albedo_color
	for n: MeshInstance3D in parts:
		var c: Color = n.material_override.albedo_color
		if marked.is_empty():
			if absf(c.h - main.h) > 0.06 and c.s > 0.08 or absf(c.s - main.s) > 0.25:
				continue
			n.set_meta("kind", MeshKit.kind_of(main))
		elif not n.has_meta("tint"):
			continue
		var k := clampf(c.v / maxf(main.v, 0.05), 0.5, 1.5)
		n.material_override = Player._flat(Color(minf(to.r * k, 1.0), minf(to.g * k, 1.0), minf(to.b * k, 1.0)))
