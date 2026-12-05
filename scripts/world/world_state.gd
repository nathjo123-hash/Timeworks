class_name WorldState
extends RefCounted
## Everything the player changed in the world: used-up props waiting to regrow, placed
## structures (campfires, farm plots) and the game clock. Saved with the game.

const GROW_TIME := 240.0
## Regrow time used for ground cleared by building: it never comes back.
const CLEARED := 1.0e9

var clock := 0.0
var depleted := {}          # "cx:cz:id" -> clock time it regrows
var structures: Array = []  # {type, pos: [x,y,z], rot, crop, planted}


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


## Advances the clock. Returns the keys of props that just regrew.
func tick(delta: float) -> Array:
	clock += delta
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
	return clampf((clock - float(s["planted"])) / GROW_TIME, 0.0, 1.0)


func to_data() -> Dictionary:
	return {"clock": clock, "depleted": depleted.duplicate(), "structures": structures.duplicate(true)}


func from_data(d: Dictionary) -> void:
	clock = float(d.get("clock", 0.0))
	depleted.clear()
	var dep = d.get("depleted", {})
	if dep is Dictionary:
		for k in dep:
			depleted[str(k)] = float(dep[k])
	structures.clear()
	var st = d.get("structures", [])
	if st is Array:
		for s in st:
			if s is Dictionary and s.has("type") and s.get("pos") is Array and s["pos"].size() == 3:
				var copy := {
					"type": str(s["type"]), "pos": [float(s["pos"][0]), float(s["pos"][1]), float(s["pos"][2])],
					"rot": float(s.get("rot", 0.0)), "crop": str(s.get("crop", "")), "planted": float(s.get("planted", 0.0)),
				}
				if s.get("items") is Array:
					copy["items"] = s["items"]
				structures.append(copy)
