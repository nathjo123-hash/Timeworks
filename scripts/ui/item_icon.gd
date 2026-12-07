class_name ItemIcon
extends Control
## A control that shows one item's picture, filling its size (see ItemIcons).

var id := "":
	set(v):
		id = v
		queue_redraw()


func _draw() -> void:
	if id != "":
		ItemIcons.draw(self, id, Rect2(Vector2.ZERO, size))
