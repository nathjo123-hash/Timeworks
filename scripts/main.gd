extends Node3D
## The game world: endless terrain, player, camera, day and night, gathering, survival, the tribe,
## research, the time machine and saving.

const HUD_SCENE := preload("res://scenes/hud.tscn")
const AUTOSAVE_SECONDS := 120.0
const TARGET_REFRESH := 0.2
const PLACE_DISTANCE := 2.2
const PROGRESS_EVERY := 0.5
const WRECK_RINGS := [12.0, 16.0, 20.0, 26.0, 32.0, 40.0, 50.0]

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
var conveyors: ConveyorView
var gatherer: Gatherer
var build: BuildMode
var tribe: VillageManager
var village_panel: VillagePanel
var research := Research.new()
var ads: AdMob            # null where there are no ads
var rush := 0.0           # seconds of double speed left for the workshops
var powers := Powers.new()
var _shell: MeshInstance3D       # the ward round you while it lasts
var guide := Guide.new()
var age := 1
var research_panel: ResearchPanel
var work_panel: WorkPanel
var factory_panel: FactoryPanel
var trade_panel: TradePanel
var exchange := Exchange.new()
var exchange_panel: ExchangePanel
var _trader_day := -1
var machine_panel: TimeMachinePanel
var creatures: CreatureManager
var marker: TargetMarker
var weather: Weather
var world_map := WorldMap.new()
var map_panel: MapPanel
var _step_key := ""       # the last thing the power core told you to do
var _hungry_told := false
var _step_wait := 0
var look_panel: LookPanel
var audio: AudioManager
var cave: Cave = null        # the cave you are in
var _lantern: OmniLight3D
var kills := 0
var been_home := false
var quests := Quests.new()
var kill_types := {}   # creature type -> how many you've killed (for hunting quests)
var rockets := 0
var adventure: Adventure     # bosses, pets and rides, raids, pens, islands and the Moon
var trodden: Trodden
var fishing: FishingGame
var counts := {}             # things done, for trophies: name -> how many
var trophies: Array = []     # ids of those won
var journal: JournalPanel
## Whether a new world opens with the crash. Off for tests, which have no screen.
var show_opening := DisplayServer.get_name() != "headless"
var rng := RandomNumberGenerator.new()

var _autosave := 0.0
var _target_timer := 0.0
var _target := {}
var _progress := 0.0
var _attack_cooldown := 0.0
## After a shot the bow or gun stays in your hand for a moment.
var _ranged_held := ""
var _ranged_until := 0
const RANGED_SHOW_MS := 1500


func _ready() -> void:
	get_tree().quit_on_go_back = false   # the back button closes screens instead (see _notification)
	Engine.max_fps = Settings.max_fps()
	var data := SaveGame.load(save_path)
	var world_seed: int = int(data.get("seed", 0))
	if world_seed == 0:
		world_seed = randi_range(1, 2_000_000_000)
	gen = WorldGen.new(world_seed, bool(data.get("rivers", data.is_empty() or int(data.get("seed", 0)) == 0)))
	inventory.from_data(data.get("inventory", []))
	inventory.gear_from_data(data.get("gear", {}))
	skills.from_data(data.get("skills", {}))
	vitals.from_data(data.get("vitals", {}))
	state.from_data(data.get("world", {}))
	research.from_data(data.get("research", {}))
	powers.from_data(data.get("powers", {}))
	rush = clampf(float(data.get("rush", 0.0)), 0.0, AdRewards.RUSH)
	exchange.from_data(data.get("exchange", {}))
	age = clampi(int(data.get("age", 1)), 1, Ages.AGES.size())
	guide.from_data(data.get("guide", []))
	kills = int(data.get("stats", {}).get("kills", 0))
	been_home = bool(data.get("stats", {}).get("home", false))
	rockets = int(data.get("stats", {}).get("rockets", 0))
	var kt = data.get("stats", {}).get("kill_types", {})
	if kt is Dictionary:
		for k in kt:
			kill_types[str(k)] = int(kt[k])
	quests.from_data(data.get("quests", {}))
	skills.perks = Perks.clean(data.get("perks"))
	var cn = data.get("stats", {}).get("counts", {})
	if cn is Dictionary:
		for k in cn:
			counts[str(k)] = int(cn[k])
	var tr = data.get("stats", {}).get("trophies", [])
	if tr is Array:
		trophies = tr.filter(func(id) -> bool: return not Trophies.find(str(id)).is_empty())
	_add_environment()
	day_night.time = float(data.get("time", 0.3))
	chunks = ChunkManager.new()
	chunks.gen = gen
	chunks.view_radius = Settings.view_radius()
	chunks.on_chunk_built = _hide_depleted
	chunks.land = state.land
	add_child(chunks)
	structures = Structures.new()
	structures.state = state
	structures.age = age
	structures.chunks = chunks
	add_child(structures)
	structures.rebuild()
	conveyors = ConveyorView.new()
	conveyors.state = state
	add_child(conveyors)
	player = Player.new()
	player.spawn_point = Vector3(0, gen.height(0, 0) + 1.0, 0)
	player.position = _saved_position(data)
	player.look = Look.normalize(data.get("look", {}))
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
	gatherer.research = research
	gatherer.reel = show_opening and Settings.choice("fishing") == "reel in"
	add_child(gatherer)
	weather = Weather.new()
	weather.gen = gen
	weather.chunks = chunks
	weather.player = player
	weather.state = state
	weather.day_night = day_night
	add_child(weather)
	var rays := SunRays.new()
	rays.day_night = day_night
	add_child(rays)
	marker = TargetMarker.new()
	add_child(marker)
	world_map.gen = gen
	if state.seen.is_empty():   # a new world, or a save from before the map: uncover home and every building
		for s in state.structures:
			state.explore(state.structure_position(s))
	state.explore(player.global_position)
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
	tribe.age = age
	tribe.clear_ground = _clear_ground
	add_child(tribe)
	tribe.load_data(data.get("village", {}))
	trodden = Trodden.new()
	trodden.state = state
	trodden.chunks = chunks
	trodden.player = player
	trodden.tribe = tribe
	trodden.from_data(data.get("paths", {}))
	add_child(trodden)
	_place_wreck()
	tribe.update_totem()
	creatures = CreatureManager.new()
	creatures.gen = gen
	creatures.chunks = chunks
	creatures.state = state
	creatures.player = player
	add_child(creatures)
	creatures.player_hit.connect(_on_player_hit)
	audio = AudioManager.new()
	audio.player = player
	audio.main = self
	audio.chunks = chunks
	audio.day_night = day_night
	add_child(audio)
	var saved_spawn = data.get("spawn")
	if saved_spawn is Array and saved_spawn.size() == 3:
		player.spawn_point = Vector3(float(saved_spawn[0]), float(saved_spawn[1]), float(saved_spawn[2]))
	_start_ads()
	hud = HUD_SCENE.instantiate()
	hud.inventory = inventory
	hud.skills = skills
	hud.vitals = vitals
	hud.research = research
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
	hud.attack_pressed.connect(attack)
	hud.power_pressed.connect(func() -> void: use_power(powers.picked))
	hud.bag.powers = powers
	hud.bag.power_ad.connect(func() -> void: _watch(func() -> void:
		powers.power = powers.full(skills.level("arcana"))))
	hud.bag.supply_ad.connect(_supply_ad)
	hud.bag.plan = func() -> Dictionary: return AdRewards.nearest_plan(state, player.global_position)
	hud.bag.rush = func() -> float: return rush
	hud.bag.power_picked.connect(func(id: String) -> void: powers.picked = id)
	hud.dodge_pressed.connect(func() -> void:
		if not hud.blocked and cave == null and (player.afloat() or player.is_swimming()):
			adventure.depths.press()
			return
		if not hud.blocked and player.dodge():
			gatherer.stop())
	build.message.connect(func(t: String) -> void: hud.toasts.show_text(t))
	gatherer.used.connect(_use_structure)
	gatherer.ghost_used.connect(_fill_ghost)
	gatherer.opened.connect(_use_way)
	tribe.ghost_changed.connect(structures.refresh_ghost)
	tribe.ghost_finished.connect(_finish_ghost)
	tribe.message.connect(func(t: String) -> void: hud.toasts.show_text(t, Color(1.0, 0.9, 0.6)))
	village_panel = VillagePanel.new()
	village_panel.manager = tribe
	village_panel.skills = skills
	village_panel.research = research
	village_panel.inventory = inventory
	village_panel.quests = quests
	village_panel.quest_ctx = quest_ctx
	village_panel.claim_quest.connect(_claim_quest)
	village_panel.double_quest.connect(func(id: int) -> void: _watch(func() -> void: _claim_quest(id, 2)))
	village_panel.skip_quest.connect(func(id: int) -> void:
		quests.skip(id, quest_ctx(), rng)
		village_panel.refresh())
	village_panel.visible = false
	hud.add_child(village_panel)
	village_panel.closed.connect(hud.close_panel)
	research_panel = ResearchPanel.new()
	research_panel.research = research
	research_panel.inventory = inventory
	research_panel.state = state
	research_panel.scholars = tribe.scholars
	research_panel.visible = false
	hud.add_child(research_panel)
	research_panel.closed.connect(hud.close_panel)
	research_panel.study.connect(_study)
	research_panel.hurry_ad.connect(_hurry_ad)
	research_panel.has_building = _has_structure
	work_panel = WorkPanel.new()
	work_panel.inventory = inventory
	work_panel.skills = skills
	work_panel.visible = false
	hud.add_child(work_panel)
	work_panel.closed.connect(hud.close_panel)
	work_panel.start.connect(_start_machine)
	work_panel.collect.connect(_collect_machine)
	work_panel.rush_ad.connect(_supply_ad.bind("rush"))
	work_panel.rush = func() -> float: return rush
	factory_panel = FactoryPanel.new()
	factory_panel.inventory = inventory
	factory_panel.visible = false
	hud.add_child(factory_panel)
	factory_panel.closed.connect(hud.close_panel)
	factory_panel.pick.connect(_pick_factory_recipe)
	factory_panel.take.connect(_take_factory)
	trade_panel = TradePanel.new()
	trade_panel.inventory = inventory
	trade_panel.visible = false
	hud.add_child(trade_panel)
	trade_panel.closed.connect(hud.close_panel)
	trade_panel.trade.connect(_trade)
	exchange_panel = ExchangePanel.new()
	exchange_panel.market = exchange
	exchange_panel.inventory = inventory
	exchange_panel.visible = false
	hud.add_child(exchange_panel)
	exchange_panel.closed.connect(hud.close_panel)
	exchange_panel.traded.connect(func(text: String, good: bool) -> void:
		audio.play("coin" if good else "click", 0.9)
		hud.toasts.show_text(text, Color(0.7, 1.0, 0.7) if good else Color.WHITE))
	exchange.offer_done.connect(func(o: Dictionary) -> void:
		audio.play("coin", 0.7)
		hud.toasts.show_text("Your offer is done: %s %d %s. Collect it at the Grand Exchange" % ["bought" if o["buy"] else "sold", o["count"], ItemDB.item_name(o["id"]).to_lower()], Color(1.0, 0.85, 0.4)))
	machine_panel = TimeMachinePanel.new()
	machine_panel.research = research
	machine_panel.inventory = inventory
	machine_panel.state = state
	machine_panel.villagers = func() -> int: return tribe.village.villagers.size()
	machine_panel.visible = false
	hud.add_child(machine_panel)
	machine_panel.closed.connect(hud.close_panel)
	machine_panel.give_step.connect(_give_step)
	machine_panel.age_up.connect(_age_up)
	machine_panel.go_home.connect(_go_home)
	map_panel = MapPanel.new()
	map_panel.map = world_map
	map_panel.state = state
	map_panel.research = research
	map_panel.visible = false
	hud.add_child(map_panel)
	map_panel.closed.connect(hud.close_panel)
	map_panel.pinned.connect(func(p: Vector3) -> void: state.pin = [p.x, p.z])
	map_panel.unpinned.connect(func() -> void: state.pin = null)
	hud.map_pressed.connect(func() -> void:
		map_panel.open(player.global_position, rig.yaw, places())
		hud.open_panel(map_panel))
	hud.process_mode = Node.PROCESS_MODE_ALWAYS
	audio.process_mode = Node.PROCESS_MODE_ALWAYS
	hud.paused.connect(func(on: bool) -> void: get_tree().paused = on)
	hud.menu.choice_changed.connect(func(id: String, value: String) -> void:
		Settings.set_choice(id, value)
		Engine.max_fps = Settings.max_fps()
		if id == "fishing":
			gatherer.stop()
			gatherer.reel = value == "reel in"
		if id == "vibrate":
			Settings.buzz(40))
	hud.guide_pressed.connect(func() -> void: hud.guide.toggle(hint()))
	tribe.tier_changed.connect(func(_t: String) -> void: _check_guide())
	hud.menu.view_changed.connect(_on_view_changed)
	hud.menu.volume_changed.connect(_on_volume_changed)
	tribe.arrived.connect(func(_v: Dictionary) -> void: audio.play("chime", 0.8, 0.0))
	gatherer.xp_gained.connect(_on_xp_sound)
	player.struck.connect(_on_struck)
	gatherer.xp_gained.connect(func(skill: String, _x: int) -> void:
		var at: Vector3 = gatherer.target.get("pos", player.global_position + player.facing())
		if skill == "fishing":
			PixelFx.play(self, "splash", at, 1.2)
		elif skill not in ["mining", "woodcutting"]:
			PixelFx.play(self, "collect", at + Vector3(0, 0.9, 0), 1.1))
	hud.menu.save_requested.connect(func() -> void:
		save_game()
		hud.menu.set_status("Saved"))
	hud.menu.new_world_requested.connect(_new_world)
	look_panel = LookPanel.new()
	look_panel.visible = false
	hud.add_child(look_panel)
	look_panel.changed.connect(player.set_look)
	look_panel.closed.connect(_close_look)
	hud.menu_pressed.connect(func() -> void: hud.menu.offer_choices(ads != null and ads.has_choices()))
	hud.menu.choices_requested.connect(func() -> void: ads.open_choices())
	hud.menu.look_requested.connect(func() -> void:
		hud.close_menu()
		open_look())
	gatherer.message.connect(func(t: String) -> void: hud.toasts.show_text(t))
	gatherer.xp_gained.connect(func(s: String, x: int) -> void:
		hud.toasts.show_text("+%d %s XP" % [x, s.capitalize()], Color(0.6, 0.9, 1.0)))
	skills.leveled.connect(func(s: String, l: int) -> void:
		audio.play("level_up", 0.9, 0.0)
		player.gesture("cheer")
		PixelFx.play(self, "gold", player.global_position, 3.2)
		hud.toasts.show_text("%s level %d!" % [s.capitalize(), l], Color(1.0, 0.85, 0.3))
		if l % Perks.EVERY == 0:
			hud.toasts.show_text("You can choose a perk: look in Bag, Skills", Color(0.75, 0.9, 1.0)))
	adventure = Adventure.new()
	adventure.main = self
	add_child(adventure)
	gatherer.choose_crop.connect(_choose_crop)
	gatherer.choose_dish.connect(_choose_dish)
	gatherer.felled.connect(func(t: Dictionary) -> void:
		var ch = gatherer._place(t["chunk"])
		if ch != null and cave == null:
			Felling.drop(self, ch.props[t["id"]], t["id"], player.global_position))
	tribe.felled.connect(func(ch: Chunk, id: int, from: Vector3) -> void: Felling.drop(self, ch.props[id], id, from))
	tribe.raised.connect(func(s: Dictionary) -> void:
		if state.structure_position(s).distance_to(player.global_position) < 90.0:
			structures.raise(s, 9.0))
	var prints := Footprints.new()
	prints.main = self
	add_child(prints)
	hud.menu.photo_requested.connect(func() -> void:
		hud.close_menu()
		var ph := PhotoMode.new()
		ph.main = self
		add_child(ph))
	gatherer.gained.connect(func(item: String, n: int) -> void:
		if item == "log":
			tally("log", n))
	fishing = FishingGame.new()
	fishing.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fishing.visible = false
	fishing.held = func() -> bool: return hud.is_held("action")
	hud._root.add_child(fishing)
	gatherer.cast.connect(_cast)
	gatherer.changed.connect(func() -> void:
		if not gatherer.reeling():
			fishing.stop())
	fishing.lost.connect(func(why: String) -> void:
		hud.toasts.show_text(why)
		_cast_again())
	fishing.landed.connect(func(id: String, size: float) -> void:
		audio.play("splash", 0.9)
		Settings.buzz(50)
		tally("catch")
		if id != "raw_fish":
			if not counts.has("fish:" + id):
				tally("rare_kinds")
			tally("fish:" + id)
			player.gesture("cheer")
			PixelFx.play(self, "gold", player.global_position + Vector3(0, 0.6, 0), 2.6)
		gatherer.land_fish(id, size)
		_cast_again())
	hud.bag.perk_wanted.connect(_choose_perk)
	_apply_perks()
	village_panel.story = adventure.story
	village_panel.claim_tale.connect(func(id: String) -> void:
		adventure.story.claim(id)
		village_panel.refresh())
	var first_time := not data.has("guide")
	guide.update(_guide_facts())
	if first_time:
		hud.guide.say(Guide.INTRO + " " + hint())
	else:
		_step_key = next_step().get("key", "")
	journal = JournalPanel.new()
	journal.story = adventure.story
	hud.add_child(journal)
	journal.closed.connect(hud.close_panel)
	hud.menu.journal_requested.connect(func() -> void:
		hud.close_menu()
		journal.show_tab("story")
		hud.open_panel(journal))
	if first_time and not data.has("look"):
		if show_opening:
			_open_with_crash()
		else:
			open_look.call_deferred()
	save_game()


