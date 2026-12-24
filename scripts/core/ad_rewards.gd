class_name AdRewards
extends RefCounted
## What watching an ad can earn. Every offer says exactly what it gives before anyone taps it.

const RUSH := 600.0        # seconds of double speed for the workshops
const RUSH_BOOST := 2.0
const WORTH_IT := 60.0     # research with less than this left isn't worth an ad

const BUILDING := {"log": 15, "stone": 15, "fiber": 10}
const FOOD := {"cooked_meat": 6, "berries": 12}
const FOOD_LATER := {"bread": 8, "cooked_meat": 6}
## Workshop goods, by age.
const GOODS := [
	{"flint": 12, "stick": 15},
	{"copper_ore": 10, "tin_ore": 5, "charcoal": 8},
	{"iron_ore": 12, "charcoal": 12},
	{"iron_bar": 6, "charcoal": 12, "brick": 8},
	{"steel_bar": 5, "bronze_bar": 5},
	{"steel_bar": 6, "coal": 16},
	{"steel_plate": 6, "copper_bar": 8},
	{"cement": 10, "glass": 6, "steel_plate": 6},
	{"circuit_board": 3, "silicon": 4, "steel_plate": 6},
]
const CRATES := {"building": "Building crate", "goods": "Workshop crate", "food": "Food crate"}


static func crate(kind: String, age: int) -> Dictionary:
	match kind:
		"building":
			var out := {}
			for id in BUILDING:
				out[id] = int(BUILDING[id]) + 5 * (clampi(age, 1, 9) - 1)
			return out
		"food":
			return (FOOD if age < 4 else FOOD_LATER).duplicate()
		"goods":
			return GOODS[clampi(age, 1, 9) - 1].duplicate()
	return {}


static func text(items: Dictionary) -> String:
	var parts := []
	for id in items:
		parts.append("%d %s" % [int(items[id]), ItemDB.item_name(id).to_lower()])
	return ", ".join(parts)


## Half of everything a planned building still needs, rounded up so the last piece can come too.
static func building_help(g: Dictionary) -> Dictionary:
	var out := {}
	var need := Ghosts.need(g)
	for id in need:
		out[id] = ceili(int(need[id]) / 2.0)
	return out


## The unfinished building closest to you ({} when there is none).
static func nearest_plan(state: WorldState, from: Vector3) -> Dictionary:
	var best := {}
	var best_d := INF
	for g in state.ghosts:
		var d := Gatherer._flat_dist(from, state.structure_position(g))
		if d < best_d and not Ghosts.is_complete(g):
			best_d = d
			best = g
	return best
