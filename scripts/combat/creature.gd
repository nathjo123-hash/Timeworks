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
var _legs: Array = []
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
	_model = _build_model()
	add_child(_model)
	_label = Label3D.new()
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
	if info["temper"] != "flee":
		angry = true
	if hp <= 0.0:
		mode = "dead"
		_label.visible = false
		var tw := create_tween()
		tw.tween_property(_model, "rotation:z", PI / 2.0, 0.4)
		tw.tween_interval(0.8)
		tw.tween_callback(queue_free)
		return true
	if info["temper"] == "flee":
		mode = "flee"
	_update_label()
	return false


func miss() -> void:
	_float_text("miss", Color(0.8, 0.8, 0.8))


func _process(delta: float) -> void:
	if not alive() or manager == null:
		return
	var p := manager.player_position()
	var d := Gatherer._flat_dist(p, position)
	_label.visible = d < 18.0
	if d > CreatureManager.ACTIVE_RADIUS:
		return
	_cooldown = maxf(0.0, _cooldown - delta)
	var from_home := Gatherer._flat_dist(position, home)
	var speed: float = info["speed"]
	var fights: bool = info["temper"] == "hostile" or angry
	if mode == "windup":
		_timer -= delta
		_face(p)
		_model.rotation.x = lerpf(_model.rotation.x, -0.45, 0.3)
		if _timer <= 0.0:
			_model.rotation.x = 0.0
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
		_animate(0.0)
		return true
	var step := d.normalized() * minf(d.length(), speed * delta)
	if not _step(step):
		_goal = home
		return true
	_face(position + d)
	_animate(speed)
	return false


func _step(v: Vector3) -> bool:
	var next := position + v
	var h := manager.ground_height(next.x, next.z)
	if h < WorldGen.SEA_LEVEL + 0.2:
		return false
	position = Vector3(next.x, h, next.z)
	return true


func _face(p: Vector3) -> void:
	var d := p - position
	if Vector2(d.x, d.z).length() > 0.05:
		_model.rotation.y = atan2(-d.x, -d.z)


func _animate(speed: float) -> void:
	var t := Time.get_ticks_msec() * 0.012 * maxf(speed, 0.0) / 4.0
	for i in _legs.size():
		var leg: Node3D = _legs[i]
		leg.rotation.x = sin(t + (PI if i % 2 == 1 else 0.0)) * (0.5 if speed > 0.0 else 0.0)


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


func _build_model() -> Node3D:
	var root := Node3D.new()
	var s: float = info["size"]
	var c: Color = info["colour"]
	root.scale = Vector3(s, s, s)
	if type == "rift_raptor":
		_part(root, Vector3(0.45, 0.5, 1.1), Vector3(0, 1.0, 0), c, Vector3(0.3, 0, 0))
		_part(root, Vector3(0.35, 0.35, 0.6), Vector3(0, 1.45, -0.7), c.lightened(0.1))
		_part(root, Vector3(0.2, 0.2, 1.2), Vector3(0, 1.0, 1.0), c.darkened(0.2), Vector3(-0.2, 0, 0))
		_part(root, Vector3(0.36, 0.08, 0.3), Vector3(0, 1.33, -0.9), Color(0.9, 0.9, 0.85))
		for x in [-0.18, 0.18]:
			_legs.append(_leg(root, Vector3(x, 0.75, 0.1), Vector3(0.14, 0.75, 0.14), c.darkened(0.3)))
		return root
	var long := 1.2
	_part(root, Vector3(0.6, 0.55, long), Vector3(0, 0.85, 0), c)
	_part(root, Vector3(0.42, 0.42, 0.5), Vector3(0, 1.1, -long * 0.6), c.lightened(0.08))
	_part(root, Vector3(0.12, 0.12, 0.45), Vector3(0, 0.95, long * 0.6), c.darkened(0.15), Vector3(0.5, 0, 0))
	for x in [-0.22, 0.22]:
		for z in [-0.42, 0.42]:
			_legs.append(_leg(root, Vector3(x, 0.6, z), Vector3(0.14, 0.6, 0.14), c.darkened(0.25)))
	match type:
		"deer":
			for x in [-0.12, 0.12]:
				_part(root, Vector3(0.05, 0.45, 0.05), Vector3(x, 1.5, -0.78), Color(0.85, 0.8, 0.7), Vector3(0, 0, x * 3.0))
		"boar":
			for x in [-0.12, 0.12]:
				_part(root, Vector3(0.05, 0.05, 0.22), Vector3(x, 1.0, -1.0), Color(0.95, 0.92, 0.85), Vector3(-0.6, 0, 0))
		"sabre_tooth":
			for x in [-0.1, 0.1]:
				_part(root, Vector3(0.05, 0.3, 0.05), Vector3(x, 0.85, -0.95), Color(0.97, 0.95, 0.9))
		"dire_wolf":
			for x in [-0.12, 0.12]:
				_part(root, Vector3(0.1, 0.18, 0.06), Vector3(x, 1.38, -0.68), c.darkened(0.2))
	return root


func _part(root: Node3D, size: Vector3, pos: Vector3, c: Color, rot := Vector3.ZERO) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	m.mesh = b
	m.position = pos
	m.rotation = rot
	m.material_override = Player._flat(c)
	root.add_child(m)
	return m


## A leg that swings from the hip.
func _leg(root: Node3D, hip: Vector3, size: Vector3, c: Color) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = hip
	root.add_child(pivot)
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	m.mesh = b
	m.position = Vector3(0, -size.y * 0.5, 0)
	m.material_override = Player._flat(c)
	pivot.add_child(m)
	return pivot