## A new world: see how you got here, then choose what you look like.
func _open_with_crash() -> void:
	var o := Opening.new()
	o.main = self
	o.at = state.structure_position(time_machine())
	hud.blocked = true
	hud.visible = false
	add_child(o)
	o.finished.connect(func() -> void:
		hud.visible = true
		hud.blocked = false
		hud.guide.say(Guide.INTRO + " " + hint())
		open_look())


func _saved_position(data: Dictionary) -> Vector3:
	var p = data.get("player")
	if p is Array and p.size() == 3:
		return Vector3(float(p[0]), float(p[1]) + 0.5, float(p[2]))
	return player.spawn_point


func _hide_depleted(ch: Chunk) -> void:
	var prefix := "%d:%d:" % [ch.coord.x, ch.coord.y]
	var any := false
	# A cave never opens up under something you had already built there.
	if not ch.props.is_empty() and ch.props[-1]["type"] == "cave_mouth":
		for s in state.structures:
			if Gatherer._flat_dist(state.structure_position(s), ch.props[-1]["pos"]) < 5.0:
				ch.hidden[ch.props.size() - 1] = true
				ch.cleared[ch.props.size() - 1] = true
				any = true
				break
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
		elif cave != null and cave.coord == parts[0]:
			cave.set_hidden(parts[1], false)
	_attack_cooldown = maxf(0.0, _attack_cooldown - delta)
	_progress += delta
	if _progress >= PROGRESS_EVERY:
		_tick_progress(_progress)
		_progress = 0.0
	creatures.calm = hud.blocked or adventure.bosses.entering()
	powers.tick(delta, skills.level("arcana"))
	if _shell != null and powers.ward <= 0.0:
		_shell.queue_free()
		_shell = null
	tribe.eye = player.global_position
	_target_timer += delta
	if _target_timer >= TARGET_REFRESH:
		_target_timer = 0.0
		_refresh_target()


func _refresh_target() -> void:
	player.hold(_held_item())
	player.wear({"head": Combat.equipped(inventory, "head"), "body": Combat.equipped(inventory, "body"), "legs": Combat.equipped(inventory, "legs")})
	player.ground_speed = (BuildPieces.path_speed_at(state.structures, player.global_position) if cave == null else 1.0) * vitals.helped("quick", 1.2)
	audio.snowing = weather.cold
	trodden.outside = cave == null
	player.mood = _mood()
	weather.sheltered = tribe._under_roof(player.global_position) or adventure.depths.under()
	hud.compass.show_from(player.global_position, rig.yaw, places(false))
	_show_power()
	if build.active:
		marker.hide_it()
		var verb := "Place"
		if BuildPieces.is_brush(build.piece):
			verb = {"flatten": "Flatten", "raise": "Raise", "paint": "Paint"}[build.piece]
		if build.copying != "":
			verb = "Place" if build.copying == "paste" or build.mark_from == null else "Copy"
		hud.build_bar.can_undo = build.history.can()
		hud.set_action("Remove" if build.removing else verb, true)
		return
	if gatherer.busy:
		marker.hide_it()
		hud.set_action({"bite": "Strike", "reel": "Reel"}.get(fishing.stage, "Wait") if gatherer.reeling() else "Stop", true)
		return
	_target = adventure.better(gatherer.find_target(player.global_position))
	if _target.is_empty() or hud.blocked:
		marker.hide_it()
	else:
		marker.point_at(_target["pos"], _marker_size(_target), Gatherer.name_of(_target), gatherer.problem_for(_target))
	if _target.is_empty():
		hud.set_action("Use", false)
	else:
		hud.set_action(_target["label"], _target["label"] != "Growing")


