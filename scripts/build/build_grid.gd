class_name BuildGrid
extends RefCounted
## Pure snapping and overlap maths for build pieces. Heights are worked out by BuildMode.

const SHRINK := 0.08


## Snaps a point to where a piece would go. rot_index 0 or 1 (0 deg or 90 deg); returns {pos, rot}.
static func snap(id: String, p: Vector3, rot_index: int) -> Dictionary:
	var piece := BuildPieces.get_piece(id)
	var rot := (rot_index % int(piece.get("turns", 2))) * PI / 2.0
	match piece.get("snap", "cell2"):
		"cell1":
			return {"pos": Vector3(_cell(p.x, 1.0), 0, _cell(p.z, 1.0)), "rot": rot}
		"cell4":
			return {"pos": Vector3(_cell(p.x, 4.0), 0, _cell(p.z, 4.0)), "rot": rot}
		"edge4":
			var w := _edge(p, 4.0, rot_index)
			w["rot"] = rot
			return w
		"edge2":
			var e := _edge(p, 2.0, rot_index)
			e["rot"] = rot
			return e
	return {"pos": Vector3(_cell(p.x, 2.0), 0, _cell(p.z, 2.0)), "rot": rot}


static func _cell(v: float, size: float) -> float:
	return floorf(v / size) * size + size * 0.5


static func _edge(p: Vector3, size: float, rot_index: int) -> Dictionary:
	if rot_index % 2 == 0:
		return {"pos": Vector3(_cell(p.x, size), 0, roundf(p.z / size) * size), "rot": 0.0}
	return {"pos": Vector3(roundf(p.x / size) * size, 0, _cell(p.z, size)), "rot": PI / 2.0}


## Footprint on the ground (x, z) as an axis-aligned rectangle.
static func footprint(id: String, pos: Vector3, rot: float) -> Rect2:
	var size: Vector3 = BuildPieces.get_piece(id).get("size", Vector3.ONE)
	var w := size.x
	var d := size.z
	if absf(sin(rot)) > 0.5:
		var t := w
		w = d
		d = t
	return Rect2(pos.x - w * 0.5, pos.z - d * 0.5, w, d)


static func _layers_clash(a: String, b: String) -> bool:
	if a == b:
		return true
	return (a == "object" and b == "wall") or (a == "wall" and b == "object")


## True when the piece would overlap something already built that it may not share space with.
static func conflicts(id: String, pos: Vector3, rot: float, structures: Array) -> bool:
	var layer: String = BuildPieces.get_piece(id).get("layer", "object")
	var mine := _shrunk(footprint(id, pos, rot))
	for s in structures:
		var other: String = s["type"]
		var other_layer: String = BuildPieces.get_piece(other).get("layer", "object")
		if not _layers_clash(layer, other_layer):
			continue
		var sp := Vector3(s["pos"][0], s["pos"][1], s["pos"][2])
		if mine.intersects(_shrunk(footprint(other, sp, float(s.get("rot", 0.0))))):
			return true
	return false


static func _shrunk(r: Rect2) -> Rect2:
	return r.grow(-minf(SHRINK, minf(r.size.x, r.size.y) * 0.25))


## Is a point inside a foundation's square (with a little tolerance for walls on its edge)?
static func on_foundation(p: Vector3, foundation_pos: Vector3, tolerance := 0.3) -> bool:
	return absf(p.x - foundation_pos.x) <= 2.0 + tolerance and absf(p.z - foundation_pos.z) <= 2.0 + tolerance
