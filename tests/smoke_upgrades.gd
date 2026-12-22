extends SceneTree
## Screens and safety in the running game: the back button, the paused menu, the map and pin, calm
## creatures while a screen is open, crafting in bulk, sleeping, and a big town's bodies.

const SAVE := "user://smoke_upgrades.json"
var m
var f := 0
var fails: Array[String] = []
var wolf: Creature
var clock := 0.0


func _initialize() -> void:
	SaveGame.delete(SAVE)
	SaveGame.save(SAVE, {"seed": 515, "look": {}, "age": 2, "time": 0.5, "guide": ["bronze"]})
	m = load("res://scenes/main.tscn").instantiate()
	m.save_path = SAVE
	root.add_child(m)


func _check(ok: bool, what: String) -> void:
	if not ok:
		fails.append(what)


func _process(_d: float) -> bool:
	f += 1
	if f == 10:
		_check(m.hint().contains("writing") or m.hint().contains("Writing"), "Bronze Age advice: " + m.hint())
		_check(m.places().any(func(p): return p["kind"] == "time_machine"), "the time machine is on the compass")
		m.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
		_check(m.hud.menu.visible and paused, "back opens the menu and the world stops")
		clock = m.state.clock
	if f == 20:
		_check(m.state.clock == clock, "nothing moves while the menu is open")
		m.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
		_check(not m.hud.menu.visible and not paused, "back closes it again")
		m.hud.map_pressed.emit()
		_check(m.map_panel.visible and m.hud.blocked, "the map opens")
	if f == 40:
		m.map_panel.pinned.emit(Vector3(50, 0, 60))
		_check(m.places().any(func(p): return p["kind"] == "pin"), "the pin is on the compass")
		_check(m.world_map._pictures.size() > 0, "the map is drawn")
		var p: Vector3 = m.player.global_position
		wolf = m.creatures.spawn("dire_wolf", p + Vector3(1.5, 0, 0))
	if f == 160:
		_check(m.vitals.health >= 99.0, "nothing bites you while a screen is open")
		m.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
		_check(not m.map_panel.visible and not m.hud.blocked, "back closes the map")
		wolf.queue_free()
		for id in {"stick": 6, "flint": 6, "fiber": 6}:
			m.inventory.add(id, 6)
		m.craft("arrow", 6)
		_check(m.inventory.count("arrow") == 0, "bow and arrows still need Weaving")
		m.research.done.append("weaving")
		m.craft("arrow", 6)
		_check(m.inventory.count("arrow") == 30, "six lots of arrows")
		_check(m.skills.xp("crafting") > 0, "Crafting XP by hand")
		var bed: Dictionary = m.state.add_structure("bed", m.player.global_position, 0.0)
		m.structures.add(bed)
		var plot: Dictionary = m.state.add_structure("farm_plot", m.player.global_position + Vector3(4, 0, 0), 0.0)
		m.structures.add(plot)
		m.state.plant(plot, "wheat")
		m.day_night.time = 0.9
		var before: float = m.state.clock
		m._use_structure(bed)
		_check(m.state.clock > before + 300.0, "sleeping passes the night")
		_check(m.state.crop_progress(plot) >= 1.0, "the wheat grew overnight")
		_check(m.places().any(func(q): return q["kind"] == "home"), "your bed is on the compass")
	if f == 170:
		var t: Dictionary = m.state.add_structure("totem", m.player.global_position + Vector3(8, 0, 8), 0.0)
		m.structures.add(t)
		for i in 90:
			m.tribe.force_arrival()
		m.tribe._choose_who_is_out()
		_check(m.tribe.village.villagers.size() == 90 and m.tribe._nodes.size() == VillageManager.MAX_OUT, "90 people, %d out" % m.tribe._nodes.size())
		_check(Village.can_work(m.tribe.village.villagers.back()), "latecomers are ready to work")
		m.tribe.village.villagers.back()["job"] = "builder"
		m.tribe._choose_who_is_out()
		_check(m.tribe.node_for(m.tribe.village.villagers.back()["name"]) != null, "builders are always out")
		m.village_panel.refresh()
		m.hud.open_panel(m.village_panel)
	if f == 200:
		var saved := SaveGame.load(SAVE)
		_check(saved["world"]["seen"].size() >= 18, "the map is saved")
		SaveGame.delete(SAVE)
		print("SMOKE OK" if fails.is_empty() else "SMOKE FAILED: " + "; ".join(fails))
		quit(0 if fails.is_empty() else 1)
	return false
