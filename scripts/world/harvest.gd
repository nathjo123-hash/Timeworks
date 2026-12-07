class_name Harvest
extends RefCounted
## What each world prop gives when gathered, and what it needs.
## amount is [min, max]; deplete is the chance a success uses the node up; regrow in seconds;
## extra is {item: chance} for bonus finds; left is the prop shown while it regrows.

const RULES := {
	"stick": {"action": "Pick", "tool": "", "skill": "", "level": 1, "xp": 0, "item": "stick", "amount": [1, 1], "deplete": 1.0, "regrow": 90.0},
	"flint": {"action": "Pick", "tool": "", "skill": "", "level": 1, "xp": 0, "item": "flint", "amount": [1, 2], "deplete": 1.0, "regrow": 90.0},
	"fiber": {"action": "Pick", "tool": "", "skill": "", "level": 1, "xp": 0, "item": "fiber", "amount": [1, 2], "deplete": 1.0, "regrow": 90.0},
	"wild_wheat": {"action": "Pick", "tool": "", "skill": "farming", "level": 1, "xp": 8, "item": "wheat_seeds", "amount": [1, 2], "deplete": 1.0, "regrow": 90.0},
	"berry_bush": {"action": "Pick", "tool": "", "skill": "farming", "level": 1, "xp": 5, "item": "berries", "amount": [2, 4], "deplete": 1.0, "regrow": 120.0, "left": "bush"},
	"pine": {"action": "Chop", "tool": "axe", "skill": "woodcutting", "level": 1, "xp": 25, "item": "log", "amount": [1, 1], "deplete": 0.25, "regrow": 180.0, "left": "stump"},
	"dead_tree": {"action": "Chop", "tool": "axe", "skill": "woodcutting", "level": 1, "xp": 20, "item": "log", "amount": [1, 1], "deplete": 0.35, "regrow": 180.0, "left": "stump"},
	"palm": {"action": "Chop", "tool": "axe", "skill": "woodcutting", "level": 5, "xp": 30, "item": "log", "amount": [1, 1], "deplete": 0.2, "regrow": 180.0, "left": "stump"},
	"oak": {"action": "Chop", "tool": "axe", "skill": "woodcutting", "level": 10, "xp": 38, "item": "log", "amount": [1, 1], "deplete": 0.15, "regrow": 180.0, "left": "stump"},
	"rock": {"action": "Mine", "tool": "pick", "skill": "mining", "level": 1, "xp": 17, "item": "stone", "amount": [1, 1], "deplete": 0.35, "regrow": 120.0, "extra": {"flint": 0.2}},
	"ember_rock": {"action": "Mine", "tool": "pick", "skill": "mining", "level": 5, "xp": 45, "item": "ember_shard", "amount": [1, 1], "deplete": 0.5, "regrow": 600.0, "research": "ember_lore"},
	"copper_rock": {"action": "Mine", "tool": "pick", "skill": "mining", "level": 8, "xp": 40, "item": "copper_ore", "amount": [1, 2], "deplete": 0.4, "regrow": 400.0, "research": "prospecting"},
	"tin_rock": {"action": "Mine", "tool": "pick", "skill": "mining", "level": 10, "xp": 50, "item": "tin_ore", "amount": [1, 2], "deplete": 0.4, "regrow": 400.0, "research": "prospecting"},
	"iron_rock": {"action": "Mine", "tool": "pick", "skill": "mining", "level": 15, "xp": 70, "item": "iron_ore", "amount": [1, 2], "deplete": 0.4, "regrow": 500.0, "research": "iron_prospecting"},
	"coal_rock": {"action": "Mine", "tool": "pick", "skill": "mining", "level": 22, "xp": 110, "item": "coal", "amount": [1, 3], "deplete": 0.4, "regrow": 500.0, "research": "coal_mining"},
	"ruin": {"action": "Study", "tool": "", "skill": "arcana", "level": 1, "xp": 60, "item": "rune_shard", "amount": [1, 1], "deplete": 0.5, "regrow": 900.0, "research": "arcana_lore"},
	"clay_pit": {"action": "Dig", "tool": "hoe", "skill": "", "level": 1, "xp": 0, "item": "clay", "amount": [1, 2], "deplete": 0.3, "regrow": 150.0},
	"fishing_spot": {"action": "Fish", "tool": "spear", "skill": "fishing", "level": 1, "xp": 20, "item": "raw_fish", "amount": [1, 1], "deplete": 0.0, "regrow": 0.0},
}

const TOOL_NAMES := {"axe": "an axe", "pick": "a pick", "spear": "a fishing spear", "hoe": "a digging stick"}


static func rule(type: String) -> Dictionary:
	return RULES.get(type, {})


static func success_chance(level: int, required: int) -> float:
	return clampf(0.35 + 0.02 * (level - required), 0.25, 0.95)


static func is_instant(r: Dictionary) -> bool:
	return r.get("tool", "") == "" and r.get("deplete", 0.0) >= 1.0
