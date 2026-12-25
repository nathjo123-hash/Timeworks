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

## Raids on the village (set by Adventure), or null.
var raids: Raids = null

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


## Most people walking about at once. Everyone else is indoors: they still eat, work and count.
const MAX_OUT := 60
## Feeding everyone is done in one go this often, not every frame.
const FEED_EVERY := 1.0
const FED_FIRST := ["guard", "builder", "smith"]   # these jobs only happen in person, so they are always out
var _feed_timer := 0.0
## Where you are, so people far away needn't be drawn (set by main).
var eye := Vector3.ZERO
var _bg_done := {}      # name -> seconds an indoor villager has worked towards their next item
## Village buildings by type, looked up at most once a frame.
var _found := {}
var _found_key := []


func load_data(d: Dictionary) -> void:
	village.from_data(d)
	_choose_who_is_out()


var _redressed := -1


## One model swap every few frames at most, so walking into a crowd never stutters.
func may_redress() -> bool:
	if Engine.get_process_frames() - _redressed < 4 and _redressed >= 0:
		return false
	_redressed = Engine.get_process_frames()
	return true


## Village.structures_of, remembered for the rest of this frame.
func _of(type: String) -> Array:
	var key := [Engine.get_process_frames(), state.structures.size()]
	if key != _found_key:
		_found_key = key
		_found = {}
	if not _found.has(type):
		_found[type] = Village.structures_of(state, type)
	return _found[type]


## Gives a body to up to MAX_OUT people and puts the rest indoors.
func _choose_who_is_out() -> void:
	var out := {}
	if village.villagers.size() <= MAX_OUT:
		for v in village.villagers:
			out[v["name"]] = v
	else:
		for first in [true, false]:
			for v in village.villagers:
				if out.size() >= MAX_OUT:
					break
				if FED_FIRST.has(v["job"]) == first:
					out[v["name"]] = v
	for name in _nodes.keys():
		if not out.has(name):
			village.release(name)
			_nodes[name].go_indoors()
			_nodes[name].queue_free()
			_nodes.erase(name)
	for name in out:
		if not _nodes.has(name):
			_spawn_node(out[name])


## People indoors turn out goods at the same slow pace as a village you've walked away from.
func _work_indoors(dt: float) -> void:
	if _nodes.size() >= village.villagers.size():
		return
	var made := {}
	for v in village.villagers:
		var job: String = v["job"]
		if _nodes.has(v["name"]) or not Villager.BACKGROUND_ITEM.has(job) or not Village.can_work(v) or float(v["happiness"]) < 25.0:
			continue
		var t: float = float(_bg_done.get(v["name"], 0.0)) + dt
		if t >= Villager.WORK_TIME[job] * 3.0 / Village.speed(v):
			t = 0.0
			var id: String = Villager.BACKGROUND_ITEM[job]
			made[id] = int(made.get(id, 0)) + 1
		_bg_done[v["name"]] = t
	for id in made:
		Village.deliver(state, id, made[id])


func to_data() -> Dictionary:
	return village.to_data()


## Everyone out and about throws their arms up.
## Real light falls from the few lanterns nearest you; the rest only glow.
const LIGHTS := 3
var _lights: Array[OmniLight3D] = []
var _light_wait := 0.0


func _light_lanterns(delta: float) -> void:
	_light_wait -= delta
	var dark := DayNight.daylight(day_night.time) < 0.3
	if _light_wait <= 0.0:
		_light_wait = 0.4
		if _lights.is_empty() and dark:
			for i in LIGHTS:
				var l := OmniLight3D.new()
				l.light_color = Color(1.0, 0.7, 0.38)
				l.light_energy = 1.3
				l.omni_range = 6.5
				l.visible = false
				add_child(l)
				_lights.append(l)
		var near := _nodes.values().filter(func(v: Villager) -> bool: return v.has_lantern() and v.position.distance_squared_to(eye) < 1200.0) if dark else []
		near.sort_custom(func(a, b) -> bool: return a.position.distance_squared_to(eye) < b.position.distance_squared_to(eye))
		for i in _lights.size():
			_lights[i].visible = i < near.size()
			_lights[i].set_meta("who", near[i] if i < near.size() else null)
	for l in _lights:
		var who = l.get_meta("who") if l.visible else null
		if who != null and is_instance_valid(who):
			l.position = who.position + Vector3(0, 1.1, 0)


