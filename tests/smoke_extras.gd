extends SceneTree
## Copy, paste and undo; waystones; a caravan; the cauldron; choosing what to cook; reeling in a fish;
## diving for a chest; perks and trophies: all in the real game.

const SAVE := "user://smoke_extras.json"
var m
var f := 0
var bad := 0
var stage := 0
var wait := 0
var n := 0
var spot := Vector3.ZERO


func _initialize() -> void:
	SaveGame.delete(SAVE)
	SaveGame.save(SAVE, {"seed": 515, "time": 0.4, "look": {}, "guide": [], "age": 5, "rivers": true})
	m = load("res://scenes/main.tscn").instantiate()
	m.save_path = SAVE
	root.add_child(m)


func _check(ok: bool, what: String) -> void:
	if not ok:
		bad += 1
		print("FAIL ", what)


func _go(p: Vector3, up := 1.0) -> void:
	m.player.global_position = p + Vector3(0, up, 0)
	m.player.velocity = Vector3.ZERO
	m.chunks.update_now()


func _next(frames := 0) -> void:
	stage += 1
	wait = frames


func _panel():
	var l: Array = m.hud.get_children().filter(func(c) -> bool: return c is ChoicePanel and c.visible and not c.is_queued_for_deletion())
	return l[-1] if not l.is_empty() else null


func _put(type: String, x: float, z: float) -> Dictionary:
	var s = m.state.add_structure(type, Vector3(x, m.chunks.ground_height(x, z), z), 0.0)
	m.structures.add(s)
	return s


