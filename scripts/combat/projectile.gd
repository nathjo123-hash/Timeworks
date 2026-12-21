class_name Projectile
extends Node3D
## An arrow or bullet flying from the shooter to its target; just for show (the hit is already decided).
## Guns also flash at the muzzle. Add it to the scene, then call setup().

const ARROW_SPEED := 32.0
const BULLET_SPEED := 140.0

var _from: Vector3
var _to: Vector3
var _t := 0.0
var _time := 0.1


func setup(from: Vector3, to: Vector3, gun: bool) -> void:
	_from = from
	_to = to
	_time = maxf(0.03, from.distance_to(to) / (BULLET_SPEED if gun else ARROW_SPEED))
	var m := MeshInstance3D.new()
	var box := BoxMesh.new()
	if gun:
		box.size = Vector3(0.05, 0.05, 0.7)
		m.material_override = Structures._glow(Color(1.0, 0.85, 0.4), 3.0)
	else:
		box.size = Vector3(0.04, 0.04, 0.7)
		m.material_override = Player._flat(Color(0.55, 0.38, 0.2))
		var tip := MeshInstance3D.new()
		var tb := BoxMesh.new()
		tb.size = Vector3(0.06, 0.06, 0.12)
		tip.mesh = tb
		tip.material_override = Player._flat(Color(0.3, 0.32, 0.36))
		tip.position.z = -0.38
		add_child(tip)
	m.mesh = box
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	global_position = from
	var d := to - from
	if d.length() > 0.01:
		look_at(to, Vector3.UP if absf(d.normalized().y) < 0.99 else Vector3.RIGHT)
	if gun:
		var flash := OmniLight3D.new()
		flash.light_color = Color(1.0, 0.75, 0.35)
		flash.light_energy = 3.0
		flash.omni_range = 5.0
		get_parent().add_child(flash)
		flash.global_position = from
		get_tree().create_timer(0.07).timeout.connect(flash.queue_free)


func _process(delta: float) -> void:
	_t += delta
	var k := minf(_t / _time, 1.0)
	global_position = _from.lerp(_to, k)
	if k >= 1.0:
		queue_free()
