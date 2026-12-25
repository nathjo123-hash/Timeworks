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
## Copying: "" for ordinary building, "mark" while choosing the ground to copy, "paste" while putting a copy down.
var copying := ""
var mark_from = null      # the first corner of the ground being copied, or null
var layout := {}          # the Blueprint being pasted
var history := Undo.new()
var _tiles: MultiMeshInstance3D   # a box for each piece of the layout
var colour := 1      # which of BuildPieces.PAINTS the brush holds

var _ghost: MeshInstance3D
var _good: StandardMaterial3D
var _bad: StandardMaterial3D
var _paint_mat: StandardMaterial3D
var _plan_mat: StandardMaterial3D   # blue: you can't afford it, so it goes down as a ghost
var _plan := {}        # {ok, pos, rot, reason} for placing, or {ok, structure} for removing
## Drawing a belt: the first tap sets where it starts, the second where it ends.
var belt_start = null   # Vector2i cell, or null
var _line: Array[MeshInstance3D] = []   # preview of the belt being drawn (two straight runs)


func _ready() -> void:
	_good = _ghost_material(Color(0.3, 1.0, 0.4, 0.4))
	_bad = _ghost_material(Color(1.0, 0.3, 0.25, 0.4))
	_paint_mat = _ghost_material(Color(1, 1, 1, 0.5))
	_plan_mat = _ghost_material(Color(0.35, 0.65, 1.0, 0.4))
	_ghost = MeshInstance3D.new()
	_ghost.visible = false
	add_child(_ghost)
	for i in 2:
		var seg := MeshInstance3D.new()
		seg.mesh = BoxMesh.new()
		seg.material_override = _good
		seg.visible = false
		add_child(seg)
		_line.append(seg)


func start() -> void:
	active = true
	history.build = self
	removing = false
	_set_ghost_mesh(piece)
	if structures:
		structures.show_zones(true)


func stop() -> void:
	active = false
	stop_copying()
	_ghost.visible = false
	_cancel_belt()
	if structures:
		structures.show_zones(false)


func choose(id: String) -> void:
	if id.begins_with("paint:"):
		colour = int(id.substr(6))
		id = "paint"
	piece = id
	removing = false
	stop_copying()
	_cancel_belt()
	_set_ghost_mesh(id)


## Turn cycles through all four ways for belts and the like; other pieces only have two.
func rotate() -> void:
	rot_index = (rot_index + 1) % 4


func _cancel_belt() -> void:
	belt_start = null
	for seg in _line:
		seg.visible = false


## The way a conveyor piece will face: where the camera looks, turned by Turn.
func conveyor_dir() -> Vector2i:
	var d := Conveyors.dir_for_yaw(rig.yaw)
	for i in rot_index:
		d = Conveyors.right_of(d)
	return d


func stop_copying() -> void:
	copying = ""
	mark_from = null
	if _tiles:
		_tiles.visible = false


## Copy: mark one corner, then the other.
func start_copy() -> void:
	removing = false
	_cancel_belt()
	stop_copying()
	copying = "mark"
	message.emit("Aim at one corner of what you want to copy and tap Place")


## Paste: the whole layout follows where you look until you put it down.
func start_paste(plan: Dictionary) -> void:
	removing = false
	_cancel_belt()
	stop_copying()
	layout = plan
	copying = "paste"
	rot_index = 0
	_ghost.visible = false
	message.emit("Aim, turn it if you like, then tap Place. Tap a piece in the bar to stop")


func _plan_copy() -> void:
	var here := aim_point()
	var from: Vector3 = mark_from if mark_from != null else here
	var r := Blueprint.area(from, here)
	if not _ghost.mesh is BoxMesh or not _ghost.has_meta("area"):
		_ghost.mesh = BoxMesh.new()
		_ghost.set_meta("area", true)
	(_ghost.mesh as BoxMesh).size = Vector3(r.size.x, 3.0, r.size.y)
	_ghost.visible = true
	_ghost.rotation = Vector3.ZERO
	_ghost.global_position = Vector3(r.get_center().x, chunks.ground_height(r.get_center().x, r.get_center().y) + 1.4, r.get_center().y)
	_ghost.material_override = _plan_mat