static func _marker_size(t: Dictionary) -> float:
	if t["kind"] == "prop":
		return 0.55 if Harvest.is_instant(t["rule"]) else 0.95
	if t["kind"] == "adventure":
		return {"animal_pen": 4.4, "moon_module": 3.4, "rocket": 4.2}.get(t["type"], 1.0)
	var size: Vector3 = BuildPieces.get_piece(t["type"]).get("size", Vector3.ONE)
	return clampf(maxf(size.x, size.z) * 0.62, 0.7, 4.8)


## What the compass and map show: your bed, the tribe, the time machine, anything you dropped, the trader and your pin.
func places(all := true) -> Array:
	var out := []
	if cave is Moon and not all:
		return [{"kind": "rocket", "pos": cave.position}]
	var totem := Village.totem(state)
	if not totem.is_empty():
		out.append({"kind": "totem", "pos": state.structure_position(totem)})
	for s in state.structures:
		if s["type"] in ["time_machine", "grave", "trader"]:
			out.append({"kind": s["type"], "pos": state.structure_position(s)})
		elif s["type"] == "bed" and state.structure_position(s).distance_to(player.spawn_point) < 1.0:
			out.append({"kind": "home", "pos": player.spawn_point})
	if state.pin != null:
		out.append({"kind": "pin", "pos": Vector3(state.pin[0], 0.0, state.pin[1])})
	out.append_array(adventure.places(all))
	return out


func _physics_process(delta: float) -> void:
	var v := Vector2.ZERO if hud.blocked else hud.stick.output
	if v == Vector2.ZERO and not hud.blocked:
		v = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	player.move_input = v
	player.blocking = hud.is_held("block") and not hud.blocked
	player.working = (gatherer.busy and not player.is_stepping()) or (gatherer.settling > 0.0 and v == Vector2.ZERO)
	if gatherer.busy:
		player.work_kind = Gatherer.work_kind(gatherer.target)
	player.frozen = not chunks.is_loaded(ChunkManager.chunk_coord(player.global_position))
	if vitals.tick(delta):
		_die("You starved")
	_autosave += delta
	if _autosave >= AUTOSAVE_SECONDS:
		save_game()


func _on_action() -> void:
	if build.active and build.copying != "":
		if build.copying == "mark":
			_copy_marked()
		elif build.paste():
			audio.play("place", 1.0)
			_show_comfort()
		_show_bar()
		_refresh_target()
		return
	if build.active:
		var before := state.structures.size()
		var removing := build.removing
		if not removing and BuildPieces.is_brush(build.piece):
			if build.confirm():
				audio.play("place", 0.7)
				if build.piece != "paint":
					PixelFx.play(self, "land", build.aim_point() * Vector3(1, 0, 1) + Vector3(0, chunks.ground_height(build.aim_point().x, build.aim_point().z) + 0.1, 0), 2.6)
			_show_comfort()
			return
		if build.confirm() and state.structures.size() != before:
			audio.play("remove" if removing else "place", 0.9)
			_show_comfort()
			if not removing:
				_dust(state.structures.back())
		return
	if gatherer.reeling() and fishing.tap():
		return
	if gatherer.busy:
		gatherer.stop()
		return
	_target = adventure.better(gatherer.find_target(player.global_position))
	if _target.get("kind", "") == "adventure":
		adventure.use(_target)
		return
	if not _target.is_empty() and not player.floating:
		adventure.stable.get_off()
	gatherer.start(_target)
	_refresh_target()


## In through a cave mouth, or up the ladder and out.
func _use_way(t: Dictionary) -> void:
	if t["type"] == "cave_mouth":
		var c: Vector2i = t["chunk"]
		enter_cave(gen.cave_for_chunk(c.x, c.y, ChunkManager.CHUNK_SIZE))
	else:
		leave_cave()


func enter_cave(site: Dictionary) -> void:
	if site.is_empty() or cave != null:
		return
	go_to(Cave.new(), site)
	hud.toasts.show_text(["A quiet cave", "A cave with something in it", "A deep cave. Tread carefully", "A deep, dangerous cave"][int(site["ring"])], Color(0.75, 0.85, 1.0))


## Leaves the world above for somewhere else: a cave, or the Moon.
func go_to(place: Cave, site: Dictionary) -> void:
	hud.fade()
	adventure.stable.get_off()
	cave = place
	cave.setup(site, gen.world_seed, state)
	add_child(cave)
	_go_under(true)
	player.global_position = cave.way_in()
	player.velocity = Vector3.ZERO
	rig.global_position = player.global_position
	creatures.enter(cave)
	_refresh_target()


func leave_cave() -> void:
	if cave == null:
		return
	hud.fade()
	adventure.stable.get_off()
	player.global_position = _cave_door()
	player.velocity = Vector3.ZERO
	creatures.enter(null)
	cave.queue_free()
	cave = null
	_go_under(false)
	rig.global_position = player.global_position
	chunks.update_now()
	_refresh_target()


## Just outside the way into the cave you are in.
func _cave_door() -> Vector3:
	if cave is Moon:   # beside the launch pad
		var pad := cave.mouth + Vector3(7.0, 0, 0)
		return Vector3(pad.x, chunks.ground_height(pad.x, pad.z) + 0.4, pad.z)
	var site := gen.cave_in_region(cave.coord.x - Cave.KEYS, cave.coord.y - Cave.KEYS, ChunkManager.CHUNK_SIZE)
	var p := cave.mouth + Vector3(sin(site["rot"]), 0, cos(site["rot"])) * 3.4
	p.y = chunks.ground_height(p.x, p.z) + 0.3
	return p


## Everything above ground goes quiet and dark while you are below, and comes back after.
func _go_under(under: bool) -> void:
	gatherer.stop()
	gatherer.cave = cave
	for n in [chunks, structures, conveyors, weather, tribe]:
		n.visible = not under
	day_night.underground = under
	day_night.on_moon = under and cave is Moon
	player.weight = 0.22 if day_night.on_moon else 1.0
	player.wear_suit(day_night.on_moon)
	day_night.apply()
	player.bottom = Cave.DEEP - 40.0 if under else Player.RESPAWN_Y
	player.water_level = Cave.DEEP - 40.0 if under else 0.0
	_light_up()


## The light you carry: in caves, and anywhere with a lantern potion.
func _light_up() -> void:
	var on := (cave != null and not cave is Moon) or vitals.potion("sight")
	if _lantern == null:
		if not on:
			return
		_lantern = OmniLight3D.new()
		_lantern.light_color = Color(1.0, 0.8, 0.55)
		_lantern.omni_range = 10.0
		_lantern.position = Vector3(0, 2.2, 0)
		player.add_child(_lantern)
	_lantern.visible = on
	_lantern.light_energy = 2.4 if vitals.potion("sight") else 1.7
	_lantern.omni_range = 15.0 if vitals.potion("sight") else 10.0


func _toggle_build() -> void:
	if cave != null:
		hud.toasts.show_text("Walk up to one of the marked spots to build on the Moon" if cave is Moon else "There's nowhere to build down here")
		return
	if build.active:
		build.stop()
		hud.set_building(false)
	else:
		gatherer.stop()
		adventure.stable.get_off()
		build.start()
		_show_bar()
		hud.build_bar.age = age
		_show_comfort()
		hud.set_building(true)
		hud.toasts.show_text("Aim with the camera, then tap Place")
	_refresh_target()


## The build bar shows how comfortable the home around you is while you furnish it.
func _show_comfort() -> void:
	var bed := Comfort.bed_near(state.structures, player.global_position)
	if bed.is_empty():
		hud.build_bar.note = "Put a bed down: furniture near it makes a home"
	else:
		var n := Comfort.score(state.structures, state.structure_position(bed))
		hud.build_bar.note = "Home comfort %d: %s" % [n, Comfort.tier(n)]
	hud.build_bar.queue_redraw()


func _on_build_bar(action: String) -> void:
	match action:
		"turn":
			build.rotate()
		"remove":
			build.toggle_remove()
		"undo":
			hud.toasts.show_text(build.history.back())
			audio.play("remove", 0.7)
			_show_comfort()
		"copy":
			if build.copying == "mark":
				build.stop_copying()
			else:
				build.start_copy()
		"paste":
			_choose_layout()
		"done":
			_toggle_build()
			return
		_ when action.begins_with("tab:") or action.begins_with("page:"):
			hud.build_bar.turn_to(action)
			return
		_:
			build.choose(action)
	hud.build_bar.selected = action if action.begins_with("paint:") else build.piece
	_show_bar()
	_refresh_target()


func _show_bar() -> void:
	hud.build_bar.removing = build.removing
	hud.build_bar.copying = build.copying
	hud.build_bar.can_undo = build.history.can()
	hud.build_bar.has_copy = not layouts().is_empty()
	hud.build_bar.queue_redraw()


## Layouts you have copied, newest first. Saved with the world.
func layouts() -> Array:
	if not state.adventure.get("layouts") is Array:
		state.adventure["layouts"] = []
	return state.adventure["layouts"]


func _copy_marked() -> void:
	var plan := build.mark()
	if plan.is_empty():
		return
	layouts().push_front(plan)
	if layouts().size() > Blueprint.KEEP:
		layouts().pop_back()
	audio.play("chime", 0.7, 0.0)
	hud.toasts.show_text("Copied %d pieces" % plan["items"].size(), Color(0.7, 1.0, 0.7))
	build.start_paste(plan)


## One layout goes straight to your hand; with more, pick which.
func _choose_layout() -> void:
	var list := layouts().filter(Blueprint.valid)
	if list.is_empty():
		hud.toasts.show_text("Copy something first: tap Copy, then mark two corners")
		return
	if list.size() == 1:
		build.start_paste(list[0])
		return
	var panel := ChoicePanel.new()
	hud.add_child(panel)
	var done := func() -> void:
		hud.close_panel()
		panel.queue_free()
	panel.closed.connect(done)
	panel.picked.connect(func(id: String) -> void:
		done.call()
		build.start_paste(list[int(id)])
		_show_bar())
	panel.show_choices("Which layout?", list.map(func(p: Dictionary) -> Dictionary:
		return {"id": str(list.find(p)), "name": p["name"], "text": "%d pieces, %d by %d metres. All of it takes %s" % [p["items"].size(), int(p["w"]), int(p["d"]), AdRewards.text(Blueprint.cost(p))], "button": "Paste"}))
	hud.open_panel(panel)


