class_name BuildMode
extends Node
## Build mode: a see-through ghost of the chosen piece sits on the grid in front of the camera.
## Green means it can be placed, red means it can't. Remove mode picks the nearest built piece.

signal message(text: String)

const AIM_DISTANCE := 3.5
const REMOVE_REACH := 3.0

var player: Player
var rig: CameraRig
var chunks: ChunkManager
var state: WorldState
var structures: Structures
var inventory: Inventory

var active := false
var piece := "foundation"
var rot_index := 0
var removing := false

var _ghost: MeshInstance3D
var _good: StandardMaterial3D
var _bad: StandardMaterial3D
var _plan_mat: StandardMaterial3D   # blue: you can't afford it, so it goes down as a ghost
var _plan := {}        # {ok, pos, rot, reason} for placing, or {ok, structure} for removing


func _ready() -> void:
	_good = _ghost_material(Color(0.3, 1.0, 0.4, 0.4))
	_bad = _ghost_material(Color(1.0, 0.3, 0.25, 0.4))
	_plan_mat = _ghost_material(Color(0.35, 0.65, 1.0, 0.4))
	_ghost = MeshInstance3D.new()
	_ghost.visible = false
	add_child(_ghost)


func start() -> void:
	active = true
	removing = false
	_set_ghost_mesh(piece)
	if structures:
		structures.show_zones(true)


func stop() -> void:
	active = false
	_ghost.visible = false
	if structures:
		structures.show_zones(false)


func choose(id: String) -> void:
	piece = id
	removing = false
	_set_ghost_mesh(id)


func rotate() -> void:
	rot_index = (rot_index + 1) % 2


func toggle_remove() -> void:
	removing = not removing
	if not removing:
		_set_ghost_mesh(piece)


func aim_point() -> Vector3:
	var fwd := Vector3(0, 0, -1).rotated(Vector3.UP, rig.yaw)
	return player.global_position + fwd * AIM_DISTANCE


func _process(_d: float) -> void:
	if not active:
		return
	if removing:
		_plan_remove()
	else:
		_plan_place()


func _plan_place() -> void:
	var snapped := BuildGrid.snap(piece, aim_point(), rot_index)
	var pos: Vector3 = snapped["pos"]
	var rot: float = snapped["rot"]
	var reason := ""
	if BuildPieces.is_zone(piece):
		pos.y = chunks.ground_height(pos.x, pos.z)
		_plan = {"ok": true, "pos": pos, "rot": 0.0, "reason": ""}
		_ghost.visible = true
		_ghost.global_position = pos + Vector3(0, 0.1, 0)
		_ghost.rotation = Vector3.ZERO
		_ghost.material_override = _good if piece == "town_zone" else _plan_mat
		return
	var y := ground_for(piece, pos)
	if is_nan(y):
		reason = "A roof needs a floor under it"
		y = chunks.ground_height(pos.x, pos.z)
	pos.y = y
	if reason == "" and chunks.ground_height(pos.x, pos.z) < WorldGen.SEA_LEVEL + 0.1:
		reason = "Can't build in water"
	if reason == "" and BuildPieces.NEEDS_WATER.has(piece) and not BuildPieces.near_water(chunks.ground_height, pos, WorldGen.SEA_LEVEL):
		reason = "Build it beside the water"
	if reason == "" and BuildGrid.conflicts(piece, pos, rot, state.structures + state.ghosts):
		reason = "Something is already there"
	# Can't afford it: it still goes down, as a ghost to be filled in later.
	var as_ghost := reason == "" and not BuildPieces.can_afford(piece, inventory)
	_plan = {"ok": reason == "", "pos": pos, "rot": rot, "reason": reason, "ghost": as_ghost}
	_ghost.visible = true
	_ghost.global_position = pos + _ghost_offset(piece)
	_ghost.rotation = Vector3(0, rot, 0)
	_ghost.material_override = _bad if reason != "" else (_plan_mat if as_ghost else _good)


func _plan_remove() -> void:
	var aim := aim_point()
	var best := {}
	var best_d := REMOVE_REACH
	var is_ghost := false
	for li in 2:
		var list: Array = state.structures if li == 0 else state.ghosts
		for s in list:
			if not BuildPieces.is_piece(s["type"]):
				continue
			var d := Gatherer._flat_dist(state.structure_position(s), aim)
			if d < best_d:
				best_d = d
				best = s
				is_ghost = li == 1
	_plan = {"ok": not best.is_empty(), "structure": best, "ghost": is_ghost, "reason": "Nothing to remove here"}
	if best.is_empty():
		_ghost.visible = false
		return
	_set_ghost_mesh(best["type"])
	_ghost.visible = true
	_ghost.global_position = state.structure_position(best) + _ghost_offset(best["type"])
	_ghost.rotation = Vector3(0, best.get("rot", 0.0), 0)
	_ghost.material_override = _bad


