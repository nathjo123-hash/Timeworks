extends Node3D
## The game world: endless terrain, player, camera, day and night, gathering, survival, saving.

const HUD_SCENE := preload("res://scenes/hud.tscn")
const AUTOSAVE_SECONDS := 120.0
const TARGET_REFRESH := 0.2
const PLACE_DISTANCE := 2.2

var save_path := SaveGame.PATH
var gen: WorldGen
var chunks: ChunkManager
var player: Player
var rig: CameraRig
var hud: Hud
var day_night: DayNight
var inventory := Inventory.new()
var skills := Skills.new()
var vitals := Vitals.new()
var state := WorldState.new()
var structures: Structures
var gatherer: Gatherer

var _autosave := 0.0
var _target_timer := 0.0
var _target := {}


func _ready() -> void:
	var data := SaveGame.load(save_path)
	var world_seed: int = int(data.get("seed", 0))
	if world_seed == 0:
		world_seed = randi_range(1, 2_000_000_000)
	gen = WorldGen.new(world_seed)
	inventory.from_data(data.get("inventory", []))
	skills.from_data(data.get("skills", {}))
	vitals.from_data(data.get("vitals", {}))
	state.from_data(data.get("world", {}))
	_add_environment()
	day_night.time = float(data.get("time", 0.3))
	chunks = ChunkManager.new()
	chunks.gen = gen
	chunks.view_radius = Settings.view_radius()
	chunks.on_chunk_built = _hide_depleted
	add_child(chunks)
	structures = Structures.new()
	structures.state = state
	add_child(structures)
	structures.rebuild()
	player = Player.new()
	player.spawn_point = Vector3(0, gen.height(0, 0) + 1.0, 0)
	player.position = _saved_position(data)
	add_child(player)
	chunks.focus = player
	chunks.update_now()
	rig = CameraRig.new()
	rig.target = player
	add_child(rig)
	gatherer = Gatherer.new()
	gatherer.player = player
	gatherer.chunks = chunks
	gatherer.state = state
	gatherer.inventory = inventory
	gatherer.skills = skills
	gatherer.structures = structures
	add_child(gatherer)
	hud = HUD_SCENE.instantiate()
	hud.inventory = inventory
	hud.skills = skills
	hud.vitals = vitals
	hud.near_campfire = near_campfire
	add_child(hud)
	hud.jump_pressed.connect(player.jump)
	hud.camera_pressed.connect(rig.cycle_mode)
	hud.looked.connect(rig.look)
	hud.action_pressed.connect(_on_action)
	hud.hotbar_pressed.connect(use_slot)
	hud.bag.use_slot.connect(use_slot)
	hud.bag.craft.connect(craft)
	hud.menu.view_changed.connect(_on_view_changed)
	hud.menu.save_requested.connect(func() -> void:
		save_game()
		hud.menu.set_status("Saved"))
	hud.menu.new_world_requested.connect(_new_world)
	gatherer.message.connect(func(t: String) -> void: hud.toasts.show_text(t))
	gatherer.xp_gained.connect(func(s: String, x: int) -> void:
		hud.toasts.show_text("+%d %s XP" % [x, s.capitalize()], Color(0.6, 0.9, 1.0)))
	skills.leveled.connect(func(s: String, l: int) -> void:
		hud.toasts.show_text("%s level %d!" % [s.capitalize(), l], Color(1.0, 0.85, 0.3)))
	if data.is_empty():
		hud.toasts.show_text("Pick up sticks, flint and fibre to craft your first tools")
	save_game()


func _saved_position(data: Dictionary) -> Vector3:
	var p = data.get("player")
	if p is Array and p.size() == 3:
		return Vector3(float(p[0]), float(p[1]) + 0.5, float(p[2]))
	return player.spawn_point


func _hide_depleted(ch: Chunk) -> void:
	var prefix := "%d:%d:" % [ch.coord.x, ch.coord.y]
	var any := false
	for k in state.depleted:
		if k.begins_with(prefix):
			ch.hidden[int(k.substr(prefix.length()))] = true
			any = true
	if any:
		ch.rebuild_props()