func _use_structure(s: Dictionary) -> void:
	match s["type"]:
		"chest", "reed_basket", "storage_container":
			var chest := Inventory.new()
			chest.from_data(s.get("items", []))
			chest.changed.connect(func() -> void: s["items"] = chest.to_data())
			player.gesture("use")
			hud.open_chest(inventory, chest)
		"bed":
			player.spawn_point = state.structure_position(s) + Vector3(0, 0.6, 0)
			var cosy := Comfort.score(state.structures, state.structure_position(s))
			if adventure.raids.active():
				hud.toasts.show_text("You can't sleep through a raid!")
			elif DayNight.daylight(day_night.time) < 0.3:
				_sleep()
				vitals.rest(cosy)
				hud.toasts.show_text("You sleep until morning")
				if cosy > 0:
					hud.toasts.show_text("%s home (comfort %d): well rested, you heal %.1f times faster for a while" % [Comfort.tier(cosy), cosy, vitals.boost], Color(0.65, 1.0, 0.75))
				else:
					hud.toasts.show_text("Furniture, paint and a roof make a night's sleep do more for you")
			else:
				hud.toasts.show_text("You can only sleep at night. You'll wake here if you faint")
				hud.toasts.show_text("Home comfort %d: %s" % [cosy, Comfort.tier(cosy)], Color(0.65, 1.0, 0.75))
		"totem":
			village_panel.refresh()
			hud.open_panel(village_panel)
		"fire_circle", "library":
			research_panel.age = age
			research_panel.title = BuildPieces.PIECES[s["type"]]["name"]
			research_panel.refresh()
			hud.open_panel(research_panel)
		"grand_exchange":
			exchange.tick(state.clock, _day(), age)
			exchange_panel.age = age
			exchange_panel.refresh()
			hud.open_panel(exchange_panel)
		"trader", "market":
			trade_panel.market = s["type"] == "market"
			trade_panel.day = _day()
			trade_panel.refresh()
			hud.open_panel(trade_panel)
		"kiln", "furnace", "blast_furnace", "anvil", "windmill", "foundry", "factory":
			work_panel.machine = s
			work_panel.refresh()
			hud.open_panel(work_panel)
		"miner", "smelter", "constructor", "assembler":
			factory_panel.machine = s
			factory_panel.refresh()
			hud.open_panel(factory_panel)
		"rocket":
			if not adventure.space.ask(s):
				launch_rocket(s)
		"time_machine":
			machine_panel.machine = s
			machine_panel.age = age
			machine_panel.been_home = been_home
			machine_panel.refresh()
			hud.open_panel(machine_panel)
		"waystone":
			adventure.travel.use_stone(s)
		"caravan_post":
			adventure.travel.use_post(s)
		"cauldron":
			_choose_potion()
		"trophy_wall":
			journal.show_tab("trophies")
			hud.open_panel(journal)
		"grave":
			var loot := Inventory.new()
			loot.from_data(s.get("items", []))
			loot.changed.connect(func() -> void:
				s["items"] = loot.to_data()
				if BuildMode._chest_empty(s):
					structures.remove(s)
					state.remove_structure(s)
					hud.close_panel()
					hud.toasts.show_text("You got everything back"))
			hud.open_chest(inventory, loot)


func launch_rocket(s: Dictionary) -> void:
	if structures.launch(s):
		rockets += 1
		audio.play("launch", 1.0, 0.0)
		hud.toasts.show_text("3... 2... 1... Lift-off!", Color(1.0, 0.85, 0.4))
	else:
		hud.toasts.show_text("The next rocket is being built on the pad")


## More than one kind of seed in the bag: ask which to plant.
func _choose_crop(plot: Dictionary, crops: Array) -> void:
	var panel := ChoicePanel.new()
	hud.add_child(panel)
	var done := func() -> void:
		hud.close_panel()
		panel.queue_free()
	panel.closed.connect(done)
	panel.picked.connect(func(crop: String) -> void:
		done.call()
		gatherer.plant(plot, crop))
	panel.show_choices("What will you plant?", crops.map(func(c: String) -> Dictionary:
		return {"id": c, "name": Crops.ALL[c]["name"], "text": "You have %d" % inventory.count(Crops.ALL[c]["seed"]), "button": "Plant"}))
	hud.open_panel(panel)


## More than one thing you could cook: ask which.
func _choose_dish(fire: Dictionary, list: Array) -> void:
	adventure.story._ask("What will you cook?", list.map(func(id: String) -> Dictionary:
		var r := Recipes.find(id)
		var item := ItemDB.get_item(r["out"])
		return {"id": id, "name": ItemDB.item_name(r["out"]), "text": "%s   ·   food %d%s" % [AdRewards.text(r["needs"]), int(item.get("food", 0)), "   ·   for a while, " + Vitals.MEALS[item["meal"]] if item.has("meal") else ""], "button": "Cook"}),
		func(id: String) -> void:
			gatherer.dish = id
			gatherer.start(fire)
			_refresh_target())


## What the cauldron can make, and what each potion does.
func _choose_potion() -> void:
	var list := Potions.ALL.keys().filter(func(id: String) -> bool: return int(Potions.ALL[id]["age"]) <= age)
	var rows := [{"id": "", "name": "Herbs turn up while you gather", "text": "Sage in long grass, firebloom in wild wheat, moonbells under berry bushes, glow caps on dead trees and in caves", "plain": true}]
	rows.append_array(list.map(func(id: String) -> Dictionary:
		return {"id": id, "name": ItemDB.item_name(id), "text": "For %d minutes, %s\n%s" % [int(Potions.TIME / 60.0), Potions.ALL[id]["does"], Potions.needs_text(id, inventory)] if Potions.ALL[id]["kind"] != "" else "Drink it and it %s\n%s" % [Potions.ALL[id]["does"], Potions.needs_text(id, inventory)], "button": "Brew", "off": not Potions.can(id, inventory)}))
	adventure.story._ask("Cauldron", rows, func(id: String) -> void:
		if not Potions.brew(id, inventory):
			hud.toasts.show_text("There's no room in your bag for that")
			return
		player.gesture("craft")
		audio.play("glow", 0.8)
		tally("brew")
		skills.add_xp("cooking", int(Potions.ALL[id]["xp"]))
		skills.add_xp("arcana", int(Potions.ALL[id]["xp"]) / 2)
		hud.toasts.show_text("+1 %s" % ItemDB.item_name(id), Color(0.75, 1.0, 0.8))
		_choose_potion())


func _drink(slot: int, id: String) -> void:
	var p: Dictionary = Potions.ALL[id]
	if p["kind"] == "" and vitals.health >= Vitals.MAX - 1.0:
		hud.toasts.show_text("You're not hurt")
		return
	inventory.remove_at(slot, 1)
	audio.play("eat", 0.8)
	player.gesture("eat")
	PowerFx.motes(self, player.global_position, ItemDB.colour(id))
	if p["kind"] == "":
		vitals.health = minf(Vitals.MAX, vitals.health + 60.0)
	else:
		vitals.drink(p["kind"])
	hud.toasts.show_text("%s: %s" % [ItemDB.item_name(id), p["does"]], ItemDB.colour(id).lightened(0.4))


## Choosing a perk for a skill that has one waiting.
func _choose_perk(skill: String) -> void:
	hud.close_bag()
	adventure.story._ask("%s perk" % skill.capitalize(), ["a", "b"].map(func(w: String) -> Dictionary:
		var n := Perks.rank(skills, skill, w)
		return {"id": w, "name": Perks.ALL[skill][w][0] + (" (you have %d)" % n if n > 0 else ""), "text": Perks.ALL[skill][w][1], "button": "Choose"}),
		func(w: String) -> void:
			if Perks.choose(skills, skill, w):
				audio.play("level_up", 0.8, 0.0)
				hud.toasts.show_text("%s: %s" % Perks.ALL[skill][w], Color(1.0, 0.85, 0.3))
				_apply_perks()
				save_game())


func _apply_perks() -> void:
	vitals.hearty = 1.0 + 0.25 * Perks.rank(skills, "cooking", "b")
	powers.extra = 12.0 * Perks.rank(skills, "arcana", "a")
	powers.quick = 1.0 - 0.08 * Perks.rank(skills, "arcana", "b")


func _cast() -> void:
	var screen := hud.screen_size()
	fishing.size = Vector2(760, 210)
	fishing.position = Vector2((screen.x - 760.0) * 0.5, screen.y * 0.52)
	fishing.steady = Perks.rank(skills, "fishing", "b")
	fishing.cast(skills.level("fishing"), (2.0 if vitals.potion("luck") else 1.0) * (1.0 + 0.3 * fishing.steady))
	_refresh_target()


## Another cast by itself, for as long as you stand there.
func _cast_again() -> void:
	get_tree().create_timer(0.9, false).timeout.connect(func() -> void:
		if gatherer.reeling() and fishing.stage == "":
			_cast())


## Counts something for the trophies.
func tally(what: String, n := 1) -> void:
	counts[what] = int(counts.get(what, 0)) + n


func _trophy_facts() -> Dictionary:
	var st: Dictionary = adventure.story.data()
	var out := counts.duplicate()
	out.merge({"kills": kills, "bosses": state.beaten.size(), "people": tribe.village.villagers.size(), "age": age, "isles": adventure.isles.opened().size(), "pages": st["pages"].size(),
		"ruins": st["ruins"].size(), "clues": st["clues"].size(), "endings": st["endings"].size(), "tales": st["tales"].keys().filter(func(id) -> bool: return Tales.over(st["tales"], id)).size(),
		"best_skill": Skills.NAMES.map(func(s: String) -> int: return skills.level(s)).max()}, true)
	return out


func _check_trophies() -> void:
	for t in Trophies.fresh(trophies, _trophy_facts()):
		trophies.append(t["id"])
		_hand_back({"coin": Trophies.PAY[t["tier"]]})
		audio.play("level_up", 0.9, 0.0)
		hud.toasts.show_text("Trophy: %s! +%d coins" % [t["name"], Trophies.PAY[t["tier"]]], Color(1.0, 0.82, 0.35))
	_fill_shelves()


func _fill_shelves() -> void:
	var won := Trophies.shelf(trophies)
	for s in state.structures:
		if s["type"] == "trophy_wall" and s.get("won", []) != won:
			s["won"] = won
			structures.refresh(s)


