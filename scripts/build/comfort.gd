class_name Comfort
extends RefCounted
## How cosy a home is. Every different thing you own within REACH of your bed counts once, a roof adds a
## little, and paint adds a touch more. A comfortable night heals you and leaves you well rested for a while.

const REACH := 7.0
const ROOF := 4
const PAINTED := 2
const TIERS := [[0, "Bare"], [6, "Simple"], [14, "Cosy"], [28, "Comfortable"], [50, "Luxurious"]]
const HEAL := 20.0
const HEAL_PER := 1.6
const RESTED_PER := 24.0      # seconds of being well rested for each point of comfort
const RESTED_MOST := 1200.0


## The comfort of the home around a bed.
static func score(structures: Array, bed: Vector3) -> int:
	var seen := {}
	var total := 0
	for s in structures:
		var p: Array = s["pos"]
		if absf(p[1] - bed.y) > 5.0 or Vector2(p[0] - bed.x, p[2] - bed.z).length() > REACH:
			continue
		var id: String = s["type"]
		if BuildPieces.ROOFS.has(id):
			if not seen.has("roof"):
				total += ROOF
			seen["roof"] = true
		elif BuildPieces.is_furniture(id) and not seen.has(id):
			total += int(BuildPieces.PIECES[id]["comfort"])
		if int(s.get("paint", 0)) > 0 and not seen.has("paint"):
			seen["paint"] = true
			total += PAINTED
		seen[id] = true
	return total


static func tier(points: int) -> String:
	var name := ""
	for t in TIERS:
		if points >= t[0]:
			name = t[1]
	return name


static func heal(points: int) -> float:
	return HEAL + HEAL_PER * points


static func rested(points: int) -> float:
	return minf(RESTED_MOST, RESTED_PER * points)


## How much faster you heal while well rested after a night in a home like this.
static func boost(points: int) -> float:
	return 1.0 + minf(3.0, points * 0.06)


## The bed nearest a point, within reach of it, or {}.
static func bed_near(structures: Array, at: Vector3, reach := 14.0) -> Dictionary:
	var best := {}
	var best_d := reach
	for s in structures:
		if s["type"] == "bed":
			var d := Vector2(s["pos"][0] - at.x, s["pos"][2] - at.z).length()
			if d < best_d:
				best_d = d
				best = s
	return best
