class_name SunRays
extends CanvasLayer
## Shafts of light fanning out from the sun when you look towards it, on High graphics. They are drawn over
## the picture in one cheap pass, and fade when something stands in front of the sun.

const LOOK_EVERY := 0.15

var day_night: DayNight
var _rect: ColorRect
var _mat: ShaderMaterial
var _clear := 0.0
var _seen := 0.0
var _wait := 0.0


func _ready() -> void:
	layer = -1
	_rect = ColorRect.new()
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = """shader_type canvas_item;
render_mode blend_add, unshaded;
uniform vec2 at = vec2(0.5, 0.2);
uniform float strength = 0.0;
uniform float aspect = 2.0;
uniform vec3 tint = vec3(1.0, 0.9, 0.7);
void fragment() {
	vec2 d = (UV - at) * vec2(aspect, 1.0);
	float a = atan(d.y, d.x);
	float r = length(d);
	float beams = 0.5 + 0.5 * sin(a * 9.0 + sin(a * 4.0 + TIME * 0.05) * 2.0 + TIME * 0.06);
	beams *= 0.55 + 0.45 * sin(a * 23.0 - TIME * 0.09);
	float fall = exp(-r * 2.1);
	COLOR = vec4(tint, clamp((beams * 0.55 + 0.35) * fall * strength, 0.0, 1.0));
}"""
	_mat = ShaderMaterial.new()
	_mat.shader = sh
	_rect.material = _mat
	add_child(_rect)


func _process(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	var on := cam != null and day_night != null and day_night.sun != null and day_night.sun.visible and Settings.quality_now == "high"
	if not on:
		_rect.visible = false
		return
	var way := day_night.sun.global_basis.z
	var facing := -cam.global_basis.z
	var ahead := facing.dot(way)
	_wait -= delta
	if ahead > 0.2 and _wait <= 0.0:
		_wait = LOOK_EVERY
		var q := PhysicsRayQueryParameters3D.create(cam.global_position, cam.global_position + way * 80.0)
		_seen = 1.0 if cam.get_world_3d().direct_space_state.intersect_ray(q).is_empty() else 0.12
	_clear = move_toward(_clear, _seen, delta * 3.0)
	var light := DayNight.daylight(day_night.time)
	var strength := smoothstep(0.35, 0.8, ahead) * _clear * light * (1.0 - day_night.cloud) * 0.32
	_rect.visible = strength > 0.01
	if _rect.visible:
		var size := get_viewport().get_visible_rect().size
		_mat.set_shader_parameter("at", cam.unproject_position(cam.global_position + way * 100.0) / size)
		_mat.set_shader_parameter("strength", strength)
		_mat.set_shader_parameter("aspect", size.x / size.y)
		_mat.set_shader_parameter("tint", Vector3(day_night.sun.light_color.r, day_night.sun.light_color.g, day_night.sun.light_color.b))
