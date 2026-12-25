class_name Opening
extends CanvasLayer
## The very start of a new world: the time machine comes down out of the sky, trailing smoke, with something
## holding on to it. Tap to skip. It has its own camera, and hands back when it's done.

signal finished

const FALL := 8.6           # when it hits the ground
const LONG := 11.6

var main: Node3D
var at := Vector3.ZERO      # the wreck
var _t := 0.0
var _cam: Camera3D
var _craft: Node3D
var _smoke: CPUParticles3D
var _flash: ColorRect
var _words: Label
var _said := -1
var _hit := false
var _ended := false
var _from := Vector3.ZERO
var _look := Vector3.ZERO
var _was := 0.0
var _seat := Vector3.ZERO


func _ready() -> void:
	layer = 5
	var screen := get_viewport().get_visible_rect().size
	for y in [0.0, screen.y * 0.88]:
		var bar := ColorRect.new()
		bar.color = Color.BLACK
		bar.position = Vector2(0, y)
		bar.size = Vector2(screen.x, screen.y * 0.12)
		add_child(bar)
	_words = Label.new()
	_words.add_theme_font_size_override("font_size", 34)
	_words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_words.position = Vector2(0, screen.y * 0.905)
	_words.size = Vector2(screen.x, 50)
	add_child(_words)
	var skip := Label.new()
	skip.text = "Tap to skip"
	skip.add_theme_font_size_override("font_size", 24)
	skip.modulate.a = 0.55
	skip.position = Vector2(screen.x - 220, screen.y * 0.035)
	add_child(skip)
	_flash = ColorRect.new()
	_flash.size = screen
	_flash.color = Color(1, 1, 1, 0)
	add_child(_flash)
	_was = main.day_night.time
	main.day_night.time = 0.735      # low sun, long shadows
	main.day_night.apply()
	_craft = craft()
	main.add_child(_craft)
	_smoke = Effects.make("smoke")
	_smoke.scale = Vector3.ONE * 2.2
	_smoke.local_coords = false
	_smoke.emitting = true
	_craft.add_child(_smoke)
	_cam = Camera3D.new()
	_cam.fov = 62.0
	_cam.far = 900.0
	main.add_child(_cam)
	_cam.make_current()
	main.player.visible = false
	main.structures.visible = false
	var way := _clear_way()
	_seat = at + Vector3(sin(way), 0, cos(way)) * 12.0
	_seat.y = maxf(at.y, main.chunks.ground_height(_seat.x, _seat.z)) + 1.9
	_from = at - Vector3(sin(way + 0.35), 0, cos(way + 0.35)) * 230.0 + Vector3(0, 115.0, 0)
	_step(0.0)


## The machine whole, as nobody ever sees it again: a brass ball in three rings, with a blue core.
static func craft() -> Node3D:
	var root := Node3D.new()
	var n := Node3D.new()
	root.add_child(n)
	Parts.loft(n, [[-1.5, 0.3, 0.3], [-1.2, 1.0, 1.0], [-0.3, 1.5, 1.5], [0.5, 1.42, 1.42], [1.2, 0.85, 0.85], [1.55, 0.2, 0.2]], Color(0.62, 0.66, 0.72), false, 18, MeshKit.METAL)
	for q in [[Vector3.ZERO, 2.1], [Vector3(PI * 0.5, 0, 0), 2.25], [Vector3(PI * 0.5, 0, PI * 0.5), 2.4]]:
		var r := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = q[1] - 0.12
		tm.outer_radius = q[1]
		tm.rings = 24
		tm.ring_segments = 8
		r.mesh = tm
		r.rotation = q[0]
		r.material_override = Humanoid._material(Color(0.85, 0.62, 0.28), false)
		n.add_child(r)
	for k in 6:
		var a := k * TAU / 6.0
		Parts.box(n, Vector3(0.5, 0.5, 0.1), Vector3(sin(a) * 1.46, 0.2, cos(a) * 1.46), Color(0.4, 0.85, 1.0), true).rotation.y = a
	MeshKit.bake(n, 0.25, 0.04, false)
	return root


