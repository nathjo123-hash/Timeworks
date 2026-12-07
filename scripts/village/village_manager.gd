class_name VillageManager
extends Node3D
## Runs the tribe: new arrivals in the morning, feeding, happiness, and the villager nodes.

signal message(text: String)
signal arrived(villager: Dictionary)
signal tier_changed(tier: String)
## A builder put materials into a ghost (redraw it), or filled it (make it real).
signal ghost_changed(ghost: Dictionary)
signal ghost_finished(ghost: Dictionary)

const CHECK_EVERY := 5.0
const FOOD_DRAIN := 100.0 / 1200.0    # a full villager gets hungry over 20 minutes
const EAT_BELOW := 50.0
const SEARCH_RADIUS := 45.0

var village := Village.new()
var state: WorldState
var chunks: ChunkManager
var day_night: DayNight
var structures: Structures

var _nodes := {}         # name -> Villager
var _check := 0.0
## The current age: decides the style of new homes and what villagers wear.
var age := 1
## Clears trees and rocks for good from a ground rectangle (set by main; optional in tests).
var clear_ground: Callable
## How many people the homes hold, kept up to date by update_homes.
var _home_capacity := -1
## Homes built or upgraded per check, so the town grows a little at a time.
const HOMES_PER_CHECK := 2
## What builders are carrying to each ghost right now: ghost key -> {item: count}.
var _incoming := {}


func load_data(d: Dictionary) -> void:
	village.from_data(d)
	for v in village.villagers:
		_spawn_node(v)


func to_data() -> Dictionary:
	return village.to_data()


func totem_position() -> Vector3:
	var t := Village.totem(state)
	return state.structure_position(t) if not t.is_empty() else Vector3.ZERO


func _process(delta: float) -> void:
	for v in village.villagers:
		_feed(v, delta)
	_check += delta
	if _check < CHECK_EVERY:
		return
	_check = 0.0
	var morning := day_night.time > 0.26 and day_night.time < 0.45
	var day := int(state.clock / DayNight.DAY_LENGTH)
	update_homes(HOMES_PER_CHECK)
	if morning:
		var before := Village.tier_name(village.villagers.size())
		var n := village.arrivals_today(state, day)
		for i in n:
			_arrive(day)
		var after := Village.tier_name(village.villagers.size())
		if after != before:
			_tier_up(after)
	for name in _nodes:
		_nodes[name].update_label()


func _feed(v: Dictionary, delta: float) -> void:
	v["food"] = maxf(0.0, float(v["food"]) - FOOD_DRAIN * delta)
	if float(v["food"]) < EAT_BELOW:
		var f := Village.take_food(state)
		if f > 0.0:
			v["food"] = minf(100.0, float(v["food"]) + f * 2.0)
	var target := 40.0
	target += 30.0 if float(v["food"]) > 30.0 else -25.0
	var bed := bed_for(v)
	if not bed.is_empty():
		target += 20.0 if _under_roof(state.structure_position(bed)) else 8.0
	elif _has_home(v):
		target += 20.0
	target += minf(10.0, Village.structures_of(state, "fence").size() * 0.5)
	v["happiness"] = move_toward(float(v["happiness"]), clampf(target, 0.0, 100.0), delta * 0.2)


func _arrive(day: int) -> void:
	var taken := []
	for v in village.villagers:
		taken.append(v["name"])
	var name := VillagerNames.pick(taken)
	var spot := totem_position() + Vector3(3, 0, 3)
	spot.y = chunks.ground_height(spot.x, spot.z)
	var v := village.add_villager(name, spot)
	var n := village.villagers.size()
	if n <= Village.STORY_QUESTS.size():
		v["quest"] = Village.STORY_QUESTS[n - 1]
	else:
		v["quest"] = Village.WELCOME_QUESTS[(n + day) % Village.WELCOME_QUESTS.size()]
	village.last_arrival_day = day
	_spawn_node(v)
	message.emit("%s has joined your tribe! Talk to them at the totem" % name)
	arrived.emit(v)


func _tier_up(tier: String) -> void:
	message.emit("Your tribe has grown into a %s!" % tier)
	update_totem()
	tier_changed.emit(tier)


## A villager without a bed of their own still lives well if the homes have room for them.
func _has_home(v: Dictionary) -> bool:
	if _home_capacity < 0:
		_home_capacity = Housing.total_capacity(Housing.homes(state))
	return village.villagers.find(v) < _home_capacity