func _process(_d: float) -> bool:
	f += 1
	if f < 10:
		return false
	if wait > 0:
		wait -= 1
		return false
	m.vitals.health = 100.0
	var b = m.build
	match stage:
		0:   # copy a little yard and paste it further on
			m._clear_ground(Rect2(-30, -30, 60, 60))
			_go(Vector3(2, m.chunks.ground_height(2, 6), 6))
			for x in [1.0, 3.0]:
				_put("chest", x, 1.0)
			_put("campfire", 2.0, 2.6)
			_put("fence", 1.0, 0.0)
			n = m.state.structures.size()
			m._toggle_build()
			m._on_build_bar("copy")
			b.mark_from = Vector3(1, 0, 1)
			m.rig.yaw = 0.0
			_next(5)
		1:
			m._on_action()
			_check(m.layouts().size() == 1 and m.layouts()[0]["items"].size() == 3, "two chests and a fence are copied (%s)" % str(m.layouts()))
			_check(b.copying == "paste", "and are in hand")
			m.inventory.add("log", 4)
			_go(Vector3(14, m.chunks.ground_height(14, 14), 14))
			_next(5)
		2:
			m._on_action()
			_check(m.state.structures.size() == n + 1 and m.state.ghosts.size() == 2, "one built, two planned (%d, %d)" % [m.state.structures.size() - n, m.state.ghosts.size()])
			_check(m.inventory.count("log") == 0, "and paid for")
			m._on_build_bar("undo")
			_check(m.state.structures.size() == n and m.state.ghosts.is_empty() and m.inventory.count("log") == 4, "undo takes it all back")
			m._on_build_bar("chest")
			_next(3)
		3:
			m._on_action()
			_check(m.state.structures.size() == n + 1, "a chest is built")
			m._on_build_bar("remove")
			_next(3)
		4:
			m._on_action()
			_check(m.state.structures.size() == n, "and removed")
			m._on_build_bar("undo")
			_check(m.state.structures.size() == n + 1 and m.inventory.count("log") == 0, "undo puts it back")
			m._toggle_build()
			var a := _put("waystone", 10, 10)
			var far := _put("waystone", 160, 40)
			m.adventure.travel.use_stone(a)
			_check(_panel() != null, "somewhere to go")
			_panel().picked.emit("0")
			_check(Gatherer._flat_dist(m.player.global_position, m.state.structure_position(far)) < 4.0, "you hop there")
			_check(m.places().filter(func(x): return x["kind"] == "waystone").size() == 2, "both on the map")
			var post := _put("caravan_post", 170, 40)
			m.inventory.add("log", 30)
			m.inventory.add("hide", 6)
			m.adventure.travel.use_post(post)
			_panel().picked.emit("coast")
			_check(post.has("trip") and m.inventory.count("log") == 0, "a caravan sets off")
			post["trip"]["robbed"] = false
			m.adventure.travel.use_post(post)
			_check(post.has("trip"), "it is still away")
			m.state.clock += 1000.0
			_next(80)
			set_meta("post", post)
		5:
			var post: Dictionary = get_meta("post")
			_check(post["trip"].get("told", false), "you hear when it's back")
			m.adventure.travel.use_post(post)
			_check(m.inventory.count("coin") >= 60 and not post.has("trip") and int(m.counts["caravan"]) == 1, "and unload it")
			m.inventory.add("firebloom", 3)
			m._choose_potion()
			_panel().picked.emit("potion_might")
			_check(m.inventory.count("potion_might") == 1, "a potion is brewed")
			_panel().closed.emit()
			for i in Inventory.SIZE:
				if m.inventory.slots[i] != null and m.inventory.slots[i]["id"] == "potion_might":
					m.use_slot(i)
					break
			_check(m.vitals.potion("might") and m.inventory.count("potion_might") == 0, "and drunk")
			# more than one thing to cook
			var fire := _put("campfire", 158, 46)
			_go(m.state.structure_position(fire) + Vector3(1.2, 0, 0))
			m.inventory.add("raw_meat", 2)
			m.inventory.add("carrot", 3)
			m.skills.add_xp("cooking", Skills.xp_for_level(20))
			m._refresh_target()
			m._on_action()
			_check(_panel() != null, "it asks what to cook")
			_panel().picked.emit("carrot_soup")
			_check(m.gatherer.busy and m.gatherer.dish == "carrot_soup", "soup it is")
			_next(200)
		6:
			_check(m.inventory.count("carrot") == 0, "the carrots went in")
			m.gatherer.stop()
			_check(Perks.waiting(m.skills, "cooking") == 2, "two perks to choose")
			m._choose_perk("cooking")
			_panel().picked.emit("b")
			_check(m.vitals.hearty > 1.2 and Perks.waiting(m.skills, "cooking") == 1, "one chosen")
			m.tally("log", 30)
			m._check_trophies()
			_check(m.trophies.has("axe") and m.trophies.has("bronze"), "trophies are won")
			var shelf := _put("trophy_wall", 150, 46)
			m._tick_progress(0.1)
			_check(shelf["won"].size() == m.trophies.size(), "and stand on the shelf")
			m._use_structure(shelf)
			_check(m.journal.visible, "which opens the list")
			m.journal.closed.emit()
			# fishing
			for r in range(2, 40):
				var found := false
				for cx in range(-r, r + 1):
					for p in m.gen.props_for_chunk(cx, r, 32.0):
						if p["type"] == "fishing_spot":
							spot = p["pos"]
							found = true
					if found:
						break
				if found:
					break
			m.inventory.add("fishing_net", 1)
			var dry := spot
			for k in 16:
				var q := spot + Vector3(cos(k * TAU / 16.0), 0, sin(k * TAU / 16.0)) * 2.8
				if m.gen.height(q.x, q.z) > m.gen.height(dry.x, dry.z):
					dry = q
			_go(Vector3(dry.x, maxf(m.gen.height(dry.x, dry.z), -1.0), dry.z), 0.6)
			m.gatherer.reel = true
			_next(20)
		7:
			m._refresh_target()
			_check(m._target.get("type", "") == "fishing_spot", "by the water (%s)" % str(m._target.get("type")))
			m._on_action()
			_check(m.fishing.stage == "wait", "the line is in")
			m.fishing.step(5.0, false)
			m._on_action()
			_check(m.fishing.stage == "reel", "strike!")
			for i in 4000:
				if m.fishing.stage != "reel":
					break
				m.fishing.step(1.0 / 60.0, m.fishing.mark + m.fishing._speed * 0.35 < m.fishing.spot)
			_check(int(m.counts.get("catch", 0)) == 1 and m.inventory.count("raw_fish") + m.inventory.count("silver_trout") + m.inventory.count("river_salmon") >= 1, "a fish is landed")
			_check(m.gatherer.busy, "and the line goes back in")
			m.gatherer.stop()
			_check(m.fishing.stage == "", "until you stop")
			_next(120)
		8:
			var d = m.adventure.depths
			if d._found.is_empty():
				return false
			spot = d._found[0]
			_go(Vector3(spot.x + 1.0, 0, spot.z), -1.0)
			_next(60)
		9:
			_check(m.player.afloat(), "afloat over a wreck (%.2f)" % m.player.global_position.y)
			_check(m.adventure.better({}).get("label", "") == "Dive", "it offers a dive")
			m.hud.dodge_pressed.emit()
			_check(m.player.diving, "down you go")
			_next(420)
		10:
			var d = m.adventure.depths
			_check(m.player.global_position.y < spot.y + 2.5, "to the bottom (%.1f of %.1f)" % [m.player.global_position.y, spot.y])
			_check(d.breath < d.most() - 3.0, "holding your breath")
			var t: Dictionary = d.target(m.player.global_position)
			_check(t.get("label", "") == "Open", "the chest is there")
			if not t.is_empty():
				d.use(t)
			_check(m.inventory.count("pearl") >= 1 and int(m.counts.get("sunken", 0)) == 1, "with pearls in it")
			m.player.diving = false
			_next(420)
		11:
			# a tree comes down, armour shows, a wall goes up behind scaffolding, and a picture can be taken
			var before: int = m.get_children().filter(func(c) -> bool: return c is Felling).size()
			var ch = null
			var tree := -1
			_go(Vector3(60, m.gen.height(60, 60), 60))
			for c in m.chunks._chunks.values():
				for i in c.props.size():
					if tree < 0 and Harvest.rule(c.props[i]["type"]).get("skill", "") == "woodcutting" and not c.hidden.has(i):
						ch = c
						tree = i
			m.gatherer.felled.emit({"chunk": ch.coord, "id": tree})
			_check(m.get_children().filter(func(c) -> bool: return c is Felling).size() == before + 1, "a tree falls")
			m.inventory.add("iron_helm", 1)
			m.inventory.add("iron_cuirass", 1)
			m._refresh_target()
			_check(m.player._pieces.size() > 4, "armour is on show")
			m.inventory.take_off("head")
			m.inventory.take_off("body")
			m._refresh_target()
			_check(m.player._pieces.is_empty(), "and comes off")
			var w := _put("wall", 70, 60)
			m._dust(w)
			_check(m.structures._nodes[m.structures._id(w)].get_children().any(func(c) -> bool: return c is Scaffold), "scaffolding")
			m.hud.menu.photo_requested.emit()
			var ph = m.get_children().filter(func(c) -> bool: return c is PhotoMode)
			_check(ph.size() == 1 and not m.hud.visible, "photo mode clears the screen")
			ph[0]._pose()
			ph[0]._close()
			_check(m.hud.visible and not m.hud.blocked, "and brings it back")
			_next(200)
		12:
			_check(not m.structures._nodes.values().any(func(n) -> bool: return n.get_children().any(func(c) -> bool: return c is Scaffold)), "the scaffolding comes down")
			_go(spot + Vector3(1, 0, 0), 4.0)
			_next(60)
		13:
			_check(m.player.global_position.y > -2.2, "and back up for air (%.1f)" % m.player.global_position.y)
			m.save_game()
			var s: Dictionary = SaveGame.load(SAVE)
			_check(s["perks"]["cooking"] == ["b"] and s["stats"]["trophies"].size() >= 2 and s["world"]["adventure"]["layouts"].size() == 1, "all saved")
			_next()
		_:
			print("SMOKE OK" if bad == 0 else "SMOKE FAILED")
			m.queue_free()
			quit(bad)
			return true
	return false
