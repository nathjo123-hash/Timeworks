class_name WorldMap
extends RefCounted
## The map's pictures: one small image for each 64 m square you have been near, drawn on worker threads
## from the same maths that makes the world, and kept. Also knows the finds in each square.

const CELL := 64.0
const PIXELS := 16
const MAX_IN_FLIGHT := 3
const SITE_ITEM := {"copper_rock": "copper_ore", "tin_rock": "tin_ore", "iron": "iron_ore", "coal": "coal", "ruin": "rune_shard", "rift": "ember_shard", "cave": "stone"}
## Finds are marked once the tribe knows what it's looking at.
const SITE_NEEDS := {"copper_rock": "prospecting", "tin_rock": "prospecting", "iron": "iron_prospecting", "coal": "coal_mining", "ruin": "arcana_lore", "rift": "ember_lore", "cave": ""}
const SITE_NAME := {"copper_rock": "Copper", "tin_rock": "Tin", "iron": "Iron", "coal": "Coal", "ruin": "Ruins", "rift": "Time rift", "cave": "Cave"}

var gen: WorldGen
var _pictures := {}     # Vector2i -> ImageTexture
var _tasks := {}
var _done := {}
var _mutex := Mutex.new()
var _sites := {}        # Vector2i -> Array of {kind, pos}


static func cell_of(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x / CELL), floori(p.z / CELL))


## The picture of a square, or null while it is still being drawn.
func picture(c: Vector2i) -> ImageTexture:
	if _pictures.has(c):
		return _pictures[c]
	if not _tasks.has(c) and _tasks.size() < MAX_IN_FLIGHT:
		_tasks[c] = WorkerThreadPool.add_task(_draw_task.bind(c), true)
	return null


## Collects finished pictures. Returns true when there are new ones to show.
func update() -> bool:
	if _tasks.is_empty():
		return false
	_mutex.lock()
	var ready := _done.duplicate()
	_done.clear()
	_mutex.unlock()
	for c in ready:
		WorkerThreadPool.wait_for_task_completion(_tasks[c])
		_tasks.erase(c)
		_pictures[c] = ImageTexture.create_from_image(ready[c])
	return not ready.is_empty()


func finish() -> void:
	for c in _tasks:
		WorkerThreadPool.wait_for_task_completion(_tasks[c])
	_tasks.clear()


func _draw_task(c: Vector2i) -> void:
	var img := draw(gen, c)
	_mutex.lock()
	_done[c] = img
	_mutex.unlock()


static func draw(g: WorldGen, c: Vector2i) -> Image:
	var step := CELL / PIXELS
	var img := Image.create(PIXELS, PIXELS, false, Image.FORMAT_RGB8)
	for j in PIXELS:
		var z := (c.y * CELL) + (j + 0.5) * step
		var west := g.height(c.x * CELL - step * 0.5, z)
		for i in PIXELS:
			var x := (c.x * CELL) + (i + 0.5) * step
			var h := g.height(x, z)
			var col: Color
			if h < WorldGen.SEA_LEVEL:
				col = Color(0.36, 0.7, 0.78).lerp(Color(0.1, 0.3, 0.52), clampf(-h / 9.0, 0.0, 1.0))
			else:
				# Lit from the west, so hills stand up off the page.
				col = g.ground_colour(g._biome_at(x, z, h), h).lerp(Color(0.86, 0.78, 0.6), 0.14)
				var lit := clampf((h - west) * 0.16, -0.3, 0.3)
				col = col.lightened(lit) if lit > 0.0 else col.darkened(-lit)
			img.set_pixel(i, j, col)
			west = h
	return img


## Ore, ruins and rifts in a square: [{kind, pos}].
func sites(c: Vector2i) -> Array:
	if _sites.has(c):
		return _sites[c]
	var out := []
	var size := ChunkManager.CHUNK_SIZE
	var per := int(CELL / size)
	for dz in per:
		for dx in per:
			var cx := c.x * per + dx
			var cz := c.y * per + dz
			var ore := gen.ore_site(cx, cz, size)
			if not ore.is_empty():
				out.append({"kind": ore["kind"], "pos": ore["pos"]})
			for kind in ["iron", "ruin", "coal"]:
				var s := gen._special_site(kind, cx, cz, size)
				if not s.is_empty():
					out.append({"kind": kind, "pos": s["pos"]})
			var rift := gen.rift_for_chunk(cx, cz, size)
			if not rift.is_empty():
				out.append({"kind": "rift", "pos": rift["pos"]})
			var cave := gen.cave_for_chunk(cx, cz, size)
			if not cave.is_empty():
				out.append({"kind": "cave", "pos": cave["pos"]})
	_sites[c] = out
	return out
