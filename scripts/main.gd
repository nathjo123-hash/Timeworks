extends Node3D
## Stage 0 test world: terrain, player, camera rig and touch controls.

const HUD_SCENE := preload("res://scenes/hud.tscn")

var terrain: TestTerrain
var player: Player
var rig: CameraRig
var hud: Hud


func _ready() -> void:
	_add_environment()
	terrain = TestTerrain.new()
	add_child(terrain)
	terrain.build()
	player = Player.new()
	player.spawn_point = Vector3(0, terrain.height_at(0, 0) + 2.0, 0)
	player.position = player.spawn_point
	add_child(player)
	rig = CameraRig.new()
	rig.target = player
	add_child(rig)
	hud = HUD_SCENE.instantiate()
	add_child(hud)
	hud.jump_pressed.connect(player.jump)
	hud.camera_pressed.connect(rig.cycle_mode)
	hud.looked.connect(rig.look)


func _physics_process(_delta: float) -> void:
	var v := hud.stick.output
	if v == Vector2.ZERO:
		v = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	player.move_input = v


func _add_environment() -> void:
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.35, 0.55, 0.85)
	sky_mat.sky_horizon_color = Color(0.75, 0.8, 0.85)
	sky_mat.ground_horizon_color = Color(0.6, 0.62, 0.6)
	var sky := Sky.new()
	sky.sky_material = sky_mat
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color(0.75, 0.8, 0.85)
	env.fog_density = 0.004
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -30, 0)
	sun.light_energy = 1.1
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 60.0
	add_child(sun)