## Copies what is between the two corners. Returns the layout, or {} when it isn't finished.
func mark() -> Dictionary:
	if mark_from == null:
		mark_from = aim_point()
		message.emit("Now aim at the opposite corner and tap Place again")
		return {}
	var r := Blueprint.area(mark_from, aim_point())
	if r.size.x > 60.0 or r.size.y > 60.0:
		message.emit("That's too big to copy in one go")
		return {}
	var plan := Blueprint.capture(state, r)
	if plan["items"].is_empty():
		message.emit("There's nothing built there to copy")
		mark_from = null
		return {}
	return plan


## Where every piece of the layout would go now: Blueprint.lay with real heights, and whether each one fits.
func laid_out() -> Array:
	var size := Blueprint.size_of(layout, rot_index)
	var at := Blueprint.corner(aim_point() + Vector3(0, 0, -size.y * 0.35).rotated(Vector3.UP, rig.yaw) - Vector3(size.x * 0.5 - 2.0, 0, size.y * 0.5 - 2.0))
	var list := Blueprint.lay(layout, at, rot_index)
	var floors := list.filter(func(c) -> bool: return BuildPieces.is_floor(c["type"]))
	var base := -INF
	for f in floors:
		base = maxf(base, ground_for(f["type"], f["pos"]) - f["pos"].y)
	for c in list:
		var on: bool = floors.any(func(f) -> bool: return BuildGrid.on_foundation(c["pos"], f["pos"], 0.3))
		var y: float = base + c["pos"].y if on else ground_for(c["type"], c["pos"])
		c["ok"] = not is_nan(y)
		c["pos"].y = y if c["ok"] else chunks.ground_height(c["pos"].x, c["pos"].z)
		if chunks.ground_height(c["pos"].x, c["pos"].z) < WorldGen.SEA_LEVEL + 0.1 and c["type"] != "bridge":
			c["ok"] = false
		if c["ok"] and BuildGrid.conflicts(c["type"], c["pos"], c["rot"], state.structures + state.ghosts):
			c["ok"] = false
		if c["ok"] and c["type"] == "miner":
			c["ore"] = ore_at(c["pos"])
			c["ok"] = c["ore"] != ""
		if c["ok"] and BuildPieces.NEEDS_WATER.has(c["type"]):
			c["ok"] = BuildPieces.near_water(chunks.ground_height, c["pos"], WorldGen.SEA_LEVEL)
	return list


var _laid_at := ""

func _plan_paste() -> void:
	var a := aim_point()
	var key := "%d:%d:%d:%d" % [floori(a.x), floori(a.z), rot_index, state.structures.size() + state.ghosts.size()]
	if _tiles == null:
		_tiles = MultiMeshInstance3D.new()
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = BoxMesh.new()
		_tiles.multimesh = mm
		_tiles.material_override = _ghost_material(Color.WHITE)
		(_tiles.material_override as StandardMaterial3D).vertex_color_use_as_albedo = true
		_tiles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_tiles)
	if key == _laid_at and _tiles.visible:
		return
	_laid_at = key
	_ghost.visible = false
	var list := laid_out()
	_tiles.visible = true
	_tiles.multimesh.instance_count = list.size()
	for i in list.size():
		var c: Dictionary = list[i]
		var size: Vector3 = BuildPieces.get_piece(c["type"])["size"]
		size.y = maxf(size.y, 0.2)
		var b := Basis(Vector3.UP, c["rot"]).scaled_local(size * 0.98)
		_tiles.multimesh.set_instance_transform(i, Transform3D(b, c["pos"] + _ghost_offset(c["type"])))
		_tiles.multimesh.set_instance_color(i, Color(0.35, 0.65, 1.0, 0.4) if c["ok"] else Color(1.0, 0.3, 0.25, 0.4))


## Puts the layout down. What you can pay for is built; the rest goes down as plans.
func paste() -> bool:
	var made := []
	var built := 0
	var skipped := 0
	for c in laid_out():
		if not c["ok"]:
			skipped += 1
			continue
		var s := put(c["type"], c["pos"], c["rot"], c)
		made.append(s)
		if not s.has("need"):
			built += 1
	if made.is_empty():
		message.emit("None of it fits there")
		return false
	history.added(made)
	var parts := []
	if built > 0:
		parts.append("built %d" % built)
	if made.size() > built:
		parts.append("planned %d" % (made.size() - built))
	if skipped > 0:
		parts.append("%d wouldn't fit" % skipped)
	message.emit("Pasted: " + ", ".join(parts))
	return true


