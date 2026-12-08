class_name Factory
extends RefCounted
## Factory machines on the belt grid: miners on ore, and smelters, constructors and assemblers that run
## one set recipe nonstop, taking from belts and putting onto them. They need power: a steam engine close
## by, or the electric grid (twice as fast). They only run while the game is open.
## State lives in the structure: recipe, buf {item: count} (inputs held), made {item: count} (waiting to
## go out the front), t (seconds of work done), power (0, STEAM or ELECTRIC; refreshed by the view),
## ore (what a miner digs).

const TYPES := ["miner", "smelter", "constructor", "assembler"]
## Ore props a miner can stand on, and what it digs from them.
const MINEABLE := {"rock": "stone", "copper_rock": "copper_ore", "tin_rock": "tin_ore", "iron_rock": "iron_ore", "coal_rock": "coal"}
## How close an ore rock must be to a miner's square centre.
const ORE_REACH := 1.8
## Seconds a miner takes per item at speed 1.
const MINE_TIME := 4.0
const STEAM := 1.0
const ELECTRIC := 2.0
## Most finished items a machine keeps waiting before it stops.
const BUFFER := 10
## Inputs held, as a number of recipe batches.
const BATCHES := 2

## Times are seconds at speed 1 (steam). Electricity halves them.
const RECIPES := {
	"m_copper_bar": {"machine": "smelter", "in": {"copper_ore": 1}, "out": {"copper_bar": 1}, "time": 4.0},
	"m_tin_bar": {"machine": "smelter", "in": {"tin_ore": 1}, "out": {"tin_bar": 1}, "time": 4.0},
	"m_iron_bar": {"machine": "smelter", "in": {"iron_ore": 1}, "out": {"iron_bar": 1}, "time": 6.0},
	"m_glass": {"machine": "smelter", "in": {"stone": 2}, "out": {"glass": 1}, "time": 6.0},
	"m_copper_wire": {"machine": "constructor", "in": {"copper_bar": 1}, "out": {"copper_wire": 2}, "time": 4.0},
	"m_steel_plate": {"machine": "constructor", "in": {"steel_bar": 2}, "out": {"steel_plate": 3}, "time": 8.0},
	"m_cement": {"machine": "constructor", "in": {"stone": 3}, "out": {"cement": 1}, "time": 6.0},
	"m_charcoal": {"machine": "constructor", "in": {"log": 2}, "out": {"charcoal": 1}, "time": 4.0},
	"m_gunpowder": {"machine": "constructor", "in": {"charcoal": 2}, "out": {"gunpowder": 1}, "time": 4.0},
	"m_steel_bar": {"machine": "assembler", "in": {"iron_bar": 1, "coal": 1}, "out": {"steel_bar": 1}, "time": 8.0},
	"m_bronze_bar": {"machine": "assembler", "in": {"copper_bar": 2, "tin_bar": 1}, "out": {"bronze_bar": 3}, "time": 8.0},
	"m_clockwork_gear": {"machine": "assembler", "in": {"steel_bar": 1, "bronze_bar": 1}, "out": {"clockwork_gear": 2}, "time": 10.0},
	"m_piston": {"machine": "assembler", "in": {"steel_plate": 2, "clockwork_gear": 2}, "out": {"piston": 1}, "time": 20.0},
	"m_cartridge": {"machine": "assembler", "in": {"copper_bar": 1, "gunpowder": 2}, "out": {"cartridge": 6}, "time": 6.0},
	"m_circuit_board": {"machine": "assembler", "in": {"copper_wire": 3, "steel_plate": 1}, "out": {"circuit_board": 1}, "time": 20.0},
}


static func is_factory(type: String) -> bool:
	return TYPES.has(type)


static func recipe(id: String) -> Dictionary:
	return RECIPES.get(id, {})


static func recipes_for(type: String) -> Array:
	var out := []
	for id in RECIPES:
		if RECIPES[id]["machine"] == type:
			out.append(id)
	return out


## "2 Copper wire" for a recipe's outputs (or inputs, with key "in").
static func text(r: Dictionary, key := "out") -> String:
	var parts := []
	for id in r.get(key, {}):
		parts.append("%d %s" % [int(r[key][id]), ItemDB.item_name(id)])
	return ", ".join(parts)


static func _counts(s: Dictionary, key: String) -> Dictionary:
	var out := {}
	var raw = s.get(key, {})
	if raw is Dictionary:
		for id in raw:
			if int(raw[id]) > 0:
				out[str(id)] = int(raw[id])
	return out


static func held(s: Dictionary) -> Dictionary:
	return _counts(s, "buf")


static func made(s: Dictionary) -> Dictionary:
	return _counts(s, "made")


static func _total(d: Dictionary) -> int:
	var n := 0
	for id in d:
		n += int(d[id])
	return n


## The item a miner standing at pos would dig, from the props around it ([{type, pos}, ...]); "" if none.
static func ore_near(props: Array, pos: Vector3) -> String:
	var best := ""
	var best_d := ORE_REACH
	for p in props:
		if not MINEABLE.has(p["type"]):
			continue
		var d := Vector2(p["pos"].x - pos.x, p["pos"].z - pos.z).length()
		if d <= best_d:
			best_d = d
			best = MINEABLE[p["type"]]
	return best


