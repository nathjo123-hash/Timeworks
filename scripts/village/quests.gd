class_name Quests
extends RefCounted
## Jobs villagers give you: bring items, hunt creatures, build something, or reach a skill level.
## Up to MAX are open at once. Each morning the empty slots fill with new ones that suit your age.
## A quest: {id, giver, kind, target, amount, start, reward, told}. "start" is the kill or building
## count when it was given (hunts and builds only count what you do after that).

const MAX := 3
const KINDS := ["fetch", "hunt", "build", "skill"]
## Coins per quest, before the age bonus.
const REWARD := {"fetch": 8, "hunt": 12, "build": 10, "skill": 15}

## Items villagers ask for, by the age they belong to, with how many.
const FETCH := {
	1: {"log": 10, "berries": 12, "cooked_fish": 5, "fiber": 15, "stone": 12, "flint": 8, "cooked_meat": 4, "hide": 3},
	2: {"clay": 10, "brick": 8, "copper_bar": 4, "tin_bar": 3, "charcoal": 8, "bronze_bar": 3},
	3: {"iron_bar": 4, "rune_shard": 2, "flatbread": 6},
	4: {"bread": 6, "steel_bar": 3, "flour": 6},
	5: {"clockwork_gear": 4, "steel_bar": 5},
	6: {"coal": 15, "steel_plate": 4, "piston": 1},
	7: {"copper_wire": 10, "magnet": 2},
	8: {"cement": 8, "glass": 6, "circuit_board": 2, "asphalt": 6},
	9: {"silicon": 6, "processor": 1, "light_alloy": 2, "rocket_fuel": 4},
}
const PLURALS := {"Deer": "Deer", "Dire wolf": "Dire wolves"}
## Skills anyone can train from the start (the others count once you have some XP in them).
const OPEN_SKILLS := ["woodcutting", "mining", "fishing", "farming", "cooking", "combat", "crafting"]
const INTROS := {
	"fetch": ["We're running short.", "Could you help me out?", "I've got a job for you.", "The stores are looking thin."],
	"hunt": ["Something's been prowling near the fields.", "The hunters need a hand.", "Folk are scared to go out.", "We need meat and hides."],
	"build": ["The village could do with this.", "I've been dreaming of this for ages.", "It would make life easier.", "Everyone keeps asking for one."],
	"skill": ["Show the young ones how it's done.", "Practice makes perfect.", "I'd love to see you get better.", "Teach me when you've mastered it."],
}

var list: Array = []
var next_id := 1
var last_fill_day := -1


## What the game knows that quests need: {inv, state, skills, research, age, kills (type -> count),
## built (Callable type -> count), villagers (Array of names)}.
static func context(inv: Inventory, state: WorldState, skills: Skills, research: Research, age: int,
		kills: Dictionary, built: Callable, villagers: Array) -> Dictionary:
	return {"inv": inv, "state": state, "skills": skills, "research": research, "age": age,
		"kills": kills, "built": built, "villagers": villagers}


## Tops the open quests up to MAX, once per day (and straight away when there are none yet).
func fill(day: int, ctx: Dictionary, rng: RandomNumberGenerator) -> int:
	if (ctx["villagers"] as Array).is_empty():
		return 0
	if day == last_fill_day and not list.is_empty():
		return 0
	last_fill_day = day
	var added := 0
	var tries := 0
	while list.size() < MAX and tries < 20:
		tries += 1
		var q := make(_kind_to_add(rng), ctx, rng)
		if q.is_empty() or _clashes(q):
			continue
		q["id"] = next_id
		next_id += 1
		list.append(q)
		added += 1
	return added


## Prefers kinds not open yet, so the board stays varied.
func _kind_to_add(rng: RandomNumberGenerator) -> String:
	var open := list.map(func(q): return q["kind"])
	var fresh := KINDS.filter(func(k): return not open.has(k))
	var pool: Array = fresh if not fresh.is_empty() else KINDS
	return pool[rng.randi() % pool.size()]


func _clashes(q: Dictionary) -> bool:
	for o in list:
		if o["kind"] == q["kind"] and o["target"] == q["target"]:
			return true
	return false


