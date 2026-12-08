class_name Combat
extends RefCounted
## Combat maths: the weapon and armour you carry, hit chance, damage dealt and taken, danger rings.
## Like tools, the best weapon and armour in the bag are used automatically.

const FISTS := {"id": "", "name": "Fists", "damage": 3.0, "reach": 1.6, "cooldown": 0.6}
const ARMOUR_STEP := 0.03        # each armour point takes 3% off a hit
const ARMOUR_CAP := 0.6
const BLOCK_FACTOR := 0.3        # blocking lets 30% through
const XP_PER_DAMAGE := 4
const RINGS := [150.0, 400.0, 800.0]   # distances from spawn where each danger ring starts


## The best weapon in the bag (fists when there is none).
static func weapon(inv: Inventory) -> Dictionary:
	var best := FISTS
	for s in inv.slots:
		if s == null:
			continue
		var w: Dictionary = ItemDB.get_item(s["id"]).get("weapon", {})
		if not w.is_empty() and float(w["damage"]) > float(best["damage"]):
			best = {"id": s["id"], "name": ItemDB.item_name(s["id"]), "damage": float(w["damage"]),
				"reach": float(w["reach"]), "cooldown": float(w["cooldown"])}
	return best


## The best bow or gun in the bag that has ammo for it, by damage per second; {} when there is none.
## {id, name, damage, range, cooldown, ammo}
static func ranged(inv: Inventory) -> Dictionary:
	var best := {}
	var best_dps := 0.0
	for s in inv.slots:
		if s == null:
			continue
		var r: Dictionary = ItemDB.get_item(s["id"]).get("ranged", {})
		if r.is_empty() or inv.count(r["ammo"]) <= 0:
			continue
		var dps := float(r["damage"]) / float(r["cooldown"])
		if dps > best_dps:
			best_dps = dps
			best = {"id": s["id"], "name": ItemDB.item_name(s["id"]), "damage": float(r["damage"]),
				"range": float(r["range"]), "cooldown": float(r["cooldown"]), "ammo": str(r["ammo"])}
	return best


static func is_gun(id: String) -> bool:
	return ItemDB.get_item(id).get("ranged", {}).get("ammo", "") in ["musket_ball", "cartridge"]


## Total armour from the best piece carried for each slot.
static func armour(inv: Inventory) -> int:
	var by_slot := {}
	for s in inv.slots:
		if s == null:
			continue
		var item := ItemDB.get_item(s["id"])
		if item.has("armour"):
			var slot: String = item.get("slot", "body")
			by_slot[slot] = maxi(int(by_slot.get(slot, 0)), int(item["armour"]))
	var total := 0
	for k in by_slot:
		total += int(by_slot[k])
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
