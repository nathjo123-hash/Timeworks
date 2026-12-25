class_name Creature
extends Node3D
## One animal or monster. Wanders near home; deer run away, boars fight back when hit,
## hostiles chase anyone near their home, rear up before each bite, and give up past their leash.

var type := ""
var info: Dictionary
var home := Vector3.ZERO
var chunk := Vector2i.ZERO
var cid := 0
var manager: CreatureManager

var hp := 1.0
var mode := "wander"         # wander, flee, chase, windup, return, dead
var angry := false
var _goal := Vector3.ZERO
var _timer := 0.0
var _cooldown := 0.0
var _model: Node3D
var _label: Label3D
var _rng := RandomNumberGenerator.new()


func setup(t: String, home_pos: Vector3, c: Vector2i, id: int) -> void:
	type = t
	info = Creatures.info(t)
	home = home_pos
	chunk = c
	cid = id
	hp = float(info["hp"])
	_rng.seed = hash("%s:%d:%d:%d" % [t, c.x, c.y, id])


func _ready() -> void:
	position = home
	_goal = home
	if BossModel.handles(type):
		_model = BossModel.new(type)
	elif HumanoidFoe.handles(type):
		_model = HumanoidFoe.new(type)
	else:
		_model = CreatureModel.new(type, info["colour"], absi(cid + chunk.x * 3 + chunk.y * 5))
		var sz: float = info["size"]
		_model.scale = Vector3(sz, sz, sz)
	add_child(_model)
	_label = Label3D.new()
	_label.add_to_group("names")
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.font_size = 44
	_label.outline_size = 10
	_label.pixel_size = 0.006
	_label.no_depth_test = true
	_label.position.y = 1.6 * float(info["size"]) + 0.5
	add_child(_label)
	_update_label()


func alive() -> bool:
	return mode != "dead"


func radius() -> float:
	return 0.6 * float(info["size"])


## Takes a hit. Returns true when it dies.
func hurt(amount: float, from: Vector3) -> bool:
	if not alive():
		return false
	hp -= amount
	var away := Vector3(position.x - from.x, 0.0, position.z - from.z)
	if away.length() > 0.01:
		_step(away.normalized() * 0.3)
	_float_text("-%d" % int(round(amount)), Color(1.0, 0.85, 0.3))
	_model.flinch()
	if info["temper"] != "flee":
		angry = true
	if hp <= 0.0:
		mode = "dead"
		_label.visible = false
		var tw := create_tween()
		tw.tween_interval(1.7)
		tw.tween_property(_model, "position:y", -0.8 * float(info["size"]), 0.5).set_ease(Tween.EASE_IN)
		tw.tween_callback(queue_free)
		return true
	if info["temper"] == "flee":
		mode = "flee"
	_update_label()
	return false


## Thrown back from a point.
func shove(from: Vector3, metres: float) -> void:
	var away := Vector3(position.x - from.x, 0.0, position.z - from.z).normalized()
	for i in int(metres / 0.25):
		if not _step(away * 0.25):
			break
	if mode == "windup":
		mode = "chase"


func miss() -> void:
	_float_text("miss", Color(0.8, 0.8, 0.8))


func _process(delta: float) -> void:
	if not alive():
		_model.dead = minf(1.0, _model.dead + delta / 0.75)
		_model.windup = false
		_model.animate(delta, 0.0)
		return
	if manager == null or not manager.awake(self):
		return
	var before := position
	_think(delta)
	_model.windup = mode == "windup"
	_eye()
	_model.animate(delta, Vector2(position.x - before.x, position.z - before.z).length() / maxf(delta, 0.0001))


## Turns its head to watch you while it stands about near you.
func _eye() -> void:
	var p := manager.player_position() - position
	var d := Vector2(p.x, p.z).length()
	var side := angle_difference(_model.rotation.y, atan2(-p.x, -p.z))
	_model.look = side if d < 9.0 and absf(side) < 1.9 else 0.0


