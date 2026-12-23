class_name CameraRig
extends Node3D
## Follows the player. First person, third person (default) or tilted top-down.

signal mode_changed(mode: int)

enum Mode { FIRST, THIRD, TOP_DOWN }

const SENSITIVITY := 0.005
const FOLLOW_SPEED := 14.0
const SETTINGS := {
	Mode.FIRST: {"arm": 0.0, "height": 1.6, "min": -1.4, "max": 1.4},
	Mode.THIRD: {"arm": 5.0, "height": 1.5, "min": -1.2, "max": 0.5},
	Mode.TOP_DOWN: {"arm": 16.0, "height": 1.0, "min": -1.05, "max": -1.05},
}

var mode := Mode.THIRD
var yaw := 0.0
var pitch := -0.35
var target: Player

var _pivot: Node3D
var _arm: SpringArm3D
var camera: Camera3D
var _saved := {}
var _looked := 0           # when you last turned the camera yourself
var _jolt := 0.0
var _far := 0.0            # how much further back it stands for something big


static func next_mode(m: int) -> int:
	return (m + 1) % Mode.size()


static func clamp_pitch(m: int, p: float) -> float:
	return clampf(p, SETTINGS[m]["min"], SETTINGS[m]["max"])


func _ready() -> void:
	_pivot = Node3D.new()
	add_child(_pivot)
	_arm = SpringArm3D.new()
	_arm.margin = 0.3
	_pivot.add_child(_arm)
	camera = Camera3D.new()
	camera.fov = 70.0
	camera.far = 600.0
	_arm.add_child(camera)
	camera.make_current()
	if target:
		_arm.add_excluded_object(target.get_rid())
		global_position = target.global_position
	_apply_mode()


func look(delta: Vector2) -> void:
	_looked = Time.get_ticks_msec()
	var k := SENSITIVITY * Settings.look_speed()
	yaw -= delta.x * k
	pitch = clamp_pitch(mode, pitch - delta.y * k)


func cycle_mode() -> void:
	set_mode(next_mode(mode))


func set_mode(m: int) -> void:
	mode = m
	_apply_mode()
	mode_changed.emit(mode)


func arm_length() -> float:
	return _arm.spring_length


func _apply_mode() -> void:
	var s: Dictionary = SETTINGS[mode]
	_arm.spring_length = s["arm"]
	_pivot.position.y = s["height"]
	pitch = clamp_pitch(mode, pitch)
	if target:
		target.set_body_visible(mode != Mode.FIRST)
		target.face_movement = mode != Mode.FIRST


func _process(delta: float) -> void:
	if target:
		global_position = global_position.lerp(target.global_position, clampf(FOLLOW_SPEED * delta, 0.0, 1.0))
		target.camera_yaw = yaw
	_pivot.rotation = Vector3(pitch, yaw, 0.0)
	if _jolt > 0.0:
		_jolt = maxf(0.0, _jolt - delta * 3.2)
		var n := Time.get_ticks_msec() * 0.001
		_pivot.rotation += Vector3(sin(n * 61.0), sin(n * 47.0 + 1.0), sin(n * 53.0 + 2.0) * 0.6) * 0.02 * _jolt * _jolt


## A small jolt: a blow landing, or something heavy hitting the ground. 1 is a big one.
func kick(how: float) -> void:
	_jolt = maxf(_jolt, how)


## Keeps something big in view: eases round to face it, unless you are turning the camera yourself.
## Call with INF to stand down.
func watch(p: Vector3, delta: float) -> void:
	var on := p != Vector3.INF and mode == Mode.THIRD
	_far = move_toward(_far, 3.0 if on else 0.0, delta * 3.0)
	if mode == Mode.THIRD and _saved.is_empty():
		_arm.spring_length = float(SETTINGS[mode]["arm"]) + _far
	if on and Time.get_ticks_msec() - _looked > 1300:
		var d := p - target.global_position
		if Vector2(d.x, d.z).length() > 1.5:
			yaw = lerp_angle(yaw, atan2(-d.x, -d.z), clampf(delta * 2.2, 0.0, 1.0))


## Turns the camera round to look at the player's front (for the Change look screen), with the
## player off to the right so the panel on the left doesn't cover them. Call with false to go back.
func portrait(on: bool, face_yaw := 0.0) -> void:
	if on:
		if _saved.is_empty():
			_saved = {"mode": mode, "yaw": yaw, "pitch": pitch}
		set_mode(Mode.THIRD)
		_arm.spring_length = 3.0
		_pivot.position.y = 1.15
		yaw = face_yaw + PI
		pitch = -0.08
		camera.h_offset = -0.85
	elif not _saved.is_empty():
		camera.h_offset = 0.0
		yaw = _saved["yaw"]
		pitch = _saved["pitch"]
		set_mode(_saved["mode"])
		_saved = {}
