class_name Villager
extends Node3D
## One member of the tribe. Walks to work, works, carries up to CARRY items to a village chest,
## eats from the store, sleeps in a bed at night. When their area is not loaded they produce
## slowly in the background instead.

const WALK_SPEED := 3.0
const CARRY := 5
## A hand cart in the village lets everyone carry this many times as much.
const CART_FACTOR := 3
const ARRIVE := 1.5
## Bodies are drawn within this many metres of you, and names within NAMED.
const SEEN := 90.0
const NAMED := 13.0
const CLOSE := 40.0
const MIDDLE := 20.0
const FINE := 11.0
const WORK_TIME := {"gatherer": 2.5, "woodcutter": 6.0, "fisher": 7.0, "farmer": 3.0, "cook": 4.0, "scholar": 6.0, "smith": 5.0}
const JOB_PROPS := {
	"gatherer": ["stick", "flint", "fiber", "berry_bush", "wild_wheat"],
	"woodcutter": ["pine", "dead_tree", "palm"],
	"fisher": ["fishing_spot"],
}
## The tool each job carries.
const JOB_TOOL := {"woodcutter": "stone_axe", "fisher": "fishing_rod", "farmer": "hoe", "cook": "ladle", "smith": "mallet", "builder": "mallet"}
const JOB_MOVE := {"woodcutter": "chop", "fisher": "fish", "farmer": "hoe", "gatherer": "forage", "cook": "stir"}
const BACKGROUND_ITEM := {"gatherer": "berries", "woodcutter": "log", "fisher": "raw_fish", "farmer": "wheat", "cook": "cooked_fish"}

var data: Dictionary
var manager: VillageManager

var mode := "idle"
var _target := {}
var _spot := {}          # where to stand to fell it
var _timer := 0.0
var _carry := {}            # item id -> count
var _wander := Vector3.ZERO
var _bg_timer := 0.0
var _model: Humanoid
var _fine := false
var _label: Label3D
var _complained := false
var _owed := 0.0
var _skip := 0
var _rng := RandomNumberGenerator.new()
var _hello := 0.0       # until the next wave
var _waving := 0.0
var _wait := 0.0        # standing about, with nothing to do
var _facing := Vector3.INF
var _task := {}    # builder: {ghost, item, count} being fetched
var _dressed := ""      # the job the clothes are for
var _fixing := 0.0      # builder: knocking in what was just brought
var _chat := 0.0        # until the next thing said
var _friend: Villager = null
var _seat := Vector3.ZERO   # a place by the fire of an evening
var _ghost := {}   # builder: the ghost the carried things are for


func _ready() -> void:
	_rng.seed = hash(data["name"])
	_model = _build_model()
	add_child(_model)
	_label = Label3D.new()
	_label.add_to_group("names")
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.font_size = 48
	_label.outline_size = 10
	_label.pixel_size = 0.006
	_label.position.y = 2.3
	_label.no_depth_test = true
	add_child(_label)
	var p: Array = data["pos"]
	position = Vector3(p[0], p[1], p[2])
	update_label()


## Before their body goes away, whatever they were carrying is put back in the chests.
func go_indoors() -> void:
	for id in _carry:
		Village.deliver(manager.state, id, int(_carry[id]))
		if not _ghost.is_empty():
			manager.unreserve(_ghost, id, int(_carry[id]))
	_carry.clear()


func update_label() -> void:
	var job: String = data["job"]
	var line: String = data["name"]
	if not Village.can_work(data):
		line += "  !"
	elif job != "":
		line += "\n%s%s %d" % ["★" .repeat(Village.rank(data)) + (" " if Village.rank(data) > 0 else ""), job.capitalize(), Village.job_level(data)]
	_label.text = line
	_label.modulate = Color(1.0, 0.9, 0.4) if not Village.can_work(data) else Color.WHITE


