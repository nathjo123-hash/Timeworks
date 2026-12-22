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
			_box(root, Vector3(0.05, 0.05, 0.62), Vector3(0, 0, -0.22), WOOD)
			_box(root, Vector3(0.05, 0.2, 0.13), Vector3(0, -0.07, -0.5), head)
			_box(root, Vector3(0.06, 0.06, 0.06), Vector3(0, 0.02, -0.5), BINDING)
		"pick":
			_box(root, Vector3(0.05, 0.05, 0.62), Vector3(0, 0, -0.22), WOOD)
			_box(root, Vector3(0.05, 0.36, 0.07), Vector3(0, 0, -0.5), head)
			_box(root, Vector3(0.06, 0.07, 0.07), Vector3(0, 0, -0.5), BINDING)
		"spear":
			_box(root, Vector3(0.04, 0.04, 1.5), Vector3(0, 0, -0.45), WOOD)
			_box(root, Vector3(0.03, 0.1, 0.22), Vector3(0, 0, -1.3), head)
			_box(root, Vector3(0.05, 0.05, 0.06), Vector3(0, 0, -1.18), BINDING)
		"net":
			_box(root, Vector3(0.04, 0.04, 1.0), Vector3(0, 0, -0.35), WOOD)
			_box(root, Vector3(0.36, 0.03, 0.36), Vector3(0, -0.06, -0.95), NET)
			_box(root, Vector3(0.4, 0.04, 0.04), Vector3(0, -0.04, -0.78), WOOD)
		"stick":
			_box(root, Vector3(0.05, 0.05, 0.85), Vector3(0, 0, -0.3), WOOD)
			_box(root, Vector3(0.04, 0.04, 0.12), Vector3(0, -0.02, -0.76), WOOD.darkened(0.3))
		"club":
			_box(root, Vector3(0.06, 0.06, 0.4), Vector3(0, 0, -0.15), WOOD)
			_box(root, Vector3(0.12, 0.12, 0.34), Vector3(0, 0, -0.5), WOOD.darkened(0.1))
		"sword":
			_box(root, Vector3(0.05, 0.05, 0.2), Vector3(0, 0, -0.05), WOOD)
			_box(root, Vector3(0.22, 0.04, 0.05), Vector3(0, 0, -0.17), head.darkened(0.2))
			_box(root, Vector3(0.05, 0.1, 0.78), Vector3(0, 0, -0.6), head)
		"bow":
			_box(root, Vector3(0.04, 0.7, 0.05), Vector3(0, 0, -0.12), WOOD)          # grip and limbs
			_box(root, Vector3(0.04, 0.3, 0.05), Vector3(0, 0.45, -0.04), WOOD)       # upper tip, bent back
			_box(root, Vector3(0.04, 0.3, 0.05), Vector3(0, -0.45, -0.04), WOOD)      # lower tip
			_box(root, Vector3(0.012, 1.18, 0.012), Vector3(0, 0, 0.06), BINDING)     # string
			_box(root, Vector3(0.06, 0.1, 0.06), Vector3(0, 0, -0.12), BINDING)       # hand wrap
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
		"stone_club":
			_box(root, Vector3(0.06, 0.06, 0.55), Vector3(0, 0, -0.2), WOOD)
			_box(root, Vector3(0.17, 0.15, 0.17), Vector3(0, 0, -0.52), STONE)
			_box(root, Vector3(0.08, 0.17, 0.08), Vector3(0, 0, -0.43), BINDING)
	MeshKit.bake(root, 0.3, 0.03)
	return root


static func _box(root: Node3D, size: Vector3, pos: Vector3, c: Color) -> void:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	m.mesh = b
	m.position = pos
	m.material_override = Humanoid._material(c, false)
	root.add_child(m)
