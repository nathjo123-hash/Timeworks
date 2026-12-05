extends Node3D
## The game world: endless terrain, player, camera, day and night, touch controls, saving.

const HUD_SCENE := preload("res://scenes/hud.tscn")
const AUTOSAVE_SECONDS := 120.0

var save_path := SaveGame.PATH
var gen: WorldGen
var chunks: ChunkManager
var player: Player
var rig: CameraRig
var hud: Hud
var day_night: DayNight

var _autosave := 0.0


func _ready() -> void:
	var data := SaveGame.load(save_path)
	var world_seed: int = int(data.get("seed", 0))
	if world_seed == 0:
		world_seed = randi_range(1, 2_000_000_000)
	gen = WorldGen.new(world_seed)
	_add_environment()
	day_night.time = float(data.get("time", 0.3))
	chunks = ChunkManager.new()
	chunks.gen = gen
	chunks.view_radius = Settings.view_radius()
	add_child(chunks)
	player = Player.new()
	player.spawn_point = Vector3(0, gen.height(0, 0) + 1.0, 0)
	player.position = _saved_position(data)
	add_child(player)
	chunks.focus = player
	chunks.update_now()
	rig = CameraRig.new()
	rig.target = player
	add_child(rig)
	hud = HUD_SCENE.instantiate()
	add_child(hud)
	hud.jump_pressed.connect(player.jump)
	hud.camera_pressed.connect(rig.cycle_mode)
	hud.looked.connect(rig.look)
	hud.menu.view_changed.connect(_on_view_changed)
	hud.menu.save_requested.connect(func() -> void:
		save_game()
		hud.menu.set_status("Saved"))
	hud.menu.new_world_requested.connect(_new_world)
	save_game()


func _saved_position(data: Dictionary) -> Vector3:
	var p = data.get("player")
	if p is Array and p.size() == 3:
		return Vector3(float(p[0]), float(p[1]) + 0.5, float(p[2]))
	return player.spawn_point


func _physics_process(delta: float) -> void:
	var v := hud.stick.output
	if v == Vector2.ZERO:
		v = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	player.move_input = v
	player.frozen = not chunks.is_loaded(ChunkManager.chunk_coord(player.global_position))
	_autosave += delta
	if _autosave >= AUTOSAVE_SECONDS:
		save_game()


func save_game() -> void:
	_autosave = 0.0
	var p := player.global_position
	SaveGame.save(save_path, {
		"version": SaveGame.VERSION,
		"seed": gen.world_seed,
		"player": [p.x, p.y, p.z],
		"time": day_night.time,
	})


func _on_view_changed(q: String) -> void:
	Settings.set_view_quality(q)
	chunks.view_radius = Settings.view_radius()


func _new_world() -> void:
	SaveGame.delete(save_path)
	get_tree().reload_current_scene()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		if player and gen:
			save_game()


func _add_environment() -> void:
	var sky_mat := ProceduralSkyMaterial.new()
	var sky := Sky.new()
	sky.sky_material = sky_mat
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.fog_enabled = true
	env.fog_density = 0.0025
	env.fog_sky_affect = 0.0
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 50.0
	add_child(sun)
	var moon := DirectionalLight3D.new()
	moon.light_color = Color(0.6, 0.7, 1.0)
	add_child(moon)
	day_night = DayNight.new()
	day_night.sun = sun
	day_night.moon = moon
	day_night.environment = env
	day_night.sky_material = sky_mat
	add_child(day_night)
	day_night.apply()
