class_name WorldState
extends RefCounted
## Everything the player changed in the world: used-up props waiting to regrow, placed
## structures (campfires, farm plots) and the game clock. Saved with the game.

const GROW_TIME := 240.0
## Regrow time used for ground cleared by building: it never comes back.
const CLEARED := 1.0e9

var clock := 0.0
const LOOK_EVERY := 0.5
var _until_look := 0.0
var depleted := {}          # "cx:cz:id" -> clock time it regrows
var structures: Array = []  # {type, pos: [x,y,z], rot, crop, planted}
var slain := {}             # "cx:cz:creature id" -> clock time it comes back
## Planned buildings waiting for materials: {type, pos, rot, need: {item: count}}. Not real structures yet.
var ghosts: Array = []
## Marked 4 m squares: "i:j" -> {kind: "town" or "factory", y}.
var zones := {}
const ZONE_SIZE := 4.0
## Map squares you've been near (WorldMap.CELL metres each): Vector2i -> true.
var seen := {}
## Your pin on the map: [x, z], or null.
var pin = null
## Ground the player has flattened or raised: Vector2i (2 m grid point) -> height.
var land := {}
## Pets, rides, raids, treasure and the Moon base (see Adventure).
var adventure := {}
## Bosses beaten: id -> the clock when it fell.
var beaten := {}


## Uncovers the map around p. Returns true when there was something new.
func explore(p: Vector3) -> bool:
	var c := WorldMap.cell_of(p)
	var fresh := false
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			if not seen.has(c + Vector2i(dx, dz)):
				seen[c + Vector2i(dx, dz)] = true
				fresh = true
	return fresh


static func key(c: Vector2i, id: int) -> String:
	return "%d:%d:%d" % [c.x, c.y, id]


static func parse_key(k: String) -> Array:
	var p := k.split(":")
	return [Vector2i(int(p[0]), int(p[1])), int(p[2])]


func deplete(c: Vector2i, id: int, seconds: float) -> void:
	if seconds > 0.0:
		depleted[key(c, id)] = clock + seconds


func is_depleted(c: Vector2i, id: int) -> bool:
	return depleted.has(key(c, id))


func slay(c: Vector2i, creature_id: int, seconds: float) -> void:
	slain[key(c, creature_id)] = clock + seconds


func is_slain(c: Vector2i, creature_id: int) -> bool:
	return slain.has(key(c, creature_id))


## Advances the clock. Returns the keys of props that just regrew.
func tick(delta: float) -> Array:
	clock += delta
	# Nothing comes back for a while most of the time, and big bases clear thousands of trees for good.
	_until_look -= delta
	if _until_look > 0.0:
		return []
	_until_look = LOOK_EVERY
	for k in slain.keys():
		if slain[k] <= clock:
			slain.erase(k)
	var back := []
	for k in depleted:
		if depleted[k] <= clock:
			back.append(k)
	for k in back:
		depleted.erase(k)
	return back


func add_structure(type: String, pos: Vector3, rot: float) -> Dictionary:
	var s := {"type": type, "pos": [pos.x, pos.y, pos.z], "rot": rot, "crop": "", "planted": 0.0}
	structures.append(s)
	return s


func remove_structure(s: Dictionary) -> void:
	structures.erase(s)


func add_ghost(type: String, pos: Vector3, rot: float, need: Dictionary) -> Dictionary:
	var g := {"type": type, "pos": [pos.x, pos.y, pos.z], "rot": rot, "need": need.duplicate()}
	ghosts.append(g)
	return g


static func zone_key(x: float, z: float) -> String:
	return "%d:%d" % [floori(x / ZONE_SIZE), floori(z / ZONE_SIZE)]


## The middle of a zone square, on the ground it was marked at.
func zone_center(key: String) -> Vector3:
	var parts := key.split(":")
	return Vector3((int(parts[0]) + 0.5) * ZONE_SIZE, float(zones[key].get("y", 0.0)), (int(parts[1]) + 0.5) * ZONE_SIZE)


func zone_at(x: float, z: float) -> String:
	var k := zone_key(x, z)
	return str(zones[k]["kind"]) if zones.has(k) else ""


## Marks the square under (x, z) as kind; marking it with the same kind again clears it. Returns the new kind.
func toggle_zone(x: float, z: float, kind: String, y: float) -> String:
	var k := zone_key(x, z)
	if zones.has(k) and zones[k]["kind"] == kind:
		zones.erase(k)
		return ""
	zones[k] = {"kind": kind, "y": y}
	return kind


func structure_position(s: Dictionary) -> Vector3:
	var p: Array = s["pos"]
	return Vector3(p[0], p[1], p[2])


