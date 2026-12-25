class_name Pet
extends Node3D
## The animal that runs with you. It keeps close, goes for whatever is fighting you, and never comes to harm.

const KINDS := {
	"dire_wolf": {"food": {"raw_meat": 3}, "level": 1, "bite": 7.0, "size": 0.9},
	"sabre_tooth": {"food": {"raw_meat": 6}, "level": 14, "bite": 13.0, "size": 1.05},
	"rift_raptor": {"food": {"raw_meat": 6, "ember_shard": 2}, "level": 18, "bite": 15.0, "size": 0.9},
	"cave_bear": {"food": {"raw_meat": 10, "berries": 10}, "level": 24, "bite": 20.0, "size": 1.2},
}
const NAMES := ["Fang", "Ash", "Bramble", "Scout", "Shadow", "Biscuit", "Storm", "Pepper", "Rusty", "Willow"]
const HUNT := 13.0

var main: Node3D
var data: Dictionary
var _model: CreatureModel
var _label: Label3D
var _bite := 0.0
var _side := 1.0
var _look := 0.0
var _prey: Creature = null


func setup(d: Dictionary, m: Node3D) -> void:
	data = d
	main = m
	var info := Creatures.info(d["type"])
	CreatureModel.tame = true
	_model = CreatureModel.new(d["type"], info["colour"])
	CreatureModel.tame = false
	_model.scale = Vector3.ONE * float(KINDS[d["type"]]["size"]) * float(info["size"])
	add_child(_model)
	_label = Label3D.new()
	_label.add_to_group("names")
	_label.text = d["name"]
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.font_size = 40
	_label.outline_size = 10
	_label.pixel_size = 0.005
	_label.modulate = Color(0.7, 1.0, 0.75)
	_label.position.y = 1.5 * float(info["size"]) + 0.2
	add_child(_label)
	come()


func come() -> void:
	var p: Vector3 = main.player.global_position - main.player.facing() * 2.0
	position = Vector3(p.x, main.creatures.ground_height(p.x, p.z), p.z)
	_prey = null


func power() -> float:
	return float(KINDS[data["type"]]["bite"]) * (1.0 + 0.35 * (main.age - 1))


func _process(delta: float) -> void:
	var before := position
	var you: Vector3 = main.player.global_position
	var gap := Gatherer._flat_dist(position, you)
	_bite = maxf(0.0, _bite - delta)
	_look -= delta
	if gap > 32.0 or absf(position.y - you.y) > 25.0:
		come()
		return
	if _look <= 0.0:
		_look = 0.4
		_prey = _find(you)
		_label.visible = gap < 9.0
	if is_instance_valid(_prey) and _prey.alive():
		var reach := 1.3 + _prey.radius()
		if Gatherer._flat_dist(position, _prey.position) > reach:
			_go(_prey.position, 7.5, delta)
		elif _bite <= 0.0:
			_bite = 1.1
			_model.lunge()
			_face(_prey.position)
			PixelFx.play(main, "hit", _prey.position + Vector3(0, 0.7, 0), 1.1)
			if _prey.hurt(power() * randf_range(0.8, 1.15), position):
				main._on_kill(_prey)
				_prey = null
	else:
		var beside: Vector3 = you - main.player.facing() * 1.2 + main.player.facing().cross(Vector3.UP) * 1.5 * _side
		if Gatherer._flat_dist(position, beside) > 1.6:
			_go(beside, clampf(gap * 2.2, 3.0, 17.0), delta)
	_model.animate(delta, Vector2(position.x - before.x, position.z - before.z).length() / maxf(delta, 0.0001))


## Whatever is after you, or what you have just hit.
func _find(you: Vector3) -> Creature:
	var best: Creature = null
	var near := HUNT
	for c in main.creatures.all():
		if not (c.angry or c.mode in ["chase", "windup"]) or c.info["temper"] == "flee":
			continue
		var d := Gatherer._flat_dist(c.position, you)
		if d < near:
			near = d
			best = c
	return best


func _go(to: Vector3, speed: float, delta: float) -> void:
	var d := Vector3(to.x - position.x, 0, to.z - position.z)
	var next := position + d.normalized() * minf(d.length(), speed * delta)
	if main.cave != null and not main.creatures.can_stand(next):
		return
	next.y = maxf(main.creatures.ground_height(next.x, next.z), WorldGen.SEA_LEVEL - 0.75 if main.cave == null else -INF)
	position = next
	_face(to)


func _face(p: Vector3) -> void:
	_model.rotation.y = lerp_angle(_model.rotation.y, atan2(position.x - p.x, position.z - p.z), 0.25)
