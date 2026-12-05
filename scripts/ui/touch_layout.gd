class_name TouchLayout
extends RefCounted
## Keeps on-screen controls inside the screen and saves where the player put them.

const SECTION := "layout"


static func clamp_rect(rect: Rect2, screen: Vector2) -> Rect2:
	var size := Vector2(minf(rect.size.x, screen.x), minf(rect.size.y, screen.y))
	var pos := Vector2(
		clampf(rect.position.x, 0.0, screen.x - size.x),
		clampf(rect.position.y, 0.0, screen.y - size.y))
	return Rect2(pos, size)


static func save_layout(path: String, rects: Dictionary) -> void:
	var cfg := ConfigFile.new()
	for name in rects:
		cfg.set_value(SECTION, name, rects[name])
	cfg.save(path)


static func load_layout(path: String) -> Dictionary:
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK or not cfg.has_section(SECTION):
		return {}
	var out := {}
	for name in cfg.get_section_keys(SECTION):
		var v = cfg.get_value(SECTION, name)
		if v is Rect2:
			out[name] = v
	return out
