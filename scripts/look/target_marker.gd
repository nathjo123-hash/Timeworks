class_name TargetMarker
extends Node3D
## A soft ring on the ground around whatever the action button will use, with its name above it, and
## what you're missing if you can't use it yet.

const OK := Color(1.0, 0.86, 0.45)
const NO := Color(1.0, 0.5, 0.35)

var _ring: MeshInstance3D
var _mat: StandardMaterial3D
var _label: Label3D


func _ready() -> void:
	visible = false
	var t := TorusMesh.new()
	t.inner_radius = 0.93
	t.outer_radius = 1.0
	t.rings = 40
	t.ring_segments = 4
	_mat = StandardMaterial3D.new()
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ring = MeshInstance3D.new()
	_ring.mesh = t
	_ring.material_override = _mat
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ring)
	_label = Label3D.new()
	_label.add_to_group("names")
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.no_depth_test = true
	_label.fixed_size = true
	_label.pixel_size = 0.0011
	_label.font_size = 34
	_label.outline_size = 10
	add_child(_label)


func point_at(pos: Vector3, radius: float, title: String, problem := "") -> void:
	visible = true
	position = pos + Vector3(0, 0.12, 0)
	_ring.scale = Vector3(radius, 1.0, radius)
	var c := OK if problem == "" else NO
	_mat.albedo_color = Color(c.r, c.g, c.b, 0.75)
	_label.modulate = c
	_label.text = title if problem == "" else "%s\n%s" % [title, problem]
	_label.position.y = 1.0 + radius * 0.5


func hide_it() -> void:
	visible = false


func _process(_d: float) -> void:
	if visible:
		_mat.albedo_color.a = 0.6 + 0.25 * sin(Time.get_ticks_msec() * 0.005)
