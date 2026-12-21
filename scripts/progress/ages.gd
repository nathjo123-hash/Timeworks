class_name Ages
extends RefCounted
## The ages, the time machine part each one needs, and the age-up check.
## The time machine wreck is a structure; its "parts" field maps part id -> steps finished.

const AGES := [
	{"name": "Stone Age", "part": "ember_core", "village": 30},
	{"name": "Bronze Age", "part": "bronze_casing", "village": 50},
	{"name": "Iron Age", "part": "iron_frame", "village": 100},
	{"name": "Medieval Age", "part": "rune_lens", "village": 150},
	{"name": "Renaissance", "part": "clockwork_regulator", "village": 200},
	{"name": "Industrial Age", "part": "pressure_drive", "village": 300},
	{"name": "Electric Age", "part": "dynamo_coil", "village": 400},
	{"name": "Modern Age", "part": "navigation_computer", "village": 500},
	{"name": "Space Age", "part": "quantum_drive", "village": 0},
]

const PARTS := {
	"ember_core": {"name": "Ember Core", "steps": [
		{"name": "Stone hearth", "needs": {"stone": 40, "log": 20}, "text": "A ring of stone to hold the heat."},
		{"name": "Ember heart", "needs": {"ember_shard": 12, "flint": 20}, "text": "Ember shards packed around flint to wake the core."},
		{"name": "Binding and feast", "needs": {"fiber": 30, "flatbread": 10}, "text": "Bind it tight, and feed the builders."},
	]},
	"bronze_casing": {"name": "Bronze Casing", "steps": [
		{"name": "Brick shell", "needs": {"brick": 30, "log": 20}, "text": "A fired brick mould the casing will be cast in."},
		{"name": "Bronze plating", "needs": {"bronze_bar": 20, "charcoal": 10}, "text": "Bronze poured into the mould, plate by plate."},
		{"name": "Casting and feast", "needs": {"bronze_bar": 10, "cooked_meat": 10}, "text": "The last pour, and a feast for everyone who carried."},
	]},
	"iron_frame": {"name": "Iron Frame", "steps": [
		{"name": "Iron girders", "needs": {"iron_bar": 30, "brick": 20}, "text": "Heavy girders set in brick footings."},
		{"name": "Runed joints", "needs": {"iron_bar": 15, "rune_shard": 8}, "text": "Rune shards set into every joint, so the frame holds the machine's pull."},
		{"name": "Raising and feast", "needs": {"iron_bar": 15, "cooked_meat": 15, "flatbread": 10}, "text": "The frame goes up, and the whole village eats."},
	]},
	"rune_lens": {"name": "Rune Lens", "steps": [
		{"name": "Lens blank", "needs": {"steel_bar": 10, "stone": 60}, "text": "A steel frame, set in cut stone, to hold the lens."},
		{"name": "Rune grinding", "needs": {"steel_bar": 10, "rune_shard": 12, "ember_shard": 6}, "text": "Rune shards ground to a lens that bends time itself."},
		{"name": "Fitting and feast", "needs": {"steel_bar": 10, "bread": 15, "cooked_meat": 15}, "text": "The lens is fitted, and the city eats."},
	]},
	"clockwork_regulator": {"name": "Clockwork Regulator", "steps": [
		{"name": "Gear train", "needs": {"clockwork_gear": 20, "steel_bar": 15}, "text": "A train of gears cut true, so the machine keeps perfect time."},
		{"name": "Rune escapement", "needs": {"clockwork_gear": 10, "rune_shard": 15, "ember_shard": 8}, "text": "A rune-set escapement that ticks once per heartbeat of time."},
		{"name": "Winding and feast", "needs": {"steel_bar": 15, "bread": 20, "cooked_meat": 20}, "text": "The regulator is wound, and the whole city feasts."},
	]},
	"pressure_drive": {"name": "Pressure Drive", "steps": [
		{"name": "Boiler shell", "needs": {"steel_plate": 20, "brick": 20}, "text": "Riveted steel plate, set in brick, to hold the pressure."},
		{"name": "Pistons", "needs": {"piston": 6, "steel_bar": 10, "coal": 20}, "text": "Pistons fitted, and coal piled high to raise steam."},
		{"name": "Firing and feast", "needs": {"coal": 30, "bread": 20, "cooked_meat": 20}, "text": "The boiler is fired for the first time, and the whole city feasts."},
	]},
	"dynamo_coil": {"name": "Dynamo Coil", "steps": [
		{"name": "Winding", "needs": {"copper_wire": 60, "steel_plate": 15}, "text": "Miles of copper wire wound tight around a steel core."},
		{"name": "Rune magnets", "needs": {"magnet": 8, "rune_shard": 15, "ember_shard": 10}, "text": "Magnets set with rune shards, so the coil sings across time."},
		{"name": "Switch-on and feast", "needs": {"coal": 40, "bread": 25, "cooked_meat": 25}, "text": "The coil hums into life, the lamps come on, and the whole city feasts."},
	]},
	"navigation_computer": {"name": "Navigation Computer", "steps": [
		{"name": "Casing and screen", "needs": {"circuit_board": 20, "glass": 20, "steel_plate": 15}, "text": "A steel case, a glass screen, and row on row of circuit boards."},
		{"name": "Rune memory", "needs": {"circuit_board": 10, "rune_shard": 20, "ember_shard": 12}, "text": "Rune shards wired in as memory, so the machine remembers every age it has seen."},
		{"name": "Boot-up and feast", "needs": {"cement": 40, "bread": 30, "cooked_meat": 30}, "text": "A concrete plinth, the screen flickers on, and the whole city feasts."},
	]},
	"quantum_drive": {"name": "Quantum Drive", "steps": [
		{"name": "Alloy shell", "needs": {"light_alloy": 20, "processor": 10}, "text": "A light alloy shell, packed with processors, to steer through time."},
		{"name": "Rune heart", "needs": {"processor": 10, "rune_shard": 25, "ember_shard": 15}, "text": "Every kind of shard you have ever found, set in one glowing heart."},
		{"name": "Fuelling and farewell feast", "needs": {"rocket_fuel": 30, "bread": 30, "cooked_meat": 30}, "text": "The tanks are filled, and the whole city gathers for one last feast together."},
	]},
}