## Builds one piece, paying for it, or plans it when you can't. extra carries its paint, recipe and ore.
func put(type: String, pos: Vector3, rot: float, extra := {}) -> Dictionary:
	var cost: Dictionary = BuildPieces.PIECES[type]["cost"]
	var s: Dictionary
	var pay := BuildPieces.can_afford(type, inventory)
	if pay:
		for item in cost:
			inventory.remove(item, cost[item])
		s = state.add_structure(type, pos, rot)
		if BuildPieces.is_storage(type):
			s["items"] = []
	else:
		s = state.add_ghost(type, pos, rot, cost)
	for k in ["paint", "recipe", "ore"]:
		if extra.has(k):
			s[k] = extra[k]
	if pay:
		if BuildPieces.clears_props(type):
			_clear_props(BuildGrid.footprint(type, pos, rot))
		structures.add(s)
	else:
		structures.add_ghost(s)
	return s


func toggle_remove() -> void:
	stop_copying()
	removing = not removing
	if not removing:
		_set_ghost_mesh(piece)


func aim_point() -> Vector3:
	var fwd := Vector3(0, 0, -1).rotated(Vector3.UP, rig.yaw)
	return player.global_position + fwd * AIM_DISTANCE


func _process(_d: float) -> void:
	if not active:
		return
	if copying == "mark":
		_plan_copy()
	elif copying == "paste":
		_plan_paste()
	elif removing:
		_plan_remove()
	else:
		_plan_place()


func _plan_place() -> void:
	if piece == "paint":
		_plan_paint()
		return
	var turn := rot_index
	if int(BuildPieces.get_piece(piece).get("turns", 2)) == 4:   # furniture starts out facing you
		turn = posmod(roundi(rig.yaw / (PI / 2.0)) + rot_index, 4)
	var snapped := BuildGrid.snap(piece, aim_point(), turn)
	var pos: Vector3 = snapped["pos"]
	var rot: float = snapped["rot"]
	var reason := ""
	if Conveyors.on_grid(piece):
		rot = Conveyors.rot_for(conveyor_dir())
		if piece == "belt" and belt_start != null:
			_show_belt_line(belt_start, Conveyors.cell_of(pos))
	if BuildPieces.is_zone(piece):
		pos.y = chunks.ground_height(pos.x, pos.z)
		_plan = {"ok": true, "pos": pos, "rot": 0.0, "reason": ""}
		_ghost.visible = true
		_ghost.global_position = pos + Vector3(0, 0.1, 0)
		_ghost.rotation = Vector3.ZERO
		_ghost.material_override = _good if piece == "town_zone" else _plan_mat
		return
	if BuildPieces.LAND_TOOLS.has(piece):
		_plan_land(pos)
		return
	var y := ground_for(piece, pos)
	if BuildPieces.get_piece(piece)["layer"] == "hang":
		var out := hang_offset(pos, rot)
		if out <= 0.0:
			reason = "Hang it on a wall"
		else:
			pos += Vector3(0, 0, out).rotated(Vector3.UP, rot)
	if is_nan(y):
		reason = "A roof needs a floor under it"
		y = chunks.ground_height(pos.x, pos.z)
	pos.y = y
	if reason == "" and piece != "bridge" and y < WorldGen.SEA_LEVEL + 0.1:
		reason = "Can't build in water"
	if reason == "" and BuildPieces.NEEDS_WATER.has(piece) and not BuildPieces.near_water(chunks.ground_height, pos, WorldGen.SEA_LEVEL):
		reason = "Build it beside the water"
	if reason == "" and BuildGrid.conflicts(piece, pos, rot, state.structures + state.ghosts):
		reason = "Something is already there"
	var ore := ""
	if reason == "" and piece == "miner":
		ore = ore_at(pos)
		if ore == "":
			reason = "Put a miner right on an ore rock"
	# Can't afford it: it still goes down, as a ghost to be filled in later.
	var as_ghost := reason == "" and not BuildPieces.can_afford(piece, inventory)
	_plan = {"ok": reason == "", "pos": pos, "rot": rot, "reason": reason, "ghost": as_ghost, "ore": ore}
	_ghost.visible = true
	_ghost.global_position = pos + _ghost_offset(piece)
	_ghost.rotation = Vector3(0, rot, 0)
	_ghost.material_override = _bad if reason != "" else (_plan_mat if as_ghost else _good)


