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
	"raw_meat": {"name": "Raw meat", "colour": Color(0.75, 0.3, 0.3)},
	"cooked_meat": {"name": "Cooked meat", "colour": Color(0.6, 0.35, 0.2), "food": 30, "heal": 15},
	"hide": {"name": "Hide", "colour": Color(0.6, 0.45, 0.3)},
	"wooden_club": {"name": "Wooden club", "colour": Color(0.5, 0.33, 0.18), "stack": 1, "weapon": {"damage": 7, "reach": 2.0, "cooldown": 0.8}},
	"flint_spear": {"name": "Flint spear", "colour": Color(0.45, 0.42, 0.4), "stack": 1, "weapon": {"damage": 6, "reach": 2.8, "cooldown": 0.7}},
	"stone_club": {"name": "Stone club", "colour": Color(0.55, 0.55, 0.57), "stack": 1, "weapon": {"damage": 11, "reach": 2.1, "cooldown": 0.9}},
	"hide_hood": {"name": "Hide hood", "colour": Color(0.62, 0.47, 0.3), "stack": 1, "armour": 3, "slot": "head"},
	"hide_vest": {"name": "Hide vest", "colour": Color(0.6, 0.45, 0.28), "stack": 1, "armour": 6, "slot": "body"},
	"hide_leggings": {"name": "Hide leggings", "colour": Color(0.55, 0.42, 0.26), "stack": 1, "armour": 4, "slot": "legs"},
	"copper_ore": {"name": "Copper ore", "colour": Color(0.72, 0.45, 0.28)},
	"tin_ore": {"name": "Tin ore", "colour": Color(0.7, 0.72, 0.76)},
	"clay": {"name": "Clay", "colour": Color(0.7, 0.5, 0.38)},
	"charcoal": {"name": "Charcoal", "colour": Color(0.14, 0.13, 0.14)},
	"brick": {"name": "Brick", "colour": Color(0.68, 0.34, 0.24)},
	"copper_bar": {"name": "Copper bar", "colour": Color(0.85, 0.5, 0.3)},
	"tin_bar": {"name": "Tin bar", "colour": Color(0.78, 0.8, 0.84)},
	"bronze_bar": {"name": "Bronze bar", "colour": Color(0.8, 0.58, 0.25)},
	"bronze_axe": {"name": "Bronze axe", "colour": Color(0.8, 0.58, 0.25), "stack": 1, "tool": "axe", "power": 0.25},
	"bronze_pick": {"name": "Bronze pick", "colour": Color(0.78, 0.56, 0.26), "stack": 1, "tool": "pick", "power": 0.25},
	"bronze_sword": {"name": "Bronze sword", "colour": Color(0.82, 0.6, 0.28), "stack": 1, "weapon": {"damage": 16, "reach": 2.3, "cooldown": 0.75}},
	"bronze_helm": {"name": "Bronze helm", "colour": Color(0.8, 0.58, 0.25), "stack": 1, "armour": 5, "slot": "head"},
	"bronze_cuirass": {"name": "Bronze cuirass", "colour": Color(0.78, 0.55, 0.24), "stack": 1, "armour": 9, "slot": "body"},
	"bronze_greaves": {"name": "Bronze greaves", "colour": Color(0.76, 0.54, 0.24), "stack": 1, "armour": 6, "slot": "legs"},
	"iron_ore": {"name": "Iron ore", "colour": Color(0.5, 0.32, 0.26)},
	"iron_bar": {"name": "Iron bar", "colour": Color(0.55, 0.58, 0.64)},
	"rune_shard": {"name": "Rune shard", "colour": Color(0.65, 0.4, 1.0)},
	"iron_axe": {"name": "Iron axe", "colour": Color(0.55, 0.58, 0.64), "stack": 1, "tool": "axe", "power": 0.4},
	"iron_pick": {"name": "Iron pick", "colour": Color(0.52, 0.55, 0.62), "stack": 1, "tool": "pick", "power": 0.4},
	"iron_sword": {"name": "Iron sword", "colour": Color(0.6, 0.63, 0.7), "stack": 1, "weapon": {"damage": 24, "reach": 2.4, "cooldown": 0.7}},
	"iron_helm": {"name": "Iron helm", "colour": Color(0.55, 0.58, 0.64), "stack": 1, "armour": 8, "slot": "head"},
	"iron_cuirass": {"name": "Iron cuirass", "colour": Color(0.52, 0.55, 0.62), "stack": 1, "armour": 14, "slot": "body"},
	"iron_greaves": {"name": "Iron greaves", "colour": Color(0.5, 0.53, 0.6), "stack": 1, "armour": 10, "slot": "legs"},
	"flour": {"name": "Flour", "colour": Color(0.95, 0.93, 0.86)},
	"bread": {"name": "Bread", "colour": Color(0.82, 0.58, 0.3), "food": 45, "heal": 14},
	"coin": {"name": "Coin", "colour": Color(0.95, 0.8, 0.25), "stack": 999},
	"steel_bar": {"name": "Steel bar", "colour": Color(0.72, 0.76, 0.82)},
	"clockwork_gear": {"name": "Clockwork gear", "colour": Color(0.8, 0.62, 0.3)},
	"steel_axe": {"name": "Steel axe", "colour": Color(0.72, 0.76, 0.82), "stack": 1, "tool": "axe", "power": 0.55},
	"steel_pick": {"name": "Steel pick", "colour": Color(0.7, 0.74, 0.8), "stack": 1, "tool": "pick", "power": 0.55},
	"steel_sword": {"name": "Steel sword", "colour": Color(0.78, 0.82, 0.88), "stack": 1, "weapon": {"damage": 32, "reach": 2.5, "cooldown": 0.65}},
	"steel_helm": {"name": "Steel helm", "colour": Color(0.72, 0.76, 0.82), "stack": 1, "armour": 11, "slot": "head"},
	"steel_cuirass": {"name": "Steel cuirass", "colour": Color(0.7, 0.74, 0.8), "stack": 1, "armour": 19, "slot": "body"},
	"steel_greaves": {"name": "Steel greaves", "colour": Color(0.68, 0.72, 0.78), "stack": 1, "armour": 14, "slot": "legs"},
	"coal": {"name": "Coal", "colour": Color(0.1, 0.1, 0.12)},
	"steel_plate": {"name": "Steel plate", "colour": Color(0.6, 0.65, 0.72)},
	"piston": {"name": "Piston", "colour": Color(0.66, 0.5, 0.3)},
	"copper_wire": {"name": "Copper wire", "colour": Color(0.9, 0.52, 0.28)},
	"magnet": {"name": "Magnet", "colour": Color(0.75, 0.2, 0.22)},
	"cement": {"name": "Cement", "colour": Color(0.72, 0.72, 0.7)},
	"asphalt": {"name": "Asphalt", "colour": Color(0.16, 0.16, 0.18)},
	"glass": {"name": "Glass", "colour": Color(0.7, 0.88, 0.95)},
	"circuit_board": {"name": "Circuit board", "colour": Color(0.2, 0.55, 0.3)},
	# Ranged weapons fire their ammo at the nearest creature in range (see Combat.ranged).
	"bow": {"name": "Bow", "colour": Color(0.6, 0.4, 0.2), "stack": 1, "ranged": {"damage": 9, "range": 16.0, "cooldown": 1.0, "ammo": "arrow"}},
	"arrow": {"name": "Arrow", "colour": Color(0.7, 0.55, 0.35), "stack": 100},
	"gunpowder": {"name": "Gunpowder", "colour": Color(0.22, 0.21, 0.22)},
	"musket": {"name": "Musket", "colour": Color(0.5, 0.33, 0.2), "stack": 1, "ranged": {"damage": 40, "range": 22.0, "cooldown": 2.6, "ammo": "musket_ball"}},
	"musket_ball": {"name": "Musket ball", "colour": Color(0.45, 0.46, 0.5), "stack": 100},
	"rifle": {"name": "Rifle", "colour": Color(0.42, 0.28, 0.18), "stack": 1, "ranged": {"damage": 48, "range": 28.0, "cooldown": 1.5, "ammo": "cartridge"}},
	"cartridge": {"name": "Cartridge", "colour": Color(0.85, 0.65, 0.3), "stack": 200},
	"repeater": {"name": "Repeating rifle", "colour": Color(0.38, 0.3, 0.24), "stack": 1, "ranged": {"damage": 36, "range": 28.0, "cooldown": 0.6, "ammo": "cartridge"}},
	"assault_rifle": {"name": "Assault rifle", "colour": Color(0.2, 0.21, 0.23), "stack": 1, "ranged": {"damage": 24, "range": 30.0, "cooldown": 0.25, "ammo": "cartridge"}},
	# Prizes for beating the great enemy of each age (see Bosses).
	"tusker_cloak": {"name": "Tusker's cloak", "colour": Color(0.5, 0.34, 0.22), "stack": 1, "armour": 9, "slot": "body"},
	"bull_hammer": {"name": "Bull hammer", "colour": Color(0.85, 0.6, 0.28), "stack": 1, "weapon": {"damage": 22, "reach": 2.4, "cooldown": 0.85}},
	"weaver_boots": {"name": "Weaver's leggings", "colour": Color(0.4, 0.32, 0.48), "stack": 1, "armour": 13, "slot": "legs"},
	"dragon_blade": {"name": "Dragon blade", "colour": Color(0.95, 0.4, 0.15), "stack": 1, "weapon": {"damage": 40, "reach": 2.7, "cooldown": 0.65}},
	"knight_shield": {"name": "Clockwork plate", "colour": Color(0.88, 0.7, 0.35), "stack": 1, "armour": 23, "slot": "body"},
	"steam_fist": {"name": "Steam fist", "colour": Color(0.7, 0.42, 0.28), "stack": 1, "weapon": {"damage": 52, "reach": 2.3, "cooldown": 0.7}},
	"storm_spear": {"name": "Storm spear", "colour": Color(0.45, 0.8, 1.0), "stack": 1, "weapon": {"damage": 58, "reach": 3.4, "cooldown": 0.65}},
	"plasma_rifle": {"name": "Plasma rifle", "colour": Color(0.4, 0.95, 0.8), "stack": 1, "ranged": {"damage": 40, "range": 32.0, "cooldown": 0.28, "ammo": "cartridge"}},
	"warden_crown": {"name": "Warden's crown", "colour": Color(0.95, 0.75, 0.3), "stack": 1, "armour": 20, "slot": "head"},
	# From the farm.
	"carrot_seeds": {"name": "Carrot seeds", "colour": Color(0.6, 0.45, 0.25)},
	"carrot": {"name": "Carrot", "colour": Color(0.95, 0.48, 0.12), "food": 10, "heal": 3},
	"potato": {"name": "Potato", "colour": Color(0.75, 0.58, 0.36)},
	"pumpkin_seeds": {"name": "Pumpkin seeds", "colour": Color(0.93, 0.88, 0.7)},
	"pumpkin": {"name": "Pumpkin", "colour": Color(0.95, 0.5, 0.1)},
	"corn_seeds": {"name": "Corn seeds", "colour": Color(0.95, 0.75, 0.2)},
	"corn": {"name": "Corn", "colour": Color(0.98, 0.82, 0.25), "food": 12, "heal": 3},
	"egg": {"name": "Egg", "colour": Color(0.95, 0.88, 0.76)},
	"milk": {"name": "Milk", "colour": Color(0.94, 0.95, 0.97), "food": 12, "heal": 6},
	"wool": {"name": "Wool", "colour": Color(0.93, 0.91, 0.85)},
	"wool_coat": {"name": "Wool coat", "colour": Color(0.42, 0.52, 0.68), "stack": 1, "armour": 7, "slot": "body"},
	# Good cooking does more than fill you: a meal lasts for a while (see Vitals.MEALS).
	"roast_potato": {"name": "Roast potatoes", "colour": Color(0.85, 0.62, 0.28), "food": 34, "heal": 10},
	"carrot_soup": {"name": "Carrot soup", "colour": Color(0.95, 0.55, 0.18), "food": 38, "heal": 16, "meal": "quick"},
	"omelette": {"name": "Omelette", "colour": Color(0.97, 0.82, 0.35), "food": 40, "heal": 14, "meal": "strong"},
	"cheese": {"name": "Cheese", "colour": Color(0.97, 0.78, 0.28), "food": 30, "heal": 10},
	"corn_bread": {"name": "Corn bread", "colour": Color(0.93, 0.74, 0.32), "food": 48, "heal": 14, "meal": "quick"},
	"meat_stew": {"name": "Hearty stew", "colour": Color(0.55, 0.3, 0.17), "food": 65, "heal": 30, "meal": "strong"},
	"pumpkin_pie": {"name": "Pumpkin pie", "colour": Color(0.88, 0.5, 0.17), "food": 70, "heal": 28, "meal": "tough"},
	"cake": {"name": "Cake", "colour": Color(0.97, 0.75, 0.8), "food": 85, "heal": 40, "meal": "quick"},
	"feast": {"name": "Farmhouse feast", "colour": Color(0.8, 0.45, 0.22), "food": 100, "heal": 80, "meal": "all"},
	# Things to ride. Tap one in the bag and it is yours for good.
	"raft": {"name": "Raft", "colour": Color(0.55, 0.38, 0.22), "stack": 1},
	"sail_boat": {"name": "Sailing boat", "colour": Color(0.78, 0.3, 0.22), "stack": 1},
	"motor_boat": {"name": "Motorboat", "colour": Color(0.85, 0.88, 0.93), "stack": 1},
	"motorcar": {"name": "Motorcar", "colour": Color(0.72, 0.14, 0.11), "stack": 1},
	# From the Moon.
	"moonstone": {"name": "Moonstone", "colour": Color(0.72, 0.82, 1.0)},
	"helium": {"name": "Moon helium", "colour": Color(0.65, 1.0, 0.9)},
	"lunar_blade": {"name": "Lunar blade", "colour": Color(0.75, 0.85, 1.0), "stack": 1, "weapon": {"damage": 72, "reach": 2.8, "cooldown": 0.55}},
	"lunar_suit": {"name": "Lunar suit", "colour": Color(0.9, 0.92, 0.97), "stack": 1, "armour": 27, "slot": "body"},
	# Space Age.
	"silicon": {"name": "Silicon", "colour": Color(0.45, 0.5, 0.62)},
	"processor": {"name": "Processor", "colour": Color(0.15, 0.17, 0.2)},
	"light_alloy": {"name": "Light alloy", "colour": Color(0.86, 0.88, 0.92)},
	"rocket_fuel": {"name": "Rocket fuel", "colour": Color(0.95, 0.45, 0.15)},
	# From the water.
	"silver_trout": {"name": "Silver trout", "colour": Color(0.78, 0.84, 0.88)},
	"river_salmon": {"name": "River salmon", "colour": Color(0.92, 0.5, 0.42)},
	"golden_carp": {"name": "Golden carp", "colour": Color(1.0, 0.74, 0.2)},
	"coelacanth": {"name": "Coelacanth", "colour": Color(0.24, 0.36, 0.62)},
	"grilled_trout": {"name": "Grilled trout", "colour": Color(0.72, 0.52, 0.32), "food": 38, "heal": 16, "meal": "quick"},
	"salmon_supper": {"name": "Salmon supper", "colour": Color(0.95, 0.58, 0.42), "food": 50, "heal": 24, "meal": "strong"},
	"pearl": {"name": "Pearl", "colour": Color(0.95, 0.92, 0.94)},
	# Herbs, and what a cauldron makes of them.
	"sage": {"name": "Sage", "colour": Color(0.55, 0.7, 0.5)},
	"firebloom": {"name": "Firebloom", "colour": Color(0.95, 0.35, 0.15)},
	"moonbell": {"name": "Moonbell", "colour": Color(0.6, 0.65, 1.0)},
	"glow_cap": {"name": "Glow cap", "colour": Color(0.35, 0.95, 0.85)},
	"potion_healing": {"name": "Healing potion", "colour": Color(0.92, 0.2, 0.25), "stack": 10, "potion": true},
	"potion_swift": {"name": "Swift potion", "colour": Color(0.95, 0.85, 0.25), "stack": 10, "potion": true},
	"potion_might": {"name": "Might potion", "colour": Color(0.95, 0.5, 0.12), "stack": 10, "potion": true},
	"potion_stone": {"name": "Stoneskin potion", "colour": Color(0.55, 0.57, 0.62), "stack": 10, "potion": true},
	"potion_breath": {"name": "Deep breath potion", "colour": Color(0.25, 0.65, 0.95), "stack": 10, "potion": true},
	"potion_luck": {"name": "Lucky potion", "colour": Color(0.35, 0.85, 0.35), "stack": 10, "potion": true},
	"potion_sight": {"name": "Lantern potion", "colour": Color(0.8, 0.55, 1.0), "stack": 10, "potion": true},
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