func _process(delta: float) -> void:
	# People a way off move in bigger, rarer steps: nobody can tell, and it's a third of the work.
	_owed += delta
	var gone := position.distance_squared_to(manager.eye)
	if gone > MIDDLE * MIDDLE:
		_skip = (_skip + 1) % (3 if gone > CLOSE * CLOSE else 2)
		if _skip != 0:
			return
	delta = _owed
	_owed = 0.0
	var before := position
	_think(delta)
	# Too far off to see, or behind you: no need to swing arms and legs.
	var far := position.distance_squared_to(manager.eye) > SEEN * SEEN
	_model.visible = not far
	_label.visible = position.distance_squared_to(manager.eye) < NAMED * NAMED
	if far:
		return
	# Only the few people near you get every finger and button.
	var gap := position.distance_to(manager.eye)
	if (not _fine and gap < FINE) or (_fine and gap > FINE + 4.0):
		if manager.may_redress():
			_fine = not _fine
			restyle()
	elif _dressed != str(data["job"]) and manager.may_redress():
		restyle()
	var speed := Vector2(position.x - before.x, position.z - before.z).length() / maxf(delta, 0.0001)
	_model.working = mode == "working"
	_model.work_kind = JOB_MOVE.get(data["job"], "hammer")
	_model.sitting = mode == "studying"
	_model.lying = mode == "sleeping"
	_model.spirit = clampf((float(data["happiness"]) - 55.0) / 45.0, -1.0, 1.0)
	_model.mood = "cold" if manager.day_night.rain > 0.4 else ("night" if DayNight.daylight(manager.day_night.time) < 0.35 else "")
	var what := _in_arms()
	_model.carry(what[0], what[1])
	_model.set_held("" if mode in ["sleeping", "studying", "evening"] or what[0] == "basket" else _tool())
	_model.lantern(has_lantern() and what[0] == "")
	_model.animate(delta, minf(speed, WALK_SPEED * 1.5))


## Anyone up and about after dark carries a light.
func has_lantern() -> bool:
	return manager.age >= 2 and not mode in ["sleeping", "studying", "working"] and DayNight.daylight(manager.day_night.time) < 0.3


## What to hold for the job, as good as the age allows.
func _tool() -> String:
	var age := manager.age
	match data["job"]:
		"guard":
			return _arms()
		"woodcutter":
			return "stone_axe" if age < 2 else ("bronze_axe" if age < 3 else ("iron_axe" if age < 5 else "steel_axe"))
		"fisher":
			return "fishing_spear" if age < 2 else "fishing_rod"
		"farmer":
			return "digging_stick" if age < 2 else "hoe"
	return JOB_TOOL.get(data["job"], "")


## [how, item]: what they are bringing home, or reading.
func _in_arms() -> Array:
	if mode == "studying":
		return ["book", "scroll" if manager.age < 4 else ("tablet" if manager.age >= 8 else "book")]
	if mode in ["sleeping", "working", "evening"]:
		return ["", ""]
	for id in _carry:
		if int(_carry[id]) > 0:
			if id == "log":
				return ["log", ""]
			return ["fish", ""] if id == "raw_fish" and data["job"] == "fisher" else ["basket", id]
	return ["", ""]


func _think(delta: float) -> void:
	data["pos"] = [position.x, position.y, position.z]
	if not manager.chunks.is_loaded(ChunkManager.chunk_coord(position)):
		_background(delta)
		return
	position.y = manager.chunks.ground_height(position.x, position.z)
	if data["job"] == "guard" and Village.can_work(data) and manager.raids != null and manager.raids.active():
		_guard(delta)
		return
	if DayNight.daylight(manager.day_night.time) < 0.12:
		_night(delta)
		return
	if mode == "sleeping":
		mode = "idle"
	if _greet(delta):
		_stand(delta)
		return
	var job: String = data["job"]
	if job == "" or not Village.can_work(data) or float(data["happiness"]) < 25.0:
		_idle(delta)
		return
	_work(delta, job)


func _background(delta: float) -> void:
	var job: String = data["job"]
	if job == "" or not Village.can_work(data) or float(data["happiness"]) < 25.0:
		return
	if not BACKGROUND_ITEM.has(job):
		return
	_bg_timer += delta
	var every: float = WORK_TIME[job] * 3.0 / Village.speed(data)
	if _bg_timer >= every:
		_bg_timer = 0.0
		Village.deliver(manager.state, BACKGROUND_ITEM[job], 1)


func _night(delta: float) -> void:
	if mode == "sleeping":
		return
	manager.village.release(data["name"])
	var bed := manager.bed_for(data)
	if bed.is_empty():
		_idle(delta)
		return
	if _walk_to(manager.state.structure_position(bed), delta):
		mode = "sleeping"
		# Lie on the bed with the head on the pillow.
		position = manager.state.structure_position(bed)
		_model.rotation.y = float(bed.get("rot", 0.0)) + PI
		_model.lie_height = 0.45