func _think(delta: float) -> void:
	var p := manager.player_position()
	var d := Gatherer._flat_dist(p, position)
	_label.visible = d < 18.0
	if d > CreatureManager.ACTIVE_RADIUS:
		return
	_cooldown = maxf(0.0, _cooldown - delta)
	var from_home := Gatherer._flat_dist(position, home)
	var speed: float = info["speed"]
	var fights: bool = info["temper"] == "hostile" or angry
	if manager.calm and fights and d < Creatures.LEASH:
		if mode == "windup":
			mode = "chase"
		_cooldown = maxf(_cooldown, 0.8)   # and it gives you a moment once you close the screen
		return
	if mode == "windup":
		_timer -= delta
		_face(p)
		if _timer <= 0.0:
			_model.lunge()
			mode = "chase"
			_cooldown = Creatures.ATTACK_COOLDOWN
			if Gatherer._flat_dist(p, position) <= Creatures.ATTACK_RANGE + radius() + 0.3:
				manager.hit_player(float(info["hit"]), self)
		return
	if mode == "return":
		if _walk(home, speed, delta, 1.0):
			mode = "wander"
			hp = float(info["hp"])
			angry = false
			_update_label()
		return
	if fights:
		var p_from_home := Gatherer._flat_dist(p, home)
		if from_home > Creatures.LEASH or (p_from_home > Creatures.LEASH and mode == "chase"):
			mode = "return"
			return
		if d < Creatures.AGGRO or angry:
			mode = "chase"
			if d > Creatures.ATTACK_RANGE + radius():
				_walk(p, speed, delta, Creatures.ATTACK_RANGE)
			elif _cooldown <= 0.0:
				mode = "windup"
				_timer = Creatures.WINDUP
			else:
				_face(p)
			return
	elif manager.tempts(self) and d < 9.0:   # something good to eat
		if d > 2.2:
			_walk(p, speed * 0.4, delta, 2.0)
		else:
			_face(p)
		mode = "wander"
		return
	elif info["temper"] == "flee" and (d < Creatures.FLEE_RANGE or mode == "flee"):
		mode = "flee"
		var away := Vector3(position.x - p.x, 0.0, position.z - p.z).normalized()
		if d > Creatures.FLEE_RANGE * 2.0 or from_home > Creatures.LEASH:
			mode = "return" if from_home > Creatures.LEASH else "wander"
			return
		_walk(position + away * 4.0, speed, delta, 0.2)
		return
	mode = "wander"
	_timer -= delta
	if _timer <= 0.0:
		_timer = _rng.randf_range(2.0, 5.0)
		_goal = home + Vector3(_rng.randf_range(-Creatures.WANDER, Creatures.WANDER), 0.0, _rng.randf_range(-Creatures.WANDER, Creatures.WANDER))
	_walk(_goal, speed * 0.35, delta, 0.5)


## Walks toward goal; returns true once there. Won't step into water.
func _walk(goal: Vector3, speed: float, delta: float, reach: float) -> bool:
	var d := Vector3(goal.x - position.x, 0.0, goal.z - position.z)
	if d.length() <= reach:
		return true
	var step := d.normalized() * minf(d.length(), speed * delta)
	if not _step(step):
		_goal = home
		return true
	_face(position + d)
	return false


func _step(v: Vector3) -> bool:
	var next := position + v
	if not manager.can_stand(next):
		return false
	var h := manager.ground_height(next.x, next.z)
	position = Vector3(next.x, h, next.z)
	return true


func _face(p: Vector3) -> void:
	var d := p - position
	if Vector2(d.x, d.z).length() > 0.05:
		_model.rotation.y = atan2(-d.x, -d.z)


func _update_label() -> void:
	var hostile := Creatures.is_hostile(type)
	_label.text = "%s\n%d / %d" % [info["name"], int(ceil(maxf(hp, 0.0))), int(info["hp"])]
	_label.modulate = Color(1.0, 0.55, 0.45) if hostile else Color(0.95, 0.95, 0.85)


func _float_text(text: String, c: Color) -> void:
	var l := Label3D.new()
	l.text = text
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.font_size = 64
	l.outline_size = 12
	l.pixel_size = 0.006
	l.no_depth_test = true
	l.modulate = c
	l.position = Vector3(0, 1.4 * float(info["size"]) + 0.4, 0)
	add_child(l)
	var tw := l.create_tween()
	tw.tween_property(l, "position:y", l.position.y + 1.0, 0.8)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.8)
	tw.tween_callback(l.queue_free)
