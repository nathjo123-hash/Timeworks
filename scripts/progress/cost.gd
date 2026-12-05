class_name Cost
extends RefCounted
## Paying for things from the bag first, then from chests in the village.


## How many of an item you can pay with: bag plus village chests (state may be null).
static func count(id: String, inv: Inventory, state: WorldState) -> int:
	var n := inv.count(id)
	if state != null:
		for c in Village.structures_of(state, "chest"):
			n += Village.chest_inventory(c).count(id)
	return n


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
