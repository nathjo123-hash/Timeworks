class_name Boss
extends Creature
## A boss in its ring. It fights like any creature up close, and between bites it uses its special moves, each
## with a warning you can see and a way out. Below a third of its health it speeds up.

const NOTICE := 17.0
const FORGET := 34.0

var move := ""              # the special move being made
var move_t := 0.0
var _next := 0
var _rest := 3.0
var _aim := Vector3.ZERO
var _called := false
var _hit_once := false
var _mark: MeshInstance3D
var _shots := 0


func _ready() -> void:
	super()
	_label.visible = false


func is_angry() -> bool:
	return hp < float(info["hp"]) * 0.34


func fighting() -> bool:
	return alive() and mode != "wander" and mode != "return"


func radius() -> float:
	return 1.5


func _think(delta: float) -> void:
	_label.visible = false
	var p := manager.player_position()
	var d := Gatherer._flat_dist(p, position)
	if d > CreatureManager.ACTIVE_RADIUS:
		return
	var pace := 1.35 if is_angry() else 1.0
	_cooldown = maxf(0.0, _cooldown - delta)
	if manager.calm:
		return
	if mode == "return":
		_clear()
		if _walk(home, float(info["speed"]) * 1.4, delta, 1.0):
			mode = "wander"
			hp = float(info["hp"])
			angry = false
			_called = false
		return
	if mode == "wander":
		if d < NOTICE or angry:
			mode = "chase"
			_rest = 1.6
			manager.boss_woke.emit(self)
		return
	if Gatherer._flat_dist(p, home) > FORGET:
		mode = "return"
		return
	if move != "":
		_do_move(delta, p, pace)
		return
	if mode == "windup":
		_timer -= delta
		_face(p)
		if _timer <= 0.0:
			_model.lunge()
			mode = "chase"
			_cooldown = 1.3 / pace
			if d <= Creatures.ATTACK_RANGE + radius() + 0.5:
				manager.hit_player(float(info["hit"]), self)
		return
	_rest -= delta * pace
	if _rest <= 0.0:
		_start_move(p, d)
		return
	if d > Creatures.ATTACK_RANGE + radius():
		_walk(p, float(info["speed"]) * pace, delta, Creatures.ATTACK_RANGE)
	elif _cooldown <= 0.0:
		mode = "windup"
		_timer = 0.65 / pace
	else:
		_face(p)


func _start_move(p: Vector3, d: float) -> void:
	var list: Array = info["moves"]
	var pick: String = list[_next % list.size()]
	_next += 1
	if pick == "call" and (_called or hp > float(info["hp"]) * 0.55):
		pick = list[0]
	if pick == "slam" and d > 7.0 and list.has("bolt"):
		pick = "bolt"
	move = pick
	move_t = 0.0
	# The ones built like a person have no voice of their own.
	var word: String = {"minotaur": "roar", "clock_knight": "servo", "steam_brute": "hiss", "tesla_titan": "zap", "time_warden": "glow"}.get(type, "")
	if word != "" and CreatureModel.speak.is_valid():
		CreatureModel.speak.call(word, global_position + Vector3(0, 2, 0), 0.9, 0.8)
	_hit_once = false
	_shots = 0
	_aim = p
	match pick:
		"slam":
			_mark = PowerFx.warning(get_parent(), position, 6.0)
		"charge":
			var way := Vector3(p.x - position.x, 0, p.z - position.z).normalized()
			_aim = position + way * 15.0
			_mark = PowerFx.lane(get_parent(), position, _aim, 2.6)
		"call":
			_called = true


func _do_move(delta: float, p: Vector3, pace: float) -> void:
	move_t += delta * pace
	_model.windup = true
	match move:
		"slam":
			PowerFx.grow(_mark, clampf(move_t / 1.25, 0.0, 1.0))
			if move_t < 1.25:
				_face(p)
				return
			_model.lunge()
			PowerFx.ring(get_parent(), position, info["bolt"], 6.5, 0.5)
			manager.boss_noise.emit("rumble")
			if Gatherer._flat_dist(p, position) < 6.0:
				manager.hit_player(float(info["hit"]) * 1.4, self)
			_end(2.8)
		"charge":
			if move_t < 0.95:
				_face(_aim)
				PowerFx.grow(_mark, move_t / 0.95)
				return
			_model.windup = false
			var before := position
			_walk(_aim, 17.0, delta, 0.6)
			if not _hit_once and Gatherer._flat_dist(p, position) < radius() + 1.1:
				_hit_once = true
				manager.hit_player(float(info["hit"]) * 1.3, self)
			if move_t > 2.1 or position.distance_to(before) < 0.05 or Gatherer._flat_dist(position, _aim) < 0.8:
				_end(2.6)
		"bolt":
			_face(p)
			var want := int((move_t - 0.55) / 0.42) + 1 if move_t > 0.55 else 0
			while _shots < mini(want, 4 if is_angry() else 3):
				_shots += 1
				var aim := p + manager.player_velocity() * 0.35 * float(_shots % 2)
				aim.y = manager.ground_height(aim.x, aim.z)
				var shot := BossShot.new()
				get_parent().add_child(shot)
				shot.setup(position + Vector3(0, 1.6 * float(info["size"]) ** 0.5, 0), aim, self)
				manager.boss_noise.emit("zap")
			if move_t > 0.6 + 0.42 * 4:
				_end(2.4)
		"call":
			if move_t < 0.9:
				return
			manager.boss_noise.emit("rumble")
			for i in 2:
				var a := i * PI + 0.7
				var c := manager.spawn(str(info["calls"]), position + Vector3(cos(a), 0, sin(a)) * 4.0)
				c.angry = true
				PowerFx.ring(get_parent(), c.position, info["bolt"], 2.0, 0.4)
			_end(2.0)


func _end(rest: float) -> void:
	_clear()
	_rest = rest


func _clear() -> void:
	move = ""
	_model.windup = false
	if is_instance_valid(_mark):
		_mark.queue_free()
	_mark = null


func hurt(amount: float, from: Vector3) -> bool:
	var died := super(amount, from)
	if died:
		_clear()
	return died


func _exit_tree() -> void:
	if is_instance_valid(_mark):
		_mark.queue_free()
