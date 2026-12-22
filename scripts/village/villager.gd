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
const WORK_TIME := {"gatherer": 2.5, "woodcutter": 6.0, "fisher": 7.0, "farmer": 3.0, "cook": 4.0, "scholar": 6.0, "smith": 5.0}
const JOB_PROPS := {
	"gatherer": ["stick", "flint", "fiber", "berry_bush", "wild_wheat"],
	"woodcutter": ["pine", "dead_tree", "palm"],
	"fisher": ["fishing_spot"],
}
## The tool each job carries.
const JOB_TOOL := {"woodcutter": "stone_axe", "fisher": "fishing_spear", "farmer": "digging_stick"}
const BACKGROUND_ITEM := {"gatherer": "berries", "woodcutter": "log", "fisher": "raw_fish", "farmer": "wheat", "cook": "cooked_fish"}

var data: Dictionary
var manager: VillageManager

var mode := "idle"
var _target := {}
var _timer := 0.0
var _carry := {}            # item id -> count
var _wander := Vector3.ZERO
var _bg_timer := 0.0
var _model: Humanoid
var _label: Label3D
var _complained := false
var _owed := 0.0
var _skip := 0
var _rng := RandomNumberGenerator.new()
var _task := {}    # builder: {ghost, item, count} being fetched
var _ghost := {}   # builder: the ghost the carried things are for


func _ready() -> void:
	_rng.seed = hash(data["name"])
	_model = _build_model()
	add_child(_model)
	_label = Label3D.new()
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
		line += "\n%s %d" % [job.capitalize(), Village.job_level(data)]
	_label.text = line
	_label.modulate = Color(1.0, 0.9, 0.4) if not Village.can_work(data) else Color.WHITE


func _process(delta: float) -> void:
	# People a way off move in bigger, rarer steps: nobody can tell, and it's a third of the work.
	_owed += delta
	if position.distance_squared_to(manager.eye) > CLOSE * CLOSE:
		_skip = (_skip + 1) % 3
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
	var speed := Vector2(position.x - before.x, position.z - before.z).length() / maxf(delta, 0.0001)
	_model.working = mode == "working"
	_model.sitting = mode == "studying"
	_model.lying = mode == "sleeping"
	_model.set_held("" if mode == "sleeping" or mode == "studying" else JOB_TOOL.get(data["job"], ""))
	_model.animate(delta, minf(speed, WALK_SPEED * 1.5))


func _think(delta: float) -> void:
	data["pos"] = [position.x, position.y, position.z]
	if not manager.chunks.is_loaded(ChunkManager.chunk_coord(position)):
		_background(delta)
		return
	position.y = manager.chunks.ground_height(position.x, position.z)
	if DayNight.daylight(manager.day_night.time) < 0.12:
		_night(delta)
		return
	if mode == "sleeping":
		mode = "idle"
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


func _idle(delta: float) -> void:
	mode = "idle"
	var home := manager.totem_position()
	if _wander == Vector3.ZERO or _walk_to(_wander, delta * 0.5):
		# A bigger tribe spreads out instead of crowding the totem.
		var spread := 6.0 + sqrt(float(manager.village.villagers.size())) * 1.6
		_wander = home + Vector3(_rng.randf_range(-spread, spread), 0, _rng.randf_range(-spread, spread))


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
	if not _walk_to(_target["pos"], delta, 2.2 if job != "fisher" else 3.0):
		return
	mode = "working"
	_timer += delta * Village.speed(data)
	if _timer < WORK_TIME[job]:
		return
	_timer = 0.0
	var r: Dictionary = _target["rule"]
	_add_carry(r["item"], r["amount"][0])
	data["job_xp"] = int(data["job_xp"]) + 2
	if _rng.randf() < r["deplete"]:
		manager.deplete(_target)
		manager.village.release(data["name"])
		_target = {}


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
		data["job_xp"] = int(data["job_xp"]) + 5
	elif progress < 0.0 and Village.take(manager.state, "wheat_seeds", 1) == 1:
		manager.state.plant(plot, "wheat")
		data["job_xp"] = int(data["job_xp"]) + 2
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
		data["job_xp"] = int(data["job_xp"]) + 3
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
		data["job_xp"] = int(data["job_xp"]) + 2


## Builders fetch what ghost buildings still need from the village chests and carry it over.
func _build(delta: float) -> void:
	var st := manager.state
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
		data["job_xp"] = int(data["job_xp"]) + 3
		var g := _ghost
		_ghost = {}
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
	return CARRY * manager.cart_factor()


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
		data["job_xp"] = int(data["job_xp"]) + 3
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
	return Humanoid.new(Humanoid.villager_style(data["name"], tint, manager.age if manager else 2))


## Swaps the model for one dressed for the current age.
func restyle() -> void:
	if _model:
		var rot := _model.rotation
		remove_child(_model)
		_model.queue_free()
		_model = _build_model()
		_model.rotation = rot
		add_child(_model)
