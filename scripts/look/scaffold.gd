class_name Scaffold
extends Node3D
## A new building going up: poles and planks round it while it rises in stages, then they come down in a puff of
## dust. Only the pictures move; its walls are solid from the start.

const LEAST := 1.4          # anything lower than this just appears
const STEPS := [0.0, 0.34, 0.68, 1.0]

var _moving: Array = []     # [node, where it belongs]
var _size := Vector3.ONE
var _t := 0.0
var _long := 2.6
var _sound := Callable()
var _step := 0


## root is the finished building. time is how long it takes.
static func raise(root: Node3D, size: Vector3, time := 2.6, sound := Callable()) -> Scaffold:
	if size.y < LEAST:
		return null
	var s := Scaffold.new()
	s._size = size
	s._long = time
	s._sound = sound
	for c in root.get_children():
		if c is Node3D and not c is CollisionObject3D and not c is OmniLight3D and c.name != "Crop":
			s._moving.append([c, c.position])
	root.add_child(s)
	s._frame()
	s._place(0.0)
	return s


func _frame() -> void:
	var wood := Color(0.66, 0.5, 0.31)
	var n := Node3D.new()
	add_child(n)
	var hx := _size.x * 0.5 + 0.28
	var hz := _size.z * 0.5 + 0.28
	var tall := _size.y + 0.5
	for x in [-hx, hx]:
		for z in [-hz, hz]:
			Parts.tube(n, 0.045, tall, Vector3(x, tall * 0.5, z), wood)
	var floors := maxi(1, int(_size.y / 1.7))
	for f in floors:
		var y := (f + 1) * _size.y / (floors + 0.35)
		for z in [-hz, hz]:
			Parts.box(n, Vector3(hx * 2.0 + 0.2, 0.05, 0.34), Vector3(0, y, z), wood.lightened(0.1))
			Parts.tube(n, 0.03, Vector2(hx * 2.0, y).length() * 0.98, Vector3(0, y * 0.5, z), wood.darkened(0.12)).rotation.z = atan2(hx * 2.0, y) * (1.0 if f % 2 else -1.0)
		for x in [-hx, hx]:
			Parts.tube(n, 0.035, hz * 2.0 + 0.2, Vector3(x, y, 0), wood, "z")
	for k in int(tall / 0.35):       # a ladder
		Parts.box(n, Vector3(0.36, 0.04, 0.04), Vector3(hx * 0.4, 0.25 + k * 0.35, hz + 0.22), wood.darkened(0.2))
	for x in [-0.18, 0.18]:
		Parts.box(n, Vector3(0.05, tall, 0.05), Vector3(hx * 0.4 + x, tall * 0.5, hz + 0.22), wood.darkened(0.1))
	MeshKit.bake(n, 0.2, 0.02, false)


## How much of it is up at u (0 to 1): three pushes with a rest between them.
static func risen(u: float) -> float:
	var k := clampi(int(u * 3.0), 0, 2)
	return lerpf(STEPS[k], STEPS[k + 1], smoothstep(0.0, 0.7, u * 3.0 - k))


func _place(u: float) -> void:
	var down := (1.0 - risen(u)) * (_size.y + 0.1)
	for m in _moving:
		if is_instance_valid(m[0]):
			m[0].position = m[1] - Vector3(0, down, 0)


func _process(delta: float) -> void:
	_t += delta
	var u := clampf(_t / _long, 0.0, 1.0)
	_place(u)
	var k := int(u * 3.0)
	if k > _step:
		_step = k
		if _sound.is_valid():
			_sound.call()
		PixelFx.play(get_tree().root, "land", global_position + Vector3(0, 0.15, 0), clampf(maxf(_size.x, _size.z) * 0.6, 0.8, 4.0))
	if u >= 1.0:
		queue_free()


func _exit_tree() -> void:
	for m in _moving:
		if is_instance_valid(m[0]):
			m[0].position = m[1]
