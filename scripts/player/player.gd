class_name Player
extends CharacterBody3D
## The time traveller. Moves relative to the camera's yaw.

const SPEED := 6.0
const JUMP_VELOCITY := 5.0
const RESPAWN_Y := -50.0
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
## Walking speed multiplier from the path or road underfoot (set by main).
var ground_speed := 1.0
## How the time traveller looks (see Look).
var look: Dictionary = Look.DEFAULT.duplicate()

var _dodge_time := 0.0
var _dodge_cooldown := 0.0
var _dodge_dir := Vector3.ZERO

var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity", 9.8)
var _model: Humanoid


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
	_model = Humanoid.new(Look.to_style(look))
	add_child(_model)


## Changes how the time traveller looks (rebuilds the body, keeping which way it faces).
func set_look(l: Dictionary) -> void:
	look = Look.normalize(l)
	if _model == null:
		return
	var yaw := _model.rotation.y
	var vis := _model.visible
	var held_id := _model.held()
	remove_child(_model)
	_model.free()
	_model = Humanoid.new(Look.to_style(look))
	add_child(_model)
	_model.rotation.y = yaw
	_model.visible = vis
	_model.set_held(held_id)


## The direction the body faces, as an angle around the up axis.
func body_yaw() -> float:
	return _model.rotation.y


## Rolls in the stick direction (or backwards when standing still). No damage lands mid-roll.
func dodge() -> bool:
	if frozen or _dodge_cooldown > 0.0:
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


## Shows a tool or weapon in the right hand ("" for an empty hand).
func hold(id: String) -> void:
	_model.set_held(id)


func held() -> String:
	return _model.held()


func _process(delta: float) -> void:
	_model.blocking = blocking
	_model.working = working
	_model.roll = 1.0 - _dodge_time / DODGE_TIME if _dodge_time > 0.0 else 0.0
	var swimming := is_swimming()
	_model.animate(delta, Vector2(velocity.x, velocity.z).length(), not frozen and not swimming and not is_on_floor(), swimming)


func jump() -> void:
	if is_on_floor():
		velocity.y = JUMP_VELOCITY


func _physics_process(delta: float) -> void:
	if frozen:
		velocity = Vector3.ZERO
		return
	var swimming := is_swimming()
	if swimming != _was_swimming:
		_was_swimming = swimming
		if swimming and is_inside_tree():
			PixelFx.play(get_parent(), "splash", Vector3(global_position.x, WorldGen.SEA_LEVEL, global_position.z), 1.6)
	if swimming:
		velocity.y = move_toward(velocity.y, 1.5, 12.0 * delta)
	elif not is_on_floor():
		velocity.y -= _gravity * delta
	_dodge_cooldown = maxf(0.0, _dodge_cooldown - delta)
	var dir := move_direction(move_input, camera_yaw)
	var speed := SPEED * ground_speed * (SWIM_SPEED if swimming else 1.0) * (BLOCK_SPEED if blocking else 1.0)
	velocity.x = dir.x * speed
	velocity.z = dir.z * speed
	if _dodge_time > 0.0:
		_dodge_time -= delta
		velocity.x = _dodge_dir.x * DODGE_SPEED
		velocity.z = _dodge_dir.z * DODGE_SPEED
	move_and_slide()
	if face_movement and dir.length() > 0.05:
		var target := atan2(-dir.x, -dir.z)
		_model.rotation.y = lerp_angle(_model.rotation.y, target, clampf(TURN_SPEED * delta, 0.0, 1.0))
	elif not face_movement:
		_model.rotation.y = camera_yaw
	if should_respawn(global_position.y):
		global_position = spawn_point
		velocity = Vector3.ZERO


## Turns the body to face a world position (used while gathering).
func face_point(p: Vector3) -> void:
	var d := p - global_position
	if Vector2(d.x, d.z).length() > 0.05:
		_model.rotation.y = atan2(-d.x, -d.z)


func is_swimming() -> bool:
	var y := global_position.y if is_inside_tree() else position.y
	return y < water_level - SWIM_DEPTH


## Shows or hides the body (hidden in first person).
func set_body_visible(v: bool) -> void:
	_model.visible = v



static func _flat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.9
	return m