## A cheer, a moment after everyone else's.
func cheer() -> void:
	get_tree().create_timer(_rng.randf() * 0.9).timeout.connect(func() -> void:
		if is_instance_valid(_model) and mode != "sleeping":
			_model.gesture("cheer"))


## Stops to say hello as you come up, once in a while.
func _greet(delta: float) -> bool:
	_hello = maxf(0.0, _hello - delta)
	var near := position.distance_to(manager.eye) < 5.0
	if near and _hello <= 0.0 and mode in ["idle", "to_work"]:
		_hello = 45.0 + _rng.randf() * 30.0
		if mode == "idle":      # nobody stops work for it, they wave as they go by
			_waving = 1.8
			_facing = manager.eye
		_model.gesture("salute" if data["job"] == "guard" else "wave")
	_waving -= delta
	return _waving > 0.0


## Standing for a while: some look about, some talk to whoever is beside them.
func _stand(delta: float) -> void:
	if _facing != Vector3.INF:
		_model.rotation.y = lerp_angle(_model.rotation.y, atan2(position.x - _facing.x, position.z - _facing.z), clampf(delta * 7.0, 0.0, 1.0))


func _rest_here() -> void:
	_wait = _rng.randf_range(2.0, 7.0)
	_facing = Vector3.INF
	_friend = null
	for n in manager._nodes.values():
		if n != self and n.mode == "idle" and n.position.distance_squared_to(position) < 9.0:
			_facing = n.position
			_friend = n
			n.chat_with(self)
			_wait = _rng.randf_range(7.0, 16.0)
			n._wait = _wait
			_chat = 0.0
			return


## Someone has come up to talk.
func chat_with(who: Villager) -> void:
	_friend = who
	_facing = who.position
	_chat = 1.2


## A conversation: one says something, the other answers, listens or laughs.
func _converse(delta: float) -> void:
	if not is_instance_valid(_friend) or _friend.mode != "idle" or _friend.position.distance_squared_to(position) > 16.0:
		_friend = null
		return
	_facing = _friend.position
	_chat -= delta
	if _chat > 0.0 or _model.gesturing():
		return
	var glum := float(data["happiness"]) < 40.0
	var say: String = ["talk", "talk", "point", "shrug", "think"][_rng.randi() % 5]
	_model.gesture("shrug" if glum and _rng.randf() < 0.5 else say)
	var long: float = Gestures.TIMES[_model._gesture]
	_chat = long + 1.6 + _rng.randf() * 1.5
	if not _friend._model.gesturing():
		_friend._model.gesture(["listen", "nod", "listen", "laugh"][_rng.randi() % (3 if glum else 4)])
		_friend._chat = long + 0.2


func _idle(delta: float) -> void:
	mode = "idle"
	if _wait > 0.0:
		_wait -= delta
		if _friend != null:
			_converse(delta)
		_stand(delta)
		return
	_friend = null
	if _evening(delta):
		return
	var home := manager.totem_position()
	if _wander == Vector3.ZERO or _walk_to(_wander, delta * 0.5):
		# A bigger tribe spreads out instead of crowding the totem.
		var spread := 6.0 + sqrt(float(manager.village.villagers.size())) * 1.6
		if _wander != Vector3.ZERO:
			_rest_here()
		_wander = home + Vector3(_rng.randf_range(-spread, spread), 0, _rng.randf_range(-spread, spread))


## As it gets dark, people with nothing to do sit round the fire.
func _evening(delta: float) -> bool:
	var light := DayNight.daylight(manager.day_night.time)
	var fire := manager.nearest_of("campfire", position) if light < 0.4 else {}
	if fire.is_empty() or Gatherer._flat_dist(position, manager.state.structure_position(fire)) > 40.0:
		_seat = Vector3.ZERO
		return false
	var c := manager.state.structure_position(fire)
	if _seat == Vector3.ZERO or _seat.distance_to(c) > 4.0:
		var a := float(absi(hash(data["name"])) % 628) / 100.0
		_seat = c + Vector3(cos(a), 0.0, sin(a)) * (2.0 + 0.9 * float(absi(hash(data["name"])) % 3) * 0.5)
	if not _walk_to(_seat, delta * 0.6, 0.35):
		return true
	mode = "evening"
	_facing = c
	_stand(delta)
	if not _model.gesturing():
		var a := float(absi(hash(data["name"])) % 100)
		_model.gesture("sit" if a < 65.0 else ["stoke", "warm", "stoke", "laugh"][_rng.randi() % 4])
	return true


