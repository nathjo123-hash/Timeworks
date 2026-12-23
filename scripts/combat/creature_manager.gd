class_name CreatureManager
extends Node3D
## Keeps creatures alive in the chunks that are loaded: spawns them from the seed when a chunk
## loads, frees them when it unloads, and remembers kills until the creature comes back.

signal player_hit(amount: float, by: Creature)
signal killed(c: Creature)
signal boss_woke(b: Boss)
signal boss_noise(sound: String)

const ACTIVE_RADIUS := 70.0     # creatures further than this from you stand still
const VILLAGE_SAFE := 50.0      # no hostiles spawn this close to the totem
const SYNC_EVERY := 1.0

var gen: WorldGen
var chunks: ChunkManager
var state: WorldState
var player: Node3D

## True while you have a screen open: nothing attacks you when you can't see it coming.
var calm := false

## The cave you are in, or null. Only its creatures are awake while you are down there.
var cave: Cave = null

## Lists that stay whatever is loaded: bosses and raiders.
var _kept := {}
var boss: Boss = null

## You are carrying something farm animals and horses like.
var tasty := false

var _by_chunk := {}             # Vector2i -> Array[Creature]
var _sync := 0.0
var _making := -1


func _ready() -> void:
	_making = Beasts.prepare()


func _exit_tree() -> void:
	if _making >= 0:
		WorkerThreadPool.wait_for_task_completion(_making)
		_making = -1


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
	if cave != null:
		loaded[cave.coord] = true
	for k in _kept:
		loaded[k] = true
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


## Puts a boss in its ring.
func add_boss(id: String, at: Vector3) -> Boss:
	remove_boss()
	boss = Boss.new()
	boss.setup(id, at, Bosses.key(id), 9400)
	boss.manager = self
	add_child(boss)
	_by_chunk[Bosses.key(id)] = [boss]
	_kept[Bosses.key(id)] = true
	return boss


func remove_boss() -> void:
	if boss == null:
		return
	_kept.erase(boss.chunk)
	_by_chunk.erase(boss.chunk)
	if is_instance_valid(boss):
		boss.queue_free()
	boss = null


func tempts(c: Creature) -> bool:
	return tasty and Livestock.TYPES.has(c.type) and not c.angry


func player_velocity() -> Vector3:
	return player.velocity if player is CharacterBody3D else Vector3.ZERO


## Wakes a cave's guards as you go in, or puts them away as you leave (null).
func enter(c: Cave) -> void:
	if cave != null and _by_chunk.has(cave.coord):
		for cr in _by_chunk[cave.coord]:
			if is_instance_valid(cr):
				cr.queue_free()
		_by_chunk.erase(cave.coord)
	cave = c
	if c != null:
		var list := []
		for m in c.plan.creatures:
			if state.is_slain(c.coord, m["id"]):
				continue
			var home: Vector3 = c.position + m["home"]
			home.y = c.floor_height(home.x, home.z)
			list.append(_make(m["type"], home, c.coord, m["id"]))
		_by_chunk[c.coord] = list
	for key in _by_chunk:
		for cr in _by_chunk[key]:
			if is_instance_valid(cr):
				cr.visible = awake(cr)


## Is this creature on the same level as you?
func awake(cr: Creature) -> bool:
	return cr.chunk == cave.coord if cave != null else cr.chunk.x < Cave.KEYS / 2


## Can a creature step here?
func can_stand(p: Vector3) -> bool:
	return cave.can_stand(p) if cave != null else ground_height(p.x, p.z) >= WorldGen.SEA_LEVEL + 0.2


func _make(type: String, home: Vector3, c: Vector2i, id: int) -> Creature:
	var cr := Creature.new()
	cr.setup(type, home, c, id)
	cr.manager = self
	add_child(cr)
	return cr


## For tests: puts a creature somewhere now (it isn't saved or respawned).
func spawn(type: String, pos: Vector3) -> Creature:
	var c := cave.coord if cave != null else ChunkManager.chunk_coord(pos)
	var cr := _make(type, Vector3(pos.x, ground_height(pos.x, pos.z), pos.z), c, 9000 + get_child_count())
	if not _by_chunk.has(c):
		_by_chunk[c] = []
	_by_chunk[c].append(cr)
	return cr


func all() -> Array:
	var out := []
	for c in ([cave.coord] if cave != null else _by_chunk.keys()):
		for cr in _by_chunk.get(c, []):
			if is_instance_valid(cr) and cr.alive():
				out.append(cr)
	return out


func player_position() -> Vector3:
	return player.global_position if player else Vector3.ZERO


func ground_height(x: float, z: float) -> float:
	return cave.floor_height(x, z) if cave != null else chunks.ground_height(x, z)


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
