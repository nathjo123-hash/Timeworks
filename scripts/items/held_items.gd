class_name HeldItems
extends RefCounted
## Small models of tools and weapons for a hand to hold. The grip is at the origin and the
## working end points along -z (straight ahead when the arm hangs down).

const WOOD := Color(0.5, 0.33, 0.18)
const BINDING := Color(0.62, 0.55, 0.38)
const FLINT := Color(0.28, 0.3, 0.35)
const STONE := Color(0.58, 0.58, 0.6)
const NET := Color(0.8, 0.74, 0.55)
const BRONZE := Color(0.82, 0.6, 0.28)
const IRON := Color(0.62, 0.65, 0.72)
const STEEL := Color(0.8, 0.84, 0.9)

## Tools only villagers use: never in your bag.
const JOB_ONLY := ["hoe", "fishing_rod", "mallet", "ladle"]
## Items that have a model. Anything else shows nothing in the hand.
const KINDS := {
	"flint_axe": "axe", "stone_axe": "axe",
	"flint_pick": "pick", "stone_pick": "pick",
	"fishing_spear": "spear", "flint_spear": "spear",
	"fishing_net": "net", "digging_stick": "stick",
	"wooden_club": "club", "stone_club": "stone_club",
	"bronze_axe": "axe", "bronze_pick": "pick", "bronze_sword": "sword",
	"iron_axe": "axe", "iron_pick": "pick", "iron_sword": "sword",
	"steel_axe": "axe", "steel_pick": "pick", "steel_sword": "sword",
	"bow": "bow", "musket": "musket", "rifle": "rifle", "repeater": "repeater", "assault_rifle": "assault",
	"bull_hammer": "hammer", "dragon_blade": "blade", "steam_fist": "fist", "storm_spear": "storm", "plasma_rifle": "plasma",
	"hoe": "hoe", "fishing_rod": "rod", "mallet": "mallet", "ladle": "ladle",
}
const GUN_METAL := Color(0.22, 0.23, 0.26)
const BRASS := Color(0.85, 0.66, 0.3)


static func has_model(id: String) -> bool:
	return KINDS.has(id)


