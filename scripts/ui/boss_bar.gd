class_name BossBar
extends Control
## The name and health of the great enemy you are fighting, across the top of the screen.

var _boss: Boss
var _shown := 1.0      # the pale bar behind, which catches up slowly
var _font: Font


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	size = Vector2(620, 74)


func show_boss(b: Boss) -> void:
	if b != _boss:
		_boss = b
		_shown = 1.0
	visible = b != null


func _process(delta: float) -> void:
	if not visible or not is_instance_valid(_boss):
		visible = false
		return
	position = Vector2((get_viewport().get_visible_rect().size.x - size.x) * 0.5, 122)
	_shown = move_toward(_shown, _part(), delta * 0.25)
	queue_redraw()


func _part() -> float:
	return clampf(_boss.hp / float(_boss.info["hp"]), 0.0, 1.0)


func _draw() -> void:
	if not is_instance_valid(_boss):
		return
	var f := get_theme_default_font()
	var text: String = _boss.info["name"]
	draw_string_outline(f, Vector2(0, 28), text, HORIZONTAL_ALIGNMENT_CENTER, size.x, 30, 8, Color(0.05, 0.02, 0.02, 0.9))
	draw_string(f, Vector2(0, 28), text, HORIZONTAL_ALIGNMENT_CENTER, size.x, 30, Color(1.0, 0.88, 0.7))
	var r := Rect2(0, 42, size.x, 22)
	draw_rect(r.grow(4), Color(0.08, 0.04, 0.03, 0.9))
	draw_rect(r, Color(0.25, 0.1, 0.08))
	draw_rect(Rect2(r.position, Vector2(r.size.x * _shown, r.size.y)), Color(0.95, 0.75, 0.5))
	draw_rect(Rect2(r.position, Vector2(r.size.x * _part(), r.size.y)), Color(1.0, 0.45, 0.1) if _boss.is_angry() else Color(0.85, 0.16, 0.12))
	draw_rect(Rect2(r.position, Vector2(r.size.x * _part(), 6)), Color(1, 1, 1, 0.18))
	draw_rect(Rect2(r.position + Vector2(r.size.x * 0.34 - 1, 0), Vector2(2, r.size.y)), Color(0.05, 0.02, 0.02, 0.7))