func celebrate() -> void:
	for n in _nodes.values():
		n.cheer()


func totem_position() -> Vector3:
	var t := Village.totem(state)
	return state.structure_position(t) if not t.is_empty() else Vector3.ZERO


func _process(delta: float) -> void:
	_light_lanterns(delta)
	_feed_timer += delta
	if _feed_timer >= FEED_EVERY:
		feed_all(_feed_timer)
		_work_indoors(_feed_timer)
		_feed_timer = 0.0
	_check += delta
	if _check < CHECK_EVERY:
		return
	_check = 0.0
	var morning := day_night.time > 0.26 and day_night.time < 0.45
	var day := int(state.clock / DayNight.DAY_LENGTH)
	update_homes(HOMES_PER_CHECK)
	if morning:
		var before := Village.tier_name(village.villagers.size())
		var n := village.arrivals_today(state, day, age)
		for i in n:
			_arrive(day, n <= 3)
		if n > 3:
			message.emit("%d people have joined your tribe! Give them jobs at the totem" % n)
		var after := Village.tier_name(village.villagers.size())
		if after != before:
			_tier_up(after)
	_choose_who_is_out()
	for name in _nodes:
		_nodes[name].update_label()


## Everyone gets hungrier, eats from the chests, and grows happier or sadder. The chests, beds and fences
## are looked up once for the whole tribe, so it costs the same whether 5 or 500 people live here.
func feed_all(dt: float) -> void:
	if village.villagers.is_empty():
		return
	var beds := _of("bed")
	var roofed := []
	for b in beds:
		roofed.append(_under_roof(state.structure_position(b)))
	var fences := minf(10.0, _of("fence").size() * 0.5)
	_home_capacity = Housing.total_capacity(Housing.homes(state))
	var larder := {}
	for i in village.villagers.size():
		var v: Dictionary = village.villagers[i]
		var food := maxf(0.0, float(v["food"]) - FOOD_DRAIN * dt)
		if food < EAT_BELOW:
			if larder.is_empty():
				larder = _open_larder()
			food = minf(100.0, food + _eat(larder) * 2.0)
		v["food"] = food
		var target := 40.0 + fences + (30.0 if food > 30.0 else -25.0)
		if i < beds.size():
			target += 20.0 if roofed[i] else 8.0
		elif i < _home_capacity:
			target += 20.0
		v["happiness"] = move_toward(float(v["happiness"]), clampf(target, 0.0, 100.0), dt * 0.2)
	for c in larder.get("open", {}):
		var opened: Array = larder["open"][c]
		opened[0]["items"] = opened[1].to_data()


## The village chests, opened one at a time as the food in them is needed.
func _open_larder() -> Dictionary:
	return {"chests": _of("chest"), "at": 0, "open": {}, "inv": null}


## Takes one food item. Returns how filling it was, or 0 when the chests are bare.
func _eat(larder: Dictionary) -> float:
	while int(larder["at"]) < larder["chests"].size():
		var k: int = larder["at"]
		if larder["inv"] == null:
			larder["inv"] = Village.chest_inventory(larder["chests"][k])
		var inv: Inventory = larder["inv"]
		for slot in inv.slots:
			if slot != null and ItemDB.get_item(slot["id"]).has("food"):
				var food: float = ItemDB.get_item(slot["id"])["food"]
				inv.remove(slot["id"], 1)
				larder["open"][k] = [larder["chests"][k], inv]
				return food
		larder["at"] = k + 1
		larder["inv"] = null
	return 0.0


