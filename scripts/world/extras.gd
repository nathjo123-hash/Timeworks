class_name Extras
extends RefCounted
## Models of the things for getting about and showing off: waystones, the cauldron, the caravan post and the
## trophy shelf.

const TYPES := ["waystone", "cauldron", "caravan_post", "trophy_wall"]
const WOOD := Color(0.45, 0.3, 0.17)
const DARK := Color(0.3, 0.2, 0.12)
const ROCK := Color(0.5, 0.5, 0.53)
const GLOW := Color(0.45, 0.85, 1.0)


static func build(root: Node3D, s: Dictionary, age := 1) -> void:
	match s["type"]:
		"waystone":
			_waystone(root)
		"cauldron":
			_cauldron(root)
		"caravan_post":
			_post(root)
		"trophy_wall":
			_shelf(root, s.get("won", []))


static func _waystone(root: Node3D) -> void:
	for k in 5:
		var a := k * TAU / 5.0
		Parts.loft(root, [[0.0, 0.26, 0.2], [0.14, 0.23, 0.18], [0.2, 0.12, 0.1]], ROCK.darkened(0.08 * (k % 2)), false, 9, MeshKit.ROCK).position = Vector3(cos(a) * 0.62, 0, sin(a) * 0.62)
	Parts.loft(root, [[0.0, 0.42, 0.3], [0.8, 0.36, 0.26], [1.8, 0.3, 0.22], [2.25, 0.2, 0.16], [2.5, 0.05, 0.05]], ROCK, false, 12, MeshKit.ROCK, 2.8)
	for side in [1.0, -1.0]:
		for q in [[Vector3(0.05, 0.62, 0.04), Vector3(0, 1.35, 0), 0.0], [Vector3(0.05, 0.34, 0.04), Vector3(0.1, 1.55, 0), -0.75], [Vector3(0.05, 0.34, 0.04), Vector3(-0.1, 1.55, 0), 0.75], [Vector3(0.3, 0.05, 0.04), Vector3(0, 1.0, 0), 0.0]]:
			var m := Parts.box(root, q[0], q[1] + Vector3(0, 0, 0.29 * side), GLOW, true)
			m.rotation.z = q[2]
	var ring := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 0.72
	t.outer_radius = 0.78
	t.rings = 24
	t.ring_segments = 6
	ring.mesh = t
	ring.position.y = 0.06
	ring.material_override = Humanoid._material(GLOW, true)
	root.add_child(ring)


static func _cauldron(root: Node3D) -> void:
	for k in 7:
		var a := k * TAU / 7.0
		Parts.loft(root, [[0.0, 0.16, 0.14], [0.12, 0.15, 0.13], [0.18, 0.07, 0.06]], ROCK, false, 8, MeshKit.ROCK).position = Vector3(cos(a) * 0.52, 0, sin(a) * 0.52)
	for k in 3:
		var l := Parts.tube(root, 0.06, 0.8, Vector3(0, 0.09, 0), WOOD, "x")
		l.rotation.y = k * PI / 3.0
	Parts.loft(root, [[0.22, 0.2, 0.2], [0.35, 0.42, 0.42], [0.62, 0.52, 0.52], [0.88, 0.44, 0.44], [0.98, 0.5, 0.5], [1.02, 0.46, 0.46]], Color(0.17, 0.17, 0.19), false, 18, MeshKit.METAL)
	Parts.tube(root, 0.43, 0.04, Vector3(0, 1.0, 0), Color(0.35, 0.9, 0.55), "y", -1.0, MeshKit.PLAIN, true)
	for k in 5:
		var a := k * 1.9
		Parts.tube(root, 0.05 + 0.02 * (k % 2), 0.05, Vector3(cos(a) * 0.26, 1.03, sin(a) * 0.26), Color(0.7, 1.0, 0.8), "y", 0.02, MeshKit.PLAIN, true)
	for k in 3:
		var a := k * TAU / 3.0 + 0.5
		Parts.tube(root, 0.035, 0.42, Vector3(cos(a) * 0.38, 0.2, sin(a) * 0.38), Color(0.14, 0.14, 0.16))
	var spoon := Parts.tube(root, 0.03, 1.0, Vector3(0.22, 1.25, 0.05), WOOD)
	spoon.rotation = Vector3(0.2, 0, -0.5)