func plant(s: Dictionary, crop: String) -> void:
	s["crop"] = crop
	s["planted"] = clock


## -1 when nothing is planted, otherwise 0..1 (1 = ripe).
func crop_progress(s: Dictionary) -> float:
	if s.get("crop", "") == "":
		return -1.0
	return clampf((clock - float(s["planted"])) / (GROW_TIME * Crops.grow_time(str(s["crop"]))), 0.0, 1.0)


func to_data() -> Dictionary:
	return {"clock": clock, "depleted": depleted.duplicate(), "structures": structures.duplicate(true), "slain": slain.duplicate(),
		"ghosts": ghosts.duplicate(true), "zones": zones.duplicate(true), "seen": _seen_list(), "pin": pin, "land": _land_list(), "beaten": beaten.duplicate(), "adventure": adventure.duplicate(true)}


## x, z and height, one after another.
func _land_list() -> Array:
	var out := []
	for p in land:
		out.append_array([p.x, p.y, snappedf(land[p], 0.01)])
	return out


## As plain numbers, x then z, which JSON keeps small.
func _seen_list() -> Array:
	var out := []
	for c in seen:
		out.append(c.x)
		out.append(c.y)
	return out


func from_data(d: Dictionary) -> void:
	clock = float(d.get("clock", 0.0))
	depleted.clear()
	var dep = d.get("depleted", {})
	if dep is Dictionary:
		for k in dep:
			depleted[str(k)] = float(dep[k])
	slain.clear()
	var sl = d.get("slain", {})
	if sl is Dictionary:
		for k in sl:
			slain[str(k)] = float(sl[k])
	ghosts.clear()
	var gh = d.get("ghosts", [])
	if gh is Array:
		for g in gh:
			if g is Dictionary and BuildPieces.is_piece(str(g.get("type", ""))) and g.get("pos") is Array and g["pos"].size() == 3:
				var need := {}
				var raw = g.get("need", {})
				if raw is Dictionary:
					for k in raw:
						if int(raw[k]) > 0:
							need[str(k)] = int(raw[k])
				var ghost := {"type": str(g["type"]), "pos": [float(g["pos"][0]), float(g["pos"][1]), float(g["pos"][2])],
					"rot": float(g.get("rot", 0.0)), "need": need}
				if g.has("ore"):
					ghost["ore"] = str(g["ore"])   # a planned miner remembers what it will dig
				ghosts.append(ghost)
	zones.clear()
	var zn = d.get("zones", {})
	if zn is Dictionary:
		for k in zn:
			var z = zn[k]
			if z is Dictionary and str(z.get("kind", "")) in ["town", "factory"]:
				zones[str(k)] = {"kind": str(z["kind"]), "y": float(z.get("y", 0.0))}
	seen.clear()
	var sn = d.get("seen", [])
	if sn is Array:
		for i in range(0, sn.size() - 1, 2):
			seen[Vector2i(int(sn[i]), int(sn[i + 1]))] = true
	var ad = d.get("adventure", {})
	adventure = ad.duplicate(true) if ad is Dictionary else {}
	beaten.clear()
	var bt = d.get("beaten", {})
	if bt is Dictionary:
		for k in bt:
			beaten[str(k)] = float(bt[k])
	land.clear()
	var ld = d.get("land", [])
	if ld is Array:
		for i in range(0, ld.size() - 2, 3):
			land[Vector2i(int(ld[i]), int(ld[i + 1]))] = float(ld[i + 2])
	pin = null
	var pn = d.get("pin")
	if pn is Array and pn.size() == 2:
		pin = [float(pn[0]), float(pn[1])]
	structures.clear()
	var st = d.get("structures", [])
	if st is Array:
		for s in st:
			if s is Dictionary and s.has("type") and s.get("pos") is Array and s["pos"].size() == 3:
				# Keep every field (chest items, time machine parts, totem tier...), tidying the common ones.
				var copy: Dictionary = s.duplicate(true)
				copy["type"] = str(s["type"])
				copy["pos"] = [float(s["pos"][0]), float(s["pos"][1]), float(s["pos"][2])]
				copy["rot"] = float(s.get("rot", 0.0))
				copy["crop"] = str(s.get("crop", ""))
				copy["planted"] = float(s.get("planted", 0.0))
				if copy.has("items") and not (copy["items"] is Array):
					copy.erase("items")
				if copy.has("parts"):
					var parts := {}
					if copy["parts"] is Dictionary:
						for k in copy["parts"]:
							parts[str(k)] = int(copy["parts"][k])
					copy["parts"] = parts
				structures.append(copy)
