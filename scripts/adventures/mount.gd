class_name Mount
extends Node3D
## Something you ride: a horse, a motorcar, a boat, or the rover on the Moon.

## seat: how far up the rider sits; back: how far behind the middle; pose is Humanoid.riding.
const KINDS := {
	"horse": {"name": "Horse", "speed": 1.8, "seat": 0.66, "back": 0.0, "pose": "saddle"},
	"car": {"name": "Car", "speed": 2.7, "seat": 0.28, "back": 0.25, "pose": "seat"},
	"raft": {"name": "Raft", "speed": 0.85, "seat": 0.0, "back": 0.4, "pose": "seat", "boat": true},
	"sail_boat": {"name": "Sailing boat", "speed": 1.6, "seat": 0.05, "back": 1.0, "pose": "seat", "boat": true},
	"motor_boat": {"name": "Motorboat", "speed": 2.8, "seat": 0.1, "back": 0.7, "pose": "seat", "boat": true},
	"rover": {"name": "Rover", "speed": 2.0, "seat": 0.45, "back": 0.1, "pose": "seat"},
}
const COATS := [Color(0.45, 0.28, 0.17), Color(0.2, 0.15, 0.12), Color(0.78, 0.74, 0.68), Color(0.6, 0.42, 0.24)]

var kind := ""
var _beast: CreatureModel
var _body: Node3D
var _wheels: Array[Node3D] = []
var _sail: Node3D
var _t := 0.0


func _init(k: String, coat := 0) -> void:
	kind = k
	_body = Parts.joint(self, Vector3.ZERO)
	match k:
		"horse":
			_beast = CreatureModel.new("horse", COATS[coat % COATS.size()])
			_beast.scale = Vector3.ONE * 1.15
			add_child(_beast)
			_saddle()
		"car":
			_car()
		"raft":
			_raft()
		"sail_boat", "motor_boat":
			_boat(k == "motor_boat")
		"rover":
			_rover()
	if _beast == null:
		MeshKit.bake(self, 0.3, 0.08, false)
		if not KINDS[k].has("boat"):
			add_child(MeshKit.shade(3.2))


func animate(delta: float, speed: float) -> void:
	_t += delta
	if _beast != null:
		_beast.animate(delta, speed)
		return
	for w in _wheels:
		w.rotation.x -= speed * delta / 0.36
	if KINDS[kind].has("boat"):
		_body.rotation = Vector3(sin(_t * 1.3) * 0.025 + clampf(speed / 17.0, 0.0, 1.0) * 0.08, 0.0, sin(_t * 1.7) * 0.03)
		_body.position.y = sin(_t * 1.5) * 0.04
		if _sail != null:
			_sail.scale.z = 0.7 + 0.5 * clampf(speed / 8.0, 0.0, 1.0) + sin(_t * 2.0) * 0.04
	elif speed > 1.0:
		_body.position.y = sin(_t * 23.0) * 0.006


## The bounce of the horse, for its rider.
func jog() -> Vector2:
	return _beast.jog() * Vector2(1.15, 1.0) if _beast != null else Vector2.ZERO