## Flatten or raise: shows the square, and why not when it can't be done.
func _plan_land(pos: Vector3) -> void:
	var level := chunks.ground_height(player.global_position.x, player.global_position.z)
	var land := Land.plan(piece, pos, level, state.structures + state.ghosts, chunks.ground_height, chunks.gen.height)
	var reason: String = land["reason"]
	if reason == "" and not inventory.has_tool("hoe"):
		reason = "You need a digging stick to shape the ground"
	elif reason == "" and not BuildPieces.can_afford(piece, inventory):
		reason = "It takes %s to raise a square" % BuildPieces.cost_text(piece).to_lower()
	var y := level if piece == "flatten" and level >= Land.DRY else chunks.ground_height(pos.x, pos.z) + Land.RAISE
	_plan = {"ok": reason == "", "pos": pos, "rot": 0.0, "reason": reason, "points": land["points"]}
	_ghost.visible = true
	_ghost.global_position = Vector3(pos.x, y + 0.05, pos.z)
	_ghost.rotation = Vector3.ZERO
	_ghost.material_override = _good if reason == "" else _bad


func _shape_land() -> bool:
	for item in BuildPieces.PIECES[piece]["cost"]:
		inventory.remove(item, BuildPieces.PIECES[piece]["cost"][item])
	var was := {}
	for p: Vector2i in _plan["points"]:
		was[p] = chunks.land.get(p, null)
	history.shaped(was, BuildPieces.PIECES[piece]["cost"])
	chunks.shape(_plan["points"])
	# Whoever was standing there comes up with the ground.
	var p := player.global_position
	var ground := chunks.ground_height(p.x, p.z)
	if p.y < ground and p.y > ground - 3.0:
		player.global_position.y = ground + 0.1
	message.emit("Levelled to where you stand" if piece == "flatten" else "Raised the ground")
	return true


## Paint: the thing nearest where you point takes the colour on the brush.
func _plan_paint() -> void:
	var s := _nearest(state.structures, func(id: String) -> bool: return BuildPieces.can_paint(id))
	_plan = {"ok": not s.is_empty(), "structure": s, "reason": "Point at a wall, floor, roof or piece of furniture"}
	_ghost.visible = not s.is_empty()
	if s.is_empty():
		return
	_set_ghost_mesh(s["type"])
	_ghost.global_position = state.structure_position(s) + _ghost_offset(s["type"])
	_ghost.rotation = Vector3(0, s.get("rot", 0.0), 0)
	var c: Color = BuildPieces.PAINTS[colour][1]
	_paint_mat.albedo_color = Color(c.r, c.g, c.b, 0.55)
	_ghost.material_override = _paint_mat


func _paint() -> bool:
	var s: Dictionary = _plan["structure"]
	if int(s.get("paint", 0)) == colour:
		message.emit("It's already that colour")
		return false
	history.painted(s)
	if colour == 0:
		s.erase("paint")
	else:
		s["paint"] = colour
	structures.refresh(s)
	message.emit("Painted it %s" % BuildPieces.PAINTS[colour][0].to_lower() if colour > 0 else "Back to how it was")
	return true


## How far out from the middle of the wall at pos something hung there sits; 0 when there is no wall.
func hang_offset(pos: Vector3, rot: float) -> float:
	for s in state.structures:
		if not BuildPieces.HANG_WALLS.has(s["type"]):
			continue
		var sp := state.structure_position(s)
		if absf(sin(float(s.get("rot", 0.0)) - rot)) < 0.1 and BuildGrid.footprint(s["type"], sp, float(s.get("rot", 0.0))).grow(0.05).has_point(Vector2(pos.x, pos.z)) \
				and absf(sp.y - player.global_position.y) < 3.0:
			return BuildPieces.get_piece(s["type"])["size"].z * 0.5 + 0.02
	return 0.0