## Skips to morning, and the world goes on without you: crops grow, trees come back, research and
## furnaces carry on, and the tribe eats its supper.
func _sleep() -> void:
	var hours := fposmod(0.27 - day_night.time, 1.0) * DayNight.DAY_LENGTH
	day_night.time = 0.27
	state.clock += hours
	for i in 10:
		tribe.feed_all(hours / 10.0)
	_tick_progress(hours)
	vitals.food = maxf(0.0, vitals.food - 10.0)
	for s in state.structures:
		if s["type"] == "farm_plot":
			structures.update_crop(s)
	save_game()


## Tapping a planned building puts in whatever it still needs from your bag.
func _fill_ghost(g: Dictionary) -> void:
	var moved := Ghosts.fill_from(g, inventory)
	if Ghosts.is_complete(g):
		_finish_ghost(g)
		return
	if moved.is_empty():
		hud.toasts.show_text("It still needs %s" % Ghosts.missing_text(g))
		return
	audio.play("place", 0.7)
	structures.refresh_ghost(g)
	hud.toasts.show_text("Put it in. Still needs %s" % Ghosts.missing_text(g))


## A ghost has everything it needs: it becomes the real building.
func _finish_ghost(g: Dictionary) -> void:
	if not state.ghosts.has(g):
		return
	structures.remove_ghost(g)
	var s := Ghosts.complete(state, g)
	if BuildPieces.clears_props(s["type"]):
		_clear_ground(BuildGrid.footprint(s["type"], state.structure_position(s), float(s.get("rot", 0.0))))
	structures.add(s)
	_dust(s)
	audio.play("place", 1.0)
	hud.toasts.show_text("The %s is built!" % BuildPieces.PIECES[s["type"]]["name"].to_lower(), Color(0.7, 1.0, 0.7))
	_check_guide()


## A ring of dust as a building lands.
func _dust(s: Dictionary) -> void:
	var size: Vector3 = BuildPieces.get_piece(s["type"]).get("size", Vector3.ONE)
	PixelFx.play(self, "land", state.structure_position(s) + Vector3(0, 0.1, 0), clampf(maxf(size.x, size.z) * 0.45, 0.6, 3.0))
	if BuildPieces.get_piece(s["type"]).get("layer", "") in ["object", "wall"] and not BuildPieces.is_furniture(s["type"]) and s["type"] != "belt":
		structures.raise(s, clampf(size.y * 0.5, 1.2, 4.0), func() -> void: audio.play("place", 0.5))


## What the player holds: the tool for the job while gathering, otherwise the best weapon.
func _held_item() -> String:
	if gatherer.settling > 0.0 and not gatherer.busy:
		return player.held()
	if gatherer.busy:
		if gatherer.target.get("kind", "") == "prop" and gatherer.target["rule"]["tool"] != "":
			return inventory.best_tool(gatherer.target["rule"]["tool"])
		return ""
	if build.active:
		return ""
	if Time.get_ticks_msec() < _ranged_until and inventory.count(_ranged_held) > 0:
		return _ranged_held
	return Combat.weapon(inventory)["id"]


## The Change look screen: the camera swings round to face you while you pick.
func open_look() -> void:
	gatherer.stop()
	if build.active:
		_toggle_build()
	look_panel.open(player.look)
	hud.open_panel(look_panel, true)
	rig.portrait(true, player.body_yaw())


func _close_look() -> void:
	hud.close_panel()
	rig.portrait(false)
	save_game()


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
		audio.play("eat", 0.8)
		player.gesture("eat")
		inventory.remove_at(slot, 1)
		hud.toasts.show_text("You eat the %s" % item["name"].to_lower())
		if item.has("meal"):
			vitals.enjoy(item["meal"])
			hud.toasts.show_text("For a while, %s" % Vitals.MEALS[item["meal"]], Color(1.0, 0.85, 0.5))
	elif item.has("potion"):
		_drink(slot, s["id"])
	elif Stable.FROM_ITEM.has(s["id"]):
		if adventure.stable.unpack(s["id"]):
			inventory.remove_at(slot, 1)
	elif Powers.SHARDS.has(s["id"]) and not Powers.known(research).is_empty():
		if powers.feed(s["id"], skills.level("arcana")):
			inventory.remove_at(slot, 1)
			audio.play("glow", 0.8)
			PowerFx.motes(self, player.global_position, ItemDB.colour(s["id"]))
			hud.toasts.show_text("Power %d of %d" % [int(powers.power), int(powers.full(skills.level("arcana")))], Color(0.8, 0.7, 1.0))
			_show_power()
		else:
			hud.toasts.show_text("You're full of power already")
	elif item.has("place"):
		_place(slot, item["place"])
	elif Inventory.gear_slot(s["id"]) != "":
		_swap_gear(s["id"])
	elif item.has("tool"):
		hud.toasts.show_text("Tools are used automatically")
	else:
		hud.toasts.show_text(item.get("name", ""))


## Tapping gear puts it on, or takes it off if you are already using it.
func _swap_gear(id: String) -> void:
	var slot := Inventory.gear_slot(id)
	var name := ItemDB.item_name(id).to_lower()
	if Combat.equipped(inventory, slot) == id:
		inventory.take_off(slot)
		hud.toasts.show_text("You put the %s away" % name if slot in ["weapon", "ranged"] else "You take off the %s" % name)
	else:
		inventory.put_on(id)
		if slot == "ranged" and Combat.equipped(inventory, slot) != id:
			hud.toasts.show_text("You need %s to use the %s" % [ItemDB.item_name(ItemDB.get_item(id)["ranged"]["ammo"]).to_lower() + "s", name])
			return
		hud.toasts.show_text("You're using the %s" % name if slot in ["weapon", "ranged"] else "You put on the %s" % name)
	audio.play("pick", 0.6)


func _place(slot: int, type: String) -> void:
	if cave != null:
		hud.toasts.show_text("There's nowhere to put that down here")
		return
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
	player.gesture("place")


## What sort of time the traveller is having, which shows in how they stand about (see Gestures.pick).
func _mood() -> String:
	if vitals.health < 30.0:
		return "hurt"
	if near_campfire() or cave != null:
		return ""
	if weather.cold:
		return "cold"
	var light := DayNight.daylight(day_night.time)
	if light > 0.7 and gen.biome(player.global_position.x, player.global_position.z) == WorldGen.Biome.DESERT:
		return "hot"
	return "night" if light < 0.2 else ""


func craft(recipe_id: String, times := 1) -> void:
	var r := Recipes.find(recipe_id)
	if not Recipes.can_craft(r, inventory, near_campfire(), skills, research):
		hud.toasts.show_text("Missing something")
		return
	var made := 0
	while made < times and Recipes.craft(r, inventory):
		made += 1
	if made == 0:
		hud.toasts.show_text("There's no room in your bag for that")
		return
	audio.play("place", 0.6)
	player.gesture("craft")
	if ItemDB.stack(r["out"]) > 1:
		var spare := 0
		for i in made:
			if rng.randf() < 0.12 * Perks.rank(skills, "crafting", "a"):
				spare += 1
		if spare > 0:
			inventory.add(r["out"], spare)
			hud.toasts.show_text("+%d spare" % spare, Color(0.7, 1.0, 0.7))
	var n: int = made * int(r["count"])
	hud.toasts.show_text("Made %s%s" % ["%d " % n if n > 1 else "", ItemDB.item_name(r["out"]).to_lower()])
	var xp := int(Recipes.craft_xp(r) * made * (1.0 + 0.2 * Perks.rank(skills, "crafting", "b")))
	if xp > 0:
		skills.add_xp("crafting", xp)
		hud.toasts.show_text("+%d Crafting XP" % xp, Color(0.6, 0.9, 1.0))


## A blow lands when the weapon does. Tests turn this off to fight without waiting.
var swing_first := true


## Swings your best weapon at the nearest creature in front of you. When nothing is close enough to hit
## but a creature is in range of your bow or gun (and you have ammo), you shoot it instead.
func attack() -> void:
	if hud.blocked or build.active or player.blocking or _attack_cooldown > 0.0:
		return
	gatherer.stop()
	var w := Combat.weapon(inventory)
	if creatures.target_for(player.global_position, player.facing(), float(w["reach"])) == null:
		var r := Combat.ranged(inventory)
		if not r.is_empty():
			var far := creatures.target_for(player.global_position, player.facing(), float(r["range"]))
			if far != null:
				_shoot(r, far)
				return
	_attack_cooldown = float(w["cooldown"])
	player.hold(w["id"])
	player.swing()
	audio.play("swing", 0.6)
	var target := creatures.target_for(player.global_position, player.facing(), float(w["reach"]))
	if target == null:
		return
	player.face_point(target.position)
	if swing_first:   # nothing happens to it until the blade gets there
		get_tree().create_timer(player.contact(), false).timeout.connect(_land_blow.bind(target, w))
	else:
		_land_blow(target, w)


func _land_blow(target: Variant, w: Dictionary) -> void:
	if not is_instance_valid(target) or not target.alive():
		return
	var level := skills.level("combat")
	if rng.randf() > Combat.hit_chance(level, int(target.info["level"])):
		target.miss()
		return
	audio.play("hit", 0.9)
	player.impact()
	rig.kick(0.45)
	_hit_fx(target, 0.0)
	var dmg := Combat.damage_dealt(float(w["damage"]), level) * rng.randf_range(0.8, 1.1) * vitals.helped("strong", 1.25) * (1.0 + 0.06 * Perks.rank(skills, "combat", "a"))
	var xp := int(round(dmg * Combat.XP_PER_DAMAGE))
	skills.add_xp("combat", xp)
	if target.hurt(dmg, player.global_position):
		_on_kill(target)


## Keeps the power button's label and the power bar up to date.
func _show_power() -> void:
	var known := Powers.known(research)
	if known.is_empty():
		hud.set_power(false)
		return
	if not known.has(powers.picked):
		powers.picked = known[0]
	hud.bag.age = age
	var arcana := skills.level("arcana")
	var id := powers.picked
	var left := powers.waiting(id)
	hud.set_power(true, "%d" % ceili(left) if left > 0.0 else Powers.title(id, age, true), powers.problem(id, research, arcana) == "", powers.power, powers.full(arcana))