static func build(id: String) -> Node3D:
	var root := Node3D.new()
	root.name = "Held"
	var head: Color = FLINT if id.begins_with("flint") else (BRONZE if id.begins_with("bronze") else (IRON if id.begins_with("iron") else (STEEL if id.begins_with("steel") else STONE)))
	match KINDS.get(id, ""):
		"axe":
			_haft(root, 0.12, -0.56, 0.019)
			var wedge := MeshKit.add_loft(root, [[-0.205, 0.004, 0.105, -0.005], [-0.19, 0.009, 0.1, -0.004], [-0.13, 0.017, 0.062], [-0.06, 0.023, 0.042], [0.02, 0.025, 0.036], [0.05, 0.021, 0.032]], head, Vector3(0, 0, -0.5), false, 3.0, 10)
			wedge.set_meta("kind", MeshKit.PLAIN)
			_wrap(root, -0.5, 0.027, 0.045)
			_wrap(root, 0.0, 0.0225, 0.1)
		"pick":
			_haft(root, 0.12, -0.56, 0.02)
			Parts.sweep(root, Parts.curve([Vector3(0, 0.25, -0.41), Vector3(0, 0.14, -0.485), Vector3(0, 0, -0.51), Vector3(0, -0.14, -0.485), Vector3(0, -0.25, -0.41)]), Vector3(1, 0, 0), [Vector2(0.004, 0.004), Vector2(0.014, 0.012), Vector2(0.021, 0.017), Vector2(0.028, 0.021), Vector2(0.032, 0.024), Vector2(0.028, 0.021), Vector2(0.021, 0.017), Vector2(0.016, 0.013), Vector2(0.014, 0.005)], head, 8, 3.0)
			_wrap(root, -0.505, 0.034, 0.05)
			_wrap(root, 0.0, 0.0235, 0.1)
		"spear":
			_haft(root, 0.3, -1.2, 0.016)
			MeshKit.add_loft(root, [[-1.42, 0.002, 0.002], [-1.36, 0.008, 0.028], [-1.26, 0.013, 0.045], [-1.2, 0.013, 0.034], [-1.14, 0.014, 0.014]], head, Vector3.ZERO, true, 1.5, 8)
			_wrap(root, -1.15, 0.02, 0.08)
			_wrap(root, 0.0, 0.02, 0.16)
		"net":
			_box(root, Vector3(0.04, 0.04, 1.0), Vector3(0, 0, -0.35), WOOD)
			_box(root, Vector3(0.36, 0.03, 0.36), Vector3(0, -0.06, -0.95), NET)
			_box(root, Vector3(0.4, 0.04, 0.04), Vector3(0, -0.04, -0.78), WOOD)
		"stick":
			_haft(root, 0.14, -0.7, 0.019)
			MeshKit.add_loft(root, [[-0.84, 0.002, 0.006], [-0.76, 0.012, 0.02], [-0.68, 0.019, 0.02]], WOOD.darkened(0.35), Vector3.ZERO, true, 2.0, 8)
		"club":
			MeshKit.add_loft(root, MeshKit.smooth([[0.09, 0.026, 0.026], [0.07, 0.03, 0.03], [0.0, 0.022, 0.022], [-0.25, 0.032, 0.032, 0.005], [-0.45, 0.056, 0.054, 0.012], [-0.6, 0.066, 0.064, 0.01], [-0.68, 0.045, 0.045, 0.006], [-0.7, 0.012, 0.012]]), WOOD, Vector3.ZERO, true, 2.1, 10)
			for k in 3:
				Parts.sweep(root, [Vector3(cos(k * 2.1) * 0.05, sin(k * 2.1) * 0.05, -0.5 - k * 0.05), Vector3(cos(k * 2.1) * 0.095, sin(k * 2.1) * 0.095, -0.51 - k * 0.05)], Vector3(0, 0, 1), [Vector2(0.013, 0.013), Vector2(0.002, 0.002)], BINDING, 6)
			_wrap(root, 0.0, 0.025, 0.12)
		"sword":
			_haft(root, 0.055, -0.15, 0.017)
			for k in 5:
				_wrap(root, 0.03 - k * 0.034, 0.0215, 0.022)
			Parts.sweep(root, Parts.curve([Vector3(0, 0.115, -0.185), Vector3(0, 0.055, -0.165), Vector3(0, 0, -0.16), Vector3(0, -0.055, -0.165), Vector3(0, -0.115, -0.185)]), Vector3(1, 0, 0), [Vector2(0.014, 0.012), Vector2(0.01, 0.01), Vector2(0.011, 0.011), Vector2(0.016, 0.013), Vector2(0.02, 0.015), Vector2(0.016, 0.013), Vector2(0.011, 0.011), Vector2(0.01, 0.01), Vector2(0.014, 0.012)], BRASS if id != "bronze_sword" else BRONZE.darkened(0.25), 8)
			_blade(root, 0.8, 0.036, head)
			Parts.sweep(root, [Vector3(0, 0, -0.18), Vector3(0, 0, -0.62)], Vector3(1, 0, 0), [Vector2(0.007, 0.0205), Vector2(0.004, 0.0185)], head.darkened(0.3), 6)
			MeshKit.add_loft(root, [[0.05, 0.012, 0.012], [0.06, 0.023, 0.023], [0.08, 0.025, 0.025], [0.095, 0.012, 0.012]], BRASS, Vector3.ZERO, true, 2.0, 10)
		"bow":
			var limb := [Vector3(0, 0.6, 0.075), Vector3(0, 0.56, 0.02), Vector3(0, 0.42, -0.045), Vector3(0, 0.22, -0.105), Vector3(0, 0, -0.03)]
			var fat := []
			for k in 9:
				var u := k / 8.0
				fat.append(Vector2(lerpf(0.008, 0.021, smoothstep(0.0, 0.7, u)), lerpf(0.007, 0.0155, u)))
			for y in [1.0, -1.0]:
				Parts.sweep(root, Parts.curve(limb.map(func(q: Vector3) -> Vector3: return q * Vector3(1, y, 1))), Vector3(0, 0, 1), fat, WOOD.lightened(0.06), 8, 2.6)
			MeshKit.add_loft(root, [[-0.075, 0.023, 0.021, -0.034], [-0.07, 0.026, 0.024, -0.034], [0.07, 0.026, 0.024, -0.034], [0.075, 0.023, 0.021, -0.034]], Color(0.34, 0.22, 0.14), Vector3.ZERO, false, 2.2, 10)
			# The string is drawn by stretching it: its middle is one along, its ends at nought.
			var string := Node3D.new()
			string.position = Vector3(0, 0, 0.055)
			string.scale.z = 0.001
			root.add_child(string)
			string.name = "String"
			for y in [1.0, -1.0]:
				Parts.sweep(string, [Vector3(0, 0.59 * y, 0), Vector3(0, 0, 1)], Vector3(1, 0, 0), Vector2(0.0035, 0.0035), Color(0.9, 0.87, 0.78), 5)
			var arrow := Node3D.new()
			arrow.visible = false
			root.add_child(arrow)
			arrow.name = "Arrow"
			Parts.sweep(arrow, [Vector3(0, 0, 0), Vector3(0, 0, -0.62)], Vector3(1, 0, 0), Vector2(0.006, 0.006), WOOD.lightened(0.2), 6)
			Parts.sweep(arrow, [Vector3(0, 0, -0.6), Vector3(0, 0, -0.68)], Vector3(1, 0, 0), [Vector2(0.018, 0.006), Vector2(0.001, 0.001)], IRON, 6)
			for k in 3:
				Parts.sweep(arrow, [Vector3(0, 0, -0.02), Vector3(0, 0, -0.13)].map(func(q: Vector3) -> Vector3: return q + Vector3(cos(k * TAU / 3.0), sin(k * TAU / 3.0), 0) * 0.018), Vector3(-sin(k * TAU / 3.0), cos(k * TAU / 3.0), 0), [Vector2(0.016, 0.002), Vector2(0.007, 0.002)], Color(0.8, 0.2, 0.16), 4)
		"musket":
			_box(root, Vector3(0.07, 0.13, 0.45), Vector3(0, -0.03, 0.2), WOOD)       # stock
			_box(root, Vector3(0.06, 0.07, 0.9), Vector3(0, 0.01, -0.45), WOOD)       # fore-end
			_box(root, Vector3(0.035, 0.035, 1.15), Vector3(0, 0.05, -0.55), GUN_METAL)   # barrel
			_box(root, Vector3(0.05, 0.06, 0.1), Vector3(0, 0.06, 0.0), BRASS)        # flintlock
		"rifle", "repeater":
			_box(root, Vector3(0.07, 0.13, 0.4), Vector3(0, -0.03, 0.2), WOOD.darkened(0.15))
			_box(root, Vector3(0.06, 0.07, 0.6), Vector3(0, 0.01, -0.3), WOOD.darkened(0.15))
			_box(root, Vector3(0.035, 0.035, 0.95), Vector3(0, 0.05, -0.45), GUN_METAL)
			_box(root, Vector3(0.06, 0.08, 0.16), Vector3(0, 0.05, 0.0), GUN_METAL)   # receiver
			if KINDS[id] == "repeater":
				_box(root, Vector3(0.02, 0.1, 0.14), Vector3(0, -0.08, 0.02), BRASS)  # lever
		"assault":
			_box(root, Vector3(0.07, 0.12, 0.5), Vector3(0, 0.02, -0.12), GUN_METAL)  # body
			_box(root, Vector3(0.035, 0.035, 0.4), Vector3(0, 0.04, -0.55), GUN_METAL.darkened(0.3))
			_box(root, Vector3(0.05, 0.22, 0.08), Vector3(0, -0.14, -0.12), GUN_METAL.darkened(0.2))   # magazine
			_box(root, Vector3(0.06, 0.1, 0.25), Vector3(0, -0.01, 0.28), GUN_METAL)  # stock
			_box(root, Vector3(0.03, 0.05, 0.18), Vector3(0, 0.11, -0.12), GUN_METAL.darkened(0.3))   # sight rail
		"hammer":
			_box(root, Vector3(0.06, 0.06, 0.85), Vector3(0, 0, -0.3), WOOD)
			_box(root, Vector3(0.2, 0.4, 0.2), Vector3(0, 0, -0.72), BRONZE)
			for y in [-0.21, 0.21]:
				_box(root, Vector3(0.24, 0.05, 0.24), Vector3(0, y, -0.72), BRONZE.darkened(0.25))
		"blade":
			_box(root, Vector3(0.05, 0.05, 0.24), Vector3(0, 0, -0.04), Color(0.2, 0.12, 0.1))
			_box(root, Vector3(0.3, 0.05, 0.07), Vector3(0, 0, -0.18), Color(0.85, 0.65, 0.3))
			_blade(root, 0.98, 0.05, Color(0.7, 0.18, 0.1))
			_glow(root, Vector3(0.034, 0.022, 0.8), Vector3(0, 0, -0.6), Color(1.0, 0.5, 0.15))
		"fist":
			_box(root, Vector3(0.2, 0.2, 0.3), Vector3(0, 0, 0.0), Color(0.55, 0.36, 0.26))
			_box(root, Vector3(0.22, 0.24, 0.16), Vector3(0, 0, -0.2), Color(0.3, 0.3, 0.33))
			_glow(root, Vector3(0.1, 0.1, 0.05), Vector3(0, 0.1, 0.02), Color(1.0, 0.55, 0.2))
		"storm":
			_box(root, Vector3(0.045, 0.045, 1.8), Vector3(0, 0, -0.5), Color(0.25, 0.28, 0.34))
			_box(root, Vector3(0.05, 0.16, 0.3), Vector3(0, 0, -1.45), STEEL)
			for k in 3:
				_glow(root, Vector3(0.09, 0.09, 0.03), Vector3(0, 0, -1.22 + k * 0.08), Color(0.4, 0.8, 1.0))
		"plasma":
			_box(root, Vector3(0.08, 0.13, 0.55), Vector3(0, 0.02, -0.1), Color(0.85, 0.87, 0.9))
			_box(root, Vector3(0.05, 0.06, 0.45), Vector3(0, 0.05, -0.55), GUN_METAL)
			_glow(root, Vector3(0.085, 0.03, 0.4), Vector3(0, 0.05, -0.1), Color(0.35, 1.0, 0.8))
			_box(root, Vector3(0.05, 0.18, 0.07), Vector3(0, -0.12, 0.05), GUN_METAL)
		"hoe":
			_haft(root, 0.3, -0.86, 0.017)
			MeshKit.add_loft(root, [[-0.22, 0.05, 0.004, -0.835], [-0.2, 0.052, 0.006, -0.838], [-0.06, 0.04, 0.007, -0.865], [0.0, 0.02, 0.014, -0.855], [0.025, 0.02, 0.018, -0.85]], IRON, Vector3.ZERO, false, 3.0, 10)
			_wrap(root, -0.83, 0.022, 0.04)
		"rod":
			_haft(root, 0.34, -0.25, 0.013)
			Parts.sweep(root, Parts.curve([Vector3(0, 0, -0.24), Vector3(0, 0.02, -0.9), Vector3(0, 0.0, -1.5), Vector3(0, -0.1, -1.95)]), Vector3(1, 0, 0), [Vector2(0.01, 0.01), Vector2(0.009, 0.009), Vector2(0.008, 0.008), Vector2(0.0065, 0.0065), Vector2(0.005, 0.005), Vector2(0.004, 0.004), Vector2(0.003, 0.003)], WOOD.lightened(0.1), 6)
			_wrap(root, 0.0, 0.018, 0.14)
			MeshKit.add_loft(root, [[-0.02, 0.024, 0.024], [-0.015, 0.03, 0.03], [0.015, 0.03, 0.03], [0.02, 0.024, 0.024]], BRASS, Vector3(0, -0.045, -0.12), false, 2.0, 10)
			var line := Node3D.new()    # hangs straight down whichever way the rod points
			line.position = Vector3(0, -0.1, -1.95)
			root.add_child(line)
			line.name = "Line"
			Parts.sweep(line, [Vector3.ZERO, Vector3(0, -1.75, 0)], Vector3(1, 0, 0), Vector2(0.0022, 0.0022), Color(0.93, 0.93, 0.9), 4)
			MeshKit.add_loft(line, [[-1.46, 0.004, 0.004], [-1.43, 0.026, 0.026], [-1.4, 0.026, 0.026], [-1.36, 0.004, 0.004]], Color(0.85, 0.2, 0.15), Vector3.ZERO, false, 2.0, 8)
		"mallet":
			_haft(root, 0.08, -0.3, 0.015)
			MeshKit.add_loft(root, [[-0.075, 0.027, 0.027, -0.3], [-0.07, 0.031, 0.031, -0.3], [0.045, 0.031, 0.031, -0.3], [0.07, 0.022, 0.02, -0.3], [0.09, 0.006, 0.018, -0.3]], IRON, Vector3.ZERO, false, 2.8, 10)
		"ladle":
			_haft(root, 0.06, -0.38, 0.009)
			MeshKit.add_loft(root, [[-0.05, 0.02, 0.02, -0.41], [-0.03, 0.038, 0.038, -0.41], [0.0, 0.044, 0.044, -0.41], [0.002, 0.036, 0.036, -0.41], [-0.025, 0.02, 0.02, -0.41]], WOOD.darkened(0.15), Vector3.ZERO, false, 2.0, 12)
		"stone_club":
			_haft(root, 0.12, -0.46, 0.021)
			MeshKit.add_loft(root, [[-0.63, 0.04, 0.036], [-0.61, 0.07, 0.066, 0.004], [-0.54, 0.09, 0.082, -0.004], [-0.46, 0.084, 0.078, 0.004], [-0.42, 0.045, 0.045]], STONE, Vector3.ZERO, true, 2.6, 9).set_meta("kind", MeshKit.ROCK)
			for x in [-0.4, 0.4]:
				Parts.sweep(root, Parts.curve([Vector3(0.03, 0, -0.38), Vector3(0.098, x * 0.12, -0.5), Vector3(0, x * 0.16, -0.64), Vector3(-0.098, x * 0.12, -0.5), Vector3(-0.03, 0, -0.38)]), Vector3(0, x, 0.01), Vector2(0.007, 0.012), BINDING, 6)
			_wrap(root, -0.38, 0.028, 0.06)
			_wrap(root, 0.0, 0.025, 0.12)
	MeshKit.bake(root, 0.3, 0.03)
	return root