## A new quest of this kind for the current age, or {} when none fits.
static func make(kind: String, ctx: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var age: int = ctx["age"]
	var names: Array = ctx["villagers"]
	var q := {"kind": kind, "giver": names[rng.randi() % names.size()] if not names.is_empty() else "",
		"reward": REWARD[kind] * (1 + age), "told": false, "start": 0,
		"intro": INTROS[kind][rng.randi() % INTROS[kind].size()]}
	match kind:
		"fetch":
			var pool := fetch_pool(age)
			var id: String = pool.keys()[rng.randi() % pool.size()]
			q["target"] = id
			q["amount"] = int(ceil(float(pool[id]) * rng.randf_range(1.0, 1.5)))
		"hunt":
			var pool := hunt_pool(age)
			var id: String = pool[rng.randi() % pool.size()]
			q["target"] = id
			q["amount"] = clampi(4 - int(Creatures.TYPES[id]["level"]) / 4, 1, 4)
			q["start"] = int((ctx["kills"] as Dictionary).get(id, 0))
			q["reward"] += int(Creatures.TYPES[id]["level"]) * 2
		"build":
			var pool := build_pool(ctx["research"], age)
			if pool.is_empty():
				return {}
			var id: String = pool[rng.randi() % pool.size()]
			q["target"] = id
			q["amount"] = build_amount(id)
			q["start"] = int((ctx["built"] as Callable).call(id))
		"skill":
			var sk: Skills = ctx["skills"]
			var pool := []
			for n in Skills.NAMES:
				if sk.level(n) < Skills.MAX_LEVEL and (OPEN_SKILLS.has(n) or sk.xp(n) > 0):
					pool.append(n)
			if pool.is_empty():
				return {}
			var n: String = pool[rng.randi() % pool.size()]
			var lvl := sk.level(n)
			q["target"] = n
			q["amount"] = mini(Skills.MAX_LEVEL, lvl + (3 if lvl < 15 else (2 if lvl < 30 else 1)))
	return q


## Items for this age and the two before it.
static func fetch_pool(age: int) -> Dictionary:
	var out := {}
	for a in range(maxi(1, age - 2), age + 1):
		for id in FETCH.get(a, {}):
			out[id] = FETCH[a][id]
	return out


## Creatures a tribe of this age can take on: deer and boar early, bears and golems later.
static func hunt_pool(age: int) -> Array:
	var top := 4 + age * 3
	var out := []
	for id in Creatures.TYPES:
		var lvl := int(Creatures.TYPES[id]["level"])
		if lvl <= top and lvl >= top - 14:
			out.append(id)
	return out if not out.is_empty() else ["deer"]


## Pieces research has opened, best of all the ones from this age.
static func build_pool(research: Research, age: int) -> Array:
	var all := BuildPieces.available(research, age).filter(func(id: String) -> bool:
		return not BuildPieces.is_zone(id) and not BuildPieces.is_path(id) and not BuildPieces.is_brush(id))
	var newest := all.filter(func(id: String) -> bool:
		var by := Research.unlocked_by("pieces", id)
		return by != "" and int(Research.node(by)["age"]) == age)
	return newest if not newest.is_empty() else all


static func build_amount(id: String) -> int:
	var p := BuildPieces.get_piece(id)
	match p.get("layer", ""):
		"floor", "wall", "track":
			return 4
	return 1


## How far along a quest is (compare with its amount).
static func progress(q: Dictionary, ctx: Dictionary) -> int:
	match q["kind"]:
		"fetch":
			return Cost.count(q["target"], ctx["inv"], ctx["state"])
		"hunt":
			return int((ctx["kills"] as Dictionary).get(q["target"], 0)) - int(q["start"])
		"build":
			return int((ctx["built"] as Callable).call(q["target"])) - int(q["start"])
		"skill":
			return (ctx["skills"] as Skills).level(q["target"])
	return 0


static func is_done(q: Dictionary, ctx: Dictionary) -> bool:
	return progress(q, ctx) >= int(q["amount"])


## "Bring me 12 Logs", "Hunt 2 Dire wolves", "Build a Kiln", "Reach Mining 12".
static func describe(q: Dictionary) -> String:
	var n := int(q["amount"])
	match q["kind"]:
		"fetch":
			return "Bring me %d %s" % [n, ItemDB.item_name(q["target"])]
		"hunt":
			var name: String = Creatures.TYPES[q["target"]]["name"]
			if n > 1:
				name = PLURALS.get(name, name + "s")
			return "Hunt %d %s" % [n, name]
		"build":
			var piece: String = BuildPieces.PIECES[q["target"]]["name"]
			return "Build %s" % (("a " + piece.to_lower()) if n == 1 else "%d %ss" % [n, piece.to_lower()])
		"skill":
			return "Reach %s %d" % [str(q["target"]).capitalize(), n]
	return ""


func find(id: int) -> int:
	for i in list.size():
		if int(list[i]["id"]) == id:
			return i
	return -1


## Hands a finished quest in (fetch quests take the items, from the bag first). Returns the coins
## earned, or 0 when it isn't done.
func claim(id: int, ctx: Dictionary) -> int:
	var i := find(id)
	if i < 0 or not is_done(list[i], ctx):
		return 0
	var q: Dictionary = list[i]
	if q["kind"] == "fetch" and not Cost.pay({q["target"]: int(q["amount"])}, ctx["inv"], ctx["state"]):
		return 0
	list.remove_at(i)
	return int(q["reward"])


## Turns a quest down. A different one takes its place.
func skip(id: int, ctx: Dictionary, rng: RandomNumberGenerator) -> void:
	var i := find(id)
	if i < 0:
		return
	var old: Dictionary = list[i]
	list.remove_at(i)
	for t in 10:
		var q := make(KINDS[rng.randi() % KINDS.size()], ctx, rng)
		if q.is_empty() or _clashes(q) or (q["kind"] == old["kind"] and q["target"] == old["target"]):
			continue
		q["id"] = next_id
		next_id += 1
		list.insert(i, q)
		return


func to_data() -> Dictionary:
	return {"list": list.duplicate(true), "next": next_id, "day": last_fill_day}


func from_data(d: Dictionary) -> void:
	list.clear()
	for q in d.get("list", []):
		if q is Dictionary and _valid(q):
			var c: Dictionary = q.duplicate(true)
			c["id"] = int(c["id"])
			c["amount"] = int(c["amount"])
			c["start"] = int(c.get("start", 0))
			c["reward"] = int(c.get("reward", 0))
			list.append(c)
	next_id = int(d.get("next", 1))
	last_fill_day = int(d.get("day", -1))


static func _valid(q: Dictionary) -> bool:
	if not (q.has("id") and q.has("kind") and q.has("target") and q.has("amount")):
		return false
	match str(q["kind"]):
		"fetch":
			return ItemDB.exists(str(q["target"]))
		"hunt":
			return Creatures.TYPES.has(str(q["target"]))
		"build":
			return BuildPieces.PIECES.has(str(q["target"]))
		"skill":
			return Skills.NAMES.has(str(q["target"]))
	return false
