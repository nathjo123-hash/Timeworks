extends SceneTree
## Goes into a real cave, mines, fights, gets hurt, saves, dies and comes back out.

var m
var f := 0
var bad := 0


func _initialize() -> void:
	SaveGame.delete("user://smoke_caves.json")
	SaveGame.save("user://smoke_caves.json", {"seed": 515, "time": 0.4, "look": {}, "guide": []})
	m = load("res://scenes/main.tscn").instantiate()
	m.save_path = "user://smoke_caves.json"
	root.add_child(m)


func _check(ok: bool, what: String) -> void:
	if not ok:
		bad += 1
		print("FAIL ", what)


func _process(_d: float) -> bool:
	f += 1
	if f == 10:
		var site := {}
		for r in range(0, 7):
			for z in range(-r, r + 1):
				for x in range(-r, r + 1):
					if site.is_empty():
						var c: Dictionary = m.gen.cave_in_region(x, z, 32.0)
						if not c.is_empty() and c["ring"] == 1:
							site = c
		m.player.global_position = site["pos"] + Vector3(sin(site["rot"]), 0.5, cos(site["rot"])) * 3.0
		m.chunks.update_now()
		var t: Dictionary = m.gatherer.find_target(m.player.global_position)
		_check(t.get("type", "") == "cave_mouth", "the cave can be entered: %s" % t.get("type", ""))
		m.gatherer.start(t)
		_check(m.cave != null, "went in")
	if f == 40:
		_check(m.player.global_position.y < -290.0 and m.player.is_on_floor(), "stands on the cave floor (%.1f)" % m.player.global_position.y)
		_check(not m.player.is_swimming(), "isn't swimming")
		_check(not m.creatures.all().is_empty(), "something lives here")
		for c in m.creatures.all():
			_check(c.position.y < -290.0, "it lives down here")
		m._toggle_build()
		_check(not m.build.active, "no building in caves")
		var ore := -1
		for i in m.cave.props.size():
			if str(m.cave.props[i]["type"]).ends_with("_rock"):
				ore = i
		m.inventory.add("iron_pick", 1)
		m.skills.add_xp("mining", 200000)
		m.research.done.append_array(["prospecting", "iron_prospecting", "coal_mining", "ember_lore"])
		m.player.global_position = m.cave.props[ore]["pos"] + Vector3(0.2, 0.5, 0.2)
		var t: Dictionary = m.gatherer.find_target(m.player.global_position)
		_check(str(t.get("type", "")).ends_with("_rock"), "ore in reach")
		m.gatherer.start(t)
		_check(m.gatherer.busy, "mining")
		for i in 80:
			if m.gatherer.busy:
				m.gatherer._gather()
		_check(m.cave.hidden.has(ore), "the ore runs out")
		_check(m.state.is_depleted(m.cave.coord, ore), "and that is remembered")
		m.save_game()
		_check(float(SaveGame.load(m.save_path)["player"][1]) > 0.0, "saves you outside")
		var foe = m.creatures.all()[0]
		m.player.global_position = foe.position + Vector3(0.8, 0.3, 0)
		foe.hurt(9999.0, m.player.global_position)
		m._on_kill(foe)
		_check(m.state.is_slain(m.cave.coord, foe.cid), "a slain guard stays gone")
	if f == 60:
		m._die("Test")
		_check(m.cave == null and m.player.global_position.y > -5.0, "you wake up at home")
		var grave := {}
		for s in m.state.structures:
			if s["type"] == "grave":
				grave = s
		_check(not grave.is_empty() and float(grave["pos"][1]) > 0.0, "your things are outside")
		_check(m.chunks.visible and m.day_night.sun.visible, "the world is back")
		_check(not m.day_night.underground, "daylight is back")
	if f == 90:
		SaveGame.delete("user://smoke_caves.json")
		print("SMOKE OK" if bad == 0 else "SMOKE FAILED")
		quit()
		return true
	return false