## The way from the wreck with the fewest trees in it: somewhere to watch from.
func _clear_way() -> float:
	var tall := []
	var c := ChunkManager.chunk_coord(at)
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			for p in main.gen.props_for_chunk(c.x + dx, c.y + dz, ChunkManager.CHUNK_SIZE):
				if Harvest.rule(p["type"]).get("skill", "") == "woodcutting":
					tall.append(Vector2(p["pos"].x - at.x, p["pos"].z - at.z))
	var best := 0.0
	var fewest := INF
	for k in 24:
		var a := k * TAU / 24.0
		var d := Vector2(sin(a), cos(a))
		var bad := 0.0
		for t: Vector2 in tall:
			var along := t.dot(d)
			var off := absf(t.cross(d))
			if along > 1.0 and along < 20.0 and off < 5.5:
				bad += 5.5 - off      # between here and there, or right over the camera
			elif along < 0.0 and along > -30.0 and off < 6.0:
				bad += 0.4            # behind it, in the way of the sky
		if main.chunks.ground_height(at.x + d.x * 12.0, at.z + d.y * 12.0) < WorldGen.SEA_LEVEL + 0.2:
			bad += 8.0
		if bad < fewest:
			fewest = bad
			best = a
	return best


func _unhandled_input(e: InputEvent) -> void:
	_tap(e)


func _input(e: InputEvent) -> void:
	_tap(e)


func _tap(e: InputEvent) -> void:
	if (e is InputEventScreenTouch or e is InputEventMouseButton) and e.pressed and _t > 0.4:
		get_viewport().set_input_as_handled()
		end()


func _process(delta: float) -> void:
	_t += delta
	_step(delta)


func _step(delta: float) -> void:
	if _ended:
		return
	var u := clampf(_t / FALL, 0.0, 1.0)
	var pos := _from.lerp(at + Vector3(0, 0.6, 0), u) + Vector3(0, 26.0 * sin(u * PI), 0)
	if not _hit:
		var wobble := 0.0 if u < 0.32 else (u - 0.32) * 3.0
		_craft.position = pos + Vector3(sin(_t * 17.0), cos(_t * 21.0), sin(_t * 13.0)) * 0.35 * wobble
		_craft.rotation = Vector3(_t * 0.4 + wobble * _t * 0.5, _t * 1.3, wobble * _t * 0.6)
	_smoke.emitting = u > 0.3 and _t < FALL + 1.5
	if _t < 4.4:     # beside it, high up
		_cam.global_position = _craft.position + (Vector3(7.5 - _t * 0.6, 1.6, 6.5) if _t < 2.6 else Vector3(-4.5, 2.4, 8.5))
		_look = _craft.position
	elif _t < FALL:  # from the ground, watching it come
		_cam.global_position = _seat
		_look = _craft.position
	else:
		_cam.global_position = _seat + (at - _seat) * 0.03 * (_t - FALL)
		_look = _look.lerp(at + Vector3(0, 1.0, 0), clampf(delta * 5.0, 0.0, 1.0))
	if _cam.global_position.distance_to(_look) > 0.5:
		_cam.look_at(_look)
	var shake := maxf(0.0, 1.0 - (_t - FALL) * 0.9) if _hit else (0.25 if u > 0.32 else 0.0)
	_cam.h_offset = sin(_t * 47.0) * 0.12 * shake
	_cam.v_offset = cos(_t * 53.0) * 0.12 * shake
	for i in StoryText.OPENING.size():
		if i > _said and _t >= StoryText.OPENING[i][0]:
			_said = i
			_words.text = StoryText.OPENING[i][1]
			if i == 1:   # something has hold of it
				_flash.color = Color(0.6, 0.35, 1.0, 0.7)
				create_tween().tween_property(_flash, "color:a", 0.0, 0.7)
				main.audio.play("zap", 0.9, 0.0)
	if not _hit and _t >= FALL:
		_hit = true
		_craft.visible = false
		main.structures.visible = true
		_words.text = ""
		_flash.color = Color(1, 0.95, 0.85, 1.0)
		create_tween().tween_property(_flash, "color:a", 0.0, 1.1)
		main.audio.play("rumble", 1.0, 0.0)
		main.audio.play("thud", 1.0, 0.0)
		Settings.buzz(200)
		for k in 5:
			PixelFx.play(main, "land", at + Vector3(cos(k * 1.3) * 2.0, 0.2, sin(k * 1.3) * 2.0), 5.0, k * 0.08)
			PixelFx.play(main, "poof", at + Vector3(cos(k * 1.9) * 1.6, 0.8, sin(k * 1.9) * 1.6), 4.0, 0.1 + k * 0.12)
	if _t >= LONG:
		end()


func end() -> void:
	if _ended:
		return
	_ended = true
	main.day_night.time = _was
	main.day_night.apply()
	main.player.visible = true
	main.structures.visible = true
	_craft.queue_free()
	_cam.queue_free()
	main.rig.camera.make_current()
	main.hud.fade()
	main.player.wake()
	finished.emit()
	queue_free()
