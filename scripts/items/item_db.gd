class_name ItemDB
extends RefCounted
## Facts about every item. food/heal are restored when eaten; tool is the tool kind it counts as;
## place is the structure it builds when used from the hotbar.

const ITEMS := {
	"stick": {"name": "Stick", "colour": Color(0.5, 0.33, 0.18)},
	"flint": {"name": "Flint", "colour": Color(0.3, 0.32, 0.36)},
	"fiber": {"name": "Plant fibre", "colour": Color(0.5, 0.68, 0.3)},
	"log": {"name": "Log", "colour": Color(0.55, 0.36, 0.2)},
	"stone": {"name": "Stone", "colour": Color(0.6, 0.6, 0.62)},
	"berries": {"name": "Berries", "colour": Color(0.75, 0.12, 0.2), "food": 8, "heal": 2},
	"wheat_seeds": {"name": "Wheat seeds", "colour": Color(0.75, 0.65, 0.35)},
	"wheat": {"name": "Wheat", "colour": Color(0.88, 0.76, 0.38)},
	"raw_fish": {"name": "Raw fish", "colour": Color(0.6, 0.7, 0.8)},
	"cooked_fish": {"name": "Cooked fish", "colour": Color(0.8, 0.55, 0.3), "food": 25, "heal": 10},
	"burnt_fish": {"name": "Burnt fish", "colour": Color(0.2, 0.15, 0.12)},
	"flatbread": {"name": "Flatbread", "colour": Color(0.9, 0.72, 0.45), "food": 35, "heal": 8},
	"flint_axe": {"name": "Flint axe", "colour": Color(0.4, 0.42, 0.48), "stack": 1, "tool": "axe"},
	"flint_pick": {"name": "Flint pick", "colour": Color(0.45, 0.42, 0.4), "stack": 1, "tool": "pick"},
	"fishing_spear": {"name": "Fishing spear", "colour": Color(0.55, 0.45, 0.3), "stack": 1, "tool": "spear"},
	"digging_stick": {"name": "Digging stick", "colour": Color(0.45, 0.3, 0.15), "stack": 1, "tool": "hoe"},
	"campfire": {"name": "Campfire", "colour": Color(0.95, 0.5, 0.15), "stack": 5, "place": "campfire"},
	"farm_plot": {"name": "Farm plot", "colour": Color(0.45, 0.32, 0.2), "stack": 10, "place": "farm_plot"},
	"stone_axe": {"name": "Stone axe", "colour": Color(0.58, 0.58, 0.6), "stack": 1, "tool": "axe", "power": 0.1},
	"stone_pick": {"name": "Stone pick", "colour": Color(0.62, 0.6, 0.56), "stack": 1, "tool": "pick", "power": 0.1},
	"fishing_net": {"name": "Fishing net", "colour": Color(0.75, 0.7, 0.5), "stack": 1, "tool": "spear", "power": 0.1},
	"ember_shard": {"name": "Ember shard", "colour": Color(1.0, 0.45, 0.1)},
}

const DEFAULT_STACK := 50


static func exists(id: String) -> bool:
	return ITEMS.has(id)


static func get_item(id: String) -> Dictionary:
	return ITEMS.get(id, {})


static func item_name(id: String) -> String:
	return ITEMS.get(id, {}).get("name", id)


static func stack(id: String) -> int:
	return ITEMS.get(id, {}).get("stack", DEFAULT_STACK)


static func colour(id: String) -> Color:
	return ITEMS.get(id, {}).get("colour", Color.MAGENTA)
