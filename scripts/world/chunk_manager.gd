class_name ChunkManager
extends Node3D
## Streams chunks in around a focus node. Data is built on worker threads; a few chunks are
## turned into meshes per frame so the game never stalls.

signal chunk_loaded(c: Vector2i)
signal chunk_unloaded(c: Vector2i)

const CHUNK_SIZE := 32.0
const MAX_IN_FLIGHT := 4
const APPLY_PER_FRAME := 2
const NEAR_RADIUS := 2

var view_radius := 6
var gen: WorldGen
var focus: Node3D
## Called with (chunk) right after a chunk is built, so game state can hide depleted props.
var on_chunk_built: Callable

var _chunks := {}       # Vector2i -> Chunk
var _tasks := {}        # Vector2i -> WorkerThreadPool task id
var _results := {}      # Vector2i -> data, written by worker threads
var _mutex := Mutex.new()
var _wanted: Array[Vector2i] = []
var _wanted_at := Vector2i(1 << 30, 0)
var _wanted_radius := -1
var _moved := false
## The player's flattened and raised ground (WorldState.land).
var land := {}
var _stale := {}        # chunks whose ground changed while they were being built
var _bare := {}         # Vector2i -> Array of Rect2: ground under buildings, kept free of grass


static func chunk_coord(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x / CHUNK_SIZE), floori(p.z / CHUNK_SIZE))


static func wanted_chunks(center: Vector2i, radius: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for dz in range(-radius, radius + 1):
		for dx in range(-radius, radius + 1):
			out.append(center + Vector2i(dx, dz))
	out.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return (a - center).length_squared() < (b - center).length_squared())
	return out


func loaded_count() -> int:
	return _chunks.size()


func is_loaded(c: Vector2i) -> bool:
	return _chunks.has(c)


func get_chunk(c: Vector2i) -> Chunk:
	return _chunks.get(c)


func loaded_chunks() -> Array:
	return _chunks.values()


## Ground height at a world position, from a loaded chunk if there is one.
func ground_height(x: float, z: float) -> float:
	var ch: Chunk = _chunks.get(chunk_coord(Vector3(x, 0, z)))
	if ch:
		return ch.height_at(x, z)
	return land.get(Vector2i(roundi(x / Chunk.STEP), roundi(z / Chunk.STEP)), gen.height(x, z))


## The reshaped ground a chunk needs to know about: its own points and one row more all round.
func land_in(c: Vector2i) -> Dictionary:
	var out := {}
	if land.is_empty():
		return out
	var per := int(CHUNK_SIZE / Chunk.STEP)
	for j in range(c.y * per - 1, (c.y + 1) * per + 2):
		for i in range(c.x * per - 1, (c.x + 1) * per + 2):
			if land.has(Vector2i(i, j)):
				out[Vector2i(i, j)] = land[Vector2i(i, j)]
	return out


## Sets grid points to new heights and rebuilds the ground there straight away.
func shape(points: Dictionary) -> void:
	var touched := {}
	var per := int(CHUNK_SIZE / Chunk.STEP)
	for p: Vector2i in points:
		land[p] = points[p]
		for dz in [-1, 1]:
			for dx in [-1, 1]:
				touched[Vector2i(floori(float(p.x + dx) / per), floori(float(p.y + dz) / per))] = true
	for c in touched:
		if _tasks.has(c):
			_stale[c] = true
		var old: Chunk = _chunks.get(c)
		if old == null:
			continue
		var data := Chunk.build_data(gen, c, CHUNK_SIZE, land_in(c))
		_chunks.erase(c)
		remove_child(old)
		old.queue_free()
		_add_chunk(data)
	if focus:
		_update_near(chunk_coord(focus.global_position))


## Loads the 3 x 3 chunks around the focus straight away (used when spawning).
func update_now() -> void:
	var center := chunk_coord(focus.global_position)
	for c in wanted_chunks(center, 1):
		if not _chunks.has(c):
			_add_chunk(Chunk.build_data(gen, c, CHUNK_SIZE, land_in(c)))
	_update_near(center)


func _process(_delta: float) -> void:
	if focus == null or gen == null:
		return
	var center := chunk_coord(focus.global_position)
	if center != _wanted_at or view_radius != _wanted_radius:
		_wanted_at = center
		_wanted_radius = view_radius
		_wanted = wanted_chunks(center, view_radius)
		_moved = true
	for c in _wanted:
		if _tasks.size() >= MAX_IN_FLIGHT:
			break
		if not _chunks.has(c) and not _tasks.has(c):
			_tasks[c] = WorkerThreadPool.add_task(_build_task.bind(c, land_in(c)), true)      # ahead of sounds and pictures
	_apply_finished(center)
	if not _moved and _tasks.is_empty():
		return   # everything in sight is up and you haven't left this chunk
	_moved = not _tasks.is_empty()
	for c in _chunks.keys():
		if _cheb(c, center) > view_radius + 1:
			_chunks[c].queue_free()
			_chunks.erase(c)
			chunk_unloaded.emit(c)
	_update_near(center)


func _build_task(c: Vector2i, shaped: Dictionary) -> void:
	var data := Chunk.build_data(gen, c, CHUNK_SIZE, shaped)
	_mutex.lock()
	_results[c] = data
	_mutex.unlock()


func _apply_finished(center: Vector2i) -> void:
	_mutex.lock()
	var done := _results.keys()
	_mutex.unlock()
	done.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return (a - center).length_squared() < (b - center).length_squared())
	var applied := 0
	for c in done:
		WorkerThreadPool.wait_for_task_completion(_tasks[c])
		_tasks.erase(c)
		_mutex.lock()
		var data: Dictionary = _results[c]
		_results.erase(c)
		_mutex.unlock()
		if _stale.erase(c):
			_moved = true
			continue   # the ground moved since: it is asked for again next frame
		if _chunks.has(c) or _cheb(c, center) > view_radius + 1:
			continue
		_add_chunk(data)
		applied += 1
		if applied >= APPLY_PER_FRAME:
			break


func _add_chunk(data: Dictionary) -> void:
	var ch := Chunk.new()
	add_child(ch)
	ch.apply(data, CHUNK_SIZE)
	ch.bare = _bare.get(ch.coord, [])
	_chunks[ch.coord] = ch
	if on_chunk_built.is_valid():
		on_chunk_built.call(ch)
	chunk_loaded.emit(ch.coord)


## Keeps grass off an area of ground (world x, z), or lets it grow back.
func cover(area: Rect2, on := true) -> void:
	var from := chunk_coord(Vector3(area.position.x, 0, area.position.y))
	var to := chunk_coord(Vector3(area.end.x, 0, area.end.y))
	for z in range(from.y, to.y + 1):
		for x in range(from.x, to.x + 1):
			var c := Vector2i(x, z)
			if not _bare.has(c):
				_bare[c] = []
			if on:
				_bare[c].append(area)
			else:
				_bare[c].erase(area)
			var ch: Chunk = _chunks.get(c)
			if ch:
				ch.bare = _bare[c]
				ch.refresh_grass()


func _update_near(center: Vector2i) -> void:
	for c in _chunks:
		_chunks[c].set_near(_cheb(c, center) <= NEAR_RADIUS)


static func _cheb(a: Vector2i, b: Vector2i) -> int:
	return maxi(absi(a.x - b.x), absi(a.y - b.y))


func _exit_tree() -> void:
	for c in _tasks:
		WorkerThreadPool.wait_for_task_completion(_tasks[c])
	_tasks.clear()
	_results.clear()
