class_name Machine
extends RefCounted
## Running a kiln, furnace or anvil. State lives in the structure's own dictionary so it saves with it:
## job (recipe id or ""), left (seconds), out ({item: count} waiting), xp_skill and xp (pending reward).
## Nothing is ever lost: a finished batch waits in the machine until it is collected.


static func is_machine(type: String) -> bool:
	return BuildPieces.MACHINES.has(type)


static func job(s: Dictionary) -> String:
	return str(s.get("job", ""))


static func busy(s: Dictionary) -> bool:
	return job(s) != ""


static func waiting(s: Dictionary) -> Dictionary:
	var out := {}
	var raw = s.get("out", {})
	if raw is Dictionary:
		for id in raw:
			if int(raw[id]) > 0:
				out[str(id)] = int(raw[id])
	return out


## "" when the recipe can start here with what is in the bag, otherwise why not.
static func why_not(s: Dictionary, recipe: String, inv: Inventory, skills: Skills) -> String:
	var r := Smelting.find(recipe)
	if r.is_empty() or r["machine"] != s.get("type", ""):
		return "This can't make that"
	if busy(s):
		return "Already working"
	if not waiting(s).is_empty():
		return "Collect the finished batch first"
	return Smelting.why_not(recipe, inv, skills)


static func start(s: Dictionary, recipe: String, inv: Inventory, skills: Skills) -> bool:
	if why_not(s, recipe, inv, skills) != "":
		return false
	if not Smelting.start(recipe, inv, skills):
		return false
	s["job"] = recipe
	s["left"] = float(Smelting.find(recipe)["time"])
	return true


## A waterwheel within this many metres drives a machine's trip hammer and bellows.
const WHEEL_RANGE := 12.0
const WHEEL_BOOST := 2.0


## A steam engine drives machines nearby too, a little harder than a waterwheel, and needs no water.
const ENGINE_BOOST := 2.5


## Electricity: a generator powers anything within POWER_RANGE, and power poles carry it on. A pole joins
## the grid when it stands within POLE_REACH of a generator or of another pole that is already on it.
const ELECTRIC_BOOST := 3.0
const POWER_RANGE := 10.0
const POLE_REACH := 14.0


## Where power can be drawn from: every generator, and every pole linked to one. Pure; recomputed on demand.
static func power_points(state: WorldState) -> Array:
	var on: Array = []
	var poles: Array = []
	for w in state.structures:
		if w["type"] == "generator":
			on.append(state.structure_position(w))
		elif w["type"] == "power_pole":
			poles.append(state.structure_position(w))
	var i := 0
	while i < on.size():
		var src: Vector3 = on[i]
		for k in range(poles.size() - 1, -1, -1):
			if Gatherer._flat_dist(src, poles[k]) <= POLE_REACH:
				on.append(poles[k])
				poles.remove_at(k)
		i += 1
	return on


## True when pos is close enough to a generator or a linked pole. Pass points to reuse a computed grid.
static func powered(pos: Vector3, state: WorldState, points = null) -> bool:
	var pts: Array = points if points != null else power_points(state)
	for p in pts:
		if Gatherer._flat_dist(p, pos) <= POWER_RANGE:
			return true
	return false


## How fast a machine works: the best boost from the grid, a steam engine or a waterwheel close by, otherwise 1.
static func boost(s: Dictionary, state: WorldState) -> float:
	var at := state.structure_position(s)
	if powered(at, state):
		return ELECTRIC_BOOST
	var best := 1.0
	for w in state.structures:
		var b := 1.0
		if w["type"] == "waterwheel":
			b = WHEEL_BOOST
		elif w["type"] == "steam_engine":
			b = ENGINE_BOOST
		if b > best and Gatherer._flat_dist(state.structure_position(w), at) <= WHEEL_RANGE:
			best = b
	return best


## Moves the job on. Returns true on the frame it finishes. boost > 1 works faster.
static func tick(s: Dictionary, delta: float, boost := 1.0) -> bool:
	if not busy(s):
		return false
	s["left"] = float(s.get("left", 0.0)) - delta * boost
	if float(s["left"]) > 0.0:
		return false
	var r := Smelting.find(job(s))
	var out := waiting(s)
	for id in r.get("out", {}):
		out[id] = int(out.get(id, 0)) + int(r["out"][id])
	s["out"] = out
	s["xp_skill"] = r.get("skill", "")
	s["xp"] = int(s.get("xp", 0)) + int(r.get("xp", 0))
	s["job"] = ""
	s["left"] = 0.0
	return true


static func fraction(s: Dictionary) -> float:
	if not busy(s):
		return 0.0
	var total := float(Smelting.find(job(s)).get("time", 1.0))
	return clampf(1.0 - float(s.get("left", 0.0)) / total, 0.0, 1.0)


## Moves what fits into the bag. The player earns the XP when the batch is fully collected.
## Returns {taken: {item: count}, xp_skill, xp} (xp is 0 until everything is out).
static func collect(s: Dictionary, inv: Inventory) -> Dictionary:
	var out := waiting(s)
	var taken := {}
	for id in out.keys():
		var left := inv.add(id, int(out[id]))
		var got: int = int(out[id]) - left
		if got > 0:
			taken[id] = got
		if left > 0:
			out[id] = left
		else:
			out.erase(id)
	s["out"] = out
	var result := {"taken": taken, "xp_skill": "", "xp": 0}
	if out.is_empty() and int(s.get("xp", 0)) > 0:
		result["xp_skill"] = str(s.get("xp_skill", ""))
		result["xp"] = int(s["xp"])
		s["xp"] = 0
	return result


## For smith villagers: starts a recipe paying from village chests. No skill needed, no XP earned.
static func start_from_stock(s: Dictionary, recipe: String, state: WorldState) -> bool:
	var r := Smelting.find(recipe)
	if r.is_empty() or r["machine"] != s.get("type", "") or busy(s) or not waiting(s).is_empty():
		return false
	if not Cost.pay(r["in"], Inventory.new(), state):
		return false
	s["job"] = recipe
	s["left"] = float(r["time"])
	return true


## Empties the finished batch without paying any XP (villagers do not level you).
static func take_output(s: Dictionary) -> Dictionary:
	var out := waiting(s)
	s["out"] = {}
	s["xp"] = 0
	return out


## What a smith tries to make on each machine, in order.
const SMITH_ORDER := {
	"blast_furnace": ["iron_bar"],
	"windmill": ["flour"],
	"furnace": ["bronze_bar", "tin_bar", "copper_bar"],
	"kiln": ["brick", "charcoal"],
}


## The first recipe a smith can start from what the village has stored ("" when none).
static func smith_pick(machine_type: String, state: WorldState) -> String:
	for id in SMITH_ORDER.get(machine_type, []):
		if Cost.have(Smelting.find(id)["in"], Inventory.new(), state):
			return id
	return ""