## Builds homes the village is short of, then rebuilds old ones in this age's style, at most `steps`
## changes in all. Returns how many changes it made.
func update_homes(steps: int) -> int:
	var t := Village.totem(state)
	if t.is_empty() or steps <= 0:
		return 0
	var center := state.structure_position(t)
	var style := Housing.style_for(age)
	var have := Housing.homes(state)
	var changed := 0
	var need := Housing.homes_needed(village.villagers.size(), age)
	if have.size() < need:
		var taken := {}
		for h in have:
			var p = h.get("plot", [])
			if p is Array and p.size() == 2:
				taken[Vector2i(int(p[0]), int(p[1]))] = true
		for plot in Housing.plots():
			if have.size() >= need or changed >= steps:
				break
			if taken.has(plot):
				continue
			var pos := Housing.plot_position(center, plot)
			var y := _plot_height(pos)
			if is_nan(y) or Housing.blocked(pos, state.structures + state.ghosts, state.zones):
				continue
			pos.y = y
			var s := state.add_structure("home", pos, Housing.facing(center, pos))
			s["style"] = style
			s["plot"] = [plot.x, plot.y]
			taken[plot] = true
			have.append(s)
			if clear_ground.is_valid():
				clear_ground.call(Housing.plot_rect(pos))
			if structures:
				structures.add(s)
			changed += 1
	# Then the oldest homes, nearest the totem first, are rebuilt in the new style.
	for h in have:
		if changed >= steps:
			break
		if Housing.older(str(h.get("style", "tent")), style):
			h["style"] = style
			if structures:
				structures.refresh(h)
			changed += 1
	if changed > 0:
		_home_capacity = Housing.total_capacity(have)
	return changed


## Builds and upgrades every home that is due, at once (for tests and loading screens).
func settle_homes() -> void:
	while update_homes(100) > 0:
		pass


## The height to build a home at: the highest corner, or NAN on water or a steep slope.
func _plot_height(pos: Vector3) -> float:
	var lo := INF
	var hi := -INF
	var half := Housing.PLOT * 0.4
	for c in [Vector2(-half, -half), Vector2(half, -half), Vector2(-half, half), Vector2(half, half), Vector2.ZERO]:
		var h := chunks.ground_height(pos.x + c.x, pos.z + c.y)
		lo = minf(lo, h)
		hi = maxf(hi, h)
	if lo < WorldGen.SEA_LEVEL + 0.3 or hi - lo > Housing.MAX_SLOPE:
		return NAN
	return hi


## The nearest ghost a builder can fetch something for, or {}.
func ghost_task(from: Vector3) -> Dictionary:
	return Ghosts.task_for(state, from, _incoming)


func reserve(g: Dictionary, id: String, n: int) -> void:
	var k := Ghosts.key(g)
	var c: Dictionary = _incoming.get(k, {})
	c[id] = int(c.get(id, 0)) + n
	_incoming[k] = c


func unreserve(g: Dictionary, id: String, n: int) -> void:
	var k := Ghosts.key(g)
	if not _incoming.has(k):
		return
	var c: Dictionary = _incoming[k]
	c[id] = int(c.get(id, 0)) - n
	if int(c[id]) <= 0:
		c.erase(id)
	if c.is_empty():
		_incoming.erase(k)


## A builder has put something into a ghost.
func ghost_delivered(g: Dictionary) -> void:
	if Ghosts.is_complete(g):
		_incoming.erase(Ghosts.key(g))
		ghost_finished.emit(g)
	else:
		ghost_changed.emit(g)


## Dresses everyone for the current age.
func restyle_villagers() -> void:
	for name in _nodes:
		_nodes[name].restyle()


## Shows the village tier on the totem.
func update_totem() -> void:
	var t := Village.totem(state)
	if t.is_empty():
		return
	var tier := Village.tier_index(village.villagers.size())
	if int(t.get("tier", 0)) != tier:
		t["tier"] = tier
		structures.refresh(t)


## Scholars at work right now (studying at a fire circle, or working out of sight).
func scholars() -> int:
	var n := 0
	for v in village.villagers:
		if v["job"] != "scholar" or not Village.can_work(v) or float(v["happiness"]) < 25.0:
			continue
		var node := node_for(v["name"])
		if node == null or node.mode == "studying" or not chunks.is_loaded(ChunkManager.chunk_coord(node.position)):
			n += 1
	return n


## For tests and debugging: brings someone in now, ignoring the morning rule.
func force_arrival() -> Dictionary:
	_arrive(int(state.clock / DayNight.DAY_LENGTH))
	return village.villagers.back()