## Uses one of the powers, if it can be used here and now.
func use_power(id: String) -> void:
	if hud.blocked or build.active:
		return
	var arcana := skills.level("arcana")
	var why := powers.problem(id, research, arcana)
	var c: Color = Powers.ALL[id]["colour"] if age < Powers.SCIENCE_AGE else (Powers.ALL[id]["colour"] as Color).lerp(Color(0.4, 0.85, 1.0), 0.45)
	var at := player.global_position
	var target: Creature = null
	var struck := []
	if why == "":
		match id:
			"bolt":
				target = creatures.target_for(at, player.facing(), 16.0)
				why = "Nothing to aim at" if target == null else ""
			"mend":
				why = "You're not hurt" if vitals.health >= Vitals.MAX - 1.0 else ""
			"quake", "storm":
				var reach := 7.0 if id == "quake" else 14.0
				struck = creatures.all().filter(func(cr: Creature) -> bool: return Gatherer._flat_dist(cr.position, at) <= reach)
				why = "There's nothing close enough" if struck.is_empty() else ""
			"growth":
				struck = state.structures.filter(func(s: Dictionary) -> bool:
					return s["type"] == "farm_plot" and state.crop_progress(s) >= 0.0 and state.crop_progress(s) < 1.0 and Gatherer._flat_dist(state.structure_position(s), at) <= 12.0)
				why = "There are no crops growing near you" if struck.is_empty() or cave != null else ""
	if why != "":
		hud.toasts.show_text(why)
		return
	gatherer.stop()
	var xp := powers.use(id)
	match id:
		"bolt":
			player.face_point(target.position)
			player.swing()
			audio.play("zap", 0.9)
			PowerFx.bolt(self, at + Vector3(0, 1.3, 0) + player.facing() * 0.6, target.position + Vector3(0, 0.7, 0), c)
			if target.hurt(Powers.bolt_damage(arcana) * rng.randf_range(0.9, 1.1), at):
				_on_kill(target)
		"mend":
			vitals.health = minf(Vitals.MAX, vitals.health + Powers.mending(arcana))
			audio.play("glow", 0.9)
			PowerFx.motes(self, at, c)
		"quake", "storm":
			audio.play("rumble", 1.0)
			Settings.buzz(80)
			PowerFx.ring(self, at, c, 7.0 if id == "quake" else 14.0, 0.6)
			for cr: Creature in struck:
				if id == "storm":
					PowerFx.lightning(self, cr.position, 14.0 if cave == null else 4.0)
				var hit := Powers.quake_damage(arcana) if id == "quake" else Powers.storm_damage(arcana)
				if cr.hurt(hit * rng.randf_range(0.9, 1.1), at):
					_on_kill(cr)
				elif id == "quake":
					cr.shove(at, 2.5)
		"ward":
			audio.play("glow", 0.9)
			if _shell:
				_shell.queue_free()
			_shell = PowerFx.shell(c)
			player.add_child(_shell)
		"growth":
			audio.play("glow", 0.9)
			for s in struck:
				s["planted"] = float(s["planted"]) - WorldState.GROW_TIME * 0.5
				structures.update_crop(s)
				PowerFx.motes(self, state.structure_position(s), c, 14, 0.8, 1.4)
		"recall":
			audio.play("glow", 1.0)
			leave_cave()
			hud.fade()
			player.global_position = player.spawn_point + Vector3(0, 0.3, 0)
			player.velocity = Vector3.ZERO
			rig.global_position = player.global_position
			chunks.update_now()
			PowerFx.motes(self, player.global_position, c, 40, 1.2, 3.0)
	skills.add_xp("arcana", xp)
	hud.toasts.show_text("+%d Arcana XP" % xp, Color(0.8, 0.7, 1.0))
	_show_power()


## Fires one arrow or bullet at the target: same hit chance and Combat XP as a swing.
func _shoot(r: Dictionary, target: Creature) -> void:
	_attack_cooldown = float(r["cooldown"])
	inventory.remove(r["ammo"], 1)
	_ranged_held = r["id"]
	_ranged_until = Time.get_ticks_msec() + RANGED_SHOW_MS
	player.hold(r["id"])
	player.face_point(target.position)
	player.aim()
	var gun := Combat.is_gun(r["id"])
	audio.play("shot" if gun else "bow", 0.9)
	var hit := rng.randf() <= Combat.hit_chance(skills.level("combat"), int(target.info["level"]))
	var from := player.global_position + Vector3(0, 1.3, 0) + player.facing() * 0.6
	var aim := target.position + Vector3(0, 0.6, 0)
	if not hit:
		aim += Vector3(rng.randf_range(-1.2, 1.2), rng.randf_range(0.3, 1.0), rng.randf_range(-1.2, 1.2))
	var p := Projectile.new()
	add_child(p)
	p.setup(from, aim, gun)
	if gun:
		PixelFx.play(self, "muzzle", from + player.facing() * 0.5, 0.8)
	if hit:
		_hit_fx(target, from.distance_to(aim) / (Projectile.BULLET_SPEED if gun else Projectile.ARROW_SPEED))
	if inventory.count(r["ammo"]) == 0:
		hud.toasts.show_text("That was your last %s" % ItemDB.item_name(r["ammo"]).to_lower())
	if not hit:
		target.miss()
		return
	var dmg := Combat.damage_dealt(float(r["damage"]), skills.level("combat")) * rng.randf_range(0.9, 1.1) * vitals.helped("strong", 1.25) * (1.0 + 0.06 * Perks.rank(skills, "combat", "a"))
	skills.add_xp("combat", int(round(dmg * Combat.XP_PER_DAMAGE)))
	if target.hurt(dmg, player.global_position):
		_on_kill(target)


## A burst of sparks where a blow or shot lands (after delay seconds, for shots in the air).
func _hit_fx(target: Creature, delay: float) -> void:
	var toward := (rig.global_position - target.position).normalized() * 0.5
	PixelFx.play(self, "crit" if rng.randf() < 0.3 else "hit", target.position + Vector3(0, 0.7, 0) + toward, 1.5, delay)


func _on_kill(c: Creature) -> void:
	PixelFx.play(self, "poof", c.position + Vector3(0, 0.2, 0), 2.2, 1.7)   # as the body goes
	audio.play("thud", 0.9)
	if c is Raider:
		adventure.raids.fell(c)
	creatures.on_killed(c)
	kills += 1
	kill_types[c.type] = int(kill_types.get(c.type, 0)) + 1
	var got := []
	var lost := false
	for id in c.info["drops"]:
		var n: int = c.info["drops"][id]
		var left := inventory.add(id, n)
		if left > 0:
			lost = true
		if n - left > 0:
			got.append("+%d %s" % [n - left, ItemDB.item_name(id)])
	if not c is Boss:
		hud.toasts.show_text("%s down! %s" % [c.info["name"], ", ".join(got)], Color(1.0, 0.85, 0.4))
	if lost:
		hud.toasts.show_text("Your bag is full, some of it was left behind")
	_check_guide()


func _on_player_hit(amount: float, by: Creature) -> void:
	if player.is_dodging():
		return
	var dmg := Combat.damage_taken(amount, Combat.armour(inventory), player.blocking) * (Powers.WARD_LETS if powers.ward > 0.0 else 1.0) * vitals.helped("tough", 0.7) * (1.0 - 0.05 * Perks.rank(skills, "combat", "b"))
	vitals.health -= dmg
	audio.play("hurt", 0.9)
	hud.hurt()
	player.flinch()
	rig.kick(0.8)
	gatherer.stop()
	if vitals.health <= 0.0:
		_die("The %s got you" % by.info["name"].to_lower())


## Everything you carry goes into a grave where you fell; you wake up at home.
func _die(reason: String) -> void:
	gatherer.stop()
	if build.active:
		_toggle_build()
	hud.close_panel()
	adventure.stable.get_off()
	leave_cave()   # your things end up by the way in
	var had_items := false
	for slot in inventory.slots:
		if slot != null:
			had_items = true
	var where := player.global_position
	if had_items:
		var grave := state.add_structure("grave", Vector3(where.x, chunks.ground_height(where.x, where.z), where.z), 0.0)
		grave["items"] = inventory.to_data()
		inventory.from_data([])
		structures.add(grave)
	player.global_position = player.spawn_point
	player.velocity = Vector3.ZERO
	vitals.reset()
	vitals.food = 40.0
	player.wake()
	hud.toasts.show_text(reason + ". You wake up at home.", Color(1.0, 0.5, 0.5))
	if had_items:
		hud.guide.say("Ouch. Everything you carried is in a grave where you fell. Look for the white light and tap the grave to get it back.")
	save_game()


func save_game() -> void:
	_autosave = 0.0
	var p := player.global_position if cave == null else _cave_door()   # you come back outside
	SaveGame.save(save_path, {
		"version": SaveGame.VERSION,
		"seed": gen.world_seed,
		"rivers": gen.rivers,
		"player": [p.x, p.y, p.z],
		"time": day_night.time,
		"inventory": inventory.to_data(),
		"gear": inventory.gear.duplicate(),
		"skills": skills.to_data(),
		"vitals": vitals.to_data(),
		"world": state.to_data(),
		"spawn": [player.spawn_point.x, player.spawn_point.y, player.spawn_point.z],
		"village": tribe.to_data(),
		"paths": trodden.to_data(),
		"age": age,
		"research": research.to_data(),
		"powers": powers.to_data(),
		"rush": rush,
		"exchange": exchange.to_data(),
		"guide": guide.to_data(),
		"stats": {"kills": kills, "home": been_home, "rockets": rockets, "kill_types": kill_types, "counts": counts, "trophies": trophies},
		"perks": skills.perks.duplicate(true),
		"quests": quests.to_data(),
		"look": player.look,
	})


