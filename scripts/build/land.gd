class_name Land
extends RefCounted
## Reshaping the ground, one 4 m square at a time: level it with where you stand, or raise it a step.
## There is no digging. Ground with something built on it stays as it is.

const RAISE := 0.5
## How far the ground may end up from where the world made it.
const MOST_UP := 14.0
const MOST_DOWN := 10.0
const DRY := WorldGen.SEA_LEVEL + 0.4


## The nine grid points of the square around center, minus any that hold up a building.
static func points(center: Vector3, structures: Array) -> Array:
	var out := []
	for dz in [-2, 0, 2]:
		for dx in [-2, 0, 2]:
			var x: float = center.x + dx
			var z: float = center.z + dz
			if not _built_on(Vector2(x, z), structures):
				out.append(Vector2i(roundi(x / Chunk.STEP), roundi(z / Chunk.STEP)))
	return out


static func _built_on(at: Vector2, structures: Array) -> bool:
	for s in structures:
		var pos := Vector3(s["pos"][0], s["pos"][1], s["pos"][2])
		if absf(pos.x - at.x) < 8.0 and absf(pos.z - at.y) < 8.0 and s["type"] != "farm_plot" \
				and BuildGrid.footprint(s["type"], pos, float(s.get("rot", 0.0))).grow(0.3).has_point(at):
			return true
	return false


## New heights for a tool used on a square: {points: {Vector2i: height}, reason}. level is the ground you stand on.
static func plan(tool: String, center: Vector3, level: float, structures: Array, height_at: Callable, base_at: Callable) -> Dictionary:
	var free := points(center, structures)
	if free.is_empty():
		return {"points": {}, "reason": "There's a building in the way"}
	if tool == "flatten" and level < DRY:
		return {"points": {}, "reason": "Stand on dry ground: it levels to where you are"}
	var out := {}
	for p: Vector2i in free:
		var x := p.x * Chunk.STEP
		var z := p.y * Chunk.STEP
		var now: float = height_at.call(x, z)
		var base: float = base_at.call(x, z)
		var h := clampf(level if tool == "flatten" else now + RAISE, base - MOST_DOWN, base + MOST_UP)
		if absf(h - now) > 0.01:
			out[p] = h
	var why := ""
	if out.is_empty():
		why = "It's already level with you" if tool == "flatten" else "That's as high as it goes"
	return {"points": out, "reason": why}
