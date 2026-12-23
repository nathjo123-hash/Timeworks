class_name Creatures
extends RefCounted
## Every creature type. temper: "flee" runs from you, "defend" fights back when hit,
## "hostile" attacks anyone who comes close to its home.

const TYPES := {
	"deer": {"name": "Deer", "temper": "flee", "hp": 20, "hit": 0, "level": 1, "speed": 4.8,
		"drops": {"raw_meat": 2, "hide": 2}, "colour": Color(0.62, 0.42, 0.24), "size": 1.0},
	"boar": {"name": "Boar", "temper": "defend", "hp": 30, "hit": 5, "level": 3, "speed": 4.2,
		"drops": {"raw_meat": 3, "hide": 1}, "colour": Color(0.35, 0.26, 0.2), "size": 0.85},
	"dire_wolf": {"name": "Dire wolf", "temper": "hostile", "hp": 35, "hit": 6, "level": 6, "speed": 5.2,
		"drops": {"raw_meat": 1, "hide": 2}, "colour": Color(0.42, 0.42, 0.45), "size": 1.0},
	"rift_raptor": {"name": "Rift raptor", "temper": "hostile", "hp": 50, "hit": 9, "level": 12, "speed": 6.0,
		"drops": {"raw_meat": 2, "ember_shard": 1}, "colour": Color(0.35, 0.55, 0.3), "size": 1.0},
	"sabre_tooth": {"name": "Sabre-tooth", "temper": "hostile", "hp": 60, "hit": 10, "level": 14, "speed": 5.6,
		"drops": {"raw_meat": 2, "hide": 3}, "colour": Color(0.8, 0.6, 0.3), "size": 1.2},
	"cave_bear": {"name": "Cave bear", "temper": "hostile", "hp": 90, "hit": 14, "level": 20, "speed": 4.3,
		"drops": {"raw_meat": 4, "hide": 4}, "colour": Color(0.3, 0.2, 0.14), "size": 1.5},
	"bandit": {"name": "Bandit", "temper": "hostile", "hp": 45, "hit": 8, "level": 10, "speed": 4.6,
		"drops": {"copper_ore": 2, "hide": 1}, "colour": Color(0.3, 0.22, 0.2), "size": 1.0},
	"troll": {"name": "Troll", "temper": "hostile", "hp": 130, "hit": 16, "level": 22, "speed": 3.8,
		"drops": {"tin_ore": 3, "raw_meat": 3}, "colour": Color(0.4, 0.5, 0.38), "size": 1.0},
	"stone_golem": {"name": "Stone golem", "temper": "hostile", "hp": 160, "hit": 18, "level": 26, "speed": 3.2,
		"drops": {"rune_shard": 2}, "colour": Color(0.5, 0.5, 0.52), "size": 1.0},
}
## Others that turn up for their own reasons: raiders (see Raids), and what lives on the Moon.
const FOES := {
	"raider": {"name": "Raider", "temper": "hostile", "hp": 60, "hit": 11, "level": 16, "speed": 4.8, "drops": {"coin": 4}, "colour": Color(0.3, 0.2, 0.2), "size": 1.0},
	"rogue_bot": {"name": "Rogue robot", "temper": "hostile", "hp": 85, "hit": 14, "level": 24, "speed": 4.2, "drops": {"copper_wire": 2}, "colour": Color(0.5, 0.52, 0.56), "size": 1.0},
	"moon_crawler": {"name": "Moon crawler", "temper": "hostile", "hp": 140, "hit": 17, "level": 30, "speed": 4.4, "drops": {"moonstone": 2}, "colour": Color(0.75, 0.78, 0.85), "size": 0.8},
}
## Which hostile guards each danger ring.
const RING_GUARDIANS := {1: "dire_wolf", 2: "sabre_tooth", 3: "cave_bear"}

const AGGRO := 10.0          # hostiles notice you this close
const LEASH := 18.0          # and give up this far from home
const WANDER := 6.0
const FLEE_RANGE := 7.0
const ATTACK_RANGE := 1.9
const WINDUP := 0.6          # the creature rears up this long before the hit lands
const ATTACK_COOLDOWN := 1.4
const RESPAWN := 300.0


static func info(type: String) -> Dictionary:
	for table in [TYPES, Livestock.TYPES, FOES]:
		if table.has(type):
			return table[type]
	return Bosses.info(type)


static func is_hostile(type: String) -> bool:
	return info(type).get("temper", "") == "hostile"
