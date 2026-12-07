class_name Conveyors
extends RefCounted
## Belts, splitters, mergers and storage containers. Pure rules: all their state lives in the structure
## dictionaries, so it saves with the world.
## Everything sits on the 2 m grid. A piece faces along dir (local -z); items ride on belts as
## {id, p} where p runs 0 (just came on, at the back) to 1 (at the front, ready to move on).

const TYPES := ["belt", "splitter", "merger", "storage_container"]
## Pieces items ride on (the container just stores them).
const CARRIERS := ["belt", "splitter", "merger"]
const CELL := 2.0
## Tiles per second.
const SPEED := 1.0
## The closest two items can follow each other on a belt, in tiles.
const SPACING := 0.25
## How many items a splitter or merger holds while passing them on.
const SMALL := 1
## Seconds between items a container sends out onto each belt leading away from it.
const OUT_EVERY := 0.25


static func is_conveyor(type: String) -> bool:
	return TYPES.has(type)


## Pieces on the belt grid that face a way: conveyors and factory machines.
static func on_grid(type: String) -> bool:
	return TYPES.has(type) or Factory.is_factory(type)


static func cell_of(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x / CELL), floori(p.z / CELL))


static func cell_center(c: Vector2i, y := 0.0) -> Vector3:
	return Vector3((c.x + 0.5) * CELL, y, (c.y + 0.5) * CELL)


## Which grid step a piece turned by rot faces: forward is local -z.
static func dir_of(rot: float) -> Vector2i:
	return Vector2i(roundi(-sin(rot)), roundi(-cos(rot)))


static func rot_for(dir: Vector2i) -> float:
	return atan2(-float(dir.x), -float(dir.y))


## The nearest of the four grid directions to a camera yaw (the way you're looking).
static func dir_for_yaw(yaw: float) -> Vector2i:
	return dir_of(roundf(yaw / (PI / 2.0)) * (PI / 2.0))


static func left_of(d: Vector2i) -> Vector2i:
	return Vector2i(d.y, -d.x)


static func right_of(d: Vector2i) -> Vector2i:
	return Vector2i(-d.y, d.x)


## The cells (and the way each belt faces) for a belt drawn from a to b: along x first, then z.
## A single tile faces fallback. Returns [[cell, dir], ...].
static func path_cells(a: Vector2i, b: Vector2i, fallback: Vector2i) -> Array:
	if a == b:
		return [[a, fallback]]
	var out := []
	var c := a
	var sx := signi(b.x - a.x)
	var sz := signi(b.y - a.y)
	while c.x != b.x:
		var d := Vector2i(sx, 0)
		out.append([c, d])
		c += d
	while c.y != b.y:
		var d := Vector2i(0, sz)
		out.append([c, d])
		c += d
	# The end tile carries on the way the line was going.
	out.append([b, out.back()[1]])
	return out


static func moving(s: Dictionary) -> Array:
	var m = s.get("moving", [])
	return m if m is Array else []


## Conveyor pieces and factory machines by grid cell.
static func index(state: WorldState) -> Dictionary:
	var out := {}
	for s in state.structures:
		if on_grid(s["type"]):
			out[cell_of(state.structure_position(s))] = s
	return out


static func _capacity(type: String) -> int:
	return SMALL if type != "belt" else int(round(1.0 / SPACING))


## Can s take an item (id) arriving from the cell `from` right now?
static func accepts(s: Dictionary, cell: Vector2i, from: Vector2i, id := "") -> bool:
	var t: String = s["type"]
	if Factory.is_factory(t):
		return Factory.accepts(s, cell, from, id)
	if t == "storage_container":
		return true   # whether it fits is checked when it is put in
	var d := dir_of(float(s.get("rot", 0.0)))
	if from == cell + d:
		return false   # nothing comes in through the front
	if t != "merger" and from != cell - d:
		return false   # belts and splitters only take from behind
	var m := moving(s)
	if m.size() >= _capacity(t):
		return false
	for it in m:
		if float(it["p"]) < SPACING:
			return false
	return true