static func _post(root: Node3D) -> void:
	for x in [-1.6, 1.6]:
		for z in [-1.0, 1.0]:
			Parts.tube(root, 0.08, 2.3 if z < 0 else 2.0, Vector3(x, 1.1, z), WOOD)
	var roof := Parts.box(root, Vector3(3.7, 0.06, 2.5), Vector3(0, 2.25, 0), Color(0.68, 0.24, 0.18), false, MeshKit.CLOTH)
	roof.rotation.x = 0.13
	for k in 4:
		var stripe := Parts.box(root, Vector3(0.42, 0.065, 2.52), Vector3(-1.35 + k * 0.9, 2.255, 0), Color(0.93, 0.88, 0.76), false, MeshKit.CLOTH)
		stripe.rotation.x = 0.13
	Parts.box(root, Vector3(2.4, 0.1, 0.7), Vector3(-0.4, 0.95, -0.6), WOOD.lightened(0.1))
	for x in [-1.5, 0.7]:
		Parts.box(root, Vector3(0.1, 0.9, 0.6), Vector3(x, 0.45, -0.6), DARK)
	for q in [[Vector3(-1.1, 1.1, -0.6), Color(0.8, 0.6, 0.3)], [Vector3(-0.5, 1.08, -0.7), Color(0.4, 0.55, 0.7)], [Vector3(0.15, 1.1, -0.55), Color(0.7, 0.35, 0.3)]]:
		Parts.loft(root, [[-0.12, 0.17, 0.14], [0.05, 0.2, 0.17], [0.2, 0.1, 0.09], [0.26, 0.12, 0.1]], q[1], false, 10, MeshKit.CLOTH).position = q[0]
	for q in [Vector3(1.2, 0.3, -0.6), Vector3(1.25, 0.85, -0.65), Vector3(1.15, 0.3, 0.2)]:
		Parts.box(root, Vector3(0.6, 0.55, 0.55), q, WOOD.lightened(0.05))
		for y in [-0.18, 0.18]:
			Parts.box(root, Vector3(0.63, 0.06, 0.58), q + Vector3(0, y, 0), DARK)
	Parts.tube(root, 0.05, 2.9, Vector3(-1.75, 1.45, 1.05), DARK)
	Parts.box(root, Vector3(0.7, 0.42, 0.03), Vector3(-1.38, 2.6, 1.05), Color(0.95, 0.75, 0.3), false, MeshKit.CLOTH)


## A shelf with a cup, shield or star for each trophy won: they fill up from the bottom left.
static func _shelf(root: Node3D, won: Array) -> void:
	Parts.box(root, Vector3(1.86, 1.9, 0.06), Vector3(0, 0.97, -0.2), DARK)
	for x in [-0.93, 0.93]:
		Parts.box(root, Vector3(0.07, 1.96, 0.42), Vector3(x, 0.98, -0.02), WOOD)
	for r in 5:
		Parts.box(root, Vector3(1.8, 0.05, 0.4), Vector3(0, 0.08 + r * 0.46, -0.02), WOOD.lightened(0.06))
	for i in mini(won.size(), 24):
		var at := Vector3(-0.75 + (i % 6) * 0.3, 0.105 + float(i / 6) * 0.46, 0.02)
		var metal: Color = [Color(0.8, 0.52, 0.28), Color(0.82, 0.85, 0.9), Color(1.0, 0.8, 0.3)][int(won[i])]
		Parts.box(root, Vector3(0.14, 0.05, 0.14), at + Vector3(0, 0.025, 0), Color(0.2, 0.14, 0.1))
		if i % 3 == 2:
			Parts.loft(root, [[0.05, 0.02, 0.02], [0.1, 0.09, 0.03], [0.22, 0.11, 0.03], [0.32, 0.09, 0.03]], metal, false, 12, MeshKit.METAL).position = at
		else:
			Parts.loft(root, [[0.05, 0.045, 0.045], [0.08, 0.02, 0.02], [0.14, 0.02, 0.02], [0.18, 0.07, 0.07], [0.3, 0.1, 0.1], [0.31, 0.085, 0.085]], metal, false, 12, MeshKit.METAL).position = at
			for x in [-1.0, 1.0]:
				Parts.box(root, Vector3(0.025, 0.09, 0.025), at + Vector3(x * 0.115, 0.24, 0), metal)
