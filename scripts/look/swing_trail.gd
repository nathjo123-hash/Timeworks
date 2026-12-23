class_name SwingTrail
extends MeshInstance3D
## A pale streak that hangs in the air behind a swung weapon for a moment.

const LAST := 0.13

var body: Humanoid
var _marks: Array = []       # [near, far, age]
var _im := ImmediateMesh.new()


func _ready() -> void:
	top_level = true
	mesh = _im
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo = true
	m.disable_receive_shadows = true
	material_override = m


func _process(delta: float) -> void:
	for q in _marks:
		q[2] += delta
	while not _marks.is_empty() and _marks[0][2] > LAST:
		_marks.pop_front()
	if is_instance_valid(body) and body.is_visible_in_tree() and body.is_cutting():
		var b := body.blade()
		_marks.append([b[0], b[1], 0.0])
	_im.clear_surfaces()
	if _marks.size() < 2:
		return
	global_transform = Transform3D.IDENTITY
	_im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	# Smoothed between frames, so a fast swing is a curve and not a few straight slabs.
	for i in _marks.size() - 1:
		var a: Array = _marks[maxi(i - 1, 0)]
		var b: Array = _marks[i]
		var c: Array = _marks[i + 1]
		var d: Array = _marks[mini(i + 2, _marks.size() - 1)]
		for s in 5:
			var u := s / 4.0
			var fade := 1.0 - lerpf(b[2], c[2], u) / LAST
			_im.surface_set_color(Color(0.9, 0.95, 1.0, 0.0))
			_im.surface_add_vertex((b[0] as Vector3).cubic_interpolate(c[0], a[0], d[0], u))
			_im.surface_set_color(Color(0.9, 0.95, 1.0, 0.6 * fade * fade))
			_im.surface_add_vertex((b[1] as Vector3).cubic_interpolate(c[1], a[1], d[1], u))
	_im.surface_end()
