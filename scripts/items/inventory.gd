class_name Inventory
extends RefCounted
## Fixed slots of {id, count}. The first HOTBAR slots show on the hotbar.

signal changed

const SIZE := 24
const HOTBAR := 6

## What you can wear or wield, one of each.
const GEAR := {"weapon": "Weapon", "ranged": "Bow or gun", "head": "Head", "body": "Body", "legs": "Legs"}

var slots: Array = []
## Your own choice for a gear slot: an item, or "" for nothing at all. A slot not in here uses the best you carry.
var gear := {}


func _init() -> void:
	slots.resize(SIZE)


## Adds items, filling existing stacks first. Returns how many did not fit.
func add(id: String, n: int) -> int:
	if not ItemDB.exists(id) or n <= 0:
		return n
	var max_stack := ItemDB.stack(id)
	var left := n
	for i in SIZE:
		if left == 0:
			break
		var s = slots[i]
		if s != null and s["id"] == id and s["count"] < max_stack:
			var put := mini(left, max_stack - s["count"])
			s["count"] += put
			left -= put
	for i in SIZE:
		if left == 0:
			break
		if slots[i] == null:
			var put := mini(left, max_stack)
			slots[i] = {"id": id, "count": put}
			left -= put
	if left != n:
		changed.emit()
	return left


## Would the bag have room for all of these ({item: count}), after taking `without` out? Changes nothing.
func fits(items: Dictionary, without := {}) -> bool:
	var trial := Inventory.new()
	trial.from_data(to_data())
	for id in without:
		if not trial.remove(id, int(without[id])):
			return false
	for id in items:
		if trial.add(id, int(items[id])) > 0:
			return false
	return true


## Tidies up: joins part stacks and lines everything up by kind, leaving the hotbar alone.
func sort() -> void:
	var order := ItemDB.ITEMS.keys()
	var totals := {}
	for i in range(HOTBAR, SIZE):
		if slots[i] != null:
			totals[slots[i]["id"]] = int(totals.get(slots[i]["id"], 0)) + int(slots[i]["count"])
			slots[i] = null
	var ids := totals.keys()
	ids.sort_custom(func(a: String, b: String) -> bool: return order.find(a) < order.find(b))
	var at := HOTBAR
	for id in ids:
		var left: int = totals[id]
		while left > 0 and at < SIZE:
			var put := mini(left, ItemDB.stack(id))
			slots[at] = {"id": id, "count": put}
			left -= put
			at += 1
	changed.emit()


func count(id: String) -> int:
	var total := 0
	for s in slots:
		if s != null and s["id"] == id:
			total += s["count"]
	return total


## Removes n of an item, or nothing at all if there are not enough.
func remove(id: String, n: int) -> bool:
	if count(id) < n:
		return false
	var left := n
	for i in range(SIZE - 1, -1, -1):
		var s = slots[i]
		if left == 0:
			break
		if s != null and s["id"] == id:
			var take := mini(left, s["count"])
			s["count"] -= take
			left -= take
			if s["count"] == 0:
				slots[i] = null
	changed.emit()
	return true


func remove_at(slot: int, n: int) -> void:
	var s = slots[slot]
	if s == null:
		return
	s["count"] -= n
	if s["count"] <= 0:
		slots[slot] = null
	changed.emit()


## Moves the stack in slot a onto slot b: into an empty slot, onto the same item (up to a full stack),
## or swapping places with a different item.
func move(a: int, b: int) -> void:
	if a == b or a < 0 or b < 0 or a >= SIZE or b >= SIZE or slots[a] == null:
		return
	var from: Dictionary = slots[a]
	var to = slots[b]
	if to != null and to["id"] == from["id"]:
		var room := ItemDB.stack(from["id"]) - int(to["count"])
		var k := mini(room, int(from["count"]))
		if k <= 0:
			slots[a] = to
			slots[b] = from
		else:
			to["count"] = int(to["count"]) + k
			from["count"] = int(from["count"]) - k
			if int(from["count"]) <= 0:
				slots[a] = null
	else:
		slots[a] = to
		slots[b] = from
	changed.emit()


func has_tool(tool: String) -> bool:
	for s in slots:
		if s != null and ItemDB.get_item(s["id"]).get("tool", "") == tool:
			return true
	return false


## Extra success chance from the best tool of this kind you carry (0 for flint tools).
func tool_power(tool: String) -> float:
	var best := 0.0
	for s in slots:
		if s != null and ItemDB.get_item(s["id"]).get("tool", "") == tool:
			best = maxf(best, float(ItemDB.get_item(s["id"]).get("power", 0.0)))
	return best


## Which gear slot an item goes in, or "" if it isn't gear.
static func gear_slot(id: String) -> String:
	var item := ItemDB.get_item(id)
	for k in ["weapon", "ranged"]:
		if item.has(k):
			return k
	return item.get("slot", "body") if item.has("armour") else ""


## Uses this item in its slot, whatever else is in the bag.
func put_on(id: String) -> void:
	gear[gear_slot(id)] = id
	changed.emit()


## Leaves a gear slot empty until you put something in it.
func take_off(slot: String) -> void:
	gear[slot] = ""
	changed.emit()


## Goes back to using the best you carry.
func wear_best(slot: String) -> void:
	gear.erase(slot)
	changed.emit()


## Id of the best tool of this kind you carry, or "" (used to show it in your hand).
func best_tool(tool: String) -> String:
	var best := ""
	var power := -1.0
	for s in slots:
		if s != null and ItemDB.get_item(s["id"]).get("tool", "") == tool:
			var p := float(ItemDB.get_item(s["id"]).get("power", 0.0))
			if p > power:
				power = p
				best = s["id"]
	return best


func is_full_for(id: String) -> bool:
	for s in slots:
		if s == null or (s["id"] == id and s["count"] < ItemDB.stack(id)):
			return false
	return true


func to_data() -> Array:
	var out := []
	for s in slots:
		out.append(null if s == null else {"id": s["id"], "count": s["count"]})
	return out


## Your gear choices, read back from a save.
func gear_from_data(d: Variant) -> void:
	gear = {}
	if d is Dictionary:
		for k in d:
			if GEAR.has(k) and (str(d[k]) == "" or gear_slot(str(d[k])) == k):
				gear[k] = str(d[k])
	changed.emit()


func from_data(a: Array) -> void:
	slots.clear()
	slots.resize(SIZE)
	for i in mini(a.size(), SIZE):
		var s = a[i]
		if s is Dictionary and ItemDB.exists(str(s.get("id", ""))) and int(s.get("count", 0)) > 0:
			slots[i] = {"id": str(s["id"]), "count": int(s["count"])}
	changed.emit()
