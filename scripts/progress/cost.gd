class_name Cost
extends RefCounted
## Paying for things from the bag first, then from chests in the village.


## How many of an item you can pay with: bag plus village chests (state may be null).
static func count(id: String, inv: Inventory, state: WorldState) -> int:
	var n := inv.count(id)
	if state != null:
		for c in Village.structures_of(state, "chest"):
			for s in c.get("items", []):
				if s is Dictionary and str(s.get("id", "")) == id:
					n += int(s.get("count", 0))
	return n


## Everything in the bag and the village chests, {item: how many}: one look when many items are asked about.
static func stock(inv: Inventory, state: WorldState) -> Dictionary:
	var out := {}
	for s in inv.slots:
		if s != null:
			out[s["id"]] = int(out.get(s["id"], 0)) + int(s["count"])
	if state != null:
		for c in Village.structures_of(state, "chest"):
			for s in c.get("items", []):
				if s is Dictionary:
					var id := str(s.get("id", ""))
					out[id] = int(out.get(id, 0)) + int(s.get("count", 0))
	return out


static func have(cost: Dictionary, inv: Inventory, state: WorldState) -> bool:
	for id in cost:
		if count(id, inv, state) < int(cost[id]):
			return false
	return true


## Takes the whole cost, or nothing at all if anything is short.
static func pay(cost: Dictionary, inv: Inventory, state: WorldState) -> bool:
	if not have(cost, inv, state):
		return false
	for id in cost:
		var need := int(cost[id])
		var from_bag := mini(need, inv.count(id))
		if from_bag > 0:
			inv.remove(id, from_bag)
		if need > from_bag:
			Village.take(state, id, need - from_bag)
	return true


static func text(cost: Dictionary, inv: Inventory = null, state: WorldState = null) -> String:
	var parts := []
	for id in cost:
		if inv != null:
			parts.append("%d %s (%d)" % [int(cost[id]), ItemDB.item_name(id), count(id, inv, state)])
		else:
			parts.append("%d %s" % [int(cost[id]), ItemDB.item_name(id)])
	return ", ".join(parts)
