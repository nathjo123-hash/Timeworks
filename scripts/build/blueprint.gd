class_name Blueprint
extends RefCounted
## A copied layout: pieces with their places measured from one corner square, so the whole thing can be put
## down again somewhere else, turned by quarters. Pure maths; BuildMode does the building.
## {name, w, d, items: [{type, x, y, z, rot, paint?, recipe?}]}. The corner sits on the 4 m grid, so everything
## lines up again.

const MOST := 160
const KEEP := 6
const STEP := 4.0
const SKIP := ["totem", "time_machine", "town_zone", "factory_zone"]


## The square on the 4 m grid that holds p.
static func corner(p: Vector3) -> Vector2:
	return Vector2(floorf(p.x / STEP) * STEP, floorf(p.z / STEP) * STEP)


## The ground covered between two marked squares, both included.
static func area(a: Vector3, b: Vector3) -> Rect2:
	var p := corner(a)
	var q := corner(b)
	return Rect2(minf(p.x, q.x), minf(p.y, q.y), absf(p.x - q.x) + STEP, absf(p.y - q.y) + STEP)


## Copies everything built in an area. Heights are kept above the lowest thing there.
static func capture(state: WorldState, r: Rect2) -> Dictionary:
	var items := []
	var low := INF
	for s in state.structures:
		if not BuildPieces.is_piece(s["type"]) or SKIP.has(s["type"]) or not r.grow(0.05).has_point(Vector2(s["pos"][0], s["pos"][2])):
			continue
		low = minf(low, float(s["pos"][1]))
		items.append(s)
	var out := []
	for s in items.slice(0, MOST):
		var i := {"type": s["type"], "x": snappedf(s["pos"][0] - r.position.x, 0.01), "y": snappedf(s["pos"][1] - low, 0.01), "z": snappedf(s["pos"][2] - r.position.y, 0.01), "rot": float(s.get("rot", 0.0))}
		for k in ["paint", "recipe"]:
			if s.has(k):
				i[k] = s[k]
		out.append(i)
	out.sort_custom(func(a, b) -> bool: return _first(a["type"]) < _first(b["type"]))
	return {"name": describe(out), "w": r.size.x, "d": r.size.y, "items": out}


## Floors go down before walls, walls before roofs and what hangs on them.
static func _first(type: String) -> int:
	return {"floor": 0, "path": 0, "wall": 1, "object": 2, "belt": 2, "roof": 3, "hang": 4}.get(BuildPieces.get_piece(type).get("layer", "object"), 2)


static func describe(items: Array) -> String:
	var n := {}
	for i in items:
		n[i["type"]] = int(n.get(i["type"], 0)) + 1
	var by := n.keys()
	by.sort_custom(func(a, b) -> bool: return n[a] > n[b])
	return ", ".join(by.slice(0, 3).map(func(t: String) -> String: return "%d %s" % [n[t], BuildPieces.PIECES[t]["name"].to_lower()]))


## Where each piece goes with the layout's corner at `at`, turned quarter turns: [{type, pos, rot, paint?, recipe?}].
static func lay(plan: Dictionary, at: Vector2, turns: int) -> Array:
	var w: float = plan["w"]
	var d: float = plan["d"]
	var out := []
	for i in plan["items"]:
		var p := Vector2(i["x"], i["z"])
		var ww := w
		var dd := d
		for t in posmod(turns, 4):   # a quarter turn to the left, kept inside the same corner
			p = Vector2(p.y, ww - p.x)
			var k := ww
			ww = dd
			dd = k
		var c := {"type": i["type"], "pos": Vector3(at.x + p.x, float(i["y"]), at.y + p.y), "rot": _turned(i["type"], float(i["rot"]), turns)}
		for k in ["paint", "recipe"]:
			if i.has(k):
				c[k] = i[k]
		out.append(c)
	return out


static func _turned(type: String, rot: float, turns: int) -> float:
	var r := fposmod(rot + posmod(turns, 4) * PI * 0.5, TAU)
	if int(BuildPieces.get_piece(type).get("turns", 2)) == 2 and not Conveyors.on_grid(type):
		r = fposmod(r, PI)      # these look the same from both sides
		if r > PI - 0.01:
			r = 0.0
	return r


## Its size on the ground once turned.
static func size_of(plan: Dictionary, turns: int) -> Vector2:
	return Vector2(plan["w"], plan["d"]) if posmod(turns, 2) == 0 else Vector2(plan["d"], plan["w"])


static func cost(plan: Dictionary) -> Dictionary:
	var out := {}
	for i in plan["items"]:
		for id in BuildPieces.PIECES[i["type"]]["cost"]:
			out[id] = int(out.get(id, 0)) + int(BuildPieces.PIECES[i["type"]]["cost"][id])
	return out


static func valid(p: Variant) -> bool:
	return p is Dictionary and p.get("items") is Array and not p["items"].is_empty() and p["items"].all(func(i) -> bool: return i is Dictionary and BuildPieces.is_piece(str(i.get("type", ""))))