func _saddle() -> void:
	var s := Parts.joint(_beast._body, Vector3(0, 1.31 - _beast._body_y, 0.03))
	# A seat with a raised front and back, sitting down on the horse and not above it.
	Parts.loft(s, [[0.3, 0.1, 0.03, 0.045], [0.25, 0.15, 0.05, 0.035], [0.14, 0.17, 0.05, 0.0], [-0.06, 0.14, 0.05, -0.005], [-0.18, 0.11, 0.055, 0.025], [-0.24, 0.05, 0.04, 0.06]], Color(0.36, 0.18, 0.09), true, 14)
	var red := Color(0.65, 0.16, 0.13)
	var mid := _beast._body_y - 1.31          # the middle of the horse's body, from here
	for x in [-1.0, 1.0]:
		# The blanket follows the curve of its side.
		var line := [Vector2(0.0, 0.262), Vector2(0.115, 0.236), Vector2(0.182, 0.13), Vector2(0.205, 0.0), Vector2(0.2, -0.1)]
		for q in line.size() - 1:
			var a: Vector2 = line[q]
			var b: Vector2 = line[q + 1]
			var m := Parts.box(s, Vector3(a.distance_to(b) + 0.012, 0.016, 0.5), Vector3(x * (a.x + b.x) * 0.5, mid + (a.y + b.y) * 0.5, 0.05), red if q != 3 else red.lightened(0.15), false, MeshKit.CLOTH)
			m.rotation.z = x * atan2(b.y - a.y, b.x - a.x)
		var foot := Vector3(x * 0.315, -0.565, -0.17)
		Parts.beam(s, Vector3(x * 0.17, 0.0, 0.0), Vector3(x * 0.225, mid, -0.05), 0.022, Color(0.2, 0.11, 0.07))
		Parts.beam(s, Vector3(x * 0.225, mid, -0.05), foot + Vector3(0, 0.1, 0), 0.022, Color(0.2, 0.11, 0.07))
		Parts.box(s, Vector3(0.1, 0.018, 0.07), foot, Color(0.7, 0.7, 0.72), false, MeshKit.METAL)
		for z in [-0.05, 0.05]:
			Parts.beam(s, foot + Vector3(z, 0, 0), foot + Vector3(0, 0.1, 0), 0.014, Color(0.7, 0.7, 0.72))
	MeshKit.bake(s, 0.3, 0.08, false)


func _wheel(at: Vector3, r: float, wide: float, rim: Color) -> void:
	var w := Parts.joint(_body, at)
	Parts.tube(w, r, wide, Vector3.ZERO, Color(0.08, 0.08, 0.09), "x")
	Parts.tube(w, r * 0.62, wide + 0.03, Vector3.ZERO, rim, "x", -1.0, MeshKit.METAL)
	for k in 5:
		Parts.box(w, Vector3(wide + 0.045, r * 1.1, 0.035), Vector3.ZERO, rim.darkened(0.35)).rotation.x = k * PI / 5.0
	_wheels.append(w)