## Puts an item onto s (coming from `from`). Returns true when it went in.
static func push(s: Dictionary, cell: Vector2i, from: Vector2i, id: String) -> bool:
	if not accepts(s, cell, from, id):
		return false
	if Factory.is_factory(s["type"]):
		Factory.take(s, id)
		return true
	if s["type"] == "storage_container":
		var inv := Village.chest_inventory(s)
		if inv.add(id, 1) > 0:
			return false
		s["items"] = inv.to_data()
		return true
	var m := moving(s)
	m.append({"id": id, "p": 0.0})
	s["moving"] = m
	return true


## Where an item at the front of s tries to go next, in order.
static func _exits(s: Dictionary, cell: Vector2i) -> Array:
	var d := dir_of(float(s.get("rot", 0.0)))
	if s["type"] != "splitter":
		return [cell + d]
	var all := [cell + d, cell + left_of(d), cell + right_of(d)]
	var start := int(s.get("turn", 0)) % 3
	return [all[start], all[(start + 1) % 3], all[(start + 2) % 3]]


## Moves everything along by dt seconds.
static func tick(state: WorldState, dt: float, idx = null) -> void:
	var grid: Dictionary = idx if idx != null else index(state)
	for cell in grid:
		var s: Dictionary = grid[cell]
		if s["type"] == "storage_container":
			_send_out(s, cell, grid, dt)
			continue
		if Factory.is_factory(s["type"]):
			Factory.tick_one(s, cell, grid, dt)
			continue
		var m := moving(s)
		if m.is_empty():
			continue
		m.sort_custom(func(a, b): return float(a["p"]) > float(b["p"]))
		var limit := 1.0
		for it in m:
			it["p"] = minf(float(it["p"]) + SPEED * dt, limit)
			limit = float(it["p"]) - SPACING
		# The front item moves on when it reaches the end and something takes it.
		var front: Dictionary = m[0]
		if float(front["p"]) >= 1.0:
			var exits := _exits(s, cell)
			for i in exits.size():
				var to: Vector2i = exits[i]
				if grid.has(to) and push(grid[to], to, cell, front["id"]):
					m.remove_at(0)
					if s["type"] == "splitter":
						s["turn"] = (int(s.get("turn", 0)) + _exits_index_step(i)) % 3
					break
		s["moving"] = m


## After a splitter sends something out of exit i (counted from the one it tried first), it tries the
## next one first next time.
static func _exits_index_step(i: int) -> int:
	return i + 1


## A container puts items, one at a time, onto every belt that leads away from it.
static func _send_out(s: Dictionary, cell: Vector2i, grid: Dictionary, dt: float) -> void:
	var t := float(s.get("out_t", 0.0)) + dt
	if t < OUT_EVERY:
		s["out_t"] = t
		return
	s["out_t"] = 0.0
	var inv := Village.chest_inventory(s)
	if inv.slots.all(func(x): return x == null):
		return
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var to: Vector2i = cell + d
		if not grid.has(to):
			continue
		var b: Dictionary = grid[to]
		if Factory.is_factory(b["type"]):
			# A machine right beside the container takes what its recipe needs straight out of it.
			for slot in inv.slots:
				if slot != null and push(b, to, cell, slot["id"]):
					inv.remove(slot["id"], 1)
					break
			continue
		if not CARRIERS.has(b["type"]) or dir_of(float(b.get("rot", 0.0))) != d:
			continue
		var id := ""
		for slot in inv.slots:
			if slot != null:
				id = slot["id"]
				break
		if id == "":
			break
		if push(b, to, cell, id):
			inv.remove(id, 1)
	s["items"] = inv.to_data()


## Where each item riding on s is in the world: [[position, item id], ...].
static func item_positions(state: WorldState, s: Dictionary) -> Array:
	var out := []
	var c := state.structure_position(s)
	var d := dir_of(float(s.get("rot", 0.0)))
	var fwd := Vector3(d.x, 0, d.y)
	for it in moving(s):
		var p := float(it["p"])
		out.append([c + fwd * (p - 0.5) * CELL + Vector3(0, 0.45, 0), str(it["id"])])
	return out


## Everything riding on a piece, or inside a machine, as {item: count} (handed back when it is removed).
static func contents(s: Dictionary) -> Dictionary:
	if Factory.is_factory(s["type"]):
		return Factory.contents(s)
	var out := {}
	for it in moving(s):
		out[str(it["id"])] = int(out.get(str(it["id"]), 0)) + 1
	return out
