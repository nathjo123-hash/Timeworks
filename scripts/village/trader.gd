class_name Trader
extends RefCounted
## The travelling trader: stops by the village for a day every few days once you reach the Bronze
## Age, with a stall by the totem and a few fair swaps (no coins until the market). The stall is a
## structure, so it saves and loads like everything else.

const VISIT_EVERY := 3
const OFFER_COUNT := 4
const POOL := [
	{"give": {"hide": 4}, "get": {"copper_ore": 3}},
	{"give": {"cooked_meat": 3}, "get": {"tin_ore": 2}},
	{"give": {"log": 10}, "get": {"clay": 8}},
	{"give": {"flint": 8}, "get": {"charcoal": 6}},
	{"give": {"raw_fish": 6}, "get": {"brick": 4}},
	{"give": {"ember_shard": 2}, "get": {"bronze_bar": 2}},
	{"give": {"wheat": 10}, "get": {"copper_bar": 2}},
	{"give": {"fiber": 15}, "get": {"tin_bar": 1}},
]


## The market's standing prices: goods for coins and coins for goods. Selling pays less than buying costs.
const MARKET := [
	{"give": {"iron_bar": 1}, "get": {"coin": 5}},
	{"give": {"bronze_bar": 1}, "get": {"coin": 3}},
	{"give": {"bread": 2}, "get": {"coin": 3}},
	{"give": {"hide": 3}, "get": {"coin": 2}},
	{"give": {"coin": 20}, "get": {"steel_bar": 1}},
	{"give": {"coin": 12}, "get": {"rune_shard": 1}},
	{"give": {"coin": 8}, "get": {"iron_ore": 2}},
	{"give": {"coin": 10}, "get": {"ember_shard": 1}},
]


## The Grand Exchange: better prices and more goods than the market, still never a coin loop.
const EXCHANGE := [
	{"give": {"iron_bar": 1}, "get": {"coin": 6}},
	{"give": {"steel_bar": 1}, "get": {"coin": 12}},
	{"give": {"clockwork_gear": 1}, "get": {"coin": 25}},
	{"give": {"rune_shard": 1}, "get": {"coin": 8}},
	{"give": {"bread": 1}, "get": {"coin": 2}},
	{"give": {"coin": 18}, "get": {"steel_bar": 1}},
	{"give": {"coin": 10}, "get": {"rune_shard": 1}},
	{"give": {"coin": 45}, "get": {"clockwork_gear": 1}},
	{"give": {"coin": 7}, "get": {"iron_ore": 2}},
	{"give": {"coin": 8}, "get": {"ember_shard": 1}},
	{"give": {"coal": 1}, "get": {"coin": 2}},
	{"give": {"coin": 5}, "get": {"coal": 2}},
	{"give": {"steel_plate": 1}, "get": {"coin": 10}},
	{"give": {"copper_wire": 4}, "get": {"coin": 3}},
	{"give": {"coin": 60}, "get": {"magnet": 1}},
	{"give": {"coin": 6}, "get": {"cement": 2}},
	{"give": {"coin": 6}, "get": {"asphalt": 2}},
	{"give": {"circuit_board": 1}, "get": {"coin": 30}},
]


static func stall(state: WorldState) -> Dictionary:
	for s in state.structures:
		if s["type"] == "trader":
			return s
	return {}


static func is_visit_day(day: int) -> bool:
	return day > 0 and day % VISIT_EVERY == 0


## Puts the stall up or takes it down for this day. Returns "arrived", "left" or "".
static func update(state: WorldState, day: int, age: int, totem_pos: Vector3) -> String:
	var here := not stall(state).is_empty()
	var want := age >= 2 and is_visit_day(day)
	if want and not here:
		state.add_structure("trader", totem_pos + Vector3(7.0, 0.0, 3.0), 0.0)
		return "arrived"
	if here and not want:
		state.remove_structure(stall(state))
		return "left"
	return ""


## The swaps on offer on a visit day: the same for everyone who looks that day.
static func offers(day: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("trader:%d" % day)
	var idx := range(POOL.size())
	var out := []
	for i in mini(OFFER_COUNT, POOL.size()):
		var k := rng.randi_range(0, idx.size() - 1)
		out.append(POOL[idx[k]])
		idx.remove_at(k)
	return out


static func can_trade(offer: Dictionary, inv: Inventory) -> bool:
	for id in offer["give"]:
		if inv.count(id) < int(offer["give"][id]):
			return false
	return true


## All or nothing: takes the goods and gives the swap, or changes nothing (also if the bag is full).
static func trade(offer: Dictionary, inv: Inventory) -> bool:
	if not can_trade(offer, inv):
		return false
	var room := Inventory.new()
	room.from_data(inv.to_data())
	for id in offer["give"]:
		room.remove(id, int(offer["give"][id]))
	for id in offer["get"]:
		if room.add(id, int(offer["get"][id])) > 0:
			return false
	for id in offer["give"]:
		inv.remove(id, int(offer["give"][id]))
	for id in offer["get"]:
		inv.add(id, int(offer["get"][id]))
	return true