## The nearest built thing to where you point that passes ok (type), or {}.
func _nearest(list: Array, ok: Callable) -> Dictionary:
	var aim := aim_point()
	var best := {}
	var best_d := REMOVE_REACH
	for s in list:
		if not ok.call(s["type"]):
			continue
		var d := Gatherer._flat_dist(state.structure_position(s), aim)
		# Roofs hang over the floor below them, so the floor wins unless you look up.
		if BuildPieces.ROOFS.has(s["type"]):
			d += 1.5 if rig.pitch < 0.1 else -2.0
		if d < best_d:
			best_d = d
			best = s
	return best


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
		return maxf(h + 0.15, WorldGen.SEA_LEVEL + 0.6) if id == "bridge" else h + 0.15
	if BuildPieces.is_path(id):
		var top := -INF
		for c in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2.ZERO]:
			top = maxf(top, chunks.ground_height(pos.x + c.x, pos.z + c.y))
		return top + 0.04
	var floor_top := NAN
	for s in state.structures:
		if BuildPieces.is_floor(s["type"]) and BuildGrid.on_foundation(pos, state.structure_position(s), 0.3 if not BuildPieces.ROOFS.has(id) else 0.1):
			var top := float(s["pos"][1])
			if is_nan(floor_top) or top > floor_top:
				floor_top = top
	if BuildPieces.ROOFS.has(id):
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
	if piece == "belt":
		return _confirm_belt()
	if not _plan.get("ok", false):
		message.emit(_plan.get("reason", "Can't build here"))
		return false
	if BuildPieces.LAND_TOOLS.has(piece):
		return _shape_land()
	if piece == "paint":
		return _paint()
	if BuildPieces.is_zone(piece):
		var p: Vector3 = _plan["pos"]
		var kind := state.toggle_zone(p.x, p.z, BuildPieces.ZONES[piece], p.y)
		structures.refresh_zones()
		history.zoned(p, piece)
		message.emit("Marked as %s zone" % kind if kind != "" else "Zone cleared")
		return true
	if _plan.get("ghost", false):
		var g := state.add_ghost(piece, _plan["pos"], _plan["rot"], BuildPieces.PIECES[piece]["cost"])
		if piece == "miner":
			g["ore"] = _plan["ore"]
		structures.add_ghost(g)
		history.added([g])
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
	if piece == "miner":
		s["ore"] = _plan["ore"]
	structures.add(s)
	history.added([s])
	if piece == "miner":
		message.emit("Built a miner on %s. It needs a steam engine close by or electric power" % ItemDB.item_name(_plan["ore"]).to_lower())
	elif Factory.is_factory(piece):
		message.emit("Built %s. Tap it to pick what it makes" % BuildPieces.PIECES[piece]["name"].to_lower())
	else:
		message.emit("Built %s" % BuildPieces.PIECES[piece]["name"].to_lower())
	return true


## What a miner would dig at pos: the nearest ore rock in the loaded chunks around it, or "".
func ore_at(pos: Vector3) -> String:
	var center := ChunkManager.chunk_coord(pos)
	var near := []
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			var ch: Chunk = chunks.get_chunk(center + Vector2i(dx, dz))
			if ch == null:
				continue
			for id in ch.props.size():
				if not ch.cleared.has(id):
					near.append(ch.props[id])
	return Factory.ore_near(near, pos)


## First tap: where the belt starts. Second tap: where it ends; the belt is laid between, along x then
## z. Tiles you can't afford go down as ghosts; tiles where something is in the way are skipped.
func _confirm_belt() -> bool:
	var here := Conveyors.cell_of(_plan["pos"])
	if belt_start == null:
		belt_start = here
		message.emit("Belt starts here. Aim at where it should end and tap Place again")
		return true
	var cells := Conveyors.path_cells(belt_start, here, conveyor_dir())
	_cancel_belt()
	var built := 0
	var planned := 0
	var skipped := 0
	var made := []
	for c in cells:
		var cell: Vector2i = c[0]
		var rot := Conveyors.rot_for(c[1])
		var pos := Conveyors.cell_center(cell)
		pos.y = ground_for("belt", pos)
		if chunks.ground_height(pos.x, pos.z) < WorldGen.SEA_LEVEL + 0.1 or BuildGrid.conflicts("belt", pos, rot, state.structures + state.ghosts):
			skipped += 1
			continue
		if BuildPieces.can_afford("belt", inventory):
			for item in BuildPieces.PIECES["belt"]["cost"]:
				inventory.remove(item, BuildPieces.PIECES["belt"]["cost"][item])
			var s := state.add_structure("belt", pos, rot)
			_clear_props(BuildGrid.footprint("belt", pos, rot))
			structures.add(s)
			made.append(s)
			built += 1
		else:
			made.append(state.add_ghost("belt", pos, rot, BuildPieces.PIECES["belt"]["cost"]))
			structures.add_ghost(made[-1])
			planned += 1
	if not made.is_empty():
		history.added(made)
	var parts := []
	if built > 0:
		parts.append("built %d" % built)
	if planned > 0:
		parts.append("planned %d as ghosts" % planned)
	if skipped > 0:
		parts.append("skipped %d in the way" % skipped)
	message.emit(("Belt: " + ", ".join(parts)) if not parts.is_empty() else "Nothing to lay there")
	return built + planned > 0