## Research moves on, and the power core checks your progress.
func _tick_progress(dt: float) -> void:
	state.explore(player.global_position)
	if vitals.food < 25.0 and not _hungry_told:
		_hungry_told = true
		hud.toasts.show_text("You're getting hungry. Tap some food to eat it", Color(1.0, 0.75, 0.4))
	elif vitals.food > 40.0:
		_hungry_told = false
	_check_trader()
	_check_quests()
	if _has_structure("grand_exchange"):
		exchange.tick(state.clock, _day(), age)
	var needed := Research.building_for(research.current) if research.current != "" else ""
	var has_building := _has_structure(needed) if needed != "" else (_has_structure("fire_circle") or _has_structure("library"))
	var finished := research.tick(dt, tribe.scholars(), has_building)
	var quick := (AdRewards.RUSH_BOOST if rush > 0.0 else 1.0) * (1.0 + 0.08 * Perks.rank(skills, "smithing", "a"))
	gatherer.luck = 2.0 if vitals.potion("luck") else 1.0
	_check_trophies()
	_light_up()
	for up in tribe.village.update_ranks():
		hud.toasts.show_text("%s is now a%s %s!" % [up[0], "n Expert" if up[2] == 1 else " Master", up[1]], Color(1.0, 0.85, 0.4))
		var body := tribe.node_for(up[0])
		if body:
			body.update_label()
			body.cheer()
	rush = maxf(0.0, rush - dt)
	for st in state.structures:
		if Machine.is_machine(st["type"]) and Machine.tick(st, dt, Machine.boost(st, state) * quick):
			structures.update_machine(st)
			if work_panel.visible and work_panel.machine == st:
				work_panel.refresh()
			audio.play("machine_done", 0.8, 0.0)
			hud.toasts.show_text("Your %s has finished" % BuildPieces.PIECES[st["type"]]["name"].to_lower(), Color(1.0, 0.85, 0.4))
	if finished != "":
		var node := Research.node(finished)
		audio.play("chime", 0.9, 0.0)
		hud.toasts.show_text("Research done: %s!" % node["name"], Color(1.0, 0.85, 0.4))
		var gained := Powers.ORDER.filter(func(p: String) -> bool: return Powers.ALL[p]["needs"] == finished)
		var more := ""
		if not gained.is_empty():
			more = " It wakes a power in you too: %s. Look in Bag, Powers." % " and ".join(gained.map(func(p: String) -> String: return Powers.title(p, age)))
		hud.guide.say("%s learned! %s%s" % [node["name"], node["text"], more])
		hud.build_bar.refit()
		if research_panel.visible:
			research_panel.refresh()
	_check_guide()


func _check_guide() -> void:
	if guide.update(_guide_facts()) > 0:
		_step_key = next_step().get("key", "")
		hud.guide.say("%s %s" % [guide.praise(), hint()])
		return
	# After the Stone Age the power core works out what's next, and speaks up when that changes.
	_step_wait -= 1
	if _step_wait > 0:
		return
	_step_wait = 4
	var step := next_step()
	if not step.is_empty() and step["key"] != _step_key:
		_step_key = step["key"]
		hud.guide.say(step["text"])


## The next thing to do in this age, or {} while the Stone Age goals are still going.
func next_step() -> Dictionary:
	if guide.index < Guide.GOALS.size():
		return {}
	return NextStep.plan(age, research, time_machine(), inventory, state, tribe.village.villagers.size(),
		Village.room(state, age), _has_structure, been_home)


func hint() -> String:
	var step := next_step()
	return guide.hint() if step.is_empty() else step["text"]


func _guide_facts() -> Dictionary:
	var tm := time_machine()
	var stock := Cost.stock(inventory, state)
	return {
		"axe": _total(stock, ["flint_axe", "stone_axe"]),
		"log": int(stock.get("log", 0)),
		"campfire": _count_structures("campfire"),
		"totem": _count_structures("totem"),
		"villagers": tribe.village.villagers.size(),
		"fire_circle": _count_structures("fire_circle"),
		"researched": research.done.size() + (1 if research.current != "" else 0),
		"weapon": _total(stock, ["wooden_club", "flint_spear", "stone_club"]),
		"kills": kills,
		"armour": _total(stock, ["hide_hood", "hide_vest", "hide_leggings"]),
		"ember_lore": 1 if research.is_done("ember_lore") else 0,
		"ember_shards": int(stock.get("ember_shard", 0)) + (3 if research.is_done("ember_core") or research.current == "ember_core" else 0),
		"ember_core_research": 1 if research.is_done("ember_core") else 0,
		"core_step": Ages.part_step(tm, "ember_core"),
		"age": age,
	}


static func _total(stock: Dictionary, ids: Array) -> int:
	var n := 0
	for id in ids:
		n += int(stock.get(id, 0))
	return n


## Everything the quest board needs to know.
func quest_ctx() -> Dictionary:
	var names := tribe.village.villagers.map(func(v): return v["name"])
	return Quests.context(inventory, state, skills, research, age, kill_types, _count_structures, names)


## New jobs each morning, and a nudge when one is ready to hand in.
func _check_quests() -> void:
	var ctx := quest_ctx()
	if quests.fill(_day(), ctx, rng) > 0 and village_panel.visible:
		village_panel.refresh()
	for q in quests.list:
		if not q["told"] and Quests.is_done(q, ctx):
			q["told"] = true
			audio.play("chime", 0.6, 0.0)
			hud.toasts.show_text("Job done: see %s at the totem" % q["giver"], Color(1.0, 0.9, 0.5))


## Reward ads, on a phone that can show them. Without them no ad button is ever drawn.
func _start_ads() -> void:
	ads = AdMob.create()
	Ads.provider = ads
	if ads == null:
		return
	add_child(ads)
	var wait := AdWait.new()
	add_child(wait)
	ads.waiting.connect(func(on: bool) -> void: wait.visible = on)
	wait.cancelled.connect(ads.cancel)


## Offers an ad; reward runs only if it was watched to the end.
func _watch(reward: Callable) -> void:
	Ads.show(func() -> void:
		reward.call()
		save_game()
		_refresh_offers(), func(why: String) -> void:
			hud.toasts.show_text(why, Color(1.0, 0.85, 0.6))
			_refresh_offers())


func _refresh_offers() -> void:
	hud.bag.refresh()
	for p in [research_panel, work_panel, village_panel]:
		if p.visible:
			p.refresh()


func _hurry_ad() -> void:
	var topic := research.current
	_watch(func() -> void:
		if research.current == topic:
			research.halve()
			hud.toasts.show_text("Half the time gone from %s!" % Research.node(topic)["name"], Color(0.7, 1.0, 0.7))
		else:
			_thank_you())


## The thing they watched for finished by itself meanwhile, so nobody goes without.
func _thank_you() -> void:
	var items := AdRewards.crate("building", age)
	_hand_back(items)
	hud.toasts.show_text("That finished by itself, so have %s instead" % AdRewards.text(items), Color(0.7, 1.0, 0.7))


func _supply_ad(kind: String) -> void:
	if kind == "rush":
		_watch(func() -> void:
			rush = AdRewards.RUSH
			hud.toasts.show_text("Workshops at double speed for %d minutes!" % int(AdRewards.RUSH / 60.0), Color(0.7, 1.0, 0.7)))
		return
	if kind == "plan":
		var g := AdRewards.nearest_plan(state, player.global_position)
		if g.is_empty():
			return
		var help := AdRewards.building_help(g)
		_watch(func() -> void: _help_build(g, help))
		return
	var items := AdRewards.crate(kind, age)
	_watch(func() -> void:
		_hand_back(items)
		audio.play("chime", 0.8, 0.0)
		hud.toasts.show_text("+ %s" % AdRewards.text(items), Color(0.7, 1.0, 0.7)))


## Puts promised materials into a planned building. What it no longer needs goes in your bag.
func _help_build(g: Dictionary, help: Dictionary) -> void:
	var spare := {}
	var here := state.ghosts.has(g)
	for id in help:
		var used := Ghosts.give(g, id, int(help[id])) if here else 0
		if int(help[id]) > used:
			spare[id] = int(help[id]) - used
	_hand_back(spare)
	if here and Ghosts.is_complete(g):
		_finish_ghost(g)
	elif here:
		structures.refresh_ghost(g)
		hud.toasts.show_text("Delivered! It still needs %s" % Ghosts.missing_text(g), Color(0.7, 1.0, 0.7))
	else:
		hud.toasts.show_text("It's already built, so the materials are in your bag", Color(0.7, 1.0, 0.7))


func _claim_quest(id: int, times := 1) -> void:
	var coins := quests.claim(id, quest_ctx()) * times
	if coins <= 0:
		hud.toasts.show_text("Not done yet")
		return
	var left := inventory.add("coin", coins)
	audio.play("coin", 0.9)
	PixelFx.play(self, "party", player.global_position + Vector3(0, 2.6, 0), 4.0)
	hud.toasts.show_text("+%d coins. Thank you!" % (coins - left), Color(1.0, 0.85, 0.3))
	if left > 0:
		_hand_back({"coin": left})
		hud.toasts.show_text("Your bag is full, so the rest went in the village chests")
	village_panel.refresh()
	save_game()


func _count_structures(type: String) -> int:
	var n := 0
	for s in state.structures:
		if s["type"] == type:
			n += 1
	return n


func _has_structure(type: String) -> bool:
	return _count_structures(type) > 0


func time_machine() -> Dictionary:
	for s in state.structures:
		if s["type"] == "time_machine":
			return s
	return {}


func _study(id: String) -> void:
	var needed := Research.building_for(id)
	if needed != "" and not _has_structure(needed):
		hud.toasts.show_text("Build a %s first" % BuildPieces.PIECES[needed]["name"].to_lower())
		return
	var why := research.can_start(id)
	if why != "":
		hud.toasts.show_text(why)
		return
	if not research.start(id, inventory, state):
		hud.toasts.show_text("You need " + Cost.text(Research.node(id)["cost"]))
		return
	hud.toasts.show_text("Studying %s" % Research.node(id)["name"], Color(1.0, 0.85, 0.4))
	_check_guide()


func _day() -> int:
	return int(state.clock / DayNight.DAY_LENGTH)


## Puts the trader's stall up or takes it down when the day changes.
func _check_trader() -> void:
	var day := _day()
	if day == _trader_day:
		return
	var turned := _trader_day >= 0 and Weather.season_name(state.clock) != Weather.season_name(state.clock - DayNight.DAY_LENGTH)
	if turned:
		hud.toasts.show_text("%s is here" % Weather.season_name(state.clock).capitalize(), Color(0.8, 1.0, 0.8))
	_trader_day = day
	var totem := Village.totem(state)
	if totem.is_empty():
		return
	var result := Trader.update(state, day, age, state.structure_position(totem))
	if result == "":
		return
	if result == "arrived":
		structures.add(Trader.stall(state))
		hud.toasts.show_text("A travelling trader has set up a stall by the totem", Color(1.0, 0.9, 0.6))
	else:
		structures.rebuild()
		hud.toasts.show_text("The trader packed up and moved on", Color(1.0, 0.9, 0.6))


func _trade(index: int) -> void:
	var list: Array = Trader.MARKET if trade_panel.market else Trader.offers(_day())
	if index < 0 or index >= list.size():
		return
	if Trader.trade(list[index], inventory):
		audio.play("coin", 0.9)
		hud.toasts.show_text("Swapped!", Color(0.7, 1.0, 0.7))
	else:
		hud.toasts.show_text("Not enough, or your bag is full")


