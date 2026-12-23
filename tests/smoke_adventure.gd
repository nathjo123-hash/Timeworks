extends SceneTree
## Bosses, pets, rides, pens, raids, treasure islands and the Moon, in the real game.

const SAVE := "user://smoke_adventure.json"
var m
var f := 0
var bad := 0
var boss
var stage := 0
var wait := 0
var crop := {}


func _initialize() -> void:
	Settings._cache["raids"] = "on"
	SaveGame.delete(SAVE)
	SaveGame.save(SAVE, {"seed": 515, "time": 0.4, "look": {}, "guide": [], "age": 4, "rivers": true, "stats": {"home": true}})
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


func _process(_d: float) -> bool:
	f += 1
	if f < 10:
		return false
	if wait > 0:
		wait -= 1
		return false
	m.vitals.health = 100.0
	var a = m.adventure
	var p: Vector3 = m.player.global_position
	match stage:
		0:   # a boss stands up, and beating it pays once
			_check(a.places().filter(func(x): return x["kind"] == "boss").size() == 4, "four great enemies on the map in age 4")
			_go(a.bosses.lair("mammoth") + Vector3(9, 0, 0))
			_next(60)
		1:
			boss = m.creatures.boss
			_check(boss != null and boss.type == "mammoth", "Old Tusker is in his ring")
			_next(500)
		2:
			_check(boss.fighting(), "it fights you (%s)" % boss.mode)
			_check(boss._next > 0, "it used a special move")
			_check(m.adventure.bosses.bar.visible, "its health is on show")
			boss.hurt(9999.0, p)
			m._on_kill(boss)
			_check(m.inventory.count("tusker_cloak") == 1, "you got the cloak")
			_check(m.state.beaten.has("mammoth"), "it is remembered")
			_check(not Bosses.reward(m.state, "mammoth").has("tusker_cloak"), "the prize comes once")
			_go(Vector3(0, m.gen.height(0, 0), 0))
			_next(30)
		3:   # taming
			for c in m.creatures.all():
				c.mode = "dead"
			var w = m.creatures.spawn("dire_wolf", p + Vector3(2, 0, 0))
			w.cid = 77
			w.hp = 10.0
			m._refresh_target()
			_check(m._target.get("label", "") == "Tame" and m._target["problem"] != "", "a tired wolf can be tamed, with meat")
			m.inventory.add("raw_meat", 3)
			m._on_action()
			_check(is_instance_valid(a.stable.pet), "the wolf is yours")
			var h = m.creatures.spawn("horse", p + Vector3(2, 0, 1))
			m.inventory.add("wheat", 30)
			m._refresh_target()
			m._on_action()
			_check(a.stable.rides().has("horse"), "the horse is yours")
			var e = m.creatures.spawn("bandit", p + Vector3(-6, 0, 0))
			e.angry = true
			e.mode = "chase"
			boss = e
			_next(200)
		4:
			_check(not is_instance_valid(boss) or boss.hp < 45.0, "your wolf bites the bandit")
			a.stable._here_t = -1000
			a.stable.press()
			_check(a.stable.riding and m.player.riding == "saddle", "in the saddle")
			_check(m.player.ride_speed > 1.5, "and quick")
			a.stable.press()
			_check(not a.stable.riding and m.player.ride_speed == 1.0, "back on foot")
			m.inventory.add("motorcar", 1)
			for i in m.inventory.slots.size():
				if m.inventory.slots[i] != null and m.inventory.slots[i]["id"] == "motorcar":
					m.use_slot(i)
			_check(a.stable.rides().has("car") and m.inventory.count("motorcar") == 0, "the car is yours")
			a.stable.get_on("car")
			_next(20)
		5:
			_check(a.stable.riding and m.player.riding == "seat", "at the wheel")
			a.stable.get_off()
			# A pen.
			var pen = m.state.add_structure("animal_pen", Vector3(p.x + 4, m.chunks.ground_height(p.x + 4, p.z), p.z), 0.0)
			m.structures.add(pen)
			crop = pen
			_next(80)
		6:
			var s = m.creatures.spawn("sheep", p + Vector3(-1.5, 0, 0))
			m._refresh_target()
			_check(m._target.get("label", "") == "Lead", "a sheep can be led (%s)" % m._target.get("label", ""))
			m._on_action()
			_check(crop.get("animals", []).size() == 1, "it is in the pen")
			m.state.clock += 500.0
			Pens.grow(crop, m.state.clock)
			_check(int(crop.get("ready", {}).get("wool", 0)) == 2, "it grew wool")
			_check(int(crop["feed"]) == 3, "and ate")
			a.pens.use({"pen": crop})
			_check(m.inventory.count("wool") == 2, "wool in the bag")
			# Crops.
			var plot = m.state.add_structure("farm_plot", p + Vector3(0, 0, -5), 0.0)
			m.structures.add(plot)
			m.inventory.add("carrot_seeds", 1)
			m.gatherer._use_farm(plot)
			_check(plot["crop"] == "carrot", "carrots planted")
			m.state.clock += 2000.0
			m.structures.update_crop(plot)
			m.gatherer._use_farm(plot)
			_check(m.inventory.count("carrot") >= 2, "carrots picked")
			m.inventory.add("cake", 1)
			m.vitals.food = 10.0
			for i in m.inventory.slots.size():
				if m.inventory.slots[i] != null and m.inventory.slots[i]["id"] == "cake":
					m.use_slot(i)
			_check(m.vitals.meal == "quick", "cake makes you quick")
			# A raid.
			var t = m.state.add_structure("totem", p + Vector3(8, 0, 8), 0.0)
			m.structures.add(t)
			for x in [[-3, 0], [3, 0]]:
				m.structures.add(m.state.add_structure("watchtower", p + Vector3(8 + x[0] * 3, 0, 14), 0.0))
			for i in 8:
				m.tribe.force_arrival()
			for v in m.tribe.village.villagers:
				v["quest_done"] = true
				v["job"] = "guard"
			_check(a.raids.ready(), "a raid could come")
			a.raids.start()
			_check(a.raids.party.size() >= 3, "raiders")
			_next(2400)
		7:
			_check(not a.raids.active(), "towers and guards see them off (%d left)" % a.raids.party.size())
			_check(int(a.raids.data()["won"]) == 1, "and the village is safe")
			# To the Moon.
			m.age = 9
			var r = m.state.add_structure("rocket", p + Vector3(-20, 0, 0), 0.0)
			m.structures.add(r)
			m.inventory.add("rocket_fuel", 10)
			_check(a.space.ask(r), "the rocket asks where to")
			a.space._picked("fly")
			_next(60)
		8:
			_check(m.cave is Moon and m.player.weight < 0.5, "on the Moon")
			_check(m.player.is_on_floor(), "standing on it")
			_go(m.cave.site("solar") + Vector3(0, 0, 0))
			for id in ["silicon", "light_alloy", "copper_wire", "glass", "moonstone", "wheat", "steel_plate", "clockwork_gear", "circuit_board", "processor", "rune_shard", "helium"]:
				var chest = m.state.add_structure("chest", Vector3(5, 0, 5), 0.0)
				var inv := Inventory.new()
				inv.add(id, 150)
				chest["items"] = inv.to_data()
			for id in SpaceTrip.ORDER:
				a.space._build(id)
				_check(a.space.has(id), "%s built" % id)
			m.state.clock += 1000.0
			_check(SpaceTrip.made(a.space.base()["drill"], "drill", m.state.clock) == 10, "the drill dug")
			a.stable._here_t = -1000
			_check(a.stable.ready_here() == ["rover"], "the rover is ready")
			a.stable.get_on("rover")
			_next(40)
		9:
			_check(m.adventure.stable.riding, "driving the rover")
			m.leave_cave()
			_check(m.cave == null and m.player.weight == 1.0 and not m.adventure.stable.riding, "home again")
			# An island.
			a.stable.rides()["raft"] = {}
			_next(600)
		10:
			_check(not a.isles._found.is_empty(), "islands found")
			if not a.isles._found.is_empty():
				_go(a.isles._found[0])
			_next(120)
		11:
			var t: Dictionary = a.isles.target(m.player.global_position)
			_check(not t.is_empty(), "treasure here")
			if not t.is_empty():
				var had: int = m.inventory.count("coin")
				a.isles.use(t)
				_check(m.inventory.count("coin") > had, "gold")
			# Out to sea.
			var isle: Vector3 = a.isles._found[0]
			for r in range(20, 90, 3):
				if m.gen.height(isle.x + r, isle.z) < -3.0:
					_go(Vector3(isle.x + r, 0.0, isle.z))
					break
			_next(60)
		12:
			_check(a.stable.by_water(), "in the water")
			a.stable.get_on("raft")
			_next(90)
		13:
			_check(m.player.floating and absf(m.player.global_position.y) < 0.4, "afloat (%.2f)" % m.player.global_position.y)
			a.stable.get_off()
			m.save_game()
			var again := WorldState.new()
			again.from_data(SaveGame.load(SAVE)["world"])
			_check(again.beaten.has("mammoth") and again.adventure["rides"].has("horse") and again.adventure["moon"].has("beacon"), "it is all saved")
			print("SMOKE OK" if bad == 0 else "SMOKE FAILED")
			SaveGame.delete(SAVE)
			quit(1 if bad else 0)
	return false
