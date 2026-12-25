class_name Ghosts
extends RefCounted
## Ghost buildings: placed for free as a plan, then filled with materials (by you or builder villagers)
## until they turn into the real thing. A ghost is {type, pos, rot, need: {item: count still wanted}}.


static func key(g: Dictionary) -> String:
	var p: Array = g["pos"]
	return "%s:%.2f:%.2f:%.2f" % [g["type"], p[0], p[1], p[2]]


static func need(g: Dictionary) -> Dictionary:
	var out := {}
	var raw = g.get("need", {})
	if raw is Dictionary:
		for id in raw:
			if int(raw[id]) > 0:
				out[str(id)] = int(raw[id])
	return out


static func is_complete(g: Dictionary) -> bool:
	return need(g).is_empty()


## "4 Log, 2 Stick" for what is still missing.
static func missing_text(g: Dictionary) -> String:
	var parts := []
	var n := need(g)
	for id in n:
		parts.append("%d %s" % [n[id], ItemDB.item_name(id)])
	return ", ".join(parts)


## Puts up to n of an item in. Returns how many it took.
static func give(g: Dictionary, id: String, n: int) -> int:
	var n_need := need(g)
	var k := mini(n, int(n_need.get(id, 0)))
	if k <= 0:
		return 0
	n_need[id] = int(n_need[id]) - k
	if int(n_need[id]) <= 0:
		n_need.erase(id)
	g["need"] = n_need
	return k


## Moves as much as it needs out of a bag. Returns {item: count} taken.
static func fill_from(g: Dictionary, inv: Inventory) -> Dictionary:
	var moved := {}
	for id in need(g):
		var k := give(g, id, inv.count(id))
		if k > 0:
			inv.remove(id, k)
			moved[id] = k
	return moved


## What has been put in so far (handed back if the ghost is removed).
static func put_in(g: Dictionary) -> Dictionary:
	var out := {}
	var cost: Dictionary = BuildPieces.PIECES[g["type"]]["cost"]
	var n := need(g)
	for id in cost:
		var k := int(cost[id]) - int(n.get(id, 0))
		if k > 0:
			out[id] = k
	return out


## How close you (or a builder) must be to work on a ghost.
static func reach(g: Dictionary) -> float:
	var size: Vector3 = BuildPieces.get_piece(g["type"]).get("size", Vector3.ONE)
	return maxf(2.6, maxf(size.x, size.z) * 0.5 + 1.5)


## How many of an item the village chests hold between them.
static func in_store(state: WorldState, id: String) -> int:
	var n := 0
	for c in Village.structures_of(state, "chest"):
		n += Village.chest_inventory(c).count(id)
	return n


## A job for a builder: the nearest ghost still wanting something the chests hold, allowing for what
## other builders are already carrying to it (incoming: ghost key -> {item: count}).
## Returns {ghost, item, count} or {}.
static func task_for(state: WorldState, from: Vector3, incoming: Dictionary) -> Dictionary:
	var best := {}
	var best_d := INF
	for g in state.ghosts:
		var coming: Dictionary = incoming.get(key(g), {})
		for id in need(g):
			var want := int(need(g)[id]) - int(coming.get(id, 0))
			if want <= 0:
				continue
			var have := in_store(state, id)
			if have <= 0:
				continue
			var d := Gatherer._flat_dist(from, state.structure_position(g))
			if d < best_d:
				best_d = d
				best = {"ghost": g, "item": id, "count": mini(want, have)}
	return best


## Turns a finished ghost into a real structure. Returns the structure.
static func complete(state: WorldState, g: Dictionary) -> Dictionary:
	state.ghosts.erase(g)
	var s := state.add_structure(g["type"], state.structure_position(g), float(g.get("rot", 0.0)))
	for k in ["paint", "recipe"]:      # from a pasted layout
		if g.has(k):
			s[k] = g[k]
	if BuildPieces.is_storage(g["type"]):
		s["items"] = []
	if g.has("ore"):
		s["ore"] = g["ore"]
	return s
