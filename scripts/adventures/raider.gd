class_name Raider
extends Creature
## One of a raiding party. It heads for the totem, goes for you if you get in the way, helps itself from the
## chests, and runs for it once its arms are full. Walls slow it down: it has to climb them.

const CARRY := 3
const CLIMB := 5.0

var raids: Raids
var loot := {}              # what it has taken
var going := false          # off home with the loot
var _climb := 0.0
var _over := 0.0
var _grab := 0.0


func _think(delta: float) -> void:
	_label.visible = Gatherer._flat_dist(manager.player_position(), position) < 22.0
	_cooldown = maxf(0.0, _cooldown - delta)
	_over = maxf(0.0, _over - delta)
	var p := manager.player_position()
	var d := Gatherer._flat_dist(p, position)
	if manager.calm and d < 12.0:
		return
	var speed: float = info["speed"]
	if mode == "windup":
		_timer -= delta
		_face(p)
		if _timer <= 0.0:
			_model.lunge()
			mode = "chase"
			_cooldown = Creatures.ATTACK_COOLDOWN
			if d <= Creatures.ATTACK_RANGE + radius() + 0.3:
				manager.hit_player(float(info["hit"]), self)
		return
	if d < Creatures.ATTACK_RANGE + radius() and _cooldown <= 0.0 and not going:
		mode = "windup"
		_timer = Creatures.WINDUP
		return
	mode = "chase"
	if not going and d < 9.0:
		if d > Creatures.ATTACK_RANGE + radius():
			_advance(p, speed, delta)
		else:
			_face(p)
		return
	if going:
		if Gatherer._flat_dist(position, home) < 4.0:
			raids.got_away(self)
			return
		_advance(home, speed * 1.05, delta)
		return
	var goal := raids.goal_for(self)
	if Gatherer._flat_dist(position, goal) > 2.2:
		_advance(goal, speed * 0.75, delta)
		return
	_grab += delta
	_face(goal)
	if _grab >= 3.0:
		_grab = 0.0
		if not raids.steal(self):
			going = true
			return
		var n := 0
		for id in loot:
			n += int(loot[id])
		going = n >= CARRY


func _advance(to: Vector3, speed: float, delta: float) -> void:
	var way := Vector3(to.x - position.x, 0, to.z - position.z).normalized()
	if _over <= 0.0 and raids.walled(position, position + way * 1.1):
		_climb += delta
		_face(to)
		if fmod(_climb, 0.9) < delta:
			_model.lunge()
			manager.boss_noise.emit("thud")
		if _climb < CLIMB:
			return
		_climb = 0.0
		_over = 1.2
	_walk(to, speed, delta, 0.6)