func _work(delta: float, job: String) -> void:
	if job == "builder":
		_build(delta)
		return
	if _carried() >= capacity() or (mode == "to_store"):
		_go_store(delta)
		return
	match job:
		"gatherer", "woodcutter", "fisher":
			_gather(delta, job)
		"farmer":
			_farm(delta)
		"cook":
			_cook(delta)
		"scholar":
			_study(delta)
		"smith":
			_smith(delta)
		"guard":
			_guard(delta)


## What a guard carries at each age.
func _arms() -> String:
	return ["flint_spear", "bronze_sword", "iron_sword", "steel_sword", "steel_sword", "rifle", "repeater", "assault_rifle", "assault_rifle"][clampi(manager.age - 1, 0, 8)]


## Walks the edge of the village, and goes for the nearest raider when there is a raid.
func _guard(delta: float) -> void:
	var foe: Raider = null
	var near := 60.0
	if manager.raids != null:
		for r in manager.raids.party:
			if is_instance_valid(r) and r.alive() and Gatherer._flat_dist(position, r.position) < near:
				near = Gatherer._flat_dist(position, r.position)
				foe = r
	if foe != null:
		mode = "to_work"
		var guns := manager.age >= 6
		_timer += delta
		if not _walk_to(foe.position, delta * 1.5, 14.0 if guns else 2.0):
			return
		_model.rotation.y = atan2(position.x - foe.position.x, position.z - foe.position.z)
		if _timer >= 1.2:
			_timer = 0.0
			if guns:
				_model.aim()
			else:
				_model.swing()
			manager.village.learn(data, 3)
			manager.raids.hit(foe, (5.0 + 2.0 * Village.job_level(data)) * (1.0 + 0.3 * (manager.age - 1)), position)
		return
	mode = "to_work"
	if _wait > 0.0:     # stops to keep watch
		_wait -= delta
		if not _model.gesturing() and _rng.randf() < delta * 0.5:
			_model.gesture("lookout")
		return
	var spread := 12.0 + sqrt(float(manager.village.villagers.size())) * 2.0
	if _wander == Vector3.ZERO or _walk_to(_wander, delta * 0.6):
		if _wander != Vector3.ZERO:
			_wait = _rng.randf_range(3.0, 8.0)
		var a := _rng.randf() * TAU
		_wander = manager.totem_position() + Vector3(cos(a), 0, sin(a)) * spread


func _gather(delta: float, job: String) -> void:
	if _target.is_empty() or not manager.prop_available(_target, data["name"]):
		var types: Array = JOB_PROPS[job].duplicate()
		if job == "woodcutter" and Village.job_level(data) >= 3:
			types.append("oak")
		_target = manager.find_prop(types, data["name"])
		_timer = 0.0
		if _target.is_empty():
			if _carried() > 0:
				mode = "to_store"
			else:
				_idle(delta)
			return
	mode = "to_work"
	if job == "woodcutter":     # right up to the trunk, where the axe will land on it
		if _spot.is_empty() or _spot["key"] != _target["key"]:
			var ch: Chunk = manager.chunks.get_chunk(_target["chunk"])
			_model.mark = Toil.contact("chop", ch.props[_target["id"]], _target["id"], position)
			var stand := Toil.place("chop", _model.mark)
			_spot = {"key": _target["key"], "feet": stand[0], "yaw": stand[1]}
		if not _walk_to(_spot["feet"], delta, 0.05):
			return
		_model.rotation.y = _spot["yaw"]
	elif not _walk_to(_target["pos"], delta, 2.2 if job != "fisher" else 3.0):
		return
	mode = "working"
	_timer += delta * Village.speed(data)
	if _timer < WORK_TIME[job]:
		return
	_timer = 0.0
	var r: Dictionary = _target["rule"]
	_add_carry(r["item"], r["amount"][0] + (1 if _rng.randf() < Village.knack(data) else 0))
	manager.village.learn(data, 2)
	if _rng.randf() < r["deplete"]:
		manager.deplete(_target, position)
		manager.village.release(data["name"])
		_target = {}
		_spot = {}


