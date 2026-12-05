class_name Player
extends CharacterBody3D
## The time traveller. Moves relative to the camera's yaw.

const SPEED := 6.0
const JUMP_VELOCITY := 5.0
const RESPAWN_Y := -50.0
const TURN_SPEED := 12.0
const SWIM_DEPTH := 1.3       # body floats with the head out of the water
const SWIM_SPEED := 0.55      # fraction of walking speed in deep water

var move_input := Vector2.ZERO
var camera_yaw := 0.0
var spawn_point := Vector3.ZERO
var face_movement := true
## While true the player hangs still (used until the ground under them has loaded).
var frozen := false
var water_level := 0.0

var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity", 9.8)
var _model: Node3D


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
	_model = _build_model()
	add_child(_model)


func jump() -> void:
	if is_on_floor():
		velocity.y = JUMP_VELOCITY


func _physics_process(delta: float) -> void:
	if frozen:
		velocity = Vector3.ZERO
		return
	var swimming := is_swimming()
	if swimming:
		velocity.y = move_toward(velocity.y, 1.5, 12.0 * delta)
	elif not is_on_floor():
		velocity.y -= _gravity * delta
	var dir := move_direction(move_input, camera_yaw)
	var speed := SPEED * (SWIM_SPEED if swimming else 1.0)
	velocity.x = dir.x * speed
	velocity.z = dir.z * speed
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


func _build_model() -> Node3D:
	var root := Node3D.new()
	root.name = "Model"
	var body := MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.4
	capsule.height = 1.8
	capsule.radial_segments = 8
	capsule.rings = 2
	body.mesh = capsule
	body.position.y = 0.9
	body.material_override = _flat(Color(0.78, 0.52, 0.32))
	root.add_child(body)
	var pack := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.5, 0.6, 0.25)
	pack.mesh = box
	pack.position = Vector3(0, 1.1, 0.42)
	pack.material_override = _flat(Color(0.35, 0.6, 0.75))
	root.add_child(pack)
	return root


static func _flat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.9
	return m
