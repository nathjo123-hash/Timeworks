class_name CreatureManager
extends Node3D
## Keeps creatures alive in the chunks that are loaded: spawns them from the seed when a chunk
## loads, frees them when it unloads, and remembers kills until the creature comes back.

signal player_hit(amount: float, by: Creature)
signal killed(c: Creature)

const ACTIVE_RADIUS := 70.0     # creatures further than this from you stand still
const VILLAGE_SAFE := 50.0      # no hostiles spawn this close to the totem
const SYNC_EVERY := 1.0

var gen: WorldGen
var chunks: ChunkManager
var state: WorldState
var player: Node3D

## True while you have a screen open: nothing attacks you when you can't see it coming.
var calm := false

var _by_chunk := {}             # Vector2i -> Array[Creature]
var _sync := 0.0


func _process(delta: float) -> void:
	_sync += delta
	if _sync >= SYNC_EVERY:
		_sync = 0.0
		sync()


## Spawns creatures for newly loaded chunks and frees those whose chunk unloaded.
func sync() -> void:
	var loaded := {}
	for ch in chunks.loaded_chunks():
		loaded[ch.coord] = true
		if not _by_chunk.has(ch.coord):
			_spawn_chunk(ch.coord)
	for c in _by_chunk.keys():
		if not loaded.has(c):
			for cr in _by_chunk[c]:
				if is_instance_valid(cr):
					cr.queue_free()
			_by_chunk.erase(c)


func _spawn_chunk(c: Vector2i) -> void:
	var list := []
	var totem := Village.totem(state)
	for m in gen.creatures_for_chunk(c.x, c.y, ChunkManager.CHUNK_SIZE):
		if state.is_slain(c, m["id"]):
			continue
		if Creatures.is_hostile(m["type"]) and not totem.is_empty() \
				and Gatherer._flat_dist(m["home"], state.structure_position(totem)) < VILLAGE_SAFE:
			continue
		list.append(_make(m["type"], m["home"], c, m["id"]))
	_by_chunk[c] = list


func _make(type: String, home: Vector3, c: Vector2i, id: int) -> Creature:
	var cr := Creature.new()
	cr.setup(type, home, c, id)
	cr.manager = self
	add_child(cr)
	return cr


## For tests: puts a creature somewhere now (it isn't saved or respawned).
func spawn(type: String, pos: Vector3) -> Creature:
	var c := ChunkManager.chunk_coord(pos)
	var cr := _make(type, Vector3(pos.x, ground_height(pos.x, pos.z), pos.z), c, 9000 + get_child_count())
	if not _by_chunk.has(c):
		_by_chunk[c] = []
	_by_chunk[c].append(cr)
	return cr


func all() -> Array:
	var out := []
	for c in _by_chunk:
		for cr in _by_chunk[c]:
			if is_instance_valid(cr) and cr.alive():
				out.append(cr)
	return out


func player_position() -> Vector3:
	return player.global_position if player else Vector3.ZERO


func ground_height(x: float, z: float) -> float:
	return chunks.ground_height(x, z)


func hit_player(amount: float, by: Creature) -> void:
	player_hit.emit(amount, by)


## The creature to hit: the nearest one in reach, preferring those in front of you.
func target_for(from: Vector3, facing: Vector3, reach: float) -> Creature:
	var best: Creature = null
	var best_score := INF
	for cr in all():
		var d := Gatherer._flat_dist(from, cr.position)
		if d > reach + cr.radius():
			continue
		var to := Vector3(cr.position.x - from.x, 0.0, cr.position.z - from.z).normalized()
		var score := d - 1.5 * to.dot(facing)
		if score < best_score:
			best_score = score
			best = cr
	return best


## Called by main after a killing blow: remember it so it stays gone until it respawns.
func on_killed(cr: Creature) -> void:
	if cr.cid < 9000:
		state.slay(cr.chunk, cr.cid, Creatures.RESPAWN)
	if _by_chunk.has(cr.chunk):
		_by_chunk[cr.chunk].erase(cr)
	killed.emit(cr)
