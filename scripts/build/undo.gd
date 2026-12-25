class_name Undo
extends RefCounted
## Takes back the last things done in build mode, newest first. Materials go back in your bag; putting back
## something you removed costs what you got for it.

const DEEP := 30

var build: BuildMode
var steps: Array = []


func _push(s: Dictionary) -> void:
	steps.append(s)
	if steps.size() > DEEP:
		steps.pop_front()


func added(list: Array) -> void:
	_push({"kind": "add", "list": list})


func took(s: Dictionary, ghost: bool) -> void:
	_push({"kind": "take", "it": s, "ghost": ghost})


func painted(s: Dictionary) -> void:
	_push({"kind": "paint", "it": s, "was": int(s.get("paint", 0))})


func shaped(was: Dictionary, cost: Dictionary) -> void:
	_push({"kind": "land", "was": was, "cost": cost})


func zoned(p: Vector3, piece: String) -> void:
	_push({"kind": "zone", "pos": p, "piece": piece, "was": build.state.zones.duplicate(true)})


func can() -> bool:
	return not steps.is_empty()


## Undoes one thing. Returns what to tell the player.
func back() -> String:
	if steps.is_empty():
		return "Nothing to undo"
	var s: Dictionary = steps.pop_back()
	match s["kind"]:
		"add":
			return _unbuild(s["list"])
		"take":
			return _rebuild(s)
		"paint":
			if not build.state.structures.has(s["it"]):
				return "That has gone since"
			if s["was"] == 0:
				s["it"].erase("paint")
			else:
				s["it"]["paint"] = s["was"]
			build.structures.refresh(s["it"])
			return "Put the old colour back"
		"land":
			var points := {}
			var plain := []
			for p: Vector2i in s["was"]:
				if s["was"][p] == null:
					plain.append(p)
					points[p] = build.chunks.gen.height(p.x * Chunk.STEP, p.y * Chunk.STEP)
				else:
					points[p] = s["was"][p]
			for t in build.state.structures + build.state.ghosts:
				for p: Vector2i in points:
					if Vector2(t["pos"][0] - p.x * Chunk.STEP, t["pos"][2] - p.y * Chunk.STEP).length() < 3.0:
						steps.append(s)
						return "Something is built on it now: take that away first"
			build.chunks.shape(points)
			_give(s["cost"])
			return "Put the ground back"
		"zone":
			build.state.zones = s["was"]
			build.structures.refresh_zones()
			return "Zone put back"
	return ""


func _give(items: Dictionary) -> void:
	for id in items:
		var left := build.inventory.add(id, int(items[id]))
		if left > 0:
			Village.deliver(build.state, id, left)


func _unbuild(list: Array) -> String:
	var n := 0
	var kept := 0
	for i in range(list.size() - 1, -1, -1):
		var s: Dictionary = list[i]
		if build.state.ghosts.has(s):
			_give(Ghosts.put_in(s))
			build.structures.remove_ghost(s)
			build.state.ghosts.erase(s)
			n += 1
		elif build.state.structures.has(s):
			if BuildPieces.is_storage(s["type"]) and not BuildMode._chest_empty(s):
				kept += 1
				continue
			_give(BuildPieces.PIECES[s["type"]]["cost"])
			_give(Conveyors.contents(s))
			build.structures.remove(s)
			build.state.remove_structure(s)
			n += 1
	if n == 0:
		return "It isn't empty, so it stays" if kept > 0 else "That has gone since"
	return "Took back %s" % (BuildPieces.PIECES[list[0]["type"]]["name"].to_lower() if list.size() == 1 else "%d pieces" % n)


func _rebuild(d: Dictionary) -> String:
	var s: Dictionary = d["it"]
	var pos := build.state.structure_position(s)
	if BuildGrid.conflicts(s["type"], pos, float(s.get("rot", 0.0)), build.state.structures + build.state.ghosts):
		return "Something else is there now"
	var cost: Dictionary = Ghosts.put_in(s) if d["ghost"] else BuildPieces.PIECES[s["type"]]["cost"]
	for id in cost:
		if build.inventory.count(id) < int(cost[id]):
			steps.append(d)
			return "You need %s to put it back" % AdRewards.text(cost)
	for id in cost:
		build.inventory.remove(id, int(cost[id]))
	if d["ghost"]:
		build.state.ghosts.append(s)
		build.structures.add_ghost(s)
	else:
		for k in ["moving", "buf", "made", "out", "job", "trip"]:    # whatever was in it came back to you
			s.erase(k)
		build.state.structures.append(s)
		build.structures.add(s)
	return "Put the %s back" % BuildPieces.PIECES[s["type"]]["name"].to_lower()