## Height a piece sits at: a floor's top, the floor under it, or the ground. NAN if it can't go there.
func ground_for(id: String, pos: Vector3) -> float:
	if BuildPieces.is_floor(id):
		var h := -INF
		for c in [Vector2(-2, -2), Vector2(2, -2), Vector2(-2, 2), Vector2(2, 2), Vector2.ZERO]:
			h = maxf(h, chunks.ground_height(pos.x + c.x, pos.z + c.y))
		return h + 0.15
	if BuildPieces.is_path(id):
		var top := -INF
		for c in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2.ZERO]:
			top = maxf(top, chunks.ground_height(pos.x + c.x, pos.z + c.y))
		return top + 0.04
	var floor_top := NAN
	for s in state.structures:
		if BuildPieces.is_floor(s["type"]) and BuildGrid.on_foundation(pos, state.structure_position(s), 0.3 if id != "roof" else 0.1):
			var top := float(s["pos"][1])
			if is_nan(floor_top) or top > floor_top:
				floor_top = top
	if id == "roof":
		return floor_top
	return floor_top if not is_nan(floor_top) else chunks.ground_height(pos.x, pos.z)


## Places (or removes) using the current plan. Returns true on success.
func confirm() -> bool:
	if not active:
		return false
	if removing:
		_plan_remove()
		return _remove()
	_plan_place()
	if not _plan.get("ok", false):
		message.emit(_plan.get("reason", "Can't build here"))
		return false
	if BuildPieces.is_zone(piece):
		var p: Vector3 = _plan["pos"]
		var kind := state.toggle_zone(p.x, p.z, BuildPieces.ZONES[piece], p.y)
		structures.refresh_zones()
		message.emit("Marked as %s zone" % kind if kind != "" else "Zone cleared")
		return true
	if _plan.get("ghost", false):
		var g := state.add_ghost(piece, _plan["pos"], _plan["rot"], BuildPieces.PIECES[piece]["cost"])
		structures.add_ghost(g)
		message.emit("Planned %s. It needs %s: tap it to put things in, or give someone the Builder job" % [BuildPieces.PIECES[piece]["name"].to_lower(), Ghosts.missing_text(g)])
		return true
	var cost: Dictionary = BuildPieces.PIECES[piece]["cost"]
	for item in cost:
		inventory.remove(item, cost[item])
	var s := state.add_structure(piece, _plan["pos"], _plan["rot"])
	if BuildPieces.clears_props(piece):
		_clear_props(BuildGrid.footprint(piece, _plan["pos"], _plan["rot"]))
	if BuildPieces.is_storage(piece):
		s["items"] = []
	structures.add(s)
	message.emit("Built %s" % BuildPieces.PIECES[piece]["name"].to_lower())
	return true


## Removes plants and rocks from under a new floor, for good.
func _clear_props(area: Rect2) -> void:
	var center := ChunkManager.chunk_coord(Vector3(area.get_center().x, 0, area.get_center().y))
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			var ch: Chunk = chunks.get_chunk(center + Vector2i(dx, dz))
			if ch == null:
				continue
			var touched := false
			for id in ch.props.size():
				var p: Vector3 = ch.props[id]["pos"]
				if area.grow(0.6).has_point(Vector2(p.x, p.z)) and not ch.cleared.has(id):
					state.depleted[WorldState.key(ch.coord, id)] = state.clock + WorldState.CLEARED
					ch.cleared[id] = true
					ch.hidden[id] = true
					touched = true
			if touched:
				ch.rebuild_props()


func _remove() -> bool:
	if not _plan.get("ok", false):
		message.emit(_plan.get("reason", "Nothing to remove here"))
		return false
	var s: Dictionary = _plan["structure"]
	if _plan.get("ghost", false):
		var back := Ghosts.put_in(s)
		for item in back:
			var left := inventory.add(item, back[item])
			if left > 0:
				left = Village.deliver(state, item, left)
			if left > 0:
				message.emit("Your bag is full")
		structures.remove_ghost(s)
		state.ghosts.erase(s)
		message.emit("Removed the plan")
		return true
	if BuildPieces.is_storage(s["type"]) and not _chest_empty(s):
		message.emit("Empty it first")
		return false
	var cost: Dictionary = BuildPieces.PIECES[s["type"]]["cost"]
	for item in cost:
		if inventory.add(item, cost[item]) > 0:
			message.emit("Your bag is full")
	structures.remove(s)
	state.remove_structure(s)
	message.emit("Removed %s" % BuildPieces.PIECES[s["type"]]["name"].to_lower())
	return true


static func _chest_empty(s: Dictionary) -> bool:
	for slot in s.get("items", []):
		if slot != null:
			return false
	return true


func _set_ghost_mesh(id: String) -> void:
	var size: Vector3 = BuildPieces.get_piece(id).get("size", Vector3.ONE)
	if id == "roof":
		var prism := PrismMesh.new()
		prism.size = Vector3(4.5, 1.6, 4.5)
		_ghost.mesh = prism
	else:
		var box := BoxMesh.new()
		box.size = Vector3(size.x, maxf(size.y, 0.2), size.z)
		_ghost.mesh = box


static func _ghost_offset(id: String) -> Vector3:
	if id == "roof":
		return Vector3(0, 3.8, 0)
	if BuildPieces.is_floor(id):
		return Vector3(0, -0.2, 0)
	var size: Vector3 = BuildPieces.get_piece(id).get("size", Vector3.ONE)
	return Vector3(0, size.y * 0.5, 0)


static func _ghost_material(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.no_depth_test = false
	return m
