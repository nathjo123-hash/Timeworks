class_name Potions
extends RefCounted
## What a cauldron can brew, from plants found while gathering. A potion works for TIME seconds; you can have
## several going at once.

const TIME := 180.0
const HERBS := ["sage", "firebloom", "moonbell", "glow_cap"]
const ALL := {
	"potion_healing": {"kind": "", "needs": {"sage": 2, "berries": 4}, "xp": 25, "does": "heals 60 health at once", "age": 1},
	"potion_swift": {"kind": "swift", "needs": {"sage": 2, "firebloom": 1}, "xp": 30, "does": "you run faster", "age": 1},
	"potion_might": {"kind": "might", "needs": {"firebloom": 3}, "xp": 35, "does": "you hit a third harder", "age": 1},
	"potion_stone": {"kind": "stone", "needs": {"moonbell": 2, "stone": 3}, "xp": 35, "does": "hits hurt a third less", "age": 2},
	"potion_breath": {"kind": "breath", "needs": {"moonbell": 2, "raw_fish": 1}, "xp": 40, "does": "you can stay underwater three times as long", "age": 2},
	"potion_luck": {"kind": "luck", "needs": {"glow_cap": 2, "firebloom": 1, "moonbell": 1}, "xp": 60, "does": "you find more, and rarer, things", "age": 2},
	"potion_sight": {"kind": "sight", "needs": {"glow_cap": 3}, "xp": 45, "does": "you carry your own light", "age": 2},
}


static func can(id: String, inv: Inventory) -> bool:
	return (ALL[id]["needs"] as Dictionary).keys().all(func(i: String) -> bool: return inv.count(i) >= int(ALL[id]["needs"][i]))


static func brew(id: String, inv: Inventory) -> bool:
	if not can(id, inv) or not inv.fits({id: 1}, ALL[id]["needs"]):
		return false
	for i in ALL[id]["needs"]:
		inv.remove(i, int(ALL[id]["needs"][i]))
	return inv.add(id, 1) == 0


static func needs_text(id: String, inv: Inventory) -> String:
	var out := []
	for i in ALL[id]["needs"]:
		out.append("%d %s (%d)" % [ALL[id]["needs"][i], ItemDB.item_name(i).to_lower(), inv.count(i)])
	return ", ".join(out)
