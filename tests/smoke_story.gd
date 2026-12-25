extends SceneTree
## The story in the real game: the core's chapters, a page, a ruin, the family, Silas Crane, and an ending.

const SAVE := "user://smoke_story.json"
var m
var f := 0
var bad := 0
var stage := 0
var wait := 0


func _initialize() -> void:
	SaveGame.delete(SAVE)
	SaveGame.save(SAVE, {"seed": 515, "time": 0.4, "look": {}, "guide": [], "age": 3, "rivers": true})
	m = load("res://scenes/main.tscn").instantiate()
	m.save_path = SAVE
	root.add_child(m)


func _check(ok: bool, what: String) -> void:
	if not ok:
		bad += 1
		print("FAIL ", what)


func _go(p: Vector3) -> void:
	m.player.global_position = p + Vector3(0, 1.0, 0)
	m.player.velocity = Vector3.ZERO
	m.chunks.update_now()


func _next(frames := 0) -> void:
	stage += 1
	wait = frames


func _panels() -> Array:
	return m.hud.get_children().filter(func(c) -> bool: return c is ChoicePanel and c.visible and not c.is_queued_for_deletion())


func _process(_d: float) -> bool:
	f += 1
	if f < 10:
		return false
	if wait > 0:
		wait -= 1
		return false
	m.vitals.health = 100.0
	var s: Story = m.adventure.story
	match stage:
		0:
			_check(s.data()["clues"].has("pulled"), "an older world has the first clue already")
			_check(s.places().filter(func(x): return x["kind"] == "page").size() == 1, "one page on the map")
			_check(s.places().filter(func(x): return x["kind"] == "old_ruin").size() == 1, "one ruin on the map in age 3")
			_go(s.spot("page", 0) + Vector3(1.5, 0, 0))
			_next(90)
		1:
			_check(s.has_said(3, "start"), "the chapter for this age has begun")
			_check(m.adventure.better({}).get("type", "") == "page", "the page can be read")
			m._on_action()
			_check(s.data()["pages"] == [0] and s.data()["clues"].has("ada"), "it is kept, and is a clue")
			_check(_panels().size() == 1, "its words are shown")
			_panels()[0].closed.emit()
			_check(not m.hud.blocked, "and put away")
			_go(s.spot("ruin", 0) + Vector3(0, 0, 2.0))
			_next(90)
		2:
			m._on_action()
			_check(s.data()["ruins"] == [0] and m.inventory.count("rune_shard") == 3, "a ruin tells its story and gives shards")
			_panels()[0].closed.emit()
			var t = m.state.add_structure("totem", Vector3(4, m.chunks.ground_height(4, 4), 4), 0.0)
			m.structures.add(t)
			_go(Vector3(4, m.chunks.ground_height(4, 8), 8))
			_next(90)
		3:
			_check(s.family != null and s.family.who == "Eleri", "Eleri is by the totem")
			s.talk_family()
			_check(_panels().size() == 1 and s.data()["tales"].has("fam3"), "she begins her tale")
			_panels()[0].closed.emit()
			_check(s.claim("fam3"), "three shards is the first step")
			_check(m.inventory.count("rune_shard") == 0 and int(s.data()["tales"]["fam3"]["step"]) == 1, "they are handed over")
			m.time_machine()["parts"] = {"iron_frame": 1}
			_next(90)
		4:
			_check(s.rival != null, "Silas is by the machine")
			m.inventory.add("rune_shard", 5)
			s.talk_rival()
			_panels()[0].picked.emit("yes")
			_check(m.inventory.count("rune_shard") == 2 and m.inventory.count("coin") >= 120 and s.trust() == 1, "a deal is a deal")
			_check(s.rival == null and s.rival_due() == -1, "and he goes")
			m.save_game()
			var back: Dictionary = SaveGame.load(SAVE)["world"]["adventure"]["story"]
			_check(back["pages"].size() == 1 and back["tales"].has("fam3"), "it is all saved")
			for t in ["story", "mystery", "pages", "places", "bosses"]:
				m.journal.show_tab(t)
				_check(m.journal._content.get_child_count() > 0, "journal: " + t)
			s.ending("stay")
			_check(m.been_home and s.data()["endings"] == ["stay"] and m.hud.blocked, "an ending plays")
			_next(10)
		5:
			var card = m.hud.get_children().filter(func(c) -> bool: return c is StoryCards)[0]
			for k in 6:
				card._next()
			_next(80)
			root.set_meta("t", Time.get_ticks_msec())
		6:
			if m.hud.blocked and Time.get_ticks_msec() - int(root.get_meta("t")) < 5000:
				return false
			_check(not m.hud.blocked, "and hands back")
			var o := Opening.new()
			o.main = m
			o.at = m.state.structure_position(m.time_machine())
			m.add_child(o)
			o._t = 8.5
			root.set_meta("o", o)
			_next(60)
		7:
			var o = root.get_meta("o")
			if is_instance_valid(o):
				_check(o._hit or o._t < 8.6, "the machine comes down")
				o.end()
			_check(m.rig.camera.current and m.player.visible, "the camera comes back")
			_next(3)
		_:
			print("SMOKE OK" if bad == 0 else "SMOKE FAILED")
			m.queue_free()
			quit(bad)
			return true
	return false
