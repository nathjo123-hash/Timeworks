class_name Felling
extends Node3D
## A tree coming down: it creaks, leans, falls away from whoever cut it, bounces once and lies there a moment
## before it goes.

const FALL := 1.45
const REST := 2.4
const GONE := 0.7

var main: Node3D
var _tree: MeshInstance3D
var _axis := Vector3.RIGHT
var _t := 0.0
var _down := PI * 0.5
var _tall := 5.0
var _way := Vector3.FORWARD
var _hit := false


## prop is the tree's own entry in its chunk; from is where whoever felled it stands.
static func drop(main_: Node3D, prop: Dictionary, id: int, from: Vector3) -> Felling:
	var f := Felling.new()
	f.main = main_
	var mesh := PropMeshes.get_mesh(PropMeshes.variant(prop["type"], id, prop["pos"]))
	f._tree = MeshInstance3D.new()
	f._tree.mesh = mesh
	var s: float = prop["scale"]
	f._tree.basis = Basis(Vector3.UP, prop["rot"]).scaled(Vector3.ONE * s)
	f.add_child(f._tree)
	f._tall = mesh.get_aabb().end.y * s
	var away: Vector3 = prop["pos"] - from
	away.y = 0.0
	if away.length() < 0.05:
		away = Vector3.RIGHT
	f._way = away.normalized().rotated(Vector3.UP, sin(id * 7.3) * 0.5)
	f._axis = Vector3.UP.cross(f._way).normalized()
	main_.add_child(f)
	f.position = prop["pos"]
	# It comes to rest on the ground out there, up hill or down.
	var end: Vector3 = f.position + f._way * f._tall * 0.7
	var rise: float = main_.chunks.ground_height(end.x, end.z) - f.position.y
	f._down = clampf(PI * 0.5 - atan2(rise + 0.35, f._tall * 0.7), 1.0, 1.95)
	return f


## How far over it has gone, 0 to 1, at a moment in the fall.
static func lean(t: float) -> float:
	if t < FALL:
		return pow(t / FALL, 3.2)
	var u := (t - FALL) / 0.45
	return 1.0 - (0.055 * sin(minf(u, 1.0) * PI) if u < 1.0 else 0.0)


func _process(delta: float) -> void:
	_t += delta
	basis = Basis(_axis, _down * lean(_t))
	if not _hit and _t >= FALL:
		_hit = true
		main.audio.play("thud", 1.0)
		var d := position.distance_to(main.player.global_position)
		if d < 16.0:
			main.rig.kick(0.7 * (1.0 - d / 16.0) + 0.15)
			Settings.buzz(40)
		for k in 4:
			var p := position + _way * _tall * (0.25 + k * 0.22)
			p.y = main.chunks.ground_height(p.x, p.z) + 0.15
			PixelFx.play(main, "land", p, 2.2, k * 0.05)
		Effects.burst(main, "chips", position + _way * _tall * 0.75 + Vector3(0, 0.5, 0), Vector3.UP)
	if _t > FALL + REST:
		var u := (_t - FALL - REST) / GONE
		position.y -= delta * 1.6
		_tree.transparency = clampf(u, 0.0, 1.0)
		if u >= 1.0:
			queue_free()