## An open roadster with round wings and big lamps.
func _car() -> void:
	var red := Color(0.66, 0.11, 0.09)
	var chrome := Color(0.8, 0.82, 0.85)
	Parts.loft(_body, [[1.55, 0.42, 0.13, 0.5], [1.25, 0.66, 0.22, 0.56], [0.7, 0.72, 0.24, 0.56], [-0.3, 0.7, 0.24, 0.55], [-0.75, 0.6, 0.25, 0.58], [-1.4, 0.46, 0.23, 0.6], [-1.62, 0.36, 0.2, 0.58]], red, true, 20, MeshKit.METAL, 3.2)
	Parts.box(_body, Vector3(1.0, 0.1, 1.0), Vector3(0, 0.76, 0.35), Color(0.16, 0.1, 0.07))
	Parts.loft(_body, [[0.0, 0.52, 0.08], [0.3, 0.52, 0.09], [0.42, 0.44, 0.06]], Color(0.42, 0.22, 0.12), false, 16, MeshKit.PLAIN, 3.0).position = Vector3(0, 0.76, 0.72)
	Parts.box(_body, Vector3(0.5, 0.42, 0.05), Vector3(0, 0.58, -1.62), chrome, false, MeshKit.METAL)
	for k in 5:
		Parts.box(_body, Vector3(0.025, 0.38, 0.07), Vector3(-0.18 + k * 0.09, 0.58, -1.62), Color(0.12, 0.12, 0.13))
	var glass := Parts.box(_body, Vector3(1.05, 0.34, 0.025), Vector3(0, 0.98, -0.42), Color(0.62, 0.8, 0.9))
	glass.rotation.x = -0.25
	Parts.box(_body, Vector3(1.12, 0.035, 0.04), Vector3(0, 1.15, -0.38), chrome, false, MeshKit.METAL)
	var wheel := Parts.joint(_body, Vector3(0, 0.98, -0.16))
	wheel.rotation.x = -0.9
	for k in 10:
		var a := k * TAU / 10.0
		Parts.box(wheel, Vector3(0.035, 0.11, 0.035), Vector3(cos(a) * 0.17, sin(a) * 0.17, 0), Color(0.1, 0.07, 0.05)).rotation.z = a
	Parts.box(wheel, Vector3(0.32, 0.03, 0.02), Vector3.ZERO, chrome)
	for x in [-1.0, 1.0]:
		_wheel(Vector3(x * 0.76, 0.36, -1.12), 0.36, 0.16, chrome)
		_wheel(Vector3(x * 0.76, 0.36, 1.05), 0.36, 0.16, chrome)
		for z in [-1.12, 1.05]:   # wings over the wheels
			Parts.loft(_body, [[-0.52, 0.12, 0.035, 0.44], [-0.4, 0.14, 0.05, 0.66], [-0.15, 0.15, 0.05, 0.8], [0.15, 0.15, 0.05, 0.8], [0.4, 0.14, 0.05, 0.64], [0.6, 0.12, 0.035, 0.42]], red.darkened(0.15), true, 12, MeshKit.METAL).position = Vector3(x * 0.78, 0, z)
		Parts.box(_body, Vector3(0.24, 0.045, 1.2), Vector3(x * 0.76, 0.34, -0.02), Color(0.13, 0.13, 0.14))
		Parts.tube(_body, 0.13, 0.16, Vector3(x * 0.42, 0.8, -1.5), chrome, "z", -1.0, MeshKit.METAL)
		Parts.tube(_body, 0.11, 0.02, Vector3(x * 0.42, 0.8, -1.59), Color(1.0, 0.95, 0.75), "z", -1.0, MeshKit.PLAIN, true)
		Parts.box(_body, Vector3(0.1, 0.07, 0.03), Vector3(x * 0.42, 0.62, 1.53), Color(1.0, 0.15, 0.1), true)
	Parts.box(_body, Vector3(1.4, 0.07, 0.07), Vector3(0, 0.36, -1.75), chrome, false, MeshKit.METAL)
	Parts.box(_body, Vector3(1.3, 0.07, 0.07), Vector3(0, 0.38, 1.62), chrome, false, MeshKit.METAL)


func _raft() -> void:
	var wood := Color(0.5, 0.34, 0.2)
	for i in 7:
		Parts.tube(_body, 0.17, 3.0 + 0.25 * (i % 3), Vector3(-0.96 + i * 0.32, 0.06, 0.05 * (i % 2)), wood.darkened(0.06 * (i % 3)), "z")
	for z in [-1.0, 1.0]:
		Parts.box(_body, Vector3(2.2, 0.09, 0.14), Vector3(0, 0.25, z), wood.darkened(0.2))
		for i in 6:
			Parts.box(_body, Vector3(0.06, 0.24, 0.2), Vector3(-0.8 + i * 0.32, 0.2, z), Color(0.78, 0.7, 0.45))
	Parts.tube(_body, 0.045, 1.7, Vector3(0.0, 1.05, -0.9), wood.darkened(0.3))
	Parts.box(_body, Vector3(0.9, 0.6, 0.02), Vector3(0.0, 1.55, -0.92), Color(0.7, 0.55, 0.36), false, MeshKit.CLOTH)


