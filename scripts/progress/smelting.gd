class_name Smelting
extends RefCounted
## Machine recipes: the kiln, bellows furnace and anvil each turn inputs into outputs over time.
## Pure rules: nothing is taken unless every input is there and the skill is high enough.

const MACHINES := ["kiln", "furnace", "blast_furnace", "anvil", "windmill", "foundry", "factory"]

const RECIPES := {
	"charcoal": {"machine": "kiln", "in": {"log": 3}, "out": {"charcoal": 2}, "time": 40.0, "skill": "crafting", "level": 1, "xp": 15},
	"brick": {"machine": "kiln", "in": {"clay": 2, "charcoal": 1}, "out": {"brick": 2}, "time": 30.0, "skill": "crafting", "level": 3, "xp": 20},
	"copper_bar": {"machine": "furnace", "in": {"copper_ore": 2, "charcoal": 1}, "out": {"copper_bar": 1}, "time": 30.0, "skill": "smithing", "level": 1, "xp": 20},
	"tin_bar": {"machine": "furnace", "in": {"tin_ore": 2, "charcoal": 1}, "out": {"tin_bar": 1}, "time": 30.0, "skill": "smithing", "level": 3, "xp": 25},
	"bronze_bar": {"machine": "furnace", "in": {"copper_bar": 2, "tin_bar": 1, "charcoal": 1}, "out": {"bronze_bar": 3}, "time": 40.0, "skill": "smithing", "level": 5, "xp": 45},
	"iron_bar": {"machine": "blast_furnace", "in": {"iron_ore": 2, "charcoal": 2}, "out": {"iron_bar": 1}, "time": 45.0, "skill": "smithing", "level": 12, "xp": 70},
	"iron_axe": {"machine": "anvil", "in": {"iron_bar": 2, "stick": 1, "fiber": 1}, "out": {"iron_axe": 1}, "time": 12.0, "skill": "smithing", "level": 14, "xp": 90},
	"iron_pick": {"machine": "anvil", "in": {"iron_bar": 2, "stick": 1, "fiber": 1}, "out": {"iron_pick": 1}, "time": 12.0, "skill": "smithing", "level": 14, "xp": 90},
	"iron_sword": {"machine": "anvil", "in": {"iron_bar": 3, "stick": 1, "fiber": 1}, "out": {"iron_sword": 1}, "time": 14.0, "skill": "smithing", "level": 16, "xp": 120},
	"iron_helm": {"machine": "anvil", "in": {"iron_bar": 4}, "out": {"iron_helm": 1}, "time": 14.0, "skill": "smithing", "level": 17, "xp": 130},
	"iron_greaves": {"machine": "anvil", "in": {"iron_bar": 6}, "out": {"iron_greaves": 1}, "time": 16.0, "skill": "smithing", "level": 19, "xp": 160},
	"iron_cuirass": {"machine": "anvil", "in": {"iron_bar": 8}, "out": {"iron_cuirass": 1}, "time": 18.0, "skill": "smithing", "level": 21, "xp": 200},
	"steel_bar": {"machine": "blast_furnace", "in": {"iron_bar": 2, "charcoal": 3}, "out": {"steel_bar": 1}, "time": 60.0, "skill": "smithing", "level": 22, "xp": 180},
	"steel_axe": {"machine": "anvil", "in": {"steel_bar": 2, "stick": 1, "fiber": 1}, "out": {"steel_axe": 1}, "time": 14.0, "skill": "smithing", "level": 24, "xp": 200},
	"steel_pick": {"machine": "anvil", "in": {"steel_bar": 2, "stick": 1, "fiber": 1}, "out": {"steel_pick": 1}, "time": 14.0, "skill": "smithing", "level": 24, "xp": 200},
	"steel_sword": {"machine": "anvil", "in": {"steel_bar": 3, "stick": 1, "fiber": 1}, "out": {"steel_sword": 1}, "time": 16.0, "skill": "smithing", "level": 26, "xp": 260},
	"steel_helm": {"machine": "anvil", "in": {"steel_bar": 4}, "out": {"steel_helm": 1}, "time": 16.0, "skill": "smithing", "level": 27, "xp": 280},
	"steel_greaves": {"machine": "anvil", "in": {"steel_bar": 6}, "out": {"steel_greaves": 1}, "time": 18.0, "skill": "smithing", "level": 29, "xp": 330},
	"steel_cuirass": {"machine": "anvil", "in": {"steel_bar": 8}, "out": {"steel_cuirass": 1}, "time": 20.0, "skill": "smithing", "level": 31, "xp": 400},
	"clockwork_gear": {"machine": "anvil", "in": {"steel_bar": 1, "bronze_bar": 1}, "out": {"clockwork_gear": 2}, "time": 20.0, "skill": "smithing", "level": 34, "xp": 420},
	"coal_steel": {"machine": "foundry", "in": {"iron_bar": 2, "coal": 2}, "out": {"steel_bar": 2}, "time": 40.0, "skill": "smithing", "level": 36, "xp": 360},
	"steel_plate": {"machine": "foundry", "in": {"steel_bar": 2, "coal": 1}, "out": {"steel_plate": 3}, "time": 30.0, "skill": "smithing", "level": 38, "xp": 440},
	"gear_press": {"machine": "factory", "in": {"steel_bar": 1, "bronze_bar": 1}, "out": {"clockwork_gear": 4}, "time": 20.0, "skill": "crafting", "level": 15, "xp": 300},
	"piston": {"machine": "factory", "in": {"steel_plate": 2, "clockwork_gear": 2}, "out": {"piston": 1}, "time": 40.0, "skill": "crafting", "level": 18, "xp": 500},
	"copper_wire": {"machine": "factory", "in": {"copper_bar": 1}, "out": {"copper_wire": 4}, "time": 15.0, "skill": "crafting", "level": 22, "xp": 160},
	"magnet": {"machine": "factory", "in": {"steel_bar": 2, "rune_shard": 1}, "out": {"magnet": 1}, "time": 45.0, "skill": "crafting", "level": 26, "xp": 600},
	"cement": {"machine": "kiln", "in": {"stone": 3, "clay": 1, "coal": 1}, "out": {"cement": 2}, "time": 25.0, "skill": "crafting", "level": 28, "xp": 200},
	"asphalt": {"machine": "foundry", "in": {"coal": 2, "stone": 2}, "out": {"asphalt": 3}, "time": 25.0, "skill": "crafting", "level": 30, "xp": 240},
	"glass": {"machine": "foundry", "in": {"stone": 2, "coal": 1}, "out": {"glass": 2}, "time": 30.0, "skill": "crafting", "level": 32, "xp": 300},
	"circuit_board": {"machine": "factory", "in": {"copper_wire": 3, "steel_plate": 1}, "out": {"circuit_board": 1}, "time": 40.0, "skill": "crafting", "level": 36, "xp": 750},
	"gunpowder": {"machine": "kiln", "in": {"charcoal": 2, "flint": 1}, "out": {"gunpowder": 2}, "time": 20.0, "skill": "crafting", "level": 20, "xp": 60},
	"musket": {"machine": "anvil", "in": {"steel_bar": 3, "log": 2, "clockwork_gear": 1}, "out": {"musket": 1}, "time": 25.0, "skill": "smithing", "level": 36, "xp": 450},
	"musket_ball": {"machine": "anvil", "in": {"iron_bar": 1, "gunpowder": 2}, "out": {"musket_ball": 10}, "time": 10.0, "skill": "smithing", "level": 30, "xp": 60},
	"rifle": {"machine": "foundry", "in": {"steel_bar": 3, "steel_plate": 2, "clockwork_gear": 2}, "out": {"rifle": 1}, "time": 40.0, "skill": "smithing", "level": 40, "xp": 600},
	"cartridge": {"machine": "factory", "in": {"copper_bar": 1, "gunpowder": 2}, "out": {"cartridge": 12}, "time": 15.0, "skill": "crafting", "level": 20, "xp": 80},
	"repeater": {"machine": "factory", "in": {"steel_plate": 3, "clockwork_gear": 4, "copper_wire": 6}, "out": {"repeater": 1}, "time": 45.0, "skill": "crafting", "level": 30, "xp": 700},
	"silicon": {"machine": "foundry", "in": {"stone": 4, "coal": 2}, "out": {"silicon": 2}, "time": 30.0, "skill": "smithing", "level": 42, "xp": 600},
	"light_alloy": {"machine": "foundry", "in": {"steel_plate": 2, "copper_bar": 2, "tin_bar": 1}, "out": {"light_alloy": 2}, "time": 45.0, "skill": "smithing", "level": 46, "xp": 900},
	"processor": {"machine": "factory", "in": {"circuit_board": 2, "silicon": 2, "copper_wire": 4}, "out": {"processor": 1}, "time": 50.0, "skill": "crafting", "level": 44, "xp": 1100},
	"rocket_fuel": {"machine": "factory", "in": {"coal": 4, "charcoal": 2}, "out": {"rocket_fuel": 2}, "time": 30.0, "skill": "crafting", "level": 42, "xp": 500},
	"assault_rifle": {"machine": "factory", "in": {"steel_plate": 4, "circuit_board": 1, "piston": 1}, "out": {"assault_rifle": 1}, "time": 60.0, "skill": "crafting", "level": 40, "xp": 900},
	"flour": {"machine": "windmill", "in": {"wheat": 4}, "out": {"flour": 3}, "time": 20.0, "skill": "crafting", "level": 6, "xp": 30},
	"bread": {"machine": "windmill", "in": {"flour": 3}, "out": {"bread": 3}, "time": 30.0, "skill": "crafting", "level": 8, "xp": 50},
	"bronze_axe": {"machine": "anvil", "in": {"bronze_bar": 2, "stick": 1, "fiber": 1}, "out": {"bronze_axe": 1}, "time": 10.0, "skill": "smithing", "level": 6, "xp": 35},
	"bronze_pick": {"machine": "anvil", "in": {"bronze_bar": 2, "stick": 1, "fiber": 1}, "out": {"bronze_pick": 1}, "time": 10.0, "skill": "smithing", "level": 6, "xp": 35},
	"bronze_sword": {"machine": "anvil", "in": {"bronze_bar": 3, "stick": 1, "fiber": 1}, "out": {"bronze_sword": 1}, "time": 12.0, "skill": "smithing", "level": 8, "xp": 55},
	"bronze_helm": {"machine": "anvil", "in": {"bronze_bar": 4}, "out": {"bronze_helm": 1}, "time": 12.0, "skill": "smithing", "level": 9, "xp": 60},
	"bronze_greaves": {"machine": "anvil", "in": {"bronze_bar": 6}, "out": {"bronze_greaves": 1}, "time": 14.0, "skill": "smithing", "level": 11, "xp": 80},
	"bronze_cuirass": {"machine": "anvil", "in": {"bronze_bar": 8}, "out": {"bronze_cuirass": 1}, "time": 16.0, "skill": "smithing", "level": 13, "xp": 100},
}


static func find(id: String) -> Dictionary:
	return RECIPES.get(id, {})


## Recipe ids a machine can run, in a stable order.
static func for_machine(machine: String) -> Array:
	var ids := []
	for id in RECIPES:
		if RECIPES[id]["machine"] == machine:
			ids.append(id)
	return ids


## "" when it can run, otherwise a short reason.
static func why_not(id: String, inv: Inventory, skills: Skills) -> String:
	var r := find(id)
	if r.is_empty():
		return "Unknown recipe"
	if skills.level(r["skill"]) < int(r["level"]):
		return "Needs %s %d" % [str(r["skill"]).capitalize(), int(r["level"])]
	for item in r["in"]:
		if inv.count(item) < int(r["in"][item]):
			return "Needs %d %s" % [int(r["in"][item]), ItemDB.item_name(item)]
	return ""


## Takes every input, or nothing at all. Returns whether it started.
static func start(id: String, inv: Inventory, skills: Skills) -> bool:
	if why_not(id, inv, skills) != "":
		return false
	var r := find(id)
	for item in r["in"]:
		inv.remove(item, int(r["in"][item]))
	return true


static func outputs(id: String) -> Dictionary:
	return find(id).get("out", {})