func _farm(delta: float) -> void:
	var plot := manager.farm_task()
	if plot.is_empty():
		if _carried() > 0:
			mode = "to_store"
		else:
			_idle(delta)
		return
	mode = "to_work"
	if not _walk_to(manager.state.structure_position(plot), delta, 1.8):
		return
	mode = "working"
	_timer += delta * Village.speed(data)
	if _timer < WORK_TIME["farmer"]:
		return
	_timer = 0.0
	var progress := manager.state.crop_progress(plot)
	if progress >= 1.0:
		_add_carry("wheat", 3)
		_add_carry("wheat_seeds", 1)
		plot["crop"] = ""
		manager.village.learn(data, 5)
	elif progress < 0.0 and Village.take(manager.state, "wheat_seeds", 1) == 1:
		manager.state.plant(plot, "wheat")
		manager.village.learn(data, 2)
	manager.structures.update_crop(plot)


func _cook(delta: float) -> void:
	var fire := manager.nearest_of("campfire", position)
	if fire.is_empty():
		_idle(delta)
		return
	mode = "to_work"
	if not _walk_to(manager.state.structure_position(fire), delta, 1.8):
		return
	if _timer == 0.0 and _carry.is_empty():
		if Village.take(manager.state, "raw_fish", 1) == 1:
			_carry = {"raw_fish": 1}
		elif Village.take(manager.state, "raw_meat", 1) == 1:
			_carry = {"raw_meat": 1}
		elif Village.take(manager.state, "wheat", 3) == 3:
			_carry = {"wheat": 3}
		else:
			_idle(delta)
			return
	mode = "working"
	_timer += delta * Village.speed(data)
	if _timer < WORK_TIME["cook"]:
		return
	_timer = 0.0
	var made := "cooked_fish" if _carry.has("raw_fish") else ("cooked_meat" if _carry.has("raw_meat") else "flatbread")
	_carry.clear()
	if _rng.randf() >= 0.1:
		_add_carry(made, 1)
		manager.village.learn(data, 3)
	mode = "to_store"


## Sits at the fire circle and helps research along (VillageManager counts studying scholars).
func _study(delta: float) -> void:
	var fire := manager.nearest_of("fire_circle", position)
	if fire.is_empty():
		_say("We need a fire circle to study at!")
		_idle(delta)
		return
	var a := float(absi(hash(data["name"])) % 628) / 100.0
	var seat := manager.state.structure_position(fire) + Vector3(cos(a), 0.0, sin(a)) * 1.9
	if mode != "studying" or Gatherer._flat_dist(position, seat) > 1.0:
		mode = "to_work"
		if not _walk_to(seat, delta, 0.4):
			return
	mode = "studying"
	var c := manager.state.structure_position(fire)
	_model.rotation.y = atan2(-(c.x - position.x), -(c.z - position.z))
	_timer += delta * Village.speed(data)
	if _timer >= WORK_TIME["scholar"]:
		_timer = 0.0
		manager.village.learn(data, 2)


## Builders fetch what ghost buildings still need from the village chests and carry it over.
func _build(delta: float) -> void:
	var st := manager.state
	if _fixing > 0.0:
		_fixing -= delta
		mode = "working"
		return
	if not _carry.is_empty():
		if _ghost.is_empty() or not st.ghosts.has(_ghost):
			_put_back()
			return
		mode = "to_work"
		if not _walk_to(st.structure_position(_ghost), delta, Ghosts.reach(_ghost) - 0.5):
			return
		for id in _carry.keys():
			var used := Ghosts.give(_ghost, id, int(_carry[id]))
			manager.unreserve(_ghost, id, int(_carry[id]))
			_carry[id] = int(_carry[id]) - used
			if int(_carry[id]) <= 0:
				_carry.erase(id)
		manager.village.learn(data, 3)
		var g := _ghost
		_ghost = {}
		_fixing = 1.5 if Ghosts.need(g).is_empty() else 0.0     # the last piece gets knocked into place
		_model.rotation.y = atan2(position.x - st.structure_position(g).x, position.z - st.structure_position(g).z)
		manager.ghost_delivered(g)
		_put_back()
		return
	if _task.is_empty() or not st.ghosts.has(_task["ghost"]):
		_task = manager.ghost_task(position)
		if _task.is_empty():
			_idle(delta)
			return
	var chest := _chest_with(_task["item"])
	if chest.is_empty():
		_task = {}
		return
	mode = "to_store"
	if not _walk_to(st.structure_position(chest), delta, 1.6):
		return
	var n := Village.take(st, _task["item"], mini(capacity(), int(_task["count"])))
	if n > 0:
		_carry = {_task["item"]: n}
		_ghost = _task["ghost"]
		manager.reserve(_ghost, _task["item"], n)
	_task = {}