## Shows the belt that would be laid from a to b as two flat bars.
func _show_belt_line(a: Vector2i, b: Vector2i) -> void:
	var corner := Vector2i(b.x, a.y)
	var runs := [[a, corner], [corner, b]]
	for i in 2:
		var from: Vector2i = runs[i][0]
		var to: Vector2i = runs[i][1]
		var seg := _line[i]
		var pa := Conveyors.cell_center(from)
		var pb := Conveyors.cell_center(to)
		var mid := (pa + pb) * 0.5
		var size := Vector3(absf(pb.x - pa.x) + 1.6, 0.15, absf(pb.z - pa.z) + 1.6)
		(seg.mesh as BoxMesh).size = size
		seg.global_position = Vector3(mid.x, chunks.ground_height(mid.x, mid.z) + 0.4, mid.z)
		seg.visible = true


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
		history.took(s, true)
		message.emit("Removed the plan")
		return true
	if BuildPieces.is_storage(s["type"]) and not _chest_empty(s):
		message.emit("Empty it first")
		return false
	if BuildPieces.HANG_WALLS.has(s["type"]):   # what hangs on a wall comes down with it
		var on := BuildGrid.footprint(s["type"], state.structure_position(s), float(s.get("rot", 0.0))).grow(0.12)
		for h in state.structures.duplicate():
			if BuildPieces.get_piece(h["type"]).get("layer", "") == "hang" and on.has_point(Vector2(h["pos"][0], h["pos"][2])) and absf(h["pos"][1] - s["pos"][1]) < 1.0:
				for item in BuildPieces.PIECES[h["type"]]["cost"]:
					inventory.add(item, BuildPieces.PIECES[h["type"]]["cost"][item])
				structures.remove(h)
				state.remove_structure(h)
	var cost: Dictionary = BuildPieces.PIECES[s["type"]]["cost"].duplicate()
	var riding := Conveyors.contents(s)   # whatever was on the belt comes back too
	for item in riding:
		cost[item] = int(cost.get(item, 0)) + riding[item]
	for item in cost:
		if inventory.add(item, cost[item]) > 0:
			message.emit("Your bag is full")
	structures.remove(s)
	state.remove_structure(s)
	history.took(s, false)
	message.emit("Removed %s" % BuildPieces.PIECES[s["type"]]["name"].to_lower())
	return true


static func _chest_empty(s: Dictionary) -> bool:
	for slot in s.get("items", []):
		if slot != null:
			return false
	return true


func _set_ghost_mesh(id: String) -> void:
	if _ghost.has_meta("area"):
		_ghost.remove_meta("area")
	var size: Vector3 = BuildPieces.get_piece(id).get("size", Vector3.ONE)
	if id in ["roof", "tile_roof"]:
		var prism := PrismMesh.new()
		prism.size = Vector3(4.5, 1.6, 4.5)
		_ghost.mesh = prism
	else:
		var box := BoxMesh.new()
		box.size = Vector3(size.x, maxf(size.y, 0.2), size.z)
		_ghost.mesh = box


static func _ghost_offset(id: String) -> Vector3:
	if BuildPieces.ROOFS.has(id):
		return Vector3(0, 3.8 if id != "flat_roof" else 3.2, 0)
	if BuildPieces.is_floor(id):
		return Vector3(0, -0.2, 0)
	if BuildPieces.get_piece(id).get("layer", "") == "hang":
		return Vector3(0, 1.7, 0.05)
	var size: Vector3 = BuildPieces.get_piece(id).get("size", Vector3.ONE)
	return Vector3(0, size.y * 0.5, 0)


static func _ghost_material(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.no_depth_test = false
	return m
