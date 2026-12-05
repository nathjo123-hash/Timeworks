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
var build: BuildMode
var tribe: VillageManager
var village_panel: VillagePanel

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
	build = BuildMode.new()
	build.player = player
	build.rig = rig
	build.chunks = chunks
	build.state = state
	build.structures = structures
	build.inventory = inventory
	add_child(build)
	tribe = VillageManager.new()
	tribe.state = state
	tribe.chunks = chunks
	tribe.day_night = day_night
	tribe.structures = structures
	add_child(tribe)
	tribe.load_data(data.get("village", {}))
	var saved_spawn = data.get("spawn")
	if saved_spawn is Array and saved_spawn.size() == 3:
		player.spawn_point = Vector3(float(saved_spawn[0]), float(saved_spawn[1]), float(saved_spawn[2]))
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
	hud.build_pressed.connect(_toggle_build)
	hud.build_bar_pressed.connect(_on_build_bar)
	build.message.connect(func(t: String) -> void: hud.toasts.show_text(t))
	gatherer.used.connect(_use_structure)
	tribe.message.connect(func(t: String) -> void: hud.toasts.show_text(t, Color(1.0, 0.9, 0.6)))
	village_panel = VillagePanel.new()
	village_panel.manager = tribe
	village_panel.skills = skills
	village_panel.inventory = inventory
	village_panel.visible = false
	hud.add_child(village_panel)
	village_panel.closed.connect(hud.close_panel)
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
			var id := int(k.substr(prefix.length()))
			ch.hidden[id] = true
			if state.depleted[k] >= WorldState.CLEARED:
				ch.cleared[id] = true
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
	if build.active:
		hud.set_action("Remove" if build.removing else "Place", true)
		return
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
	if build.active:
		build.confirm()
		return
	if gatherer.busy:
		gatherer.stop()
		return
	_target = gatherer.find_target(player.global_position)
	gatherer.start(_target)
	_refresh_target()


func _toggle_build() -> void:
	if build.active:
		build.stop()
		hud.set_building(false)
	else:
		gatherer.stop()
		build.start()
		hud.set_building(true)
		hud.toasts.show_text("Aim with the camera, then tap Place")
	_refresh_target()


func _on_build_bar(action: String) -> void:
	match action:
		"turn":
			build.rotate()
		"remove":
			build.toggle_remove()
		"done":
			_toggle_build()
			return
		_:
			build.choose(action)
	hud.build_bar.selected = build.piece
	hud.build_bar.removing = build.removing
	hud.build_bar.queue_redraw()
	_refresh_target()


func _use_structure(s: Dictionary) -> void:
	match s["type"]:
		"chest":
			var chest := Inventory.new()
			chest.from_data(s.get("items", []))
			chest.changed.connect(func() -> void: s["items"] = chest.to_data())
			hud.open_chest(inventory, chest)
		"bed":
			player.spawn_point = state.structure_position(s) + Vector3(0, 0.6, 0)
			if DayNight.daylight(day_night.time) < 0.3:
				day_night.time = 0.27
				vitals.food = maxf(0.0, vitals.food - 10.0)
				hud.toasts.show_text("You sleep until morning")
			else:
				hud.toasts.show_text("You can only sleep at night. You'll wake here if you faint")
		"totem":
			village_panel.refresh()
			hud.open_panel(village_panel)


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
	hud.toasts.show_text("You fainted from hunger and woke up at home", Color(1.0, 0.5, 0.5))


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
		"spawn": [player.spawn_point.x, player.spawn_point.y, player.spawn_point.z],
		"village": tribe.to_data(),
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
