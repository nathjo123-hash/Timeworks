class_name Recipes
extends RefCounted
## Everything that can be made. station "campfire" means you must stand by a campfire;
## tool means you must carry a tool of that kind (it is not used up).

const ALL := [
	{"id": "flint_axe", "out": "flint_axe", "count": 1, "needs": {"stick": 1, "flint": 2, "fiber": 2}},
	{"id": "flint_pick", "out": "flint_pick", "count": 1, "needs": {"stick": 1, "flint": 3, "fiber": 2}},
	{"id": "fishing_spear", "out": "fishing_spear", "count": 1, "needs": {"stick": 2, "flint": 1, "fiber": 1}},
	{"id": "digging_stick", "out": "digging_stick", "count": 1, "needs": {"stick": 2}},
	{"id": "campfire", "out": "campfire", "count": 1, "needs": {"stone": 5, "log": 3}},
	{"id": "stone_axe", "out": "stone_axe", "count": 1, "needs": {"stick": 1, "stone": 3, "flint": 1, "fiber": 2}},
	{"id": "stone_pick", "out": "stone_pick", "count": 1, "needs": {"stick": 1, "stone": 4, "fiber": 2}},
	{"id": "fishing_net", "out": "fishing_net", "count": 1, "needs": {"fiber": 12, "stick": 2}},
	{"id": "bow", "out": "bow", "count": 1, "needs": {"stick": 3, "fiber": 6}},
	{"id": "arrow", "out": "arrow", "count": 5, "needs": {"stick": 1, "flint": 1, "fiber": 1}},
	{"id": "wooden_club", "out": "wooden_club", "count": 1, "needs": {"log": 2}},
	{"id": "flint_spear", "out": "flint_spear", "count": 1, "needs": {"stick": 2, "flint": 3, "fiber": 2}},
	{"id": "stone_club", "out": "stone_club", "count": 1, "needs": {"log": 1, "stone": 4, "fiber": 2}},
	{"id": "hide_hood", "out": "hide_hood", "count": 1, "needs": {"hide": 3, "fiber": 4}},
	{"id": "hide_vest", "out": "hide_vest", "count": 1, "needs": {"hide": 6, "fiber": 6}},
	{"id": "hide_leggings", "out": "hide_leggings", "count": 1, "needs": {"hide": 4, "fiber": 4}},
	{"id": "farm_plot", "out": "farm_plot", "count": 1, "needs": {"stick": 4}, "tool": "hoe"},
	{"id": "cooked_fish", "out": "cooked_fish", "count": 1, "needs": {"raw_fish": 1}, "station": "campfire", "skill": "cooking", "level": 1, "xp": 30},
	{"id": "cooked_meat", "out": "cooked_meat", "count": 1, "needs": {"raw_meat": 1}, "station": "campfire", "skill": "cooking", "level": 1, "xp": 35},
	{"id": "grilled_trout", "out": "grilled_trout", "count": 1, "needs": {"silver_trout": 1}, "station": "campfire", "skill": "cooking", "level": 3, "xp": 55},
	{"id": "salmon_supper", "out": "salmon_supper", "count": 1, "needs": {"river_salmon": 1, "sage": 1}, "station": "campfire", "skill": "cooking", "level": 8, "xp": 95},
	{"id": "flatbread", "out": "flatbread", "count": 1, "needs": {"wheat": 3}, "station": "campfire", "skill": "cooking", "level": 5, "xp": 50},
	{"id": "roast_potato", "out": "roast_potato", "count": 1, "needs": {"potato": 2}, "station": "campfire", "skill": "cooking", "level": 2, "xp": 45},
	{"id": "carrot_soup", "out": "carrot_soup", "count": 1, "needs": {"carrot": 3}, "station": "campfire", "skill": "cooking", "level": 4, "xp": 60},
	{"id": "omelette", "out": "omelette", "count": 1, "needs": {"egg": 2}, "station": "campfire", "skill": "cooking", "level": 6, "xp": 65},
	{"id": "cheese", "out": "cheese", "count": 1, "needs": {"milk": 2}, "station": "campfire", "skill": "cooking", "level": 7, "xp": 60},
	{"id": "corn_bread", "out": "corn_bread", "count": 1, "needs": {"corn": 2, "egg": 1}, "station": "campfire", "skill": "cooking", "level": 9, "xp": 85},
	{"id": "meat_stew", "out": "meat_stew", "count": 1, "needs": {"raw_meat": 2, "carrot": 1, "potato": 1}, "station": "campfire", "skill": "cooking", "level": 11, "xp": 110},
	{"id": "pumpkin_pie", "out": "pumpkin_pie", "count": 1, "needs": {"pumpkin": 1, "wheat": 3, "egg": 1}, "station": "campfire", "skill": "cooking", "level": 14, "xp": 140},
	{"id": "cake", "out": "cake", "count": 1, "needs": {"wheat": 4, "egg": 2, "milk": 1, "berries": 4}, "station": "campfire", "skill": "cooking", "level": 17, "xp": 170},
	{"id": "feast", "out": "feast", "count": 1, "needs": {"cooked_meat": 2, "roast_potato": 1, "corn": 2, "cheese": 1, "pumpkin_pie": 1}, "station": "campfire", "skill": "cooking", "level": 22, "xp": 300},
	{"id": "wool_coat", "out": "wool_coat", "count": 1, "needs": {"wool": 8, "fiber": 6}},
	{"id": "raft", "out": "raft", "count": 1, "needs": {"log": 14, "fiber": 12}},
	{"id": "sail_boat", "out": "sail_boat", "count": 1, "needs": {"log": 40, "hide": 12, "fiber": 20, "iron_bar": 4}},
	{"id": "motor_boat", "out": "motor_boat", "count": 1, "needs": {"steel_plate": 16, "clockwork_gear": 6, "copper_wire": 12, "glass": 2}},
	{"id": "motorcar", "out": "motorcar", "count": 1, "needs": {"steel_plate": 18, "steel_bar": 8, "clockwork_gear": 6, "copper_wire": 10, "hide": 6}},
	{"id": "lunar_blade", "out": "lunar_blade", "count": 1, "needs": {"moonstone": 24, "light_alloy": 6}},
	{"id": "lunar_suit", "out": "lunar_suit", "count": 1, "needs": {"moonstone": 20, "helium": 8, "light_alloy": 8}},
]


