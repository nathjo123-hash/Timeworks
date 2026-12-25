class_name Trophies
extends RefCounted
## Goals to aim at, each with a cup for the shelf at home and a few coins. tier: 0 bronze, 1 silver, 2 gold.
## A trophy is won when a fact reaches its number; the facts are gathered by main.

const ALL := [
	{"id": "axe", "name": "First swing", "text": "Cut 25 logs", "fact": "log", "min": 25, "tier": 0},
	{"id": "wood", "name": "Forester", "text": "Cut 1,000 logs", "fact": "log", "min": 1000, "tier": 1},
	{"id": "hunter", "name": "Hunter", "text": "Win 50 fights", "fact": "kills", "min": 50, "tier": 0},
	{"id": "slayer", "name": "Champion", "text": "Win 500 fights", "fact": "kills", "min": 500, "tier": 1},
	{"id": "boss1", "name": "Giant slayer", "text": "Beat a great enemy", "fact": "bosses", "min": 1, "tier": 0},
	{"id": "boss9", "name": "Ring by ring", "text": "Beat all nine great enemies", "fact": "bosses", "min": 9, "tier": 2},
	{"id": "tribe30", "name": "A proper village", "text": "30 people in your tribe", "fact": "people", "min": 30, "tier": 0},
	{"id": "tribe200", "name": "Metropolis", "text": "200 people in your tribe", "fact": "people", "min": 200, "tier": 2},
	{"id": "bronze", "name": "Out of the cave", "text": "Reach the Bronze Age", "fact": "age", "min": 2, "tier": 0},
	{"id": "industry", "name": "Full steam", "text": "Reach the Industrial Age", "fact": "age", "min": 6, "tier": 1},
	{"id": "space", "name": "Reach for the stars", "text": "Reach the Space Age", "fact": "age", "min": 9, "tier": 2},
	{"id": "fish", "name": "Tight lines", "text": "Land 25 catches", "fact": "catch", "min": 25, "tier": 0},
	{"id": "rare", "name": "The one that didn't get away", "text": "Catch all four rare fish", "fact": "rare_kinds", "min": 4, "tier": 2},
	{"id": "dive", "name": "Deep breath", "text": "Open a sunken chest", "fact": "sunken", "min": 1, "tier": 0},
	{"id": "dives", "name": "Salvage crew", "text": "Open 6 sunken chests", "fact": "sunken", "min": 6, "tier": 1},
	{"id": "isle", "name": "X marks the spot", "text": "Open 3 buried chests", "fact": "isles", "min": 3, "tier": 1},
	{"id": "pages", "name": "Ada's reader", "text": "Find every page of the journal", "fact": "pages", "min": 10, "tier": 2},
	{"id": "ruins", "name": "Stone reader", "text": "Read all five old ruins", "fact": "ruins", "min": 5, "tier": 1},
	{"id": "mystery", "name": "Case closed", "text": "Find every clue", "fact": "clues", "min": 10, "tier": 2},
	{"id": "tales", "name": "Good neighbour", "text": "See 5 stories through to the end", "fact": "tales", "min": 5, "tier": 1},
	{"id": "brew", "name": "Bubble bubble", "text": "Brew 10 potions", "fact": "brew", "min": 10, "tier": 0},
	{"id": "caravan", "name": "On the road", "text": "Bring 5 caravans home", "fact": "caravan", "min": 5, "tier": 1},
	{"id": "master", "name": "Master of one", "text": "Reach level 50 in a skill", "fact": "best_skill", "min": 50, "tier": 2},
	{"id": "ending", "name": "The end, or not", "text": "Finish the story", "fact": "endings", "min": 1, "tier": 2},
]
const PAY := [25, 80, 250]
const TIER := ["Bronze", "Silver", "Gold"]


## Trophies whose number has been reached but that haven't been won yet.
static func fresh(won: Array, facts: Dictionary) -> Array:
	return ALL.filter(func(t: Dictionary) -> bool: return not won.has(t["id"]) and int(facts.get(t["fact"], 0)) >= int(t["min"]))


static func find(id: String) -> Dictionary:
	for t in ALL:
		if t["id"] == id:
			return t
	return {}


## What goes on the shelf: the tier of each one won.
static func shelf(won: Array) -> Array:
	return won.filter(func(id) -> bool: return not find(str(id)).is_empty()).map(func(id) -> int: return int(find(str(id))["tier"]))
