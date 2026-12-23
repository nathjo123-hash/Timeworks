class_name Bosses
extends RefCounted
## One great enemy for each age, waiting in its own ring of stones. moves: "slam" (a circle to get out of),
## "charge" (a straight rush), "bolt" (things thrown at where you were), "call" (friends, once, at half health).
## loot is the prize for beating it the first time; after that it pays in coins and shards.

const ALL := {
	"mammoth": {"name": "Old Tusker", "age": 1, "hp": 260, "hit": 15, "level": 8, "speed": 3.6, "size": 2.3, "colour": Color(0.42, 0.28, 0.18), "moves": ["slam", "charge"],
		"loot": "tusker_cloak", "coins": 30, "bolt": Color(0.7, 0.5, 0.3), "text": "A mammoth older than the tribe. Step out of the circle when it rears."},
	"minotaur": {"name": "The Bronze Bull", "age": 2, "hp": 420, "hit": 19, "level": 14, "speed": 4.2, "size": 2.0, "colour": Color(0.45, 0.28, 0.2), "moves": ["charge", "slam"],
		"loot": "bull_hammer", "coins": 50, "bolt": Color(0.8, 0.5, 0.2), "text": "It lowers its head before it runs. Be somewhere else."},
	"spider": {"name": "The Weaver", "age": 3, "hp": 620, "hit": 22, "level": 20, "speed": 5.0, "size": 1.0, "colour": Color(0.16, 0.13, 0.17), "moves": ["bolt", "slam", "call"], "calls": "dire_wolf",
		"loot": "weaver_boots", "coins": 80, "bolt": Color(0.6, 0.95, 0.35), "text": "It spits, and it doesn't hunt alone."},
	"dragon": {"name": "Emberwing", "age": 4, "hp": 900, "hit": 28, "level": 26, "speed": 4.4, "size": 2.2, "colour": Color(0.55, 0.13, 0.1), "moves": ["bolt", "charge", "slam"],
		"loot": "dragon_blade", "coins": 120, "bolt": Color(1.0, 0.45, 0.1), "text": "Keep moving: its fire lands where you were."},
	"clock_knight": {"name": "The Clockwork Knight", "age": 5, "hp": 1200, "hit": 31, "level": 31, "speed": 4.6, "size": 1.9, "colour": Color(0.8, 0.62, 0.3), "moves": ["charge", "bolt", "slam"],
		"loot": "knight_shield", "coins": 160, "bolt": Color(1.0, 0.8, 0.35), "text": "Wound up long ago, and never told to stop."},
	"steam_brute": {"name": "The Boiler", "age": 6, "hp": 1600, "hit": 35, "level": 36, "speed": 3.6, "size": 2.0, "colour": Color(0.5, 0.33, 0.24), "moves": ["slam", "bolt", "call"], "calls": "bandit",
		"loot": "steam_fist", "coins": 220, "bolt": Color(1.0, 0.55, 0.2), "text": "Two tons of iron and bad temper."},
	"tesla_titan": {"name": "The Storm Titan", "age": 7, "hp": 2100, "hit": 39, "level": 40, "speed": 4.0, "size": 2.1, "colour": Color(0.42, 0.47, 0.56), "moves": ["bolt", "slam", "charge"],
		"loot": "storm_spear", "coins": 280, "bolt": Color(0.45, 0.75, 1.0), "text": "The air crackles before it strikes."},
	"rogue_machine": {"name": "Unit Zero", "age": 8, "hp": 2700, "hit": 42, "level": 44, "speed": 4.4, "size": 1.0, "colour": Color(0.3, 0.33, 0.3), "moves": ["bolt", "bolt", "charge", "slam"],
		"loot": "plasma_rifle", "coins": 360, "bolt": Color(1.0, 0.25, 0.2), "text": "A machine that decided it had had enough of orders."},
	"time_warden": {"name": "The Time Warden", "age": 9, "hp": 3400, "hit": 46, "level": 48, "speed": 5.0, "size": 2.0, "colour": Color(0.3, 0.2, 0.45), "moves": ["bolt", "slam", "charge", "call"], "calls": "rift_raptor",
		"loot": "warden_crown", "coins": 500, "bolt": Color(0.8, 0.45, 1.0), "text": "It has watched you since you crashed."},
}
const ORDER := ["mammoth", "minotaur", "spider", "dragon", "clock_knight", "steam_brute", "tesla_titan", "rogue_machine", "time_warden"]
const AGAIN_AFTER := 3600.0        # a beaten boss is back after three days, for the coins
const ARENA := 13.0
## Keys for bosses in the creature list, well away from any chunk.
const KEY_X := -9000


static func for_age(age: int) -> String:
	return ORDER[clampi(age, 1, ORDER.size()) - 1]


static func key(id: String) -> Vector2i:
	return Vector2i(KEY_X, ORDER.find(id))


## Creature facts in the shape Creatures.info gives.
static func info(id: String) -> Dictionary:
	if not ALL.has(id):
		return {}
	var d: Dictionary = ALL[id].duplicate()
	d["temper"] = "hostile"
	d["drops"] = {}
	return d


## Where a boss waits: further out each age, on dry and fairly level ground, away from caves and from the
## places in avoid (your buildings).
static func lair(gen: WorldGen, id: String, avoid := []) -> Vector3:
	var i := ORDER.find(id)
	var rng := RandomNumberGenerator.new()
	rng.seed = WorldGen.hash_chunk(gen.world_seed + 9901, i, 3)
	var best := Vector3.ZERO
	var best_score := INF
	var far := 130.0 + i * 85.0
	var turn := rng.randf() * TAU
	for k in 48:
		var a := turn + k * 0.61
		var r := far + (k % 6) * 14.0
		var x := cos(a) * r
		var z := sin(a) * r
		var h := gen.height(x, z)
		if h < WorldGen.SEA_LEVEL + 1.0:
			continue
		if avoid.any(func(q: Vector3) -> bool: return Vector2(q.x - x, q.z - z).length() < ARENA + 14.0):
			continue
		var side := WorldGen.CAVE_REGION * ChunkManager.CHUNK_SIZE
		var cave := gen.cave_in_region(floori(x / side), floori(z / side), ChunkManager.CHUNK_SIZE)
		if not cave.is_empty() and Vector2(cave["pos"].x - x, cave["pos"].z - z).length() < ARENA + 8.0:
			continue
		var rough := 0.0
		for c in 6:
			rough = maxf(rough, absf(gen.height(x + cos(c * TAU / 6.0) * 9.0, z + sin(c * TAU / 6.0) * 9.0) - h))
		var score := rough + k * 0.03
		if score < best_score:
			best_score = score
			best = Vector3(x, h, z)
	return best


## A boss is waiting unless you beat it lately.
static func is_waiting(state: WorldState, id: String) -> bool:
	return not state.beaten.has(id) or state.clock - float(state.beaten[id]) > AGAIN_AFTER


## What beating it gives: {item: count}. The prize only comes once.
static func reward(state: WorldState, id: String) -> Dictionary:
	var b: Dictionary = ALL[id]
	var out := {"coin": int(b["coins"]), "ember_shard" if int(b["age"]) < 3 else "rune_shard": 3 + int(b["age"])}
	if not state.beaten.has(id):
		out[b["loot"]] = 1
	return out
