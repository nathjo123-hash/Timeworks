class_name Player
extends CharacterBody3D
## The time traveller. Moves relative to the camera's yaw.

## Your axe or pick has just landed, at this spot.
signal struck(at: Vector3)

const SPEED := 6.0
const JUMP_VELOCITY := 5.0
const RESPAWN_Y := -50.0
## Falling this far below where you are puts you back at the start; caves lie much deeper than the world.
var bottom := RESPAWN_Y
const TURN_SPEED := 12.0
const SWIM_DEPTH := 1.3       # body floats with the head out of the water
const SWIM_SPEED := 0.55      # fraction of walking speed in deep water
const DODGE_SPEED := 13.0
const DODGE_TIME := 0.3
const DODGE_COOLDOWN := 0.9
const BLOCK_SPEED := 0.5

var move_input := Vector2.ZERO
var camera_yaw := 0.0
var spawn_point := Vector3.ZERO
var face_movement := true
## While true the player hangs still (used until the ground under them has loaded).
var frozen := false
var water_level := 0.0
## While true (Block held) you move at half speed and take far less damage.
var blocking := false
## While true (gathering or cooking) the body does a working animation.
var working := false
var work_kind := "hammer"
## The spot being chopped or mined, and the step across to stand right for it.
var mark := {}
var _step_to := Vector3.INF
var _step_yaw := 0.0
var _step_left := 0.0
## "saddle", "seat" or "" (see Humanoid.riding).
var riding := ""
## Riding: how many times walking speed, and where the rider sits (up, back).
var ride_speed := 1.0
var seat := Vector2.ZERO
## The bounce of the horse under you (see Humanoid.jog).
var jog := Vector2.ZERO
## "cold", "hot", "hurt", "night" or "" (see Humanoid.mood).
var mood := ""
## In a boat: held on top of the water.
var floating := false
## Going down to the sea bed rather than up to the air.
var diving := false
## 1 on Earth, about a sixth on the Moon.
var weight := 1.0
## Walking speed multiplier from the path or road underfoot (set by main).
var ground_speed := 1.0
## How the time traveller looks (see Look).
var look: Dictionary = Look.DEFAULT.duplicate()

var _dodge_time := 0.0
var _dodge_cooldown := 0.0
var _dodge_dir := Vector3.ZERO

var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity", 9.8)
var _model: Humanoid
var _trail: SwingTrail


static func move_direction(input: Vector2, yaw: float) -> Vector3:
	return Vector3(input.x, 0.0, input.y).rotated(Vector3.UP, yaw)


static func should_respawn(y: float) -> bool:
	return y < RESPAWN_Y


func _ready() -> void:
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.4
	capsule.height = 1.8
	shape.shape = capsule
	shape.position.y = 0.9
	add_child(shape)
	_model = _body()
	add_child(_model)
	_model.struck.connect(struck.emit)
	_trail = SwingTrail.new()
	_trail.body = _model
	add_child(_trail)


var _suited := false
var _armour := {}            # what is shown on the body: {head, body, legs}
var _pieces: Array = []


## Shows the armour you have on. Does nothing when it hasn't changed.
func wear(on: Dictionary) -> void:
	if on == _armour or _model == null:
		return
	_armour = on.duplicate()
	for p in _pieces:
		if is_instance_valid(p):
			p.queue_free()
	_pieces = []
	if not _suited:
		_pieces = Armour.wear(_model, _armour, Look.to_style(look).get("woman", false))


## The body in your own clothes, or in a white suit and a glass helmet on the Moon.
func _body() -> Humanoid:
	var style := Look.to_style(look)
	if not _suited:
		return Humanoid.new(style)
	for k in ["top", "sleeve", "legs"]:
		style[k] = Color(0.9, 0.91, 0.94)
	for k in ["hands", "boots", "belt"]:
		style[k] = Color(0.45, 0.47, 0.52)
	var h := Humanoid.new(style)
	var bowl := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.26
	s.height = 0.52
	s.radial_segments = 18
	s.rings = 10
	bowl.mesh = s
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.75, 0.9, 1.0, 0.2)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.05
	m.metallic_specular = 0.9
	bowl.material_override = m
	bowl.position.y = 0.14
	bowl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	h._head.add_child(bowl)
	return h


func wear_suit(on: bool) -> void:
	if on != _suited:
		_suited = on
		set_look(look)


## Changes how the time traveller looks (rebuilds the body, keeping which way it faces).
func set_look(l: Dictionary) -> void:
	look = Look.normalize(l)
	if _model == null:
		return
	var yaw := _model.rotation.y
	var vis := _model.visible
	var held_id := _model.held()
	_model.struck.disconnect(struck.emit)
	remove_child(_model)
	_model.free()
	_model = _body()
	_trail.body = _model
	add_child(_model)
	_model.struck.connect(struck.emit)
	_model.rotation.y = yaw
	_model.visible = vis
	_model.set_held(held_id)
	var on := _armour
	_armour = {}
	_pieces = []
	wear(on)


## The direction the body faces, as an angle around the up axis.
func body_yaw() -> float:
	return _model.rotation.y


## Rolls in the stick direction (or backwards when standing still). No damage lands mid-roll.
func dodge() -> bool:
	if frozen or _dodge_cooldown > 0.0 or riding != "":
		return false
	var dir := move_direction(move_input, camera_yaw)
	if dir.length() < 0.1:
		dir = -facing()
	_dodge_dir = Vector3(dir.x, 0.0, dir.z).normalized()
	_dodge_time = DODGE_TIME
	_dodge_cooldown = DODGE_COOLDOWN
	return true