func _start_machine(recipe: String) -> void:
	var m: Dictionary = work_panel.machine
	if Machine.start(m, recipe, inventory, skills):
		structures.update_machine(m)
		audio.play("machine_start", 0.8)
		hud.toasts.show_text("Started: %s" % ItemDB.item_name(Smelting.outputs(recipe).keys()[0]), Color(1.0, 0.85, 0.4))
	else:
		hud.toasts.show_text(Machine.why_not(m, recipe, inventory, skills))


func _collect_machine() -> void:
	var r := Machine.collect(work_panel.machine, inventory)
	if not r["taken"].is_empty() and rng.randf() < 0.12 * Perks.rank(skills, "smithing", "b"):
		var bonus: String = r["taken"].keys()[0]
		if inventory.add(bonus, 1) == 0:
			hud.toasts.show_text("+1 %s: not a scrap wasted" % ItemDB.item_name(bonus), Color(0.7, 1.0, 0.7))
	if r["taken"].is_empty():
		hud.toasts.show_text("Your bag is full")
		return
	if int(r["xp"]) > 0:
		skills.add_xp(r["xp_skill"], int(r["xp"]))
		hud.toasts.show_text("+%d %s XP" % [int(r["xp"]), str(r["xp_skill"]).capitalize()], Color(0.7, 1.0, 0.7))


## A factory machine switches to a new recipe; whatever it was holding comes back to you.
func _pick_factory_recipe(id: String) -> void:
	var m: Dictionary = factory_panel.machine
	var back := Factory.set_recipe(m, id)
	var kept := _hand_back(back)
	if not kept.is_empty():
		m["buf"] = kept   # no room anywhere: it stays inside, and comes back when it's removed or switched again
		hud.toasts.show_text("No room for everything it held: the rest stays inside the machine")
	structures.update_factory(m)
	hud.toasts.show_text("Now making %s" % Factory.text(Factory.recipe(id)).to_lower(), Color(1.0, 0.85, 0.4))


func _take_factory() -> void:
	var got := Factory.collect(factory_panel.machine, inventory)
	if got.is_empty():
		hud.toasts.show_text("Your bag is full")
		return
	var parts := []
	for id in got:
		parts.append("+%d %s" % [got[id], ItemDB.item_name(id)])
	hud.toasts.show_text(", ".join(parts), Color(0.7, 1.0, 0.7))


## Puts items in your bag, and what doesn't fit into the village chests. Returns what fitted nowhere.
func _hand_back(items: Dictionary) -> Dictionary:
	var kept := {}
	for id in items:
		var left := inventory.add(id, int(items[id]))
		if left > 0:
			left = Village.deliver(state, id, left)
		if left > 0:
			kept[id] = left
	return kept


func _give_step() -> void:
	var tm := time_machine()
	var part := Ages.part_for(age)
	var why := Ages.hand_in_problem(tm, part, inventory, state, research)
	if why != "" or not Ages.hand_in(tm, part, inventory, state, research):
		hud.toasts.show_text(why if why != "" else "You don't have everything yet")
		return
	structures.refresh(tm)
	audio.play("place", 1.0, 0.0)
	var step := Ages.part_step(tm, part)
	if Ages.part_complete(tm, part):
		hud.toasts.show_text("The %s is complete!" % Ages.part_name(part), Color(1.0, 0.7, 0.3))
	else:
		hud.toasts.show_text("%s step %d done" % [Ages.part_name(part), step], Color(1.0, 0.85, 0.4))
	machine_panel.refresh()
	_check_guide()
	save_game()


func _age_up() -> void:
	var tm := time_machine()
	if not Ages.can_age_up(tm, tribe.village.villagers.size(), age):
		hud.toasts.show_text("Not ready yet")
		return
	age += 1
	audio.play("age_up", 1.0, 0.0)
	hud.close_panel()
	structures.refresh(tm)
	_apply_age_looks()
	player.gesture("cheer")
	tribe.celebrate()
	for k in 6:
		PixelFx.play(self, "party", player.global_position + Vector3(rng.randf_range(-8, 8), rng.randf_range(5, 10), rng.randf_range(-8, 8)), 7.0, k * 0.45)
	hud.age_overlay.play(Ages.age_name(age), "Your tribe has learned more than any people before them. The machine hums with new power.")
	_check_guide()
	_step_key = next_step().get("key", "")
	hud.guide.say(hint())
	save_game()


## The end of the story: go home, or stay with your tribe. Either way you can carry on building.
func _go_home() -> void:
	if not Ages.can_go_home(time_machine(), age):
		hud.toasts.show_text("The machine isn't ready yet")
		return
	hud.close_panel()
	adventure.story.ask_ending()


## The town grows up with you: a new town centre and new clothes now; homes are rebuilt over the next while.
func _apply_age_looks() -> void:
	structures.age = age
	tribe.age = age
	var totem := Village.totem(state)
	if not totem.is_empty():
		structures.refresh(totem)
	for s in state.structures:
		if s["type"] == "bed":
			structures.refresh(s)
	tribe.restyle_villagers()


## The crashed time machine sits near the start. Older saves get it on first load, on clear ground.
func _place_wreck() -> void:
	if not time_machine().is_empty():
		return
	var spot := _wreck_spot()
	var tm := state.add_structure("time_machine", spot, 0.6)
	tm["parts"] = {}
	_clear_ground(Rect2(spot.x - 3.5, spot.z - 3.5, 7.0, 7.0))
	structures.add(tm)


func _wreck_spot() -> Vector3:
	for r in WRECK_RINGS:
		for k in 12:
			var a := k * TAU / 12.0 + 0.3
			var x: float = cos(a) * r
			var z: float = sin(a) * r
			var h := gen.height(x, z)
			if h < WorldGen.SEA_LEVEL + 0.6:
				continue
			var flat := true
			for c in [Vector2(-2.5, -2.5), Vector2(2.5, -2.5), Vector2(-2.5, 2.5), Vector2(2.5, 2.5)]:
				var hc := gen.height(x + c.x, z + c.y)
				if absf(hc - h) > 1.2 or hc < WorldGen.SEA_LEVEL + 0.3:
					flat = false
			if not flat:
				continue
			var clear := true
			for s in state.structures:
				if Gatherer._flat_dist(state.structure_position(s), Vector3(x, 0, z)) < 9.0:
					clear = false
					break
			if clear:
				return Vector3(x, h, z)
	return Vector3(12.0, gen.height(12.0, 0.0), 0.0)


## Removes props in an area for good, whether or not their chunks are loaded.
func _clear_ground(area: Rect2) -> void:
	var size := ChunkManager.CHUNK_SIZE
	var from := Vector2i(floori(area.position.x / size), floori(area.position.y / size))
	var to := Vector2i(floori(area.end.x / size), floori(area.end.y / size))
	for cz in range(from.y, to.y + 1):
		for cx in range(from.x, to.x + 1):
			var props := gen.props_for_chunk(cx, cz, size)
			var ch: Chunk = chunks.get_chunk(Vector2i(cx, cz))
			for id in props.size():
				var p: Vector3 = props[id]["pos"]
				if area.grow(0.6).has_point(Vector2(p.x, p.z)):
					state.depleted[WorldState.key(Vector2i(cx, cz), id)] = state.clock + WorldState.CLEARED
					if ch:
						ch.cleared[id] = true
						ch.hidden[id] = true
			if ch:
				ch.rebuild_props()


## The axe or pick lands: a knock, and chips flying back at you.
func _on_struck(at: Vector3) -> void:
	if player.mark.is_empty():
		return
	var wood := player.work_kind == "chop"
	audio.play("chop" if wood else "mine", 0.85)
	gatherer.land_blow()
	Effects.burst(self, "chips" if wood else "grit", at, player.mark.get("out", Vector3.UP))


## One sound for each kind of work, played when a gather or craft pays out XP.
func _on_xp_sound(skill: String, _amount: int) -> void:
	match skill:
		"woodcutting", "mining":
			pass      # heard as each blow lands
		"fishing":
			audio.play("splash", 0.6)
		_:
			audio.play("pick", 0.8)


func _on_volume_changed(level: String) -> void:
	Settings.set_audio_level(level)
	audio.set_level(level)
	audio.play("click", 1.0, 0.0)


func _on_view_changed(q: String) -> void:
	Settings.set_view_quality(q)
	chunks.view_radius = Settings.view_radius()
	_apply_quality()


## Low turns off grass, smooth edges and glow for older phones; high has thicker grass.
func _apply_quality() -> void:
	var q := Settings.view_quality()
	Settings.quality_now = q
	Grass.density = Grass.PER_CHUNK[q]
	RenderingServer.directional_soft_shadow_filter_set_quality({"low": RenderingServer.SHADOW_QUALITY_HARD, "medium": RenderingServer.SHADOW_QUALITY_SOFT_LOW, "high": RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM}[q])
	day_night.sun.shadow_blur = 1.4 if q != "high" else 2.0
	if weather:
		weather.set_quality(q)
	# The world is drawn a little smaller than the screen and scaled up (buttons and text stay sharp):
	# on a phone's fine screen it's hard to see, and it saves the graphics chip a third of its work.
	get_viewport().scaling_3d_scale = {"low": 0.6, "medium": 0.8, "high": 1.0}[q]
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED if q == "low" else Viewport.MSAA_2X
	var env := day_night.environment
	env.glow_enabled = q != "low"
	env.glow_intensity = 0.7
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.1
	# The far edge of the world fades into the sky.
	var edge := Settings.view_radius() * ChunkManager.CHUNK_SIZE
	env.fog_depth_begin = edge * 0.25
	env.fog_depth_end = edge * 1.02


func _new_world() -> void:
	SaveGame.delete(save_path)
	get_tree().paused = false
	get_tree().reload_current_scene()


func _exit_tree() -> void:
	world_map.finish()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and hud:
		if build.active:
			_toggle_build()
		elif not hud.go_back():
			hud.open_menu()
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		if player and gen:
			save_game()


func _add_environment() -> void:
	var sky := Sky.new()
	sky.sky_material = Shaders.material("sky")
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL   # nothing reads the sky's reflections
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 4.0
	env.tonemap_exposure = 1.08
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.06
	env.adjustment_saturation = 1.12
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_depth_curve = 2.2
	env.fog_sky_affect = 0.0
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 60.0
	sun.directional_shadow_split_1 = 0.25
	sun.shadow_blur = 1.4
	add_child(sun)
	var moon := DirectionalLight3D.new()
	add_child(moon)
	day_night = DayNight.new()
	day_night.sun = sun
	day_night.moon = moon
	day_night.environment = env
	day_night.sky_material = sky.sky_material
	_apply_quality()
	add_child(day_night)
	day_night.apply()
