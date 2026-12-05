class_name BuildPieces
extends RefCounted
## Everything you can build in build mode.
## snap: "cell4" (4 m squares), "edge4" (edges of 4 m squares), "cell2" (2 m squares), "edge2".
## layer: pieces only clash with others on the same layer (and objects clash with walls).
## size: footprint x (along the piece) by z (depth), and height, in metres.

const PIECES := {
	"foundation": {"name": "Log floor", "snap": "cell4", "layer": "floor", "size": Vector3(4, 0.4, 4), "cost": {"log": 4}},
	"wall": {"name": "Wall", "snap": "edge4", "layer": "wall", "size": Vector3(4, 3, 0.3), "cost": {"log": 3, "stick": 2}},
	"doorway": {"name": "Doorway", "snap": "edge4", "layer": "wall", "size": Vector3(4, 3, 0.3), "cost": {"log": 2, "stick": 2}},
	"roof": {"name": "Roof", "snap": "cell4", "layer": "roof", "size": Vector3(4, 1.6, 4), "cost": {"stick": 4, "fiber": 6}, "needs_floor": true},
	"fence": {"name": "Fence", "snap": "edge2", "layer": "wall", "size": Vector3(2, 1, 0.15), "cost": {"stick": 2}},
	"chest": {"name": "Chest", "snap": "cell2", "layer": "object", "size": Vector3(1.0, 0.8, 0.7), "cost": {"log": 4}},
	"bed": {"name": "Bed", "snap": "cell2", "layer": "object", "size": Vector3(1.2, 0.4, 2.0), "cost": {"log": 2, "fiber": 6}},
	"totem": {"name": "Totem", "snap": "cell2", "layer": "object", "size": Vector3(0.7, 3.2, 0.7), "cost": {"log": 2, "stone": 2}},
}

## Pieces placed from the hotbar before build mode existed; they use these footprints.
const OTHER_FOOTPRINTS := {
	"campfire": {"layer": "object", "size": Vector3(1.4, 0.6, 1.4)},
	"farm_plot": {"layer": "floor", "size": Vector3(2, 0.2, 2)},
}

const ORDER := ["foundation", "wall", "doorway", "roof", "fence", "chest", "bed", "totem"]


static func get_piece(id: String) -> Dictionary:
	if PIECES.has(id):
		return PIECES[id]
	return OTHER_FOOTPRINTS.get(id, {})


static func is_piece(id: String) -> bool:
	return PIECES.has(id)


static func can_afford(id: String, inv: Inventory) -> bool:
	var cost: Dictionary = PIECES[id]["cost"]
	for item in cost:
		if inv.count(item) < cost[item]:
			return false
	return true


static func cost_text(id: String) -> String:
	var parts := []
	var cost: Dictionary = PIECES[id]["cost"]
	for item in cost:
		parts.append("%d %s" % [cost[item], ItemDB.item_name(item)])
	return ", ".join(parts)