func _spawn_node(v: Dictionary) -> void:
	var node := Villager.new()
	node.data = v
	node.manager = self
	add_child(node)
	_nodes[v["name"]] = node


func node_for(name: String) -> Villager:
	return _nodes.get(name)


## Each villager sleeps in their own bed, in order of arrival.
func bed_for(v: Dictionary) -> Dictionary:
	var beds := Village.structures_of(state, "bed")
	var i := village.villagers.find(v)
	return beds[i] if i >= 0 and i < beds.size() else {}


func _under_roof(p: Vector3) -> bool:
	for s in state.structures:
		if s["type"] == "roof" and BuildGrid.on_foundation(p, state.structure_position(s), 0.0):
			return true
	return false


func has_cart() -> bool:
	return not Village.structures_of(state, "hand_cart").is_empty()


## How many times as much villagers carry: 5 with an ore cart on a track, 3 with a hand cart, else 1.
func cart_factor() -> int:
	if not Village.structures_of(state, "ore_cart").is_empty() and not Village.structures_of(state, "track").is_empty():
		return 5
	return 3 if has_cart() else 1


## The nearest kiln or furnace that needs attention (finished output, or idle with work to do).
func nearest_machine(from: Vector3) -> Dictionary:
	var best := {}
	var best_d := INF
	for type in ["kiln", "furnace", "blast_furnace", "windmill"]:
		for m in Village.structures_of(state, type):
			var wants := not Machine.waiting(m).is_empty() or (not Machine.busy(m) and Machine.smith_pick(type, state) != "")
			if not wants:
				continue
			var d := Gatherer._flat_dist(from, state.structure_position(m))
			if d < best_d:
				best_d = d
				best = m
	if best.is_empty():
		# Nothing to do: stand by the nearest one anyway.
		for type in ["kiln", "furnace", "blast_furnace", "windmill"]:
			for m in Village.structures_of(state, type):
				var d := Gatherer._flat_dist(from, state.structure_position(m))
				if d < best_d:
					best_d = d
					best = m
	return best


func nearest_of(type: String, from: Vector3) -> Dictionary:
	var best := {}
	var best_d := INF
	for s in Village.structures_of(state, type):
		var d := Gatherer._flat_dist(state.structure_position(s), from)
		if d < best_d:
			best_d = d
			best = s
	return best


## A farm plot that needs work: ripe first, then empty ones when there are seeds in store.
func farm_task() -> Dictionary:
	var empty := {}
	for s in Village.structures_of(state, "farm_plot"):
		var p := state.crop_progress(s)
		if p >= 1.0:
			return s
		if p < 0.0 and empty.is_empty():
			empty = s
	if not empty.is_empty():
		for c in Village.structures_of(state, "chest"):
			if Village.chest_inventory(c).count("wheat_seeds") > 0:
				return empty
	return {}


## Nearest free prop of these types around the totem; claims it for this villager.
func find_prop(types: Array, who: String) -> Dictionary:
	var center := totem_position()
	var best := {}
	var best_d := SEARCH_RADIUS
	var reach := int(ceil(SEARCH_RADIUS / ChunkManager.CHUNK_SIZE))
	var cc := ChunkManager.chunk_coord(center)
	for dz in range(-reach, reach + 1):
		for dx in range(-reach, reach + 1):
			var ch: Chunk = chunks.get_chunk(cc + Vector2i(dx, dz))
			if ch == null:
				continue
			for id in ch.props.size():
				if ch.hidden.has(id):
					continue
				var p: Dictionary = ch.props[id]
				if not types.has(p["type"]):
					continue
				var key := WorldState.key(ch.coord, id)
				if village.is_claimed(key):
					continue
				var d := Gatherer._flat_dist(p["pos"], center)
				if d < best_d:
					best_d = d
					best = {"chunk": ch.coord, "id": id, "pos": p["pos"], "rule": Harvest.rule(p["type"]), "key": key}
	if not best.is_empty():
		village.release(who)
		village.claim(best["key"], who)
	return best


func prop_available(t: Dictionary, who: String) -> bool:
	var ch: Chunk = chunks.get_chunk(t["chunk"])
	if ch == null or ch.hidden.has(t["id"]):
		return false
	return village.claim(t["key"], who)


func deplete(t: Dictionary) -> void:
	var r: Dictionary = t["rule"]
	state.deplete(t["chunk"], t["id"], r["regrow"])
	var ch: Chunk = chunks.get_chunk(t["chunk"])
	if ch:
		ch.set_hidden(t["id"], true)
