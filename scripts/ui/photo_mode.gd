class_name PhotoMode
extends CanvasLayer
## Everything off the screen but the view. Drag to look round, two fingers or the buttons to come nearer, and take a
## picture, which goes in your phone's Pictures.

signal closed

var main: Node3D
var _bar: HBoxContainer
var _note: Label
var _was := {}
var _far := 5.0
var _fingers := {}
var _busy := false


func _ready() -> void:
	layer = 6
	process_mode = Node.PROCESS_MODE_ALWAYS
	var screen := get_viewport().get_visible_rect().size
	_bar = HBoxContainer.new()
	_bar.add_theme_constant_override("separation", 14)
	_bar.theme = UiKit.theme()
	add_child(_bar)
	for q in [["Closer", _zoom.bind(-1.2)], ["Further", _zoom.bind(1.2)], ["Pose", _pose], ["Take a picture", _take], ["Done", _close]]:
		var b := UiKit.button(q[0], Vector2(230 if q[0] == "Take a picture" else 150, 84))
		b.pressed.connect(q[1])
		_bar.add_child(b)
	_bar.reset_size()
	_bar.position = Vector2((screen.x - _bar.get_combined_minimum_size().x) * 0.5, screen.y - 120)
	_note = Label.new()
	_note.add_theme_font_size_override("font_size", 28)
	_note.add_theme_constant_override("outline_size", 8)
	_note.add_theme_color_override("font_outline_color", Color.BLACK)
	_note.position = Vector2(0, 40)
	_note.size = Vector2(screen.x, 40)
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_note.text = "Drag to look round"
	add_child(_note)
	_was = {"mode": main.rig.mode, "pitch": main.rig.pitch}
	main.hud.blocked = true
	main.hud.visible = false
	main.rig.set_mode(CameraRig.Mode.THIRD)
	_names(false)
	_zoom(0.0)


func _names(on: bool) -> void:
	for n in get_tree().get_nodes_in_group("names"):
		n.transparency = 0.0 if on else 1.0


func _zoom(by: float) -> void:
	_far = clampf(_far + by, 1.8, 14.0)
	main.rig._arm.spring_length = _far


var _poses := ["wave", "cheer", "yawn", "use"]

func _pose() -> void:
	main.player.gesture(_poses[0])
	_poses.push_back(_poses.pop_front())


func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed and not _bar.get_global_rect().has_point(e.position):
			_fingers[e.index] = e.position
		else:
			_fingers.erase(e.index)
	elif e is InputEventScreenDrag and _fingers.has(e.index):
		if _fingers.size() >= 2:
			var other: Vector2 = _fingers[_fingers.keys().filter(func(k) -> bool: return k != e.index)[0]]
			_zoom(((_fingers[e.index] as Vector2).distance_to(other) - e.position.distance_to(other)) * 0.012)
		else:
			main.rig.look(e.relative)
		_fingers[e.index] = e.position


static func folder() -> String:
	if OS.get_name() == "Android":
		var d := OS.get_system_dir(OS.SYSTEM_DIR_PICTURES)
		if d != "":
			return d.path_join("Timeworks")
	return "user://pictures"


static func file_name() -> String:
	return "Timeworks_%s.png" % Time.get_datetime_string_from_system().replace(":", "").replace("-", "").replace("T", "_")


func _take() -> void:
	if _busy:
		return
	_busy = true
	_bar.visible = false
	_note.visible = false
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var where := save(img)
	_bar.visible = true
	_note.visible = true
	_note.text = "Saved to Pictures, in Timeworks" if where.contains("Pictures") else ("Saved in the game's own folder" if where != "" else "That couldn't be saved")
	main.audio.play("click", 1.0, 0.0)
	var white := ColorRect.new()
	white.size = get_viewport().get_visible_rect().size
	white.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(white)
	var tw := create_tween()
	tw.tween_property(white, "modulate:a", 0.0, 0.5)
	tw.tween_callback(white.queue_free)
	_busy = false


## Saves a picture, in the phone's Pictures if it's allowed, or the game's folder. Returns where, or "".
static func save(img: Image) -> String:
	if img == null or img.is_empty():
		return ""
	for d in [folder(), "user://pictures"]:
		DirAccess.make_dir_recursive_absolute(d)
		var path: String = d.path_join(file_name())
		if img.save_png(path) == OK:
			return path
	return ""


func _close() -> void:
	_names(true)
	main.hud.visible = true
	main.hud.blocked = false
	main.rig.set_mode(_was["mode"])
	main.rig.pitch = _was["pitch"]
	closed.emit()
	queue_free()