static func find(id: String) -> Dictionary:
	for r in ALL:
		if r["id"] == id:
			return r
	return {}


static func can_craft(r: Dictionary, inv: Inventory, near_campfire: bool, skills: Skills, research: Research = null) -> bool:
	if r.is_empty():
		return false
	if research != null and not research.recipe_unlocked(r["id"]):
		return false
	if r.get("station", "") == "campfire" and not near_campfire:
		return false
	if r.has("tool") and not inv.has_tool(r["tool"]):
		return false
	if r.has("skill") and skills.level(r["skill"]) < r.get("level", 1):
		return false
	for id in r["needs"]:
		if inv.count(id) < r["needs"][id]:
			return false
	return true


## Crafting XP for making one of these by hand (cooking pays its own skill instead).
static func craft_xp(r: Dictionary) -> int:
	if r.has("skill"):
		return 0
	var n := 0
	for id in r["needs"]:
		n += int(r["needs"][id])
	return n * 3


## How many times over the bag's materials would make this.
static func times(r: Dictionary, inv: Inventory) -> int:
	var n := 1 << 20
	for id in r["needs"]:
		n = mini(n, inv.count(id) / int(r["needs"][id]))
	return n


## Takes the materials and gives the result, or changes nothing at all when something is short or the
## bag has no room for it. Checks only materials and room (callers check the rest).
static func craft(r: Dictionary, inv: Inventory, out_id := "") -> bool:
	for id in r["needs"]:
		if inv.count(id) < r["needs"][id]:
			return false
	var made: String = out_id if out_id != "" else r["out"]
	if not inv.fits({made: r["count"]}, r["needs"]):
		return false
	for id in r["needs"]:
		inv.remove(id, r["needs"][id])
	inv.add(made, r["count"])
	return true
