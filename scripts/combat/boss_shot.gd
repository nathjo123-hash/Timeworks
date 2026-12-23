class_name BossShot
extends Node3D
## Something a boss throws. It lands where you were, inside a ring that shows the spot, so keep moving.

const SPREAD := 2.3

var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _t := 0.0
var _time := 1.0
var _by: Boss
var _mark: MeshInstance3D


func setup(from: Vector3, to: Vector3, by: Boss) -> void:
	_from = from
	_to = to
	_by = by
	_time = clampf(from.distance_to(to) / 15.0, 0.75, 1.3)
	var c: Color = by.info["bolt"]
	var ball := SphereMesh.new()
	ball.radius = 0.32
	ball.height = 0.64
	ball.radial_segments = 10
	ball.rings = 5
	PowerFx._mesh(self, ball, Vector3.ZERO, PowerFx._glow(c, 3.0))
	var halo := PowerFx._mesh(self, ball, Vector3.ZERO, PowerFx._glow(Color(c.r, c.g, c.b, 0.4)))
	halo.scale = Vector3.ONE * 1.9
	position = from
	_mark = PowerFx.warning(get_parent(), to, SPREAD)


func _process(delta: float) -> void:
	_t += delta
	var k := minf(_t / _time, 1.0)
	position = _from.lerp(_to, k) + Vector3(0, sin(k * PI) * 3.0, 0)
	PowerFx.grow(_mark, k)
	if k < 1.0:
		return
	if is_instance_valid(_by):
		PowerFx.burst(get_parent(), _to + Vector3(0, 0.4, 0), _by.info["bolt"], 1.7)
		if _by.alive() and Gatherer._flat_dist(_by.manager.player_position(), _to) < SPREAD:
			_by.manager.hit_player(float(_by.info["hit"]) * 0.8, _by)
	_mark.queue_free()
	queue_free()


func _exit_tree() -> void:
	if is_instance_valid(_mark):
		_mark.queue_free()