## Picks what a machine makes. Hands back the inputs it was holding, as {item: count}.
static func set_recipe(s: Dictionary, id: String) -> Dictionary:
	var back := held(s)
	s["recipe"] = id
	s["buf"] = {}
	s["t"] = 0.0
	return back


## Would the machine take this item in now?
static func wants(s: Dictionary, id: String) -> bool:
	if s["type"] == "miner":
		return false
	var r := recipe(str(s.get("recipe", "")))
	if r.is_empty() or not r["in"].has(id):
		return false
	return int(held(s).get(id, 0)) < int(r["in"][id]) * BATCHES


## Machines take from any side but the front, which is where things come out.
static func accepts(s: Dictionary, cell: Vector2i, from: Vector2i, id: String) -> bool:
	if from == cell + Conveyors.dir_of(float(s.get("rot", 0.0))):
		return false
	return wants(s, id)


static func take(s: Dictionary, id: String) -> void:
	var b := held(s)
	b[id] = int(b.get(id, 0)) + 1
	s["buf"] = b


## How fast a machine at pos runs: the electric grid beats a steam engine nearby; 0 without either.
static func power_at(pos: Vector3, state: WorldState, points: Array) -> float:
	if Machine.powered(pos, state, points):
		return ELECTRIC
	for w in state.structures:
		if w["type"] == "steam_engine" and Gatherer._flat_dist(state.structure_position(w), pos) <= Machine.WHEEL_RANGE:
			return STEAM
	return 0.0


## Works out every machine's power. Slow-ish, so the view calls it about once a second.
static func refresh_power(state: WorldState, grid: Dictionary) -> void:
	var points := Machine.power_points(state)
	for cell in grid:
		var s: Dictionary = grid[cell]
		if is_factory(s["type"]):
			s["power"] = power_at(state.structure_position(s), state, points)


## What stops a machine, or "" when it is working.
static func problem(s: Dictionary) -> String:
	if float(s.get("power", 0.0)) <= 0.0:
		return "No power: build a steam engine close by, or bring the electric grid"
	if _total(made(s)) >= BUFFER:
		return "Full: nothing is taking what it makes"
	if s["type"] == "miner":
		return "" if str(s.get("ore", "")) != "" else "No ore under it"
	var r := recipe(str(s.get("recipe", "")))
	if r.is_empty():
		return "Pick something to make"
	var b := held(s)
	for id in r["in"]:
		if int(b.get(id, 0)) < int(r["in"][id]):
			return "Waiting for %s" % ItemDB.item_name(id)
	return ""


static func running(s: Dictionary) -> bool:
	return problem(s) == ""


## Moves one machine on by dt, then sends one finished item out of the front if something takes it.
static func tick_one(s: Dictionary, cell: Vector2i, grid: Dictionary, dt: float) -> void:
	if running(s):
		var speed := float(s.get("power", 0.0))
		var t := float(s.get("t", 0.0)) + dt * speed
		var m := made(s)
		if s["type"] == "miner":
			if t >= MINE_TIME:
				t -= MINE_TIME
				var ore := str(s["ore"])
				m[ore] = int(m.get(ore, 0)) + 1
		else:
			var r := recipe(str(s["recipe"]))
			if t >= float(r["time"]):
				t = 0.0
				var b := held(s)
				for id in r["in"]:
					b[id] = int(b[id]) - int(r["in"][id])
				s["buf"] = b
				for id in r["out"]:
					m[id] = int(m.get(id, 0)) + int(r["out"][id])
		s["t"] = t
		s["made"] = m
	_send_out(s, cell, grid, dt)


static func _send_out(s: Dictionary, cell: Vector2i, grid: Dictionary, dt: float) -> void:
	var m := made(s)
	if m.is_empty():
		return
	var t := float(s.get("out_t", 0.0)) + dt
	if t < Conveyors.OUT_EVERY:
		s["out_t"] = t
		return
	s["out_t"] = 0.0
	var to := cell + Conveyors.dir_of(float(s.get("rot", 0.0)))
	if not grid.has(to):
		return
	var id: String = m.keys()[0]
	if Conveyors.push(grid[to], to, cell, id):
		m[id] = int(m[id]) - 1
		if int(m[id]) <= 0:
			m.erase(id)
		s["made"] = m


## Moves finished items into a bag. Returns {item: count} taken.
static func collect(s: Dictionary, inv: Inventory) -> Dictionary:
	var m := made(s)
	var taken := {}
	for id in m.keys():
		var left := inv.add(id, int(m[id]))
		if int(m[id]) - left > 0:
			taken[id] = int(m[id]) - left
		if left > 0:
			m[id] = left
		else:
			m.erase(id)
	s["made"] = m
	return taken


## Everything inside a machine (handed back when it is removed).
static func contents(s: Dictionary) -> Dictionary:
	var out := held(s)
	var m := made(s)
	for id in m:
		out[id] = int(out.get(id, 0)) + int(m[id])
	return out
