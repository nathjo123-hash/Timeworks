class_name Combat
extends RefCounted
## Combat maths: the weapon and armour you carry, hit chance, damage dealt and taken, danger rings.
## The best weapon and armour in the bag are used by themselves, unless you choose (see Inventory.gear).

const FISTS := {"id": "", "name": "Fists", "damage": 3.0, "reach": 1.6, "cooldown": 0.6}
const ARMOUR_STEP := 0.03        # each armour point takes 3% off a hit
const ARMOUR_CAP := 0.6
const BLOCK_FACTOR := 0.3        # blocking lets 30% through
const XP_PER_DAMAGE := 4
const RINGS := [150.0, 400.0, 800.0]   # distances from spawn where each danger ring starts


## The weapon you chose, or else the best in the bag (fists when there is none, or you put it away).
static func weapon(inv: Inventory) -> Dictionary:
	var id := equipped(inv, "weapon")
	if id == "":
		return FISTS
	var w: Dictionary = ItemDB.get_item(id)["weapon"]
	return {"id": id, "name": ItemDB.item_name(id), "damage": float(w["damage"]), "reach": float(w["reach"]), "cooldown": float(w["cooldown"])}


## The bow or gun you chose, or else the best in the bag that has ammo, by damage per second; {} when there is none.
## {id, name, damage, range, cooldown, ammo}
static func ranged(inv: Inventory) -> Dictionary:
	var id := equipped(inv, "ranged")
	if id == "":
		return {}
	var r: Dictionary = ItemDB.get_item(id)["ranged"]
	return {"id": id, "name": ItemDB.item_name(id), "damage": float(r["damage"]), "range": float(r["range"]), "cooldown": float(r["cooldown"]), "ammo": str(r["ammo"])}


## What is in use in a gear slot (see Inventory.GEAR): your own choice while you carry it, or else the best.
static func equipped(inv: Inventory, slot: String) -> String:
	var choice: String = inv.gear.get(slot, "?")
	if choice == "":
		return ""
	var best := ""
	var most := 0.0
	for s in inv.slots:
		if s == null or Inventory.gear_slot(s["id"]) != slot:
			continue
		var worth := _worth(inv, s["id"], slot)
		if worth > 0.0 and s["id"] == choice:
			return choice
		if worth > most:
			most = worth
			best = s["id"]
	return best


static func _worth(inv: Inventory, id: String, slot: String) -> float:
	var item := ItemDB.get_item(id)
	match slot:
		"weapon":
			return maxf(0.0, float(item["weapon"]["damage"]) - (0.0 if inv.gear.get(slot, "?") == id else float(FISTS["damage"])))
		"ranged":
			return float(item["ranged"]["damage"]) / float(item["ranged"]["cooldown"]) if inv.count(item["ranged"]["ammo"]) > 0 else 0.0
	return float(item["armour"])


static func is_gun(id: String) -> bool:
	return ItemDB.get_item(id).get("ranged", {}).get("ammo", "") in ["musket_ball", "cartridge"]


## Total armour from what you are wearing.
static func armour(inv: Inventory) -> int:
	var total := 0
	for slot in ["head", "body", "legs"]:
		var id := equipped(inv, slot)
		if id != "":
			total += int(ItemDB.get_item(id)["armour"])
	return total


static func hit_chance(level: int, target_level: int) -> float:
	return clampf(0.75 + 0.02 * (level - target_level), 0.35, 0.95)


## Each Combat level adds 2% damage.
static func damage_dealt(base: float, level: int) -> float:
	return base * (1.0 + 0.02 * (level - 1))


static func damage_taken(raw: float, armour_points: int, blocking: bool) -> float:
	var d := raw * (1.0 - minf(ARMOUR_CAP, armour_points * ARMOUR_STEP))
	return d * (BLOCK_FACTOR if blocking else 1.0)


## 0 is the safe start area; 1, 2, 3 are rings further out with tougher guardians.
static func ring(pos: Vector3) -> int:
	var d := Vector2(pos.x, pos.z).length()
	var r := 0
	for edge in RINGS:
		if d >= edge:
			r += 1
	return r