func _boat(motor: bool) -> void:
	var hull := Color(0.9, 0.91, 0.93) if motor else Color(0.5, 0.31, 0.17)
	var trim := Color(0.13, 0.35, 0.62) if motor else Color(0.75, 0.6, 0.38)
	var rails := Parts.hull(_body, [[2.0, 0.74, -0.2, 0.62], [1.2, 0.86, -0.28, 0.6], [0.3, 0.9, -0.3, 0.61], [-0.6, 0.82, -0.28, 0.66], [-1.4, 0.56, -0.2, 0.75], [-1.95, 0.27, -0.02, 0.86], [-2.35, 0.03, 0.4, 0.98]], hull, hull.darkened(0.3), 0.12)
	for side in rails:
		for k in side.size() - 1:
			Parts.beam(_body, side[k], side[k + 1], 0.09, trim)
	Parts.beam(_body, rails[0][0], rails[1][0], 0.09, trim)
	Parts.box(_body, Vector3(1.56, 0.06, 0.4), Vector3(0, 0.46, 1.05), trim.darkened(0.1))
	if motor:
		Parts.box(_body, Vector3(1.1, 0.34, 0.03), Vector3(0, 0.98, -0.55), Color(0.62, 0.8, 0.9)).rotation.x = -0.45
		Parts.box(_body, Vector3(1.4, 0.4, 0.5), Vector3(0, 0.55, -0.35), hull)
		Parts.box(_body, Vector3(0.36, 0.5, 0.36), Vector3(0, 0.75, 2.02), Color(0.13, 0.14, 0.16), false, MeshKit.METAL)
		Parts.box(_body, Vector3(0.12, 0.8, 0.16), Vector3(0, 0.2, 2.08), Color(0.13, 0.14, 0.16))
	else:
		Parts.tube(_body, 0.07, 4.2, Vector3(0, 2.5, -0.55), hull.darkened(0.25), "y", 0.045)
		Parts.box(_body, Vector3(2.5, 0.07, 0.07), Vector3(0, 4.1, -0.6), hull.darkened(0.25))
		Parts.box(_body, Vector3(2.3, 0.07, 0.07), Vector3(0, 1.75, -0.6), hull.darkened(0.25))
		_sail = Parts.joint(_body, Vector3(0, 0, -0.62))
		for k in 8:
			var a := (k + 0.5) / 8.0
			Parts.box(_sail, Vector3(2.3 + 0.12 * a, 0.3, 0.02), Vector3(0, 1.78 + a * 2.3, -sin(a * PI) * 0.42), Color(0.93, 0.89, 0.78) if k % 2 == 0 else Color(0.72, 0.2, 0.16), false, MeshKit.CLOTH).rotation.x = -cos(a * PI) * 0.5


func _rover() -> void:
	var gold := Color(0.85, 0.66, 0.3)
	var white := Color(0.88, 0.89, 0.92)
	Parts.box(_body, Vector3(1.3, 0.12, 2.5), Vector3(0, 0.62, 0), white, false, MeshKit.METAL)
	Parts.box(_body, Vector3(1.1, 0.26, 0.6), Vector3(0, 0.78, 0.95), gold, false, MeshKit.METAL)
	for x in [-0.32, 0.32]:
		Parts.box(_body, Vector3(0.5, 0.07, 0.5), Vector3(x, 0.92, 0.25), Color(0.3, 0.31, 0.34))
		Parts.box(_body, Vector3(0.5, 0.5, 0.07), Vector3(x, 1.18, 0.5), Color(0.3, 0.31, 0.34))
	Parts.box(_body, Vector3(0.7, 0.3, 0.1), Vector3(0, 0.98, -0.65), white)
	Parts.box(_body, Vector3(0.5, 0.18, 0.02), Vector3(0, 1.0, -0.59), Color(0.3, 0.9, 1.0), true)
	Parts.tube(_body, 0.03, 1.3, Vector3(0.45, 1.3, -1.05), white)
	Parts.tube(_body, 0.34, 0.14, Vector3(0.45, 2.0, -1.05), gold, "y", 0.06, MeshKit.METAL)
	for x in [-1.0, 1.0]:
		for z in [-0.95, 0.0, 0.95]:
			_wheel(Vector3(x * 0.82, 0.34, z), 0.34, 0.26, Color(0.6, 0.62, 0.66))
		Parts.box(_body, Vector3(0.12, 0.1, 0.04), Vector3(x * 0.5, 0.72, -1.28), Color(1.0, 0.97, 0.85), true)