static func age_name(age: int) -> String:
	return AGES[clampi(age, 1, AGES.size()) - 1]["name"]


static func info(age: int) -> Dictionary:
	return AGES[clampi(age, 1, AGES.size()) - 1]


static func part_for(age: int) -> String:
	return info(age)["part"]


static func part_name(part: String) -> String:
	return PARTS.get(part, {}).get("name", part.capitalize())


static func steps(part: String) -> Array:
	return PARTS.get(part, {}).get("steps", [])


static func part_step(tm: Dictionary, part: String) -> int:
	return int(tm.get("parts", {}).get(part, 0))


static func part_complete(tm: Dictionary, part: String) -> bool:
	var n := steps(part).size()
	return n > 0 and part_step(tm, part) >= n


## The items the next step needs, or {} when finished or unknown.
static func step_needs(tm: Dictionary, part: String) -> Dictionary:
	var st := steps(part)
	var i := part_step(tm, part)
	return st[i]["needs"] if i < st.size() else {}


## "" when the next step can be handed in now, otherwise the reason.
static func hand_in_problem(tm: Dictionary, part: String, inv: Inventory, state: WorldState, research: Research) -> String:
	if steps(part).is_empty():
		return "This part can't be built yet"
	if not research.part_unlocked(part):
		return "Research %s first" % Research.node(Research.unlocked_by("parts", part)).get("name", "it")
	if part_complete(tm, part):
		return "Already built"
	if not Cost.have(step_needs(tm, part), inv, state):
		return "You don't have everything yet (bag and village chests)"
	return ""


static func hand_in(tm: Dictionary, part: String, inv: Inventory, state: WorldState, research: Research) -> bool:
	if hand_in_problem(tm, part, inv, state, research) != "":
		return false
	if not Cost.pay(step_needs(tm, part), inv, state):
		return false
	if not tm.has("parts") or not (tm["parts"] is Dictionary):
		tm["parts"] = {}
	tm["parts"][part] = part_step(tm, part) + 1
	return true


## The last age: once its part is built, the machine can carry the traveller home.
static func is_last(age: int) -> bool:
	return age >= AGES.size()


static func can_go_home(tm: Dictionary, age: int) -> bool:
	return is_last(age) and part_complete(tm, part_for(age))


static func can_age_up(tm: Dictionary, villagers: int, age: int) -> bool:
	if age >= AGES.size():
		return false
	return part_complete(tm, part_for(age)) and villagers >= int(info(age)["village"])