func _process(delta: float) -> void:
	for k in state.tick(delta):
		var parts := WorldState.parse_key(k)
		var ch: Chunk = chunks.get_chunk(parts[0])
		if ch:
			ch.set_hidden(parts[1], false)
	_target_timer += delta
	if _target_timer >= TARGET_REFRESH:
		_target_timer = 0.0
		_refresh_target()


func _refresh_target() -> void:
	if gatherer.busy:
		hud.set_action("Stop", true)
		return
	_target = gatherer.find_target(player.global_position)
	if _target.is_empty():
		hud.set_action("Use", false)
	else:
		hud.set_action(_target["label"], _target["label"] != "Growing")


func _physics_process(delta: float) -> void:
	var v := Vector2.ZERO if hud.blocked else hud.stick.output
	if v == Vector2.ZERO and not hud.blocked:
		v = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	player.move_input = v
	player.frozen = not chunks.is_loaded(ChunkManager.chunk_coord(player.global_position))
	if vitals.tick(delta):
		_faint()
	_autosave += delta
	if _autosave >= AUTOSAVE_SECONDS:
		save_game()


func _on_action() -> void:
	if gatherer.busy:
		gatherer.stop()
		return
	_target = gatherer.find_target(player.global_position)
	gatherer.start(_target)
	_refresh_target()


func near_campfire() -> bool:
	for s in state.structures:
		if s["type"] == "campfire" and Gatherer._flat_dist(state.structure_position(s), player.global_position) < 3.0:
			return true
	return false


## Uses the item in a bag slot: eat food, or place a campfire or farm plot.
func use_slot(slot: int) -> void:
	var s = inventory.slots[slot]
	if s == null:
		return
	var item := ItemDB.get_item(s["id"])
	if item.has("food"):
		if vitals.food >= Vitals.MAX - 1.0 and vitals.health >= Vitals.MAX - 1.0:
			hud.toasts.show_text("You're not hungry")
			return
		vitals.eat(item["food"], item.get("heal", 0))
		inventory.remove_at(slot, 1)
		hud.toasts.show_text("You eat the %s" % item["name"].to_lower())
	elif item.has("place"):
		_place(slot, item["place"])
	elif item.has("tool"):
		hud.toasts.show_text("Tools are used automatically")
	else:
		hud.toasts.show_text(item.get("name", ""))


func _place(slot: int, type: String) -> void:
	var facing: float = player.get_node("Model").rotation.y
	var fwd := Vector3(0, 0, -1).rotated(Vector3.UP, facing)
	var p := player.global_position + fwd * PLACE_DISTANCE
	if chunks.ground_height(p.x, p.z) < WorldGen.SEA_LEVEL + 0.1:
		hud.toasts.show_text("Can't build in water")
		return
	for other in state.structures:
		if Gatherer._flat_dist(state.structure_position(other), p) < 2.2:
			hud.toasts.show_text("Too close to something else")
			return
	p.y = chunks.ground_height(p.x, p.z)
	var st := state.add_structure(type, p, facing)
	structures.add(st)
	inventory.remove_at(slot, 1)
	hud.toasts.show_text("Placed %s" % ItemDB.item_name(type).to_lower())


func craft(recipe_id: String) -> void:
	var r := Recipes.find(recipe_id)
	if not Recipes.can_craft(r, inventory, near_campfire(), skills):
		hud.toasts.show_text("Missing something")
		return
	if Recipes.craft(r, inventory):
		hud.toasts.show_text("Made %s" % ItemDB.item_name(r["out"]).to_lower())
	else:
		hud.toasts.show_text("Your bag is full")


func _faint() -> void:
	gatherer.stop()
	player.global_position = player.spawn_point
	player.velocity = Vector3.ZERO
	vitals.reset()
	vitals.food = 40.0
	hud.toasts.show_text("You fainted from hunger and woke at the start", Color(1.0, 0.5, 0.5))


func save_game() -> void:
	_autosave = 0.0
	var p := player.global_position
	SaveGame.save(save_path, {
		"version": SaveGame.VERSION,
		"seed": gen.world_seed,
		"player": [p.x, p.y, p.z],
		"time": day_night.time,
		"inventory": inventory.to_data(),
		"skills": skills.to_data(),
		"vitals": vitals.to_data(),
		"world": state.to_data(),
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