## Anything a builder is left holding goes back into the chests.
func _put_back() -> void:
	for id in _carry.keys():
		Village.deliver(manager.state, id, int(_carry[id]))
	_carry.clear()
	_ghost = {}
	mode = "idle"


func _chest_with(id: String) -> Dictionary:
	var best := {}
	var best_d := INF
	for c in Village.structures_of(manager.state, "chest"):
		if Village.chest_inventory(c).count(id) <= 0:
			continue
		var d := Gatherer._flat_dist(position, manager.state.structure_position(c))
		if d < best_d:
			best_d = d
			best = c
	return best


func capacity() -> int:
	return (CARRY + 2 * Village.rank(data)) * manager.cart_factor()


## Feeds the kiln and furnace from the village chests and carries the finished goods back.
func _smith(delta: float) -> void:
	var m := manager.nearest_machine(position)
	if m.is_empty():
		_say("We need a kiln or a furnace!")
		_idle(delta)
		return
	mode = "to_work"
	if not _walk_to(manager.state.structure_position(m), delta, 1.9):
		return
	if not Machine.waiting(m).is_empty():
		var out := Machine.take_output(m)
		for id in out:
			_add_carry(id, int(out[id]))
		manager.village.learn(data, 3)
		mode = "to_store"
		return
	if not Machine.busy(m):
		var pick := Machine.smith_pick(m["type"], manager.state)
		if pick == "" or not Machine.start_from_stock(m, pick, manager.state):
			_idle(delta)
			return
		manager.structures.update_machine(m)
	mode = "working"


func _go_store(delta: float) -> void:
	mode = "to_store"
	var chest := manager.nearest_of("chest", position)
	if chest.is_empty():
		_say("We need a chest near the totem!")
		_idle(delta)
		return
	if not _walk_to(manager.state.structure_position(chest), delta, 1.6):
		return
	for id in _carry.keys():
		var left := Village.deliver(manager.state, id, _carry[id])
		if left > 0:
			_carry[id] = left
			_say("The chests are full!")
		else:
			_carry.erase(id)
	if _carry.is_empty():
		_complained = false
		mode = "idle"
		update_label()


func _walk_to(goal: Vector3, delta: float, reach := ARRIVE) -> bool:
	var d := Vector3(goal.x - position.x, 0, goal.z - position.z)
	if d.length() <= reach:
		return true
	var step := minf(d.length(), WALK_SPEED * delta)
	position += d.normalized() * step
	position.y = manager.chunks.ground_height(position.x, position.z)
	_model.rotation.y = atan2(-d.x, -d.z)
	return false


func _carried() -> int:
	var n := 0
	for id in _carry:
		n += _carry[id]
	return n


func _add_carry(id: String, n: int) -> void:
	_carry[id] = _carry.get(id, 0) + n


func _say(text: String) -> void:
	if not _complained:
		_complained = true
		manager.message.emit("%s: %s" % [data["name"], text])


func _build_model() -> Humanoid:
	var tint := Color.from_hsv(fmod(absf(float(hash(data["name"]))) / 1000.0, 1.0), 0.45, 0.75)
	_dressed = str(data["job"])
	return Humanoid.new(Humanoid.villager_style(data["name"], tint, manager.age if manager else 2, _dressed), not _fine)


## Swaps the model for one dressed for the current age.
func restyle() -> void:
	if _model:
		var rot := _model.rotation
		var doing := [_model._gesture, _model._gest_t, _model._phase, _model._offset]
		remove_child(_model)
		_model.queue_free()
		_model = _build_model()
		_model.rotation = rot
		_model._gesture = doing[0]     # carries on with whatever it was
		_model._gest_t = doing[1]
		_model._phase = doing[2]
		_model._offset = doing[3]
		add_child(_model)