## A round handle from one end to the other, a little thicker at the butt.
static func _haft(root: Node3D, from: float, to: float, r: float) -> void:
	MeshKit.add_loft(root, [[from, r * 0.7, r * 0.7], [from - 0.012, r * 1.25, r * 1.25], [from - 0.05, r * 1.08, r * 1.15], [lerpf(from, to, 0.55), r * 0.94, r], [to, r * 0.9, r * 0.95]], WOOD, Vector3.ZERO, true, 2.1, 9)


## Cord or leather bound round a handle.
static func _wrap(root: Node3D, at: float, r: float, long: float) -> void:
	MeshKit.add_loft(root, [[at - long * 0.5, r * 0.85, r * 0.85], [at - long * 0.5 + 0.003, r, r * 1.05], [at + long * 0.5 - 0.003, r, r * 1.05], [at + long * 0.5, r * 0.85, r * 0.85]], Color(0.4, 0.27, 0.17), Vector3.ZERO, true, 2.1, 9)


## A straight blade with two edges, narrowing to a point.
static func _blade(root: Node3D, long: float, half: float, c: Color) -> void:
	var m := MeshKit.add_loft(root, [[-0.18, 0.021, half * 0.96], [-0.18 - long * 0.55, 0.019, half * 0.9], [-0.18 - long * 0.84, 0.016, half * 0.78], [-0.18 - long * 0.95, 0.007, half * 0.42], [-0.18 - long, 0.001, 0.002]], c, Vector3.ZERO, true, 1.25, 8)
	m.set_meta("kind", MeshKit.METAL)


static func _glow(root: Node3D, size: Vector3, pos: Vector3, c: Color) -> void:
	_box(root, size, pos, c)
	(root.get_child(-1) as MeshInstance3D).material_override = Humanoid._material(c, true)


static func _box(root: Node3D, size: Vector3, pos: Vector3, c: Color) -> void:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	m.mesh = b
	m.position = pos
	m.material_override = Humanoid._material(c, false)
	root.add_child(m)
