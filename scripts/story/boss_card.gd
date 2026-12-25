class_name BossCard
extends Control
## A great enemy makes its entrance: the camera swings round it for a moment while its name comes up.

const LONG := 3.2

var main: Node3D
var boss: Node3D
var title := ""
var sub := ""
var colour := Color(1.0, 0.8, 0.4)
var _t := 0.0
var _cam: Camera3D
var _way := 0.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	size = get_viewport().get_visible_rect().size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cam = Camera3D.new()
	_cam.fov = 52.0
	_cam.far = 600.0
	main.add_child(_cam)
	var d: Vector3 = main.player.global_position - boss.position
	_way = atan2(d.x, d.z)
	_place()
	_cam.make_current()
	main.hud._root.visible = false


func _place() -> void:
	var big := float(boss.info["size"])
	var u := smoothstep(0.0, 1.0, _t / LONG)
	var a := _way + lerpf(-0.75, 0.35, u)
	var far := (4.6 - u * 1.1) * maxf(big, 1.4)
	var p := boss.position + Vector3(sin(a) * far, lerpf(0.7, 1.9, u) * big, cos(a) * far)
	p.y = maxf(p.y, main.chunks.ground_height(p.x, p.z) + 0.5)
	_cam.global_position = p
	_cam.look_at(boss.position + Vector3(0, 1.25 * big, 0))


func _process(delta: float) -> void:
	_t += delta
	if _t >= LONG or not is_instance_valid(boss) or not boss.alive():
		finish()
		return
	_place()
	queue_redraw()


func finish() -> void:
	if _cam == null:
		return
	_cam.queue_free()
	_cam = null
	main.rig.camera.make_current()
	main.hud._root.visible = true
	queue_free()


func _draw() -> void:
	var font := ThemeDB.fallback_font
	var inn := smoothstep(0.15, 0.7, _t) * (1.0 - smoothstep(LONG - 0.5, LONG, _t))
	var y := size.y * 0.74
	draw_rect(Rect2(0, y - 92, size.x, 178), Color(0.03, 0.02, 0.03, 0.72 * inn))
	for k in [-92.0, 82.0]:
		draw_rect(Rect2(size.x * 0.5 * (1.0 - inn), y + k, size.x * inn, 4), Color(colour, inn))
	draw_string_outline(font, Vector2(0, y), title.to_upper(), HORIZONTAL_ALIGNMENT_CENTER, size.x, 84, 14, Color(0, 0, 0, inn))
	draw_string(font, Vector2(0, y), title.to_upper(), HORIZONTAL_ALIGNMENT_CENTER, size.x, 84, Color(colour.lightened(0.35), inn))
	draw_string(font, Vector2(0, y + 54), sub, HORIZONTAL_ALIGNMENT_CENTER, size.x, 34, Color(1, 0.95, 0.88, inn))