var _was_swimming := false


func is_dodging() -> bool:
	return _dodge_time > 0.0


## The way the body is facing, flat on the ground.
func facing() -> Vector3:
	return Vector3(0, 0, -1).rotated(Vector3.UP, _model.rotation.y)


## The attack swing.
func swing() -> void:
	_model.swing()


## Seconds from starting a swing to the weapon getting there.
func contact() -> float:
	return _model.contact()


## Your swing has landed.
func impact() -> void:
	_model.impact()


func flinch() -> void:
	_model.flinch()


## A small thing done with the hands: "wave", "cheer", "eat", "pick" and so on.
func gesture(kind: String) -> void:
	_model.gesture(kind)


## Comes round on the ground and gets up.
func wake() -> void:
	_model.wake()


## Raises a bow or gun to fire.
func aim() -> void:
	_model.aim()


## Shows a tool or weapon in the right hand ("" for an empty hand).
func hold(id: String) -> void:
	_model.set_held(id)


func held() -> String:
	return _model.held()


func _process(delta: float) -> void:
	_model.blocking = blocking
	_model.working = working
	_model.work_kind = work_kind
	_model.mark = mark if working else {}
	_model.riding = riding
	_model.rise = velocity.y
	_model.jog = jog
	_model.mood = mood
	var going := _dodge_dir if _dodge_time > 0.0 else velocity
	_model.heading = angle_difference(_model.rotation.y, atan2(-going.x, -going.z)) if Vector2(going.x, going.z).length() > 0.3 else 0.0
	_model.roll = 1.0 - _dodge_time / DODGE_TIME if _dodge_time > 0.0 else 0.0
	var swimming := is_swimming()
	_model.animate(delta, Vector2(velocity.x, velocity.z).length(), not frozen and not swimming and riding == "" and not is_on_floor(), swimming)
	if seat != Vector2.ZERO or _model.position != Vector3.ZERO:
		_model.position = Vector3(0, seat.x, 0) - facing() * seat.y


func jump() -> void:
	if diving:
		diving = false
	elif is_on_floor() and riding != "seat":
		velocity.y = JUMP_VELOCITY


func _physics_process(delta: float) -> void:
	if frozen:
		velocity = Vector3.ZERO
		return
	var swimming := is_swimming() or (diving and afloat())
	if swimming != _was_swimming:
		_was_swimming = swimming
		if swimming and is_inside_tree():
			PixelFx.play(get_parent(), "splash", Vector3(global_position.x, WorldGen.SEA_LEVEL, global_position.z), 1.6)
	if swimming:
		velocity.y = move_toward(velocity.y, -2.6 if diving else 1.9 if global_position.y < water_level - SWIM_DEPTH - 0.6 else 1.5, 12.0 * delta)
	elif floating:
		velocity.y = (water_level - 0.05 - global_position.y) * 6.0
	elif not is_on_floor():
		velocity.y -= _gravity * weight * delta
	_dodge_cooldown = maxf(0.0, _dodge_cooldown - delta)
	var dir := move_direction(move_input, camera_yaw)
	var speed := SPEED * ground_speed * ride_speed * (SWIM_SPEED if swimming else 1.0) * (BLOCK_SPEED if blocking else 1.0)
	velocity.x = dir.x * speed
	velocity.z = dir.z * speed
	if _step_left > 0.0:      # shuffling into place in front of a tree or rock
		_step_left -= delta
		var gap := Vector2(_step_to.x - global_position.x, _step_to.z - global_position.z)
		if gap.length() < 0.03 or dir.length() > 0.05:
			_step_left = 0.0
		else:
			var go := gap.normalized() * minf(2.6, gap.length() / delta)
			velocity.x = go.x
			velocity.z = go.y
		_model.rotation.y = lerp_angle(_model.rotation.y, _step_yaw, clampf(12.0 * delta, 0.0, 1.0))
		if _step_left <= 0.0:
			_model.rotation.y = _step_yaw
	if _dodge_time > 0.0:
		_dodge_time -= delta
		velocity.x = _dodge_dir.x * DODGE_SPEED
		velocity.z = _dodge_dir.z * DODGE_SPEED
	move_and_slide()
	if face_movement and dir.length() > 0.05:
		var target := atan2(-dir.x, -dir.z)
		_model.rotation.y = lerp_angle(_model.rotation.y, target, clampf((5.0 if riding != "" else TURN_SPEED) * delta, 0.0, 1.0))
	elif not face_movement:
		_model.rotation.y = camera_yaw
	if global_position.y < bottom:
		global_position = spawn_point
		velocity = Vector3.ZERO


## Steps to feet and turns to yaw. Gives up after a moment if something is in the way.
func step_to(feet: Vector3, yaw: float) -> void:
	_step_to = feet
	_step_yaw = yaw
	_step_left = 1.1


func is_stepping() -> bool:
	return _step_left > 0.0


## Turns the body to face a world position (used while gathering).
func face_point(p: Vector3) -> void:
	var d := p - global_position
	if Vector2(d.x, d.z).length() > 0.05:
		_model.rotation.y = atan2(-d.x, -d.z)


## In water too deep to stand in, bobbing at the top included.
func afloat() -> bool:
	return global_position.y < water_level - SWIM_DEPTH + 0.4 and not floating and not is_on_floor()


func is_swimming() -> bool:
	var y := global_position.y if is_inside_tree() else position.y
	return y < water_level - SWIM_DEPTH and not floating


## Shows or hides the body (hidden in first person).
func set_body_visible(v: bool) -> void:
	_model.visible = v



static func _flat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.9
	return m