func _arrive(day: int, announce := true) -> void:
	var taken := {}
	for v in village.villagers:
		taken[v["name"]] = true
	var name := VillagerNames.pick(taken)
	var spot := totem_position() + Vector3(3, 0, 3)
	spot.y = chunks.ground_height(spot.x, spot.z)
	var v := village.add_villager(name, spot)
	var n := village.villagers.size()
	if n <= Village.STORY_QUESTS.size():
		v["quest"] = Village.STORY_QUESTS[n - 1]
	elif n <= Village.WELCOMED_BY_HAND:
		v["quest"] = Village.WELCOME_QUESTS[(n + day) % Village.WELCOME_QUESTS.size()]
	village.last_arrival_day = day
	if _nodes.size() < MAX_OUT:
		_spawn_node(v)
	if announce:
		message.emit("%s has joined your tribe! %s" % [name, "Talk to them at the totem" if v["quest"] != "" else "They're ready for a job"])
	arrived.emit(v)


func _tier_up(tier: String) -> void:
	message.emit("Your tribe has grown into a %s!" % tier)
	update_totem()
	tier_changed.emit(tier)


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
	# From the Bronze Age the town keeps a home ready for whoever turns up next morning.
	var people := village.villagers.size()
	var expected := people + (1 + people / Village.ARRIVAL_STEP if age >= Village.HOMES_COUNT_AGE and people > 0 else 0)
	var need := Housing.homes_needed(expected, age)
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
				raised.emit(s)
			changed += 1
	# Then the oldest homes, nearest the totem first, are rebuilt in the new style.
	for h in have:
		if changed >= steps:
			break
		if Housing.older(str(h.get("style", "tent")), style):
			h["style"] = style
			if structures:
				structures.refresh(h)
				raised.emit(h)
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
	var beds := _of("bed")
	var i := village.villagers.find(v)
	return beds[i] if i >= 0 and i < beds.size() else {}


func _under_roof(p: Vector3) -> bool:
	for s in state.structures:
		if BuildPieces.ROOFS.has(s["type"]) and BuildGrid.on_foundation(p, state.structure_position(s), 0.0):
			return true
	return false


func has_cart() -> bool:
	return not _of("hand_cart").is_empty()


## How many times as much villagers carry: 5 with an ore cart on a track, 3 with a hand cart, else 1.
func cart_factor() -> int:
	if not _of("ore_cart").is_empty() and not _of("track").is_empty():
		return 5
	return 3 if has_cart() else 1


## The nearest kiln or furnace that needs attention (finished output, or idle with work to do).
func nearest_machine(from: Vector3) -> Dictionary:
	var best := {}
	var best_d := INF
	for type in ["kiln", "furnace", "blast_furnace", "windmill"]:
		for m in _of(type):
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
			for m in _of(type):
				var d := Gatherer._flat_dist(from, state.structure_position(m))
				if d < best_d:
					best_d = d
					best = m
	return best


func nearest_of(type: String, from: Vector3) -> Dictionary:
	var best := {}
	var best_d := INF
	for s in _of(type):
		var d := Gatherer._flat_dist(state.structure_position(s), from)
		if d < best_d:
			best_d = d
			best = s
	return best


## A farm plot that needs work: ripe first, then empty ones when there are seeds in store.
func farm_task() -> Dictionary:
	var empty := {}
	for s in _of("farm_plot"):
		var p := state.crop_progress(s)
		if p >= 1.0:
			return s
		if p < 0.0 and empty.is_empty():
			empty = s
	if not empty.is_empty():
		for c in _of("chest"):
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


## A villager has cut right through a tree near enough to see: (chunk, prop id, where they stand).
signal felled(chunk: Chunk, id: int, from: Vector3)
## A new home, or one rebuilt, is going up.
signal raised(home: Dictionary)


func deplete(t: Dictionary, by := Vector3.INF) -> void:
	var r: Dictionary = t["rule"]
	if by != Vector3.INF and r["skill"] == "woodcutting" and by.distance_to(eye) < 45.0 and chunks.get_chunk(t["chunk"]):
		felled.emit(chunks.get_chunk(t["chunk"]), t["id"], by)
	state.deplete(t["chunk"], t["id"], r["regrow"])
	var ch: Chunk = chunks.get_chunk(t["chunk"])
	if ch:
		ch.set_hidden(t["id"], true)
