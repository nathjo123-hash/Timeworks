class_name Raids
extends Node3D
## Every few days raiders come at dusk. They are seen that morning, so there is time to get ready: guards,
## watchtowers and walls all help. They only come while you are at home, and you can turn them off in the menu.

const FIRST_AGE := 2
const FIRST_FOLK := 6
const GAP := 4               # days between raids, and a day or two more by chance
const DUSK := 0.74
const NEAR := 130.0
const TOWERS := {"watchtower": [22.0, 9.0], "castle_tower": [26.0, 16.0]}   # reach, damage
const WALLS := ["wall", "stone_wall", "castle_wall", "castle_gate", "concrete_wall", "glass_wall", "window_wall", "stone_window", "modern_window", "fence"]
const KEY := Vector2i(-9100, 1)
const LAST := 240.0          # a raid never drags on longer than this

var main: Node3D
var party: Array = []
var stolen := {}
var beaten := 0
var _t := 0.0
var _walls: Array = []
var _towers: Array = []
var _long := 0.0


func data() -> Dictionary:
	var a: Dictionary = main.state.adventure
	if not a.has("raids"):
		a["raids"] = {"next": -1, "won": 0, "told": -1}
	return a["raids"]


static func who(age: int) -> String:
	return "bandit" if age < 5 else ("raider" if age < 8 else "rogue_bot")


static func size_of(age: int, won: int) -> int:
	return clampi(2 + age / 2 + won / 2, 3, 12)


func active() -> bool:
	return not party.is_empty()


func ready() -> bool:
	return Settings.choice("raids") == "on" and main.age >= FIRST_AGE and main.tribe.village.villagers.size() >= FIRST_FOLK and not Village.totem(main.state).is_empty()


func places() -> Array:
	if not active():
		return []
	var c: Vector3 = Vector3.ZERO
	for r in party:
		c += r.position
	return [{"kind": "raid", "pos": c / party.size()}]


func _process(delta: float) -> void:
	_t += delta
	if active():
		_long += delta
		if _t >= 0.25:
			_shoot(_t)
			_t = 0.0
			party = party.filter(func(r) -> bool: return is_instance_valid(r) and r.alive())
			if party.is_empty():
				_over()
			elif _long > LAST:
				for r in party.duplicate():
					got_away(r)
		return
	if _t < 2.0:
		return
	_t = 0.0
	if not ready():
		return
	var d := data()
	var day: int = main._day()
	if int(d["next"]) < 0:
		d["next"] = day + 2
	if day < int(d["next"]):
		return
	var home: bool = main.cave == null and Gatherer._flat_dist(main.player.global_position, main.tribe.totem_position()) < NEAR
	var hour: float = main.day_night.time
	if day > int(d["next"]) and int(d["told"]) != day:   # you were away that night: they try again another day
		d["next"] = day + 1
		return
	if int(d["told"]) != day and hour > 0.28 and hour < DUSK - 0.04:
		d["told"] = day
		main.audio.play("rumble", 0.7)
		main.hud.guide.say("%s have been seen near the village. They'll come at dusk. Have your guards, towers and walls ready, and a good weapon." % name_of(main.age))
	if home and int(d["told"]) == day and hour > DUSK and hour < 0.95:
		start()


static func name_of(age: int) -> String:
	return {"bandit": "Bandits", "raider": "Raiders", "rogue_bot": "Rogue robots"}[who(age)]


func start() -> void:
	var at: Vector3 = main.tribe.totem_position()
	var n := size_of(main.age, int(data()["won"]))
	var way := randf() * TAU
	for tries in 12:   # over dry land
		var ok := true
		for r in [20.0, 35.0, 50.0]:
			if main.gen.height(at.x + cos(way) * r, at.z + sin(way) * r) < WorldGen.SEA_LEVEL + 0.4:
				ok = false
		if ok:
			break
		way += 0.55
	_long = 0.0
	stolen = {}
	beaten = 0
	_walls = []
	_towers = []
	for s in main.state.structures:
		var p: Vector3 = main.state.structure_position(s)
		if Gatherer._flat_dist(p, at) > 70.0:
			continue
		if WALLS.has(s["type"]):
			_walls.append(BuildGrid.footprint(s["type"], p, float(s.get("rot", 0.0))).grow(0.35))
		elif TOWERS.has(s["type"]):
			_towers.append({"pos": p, "reach": TOWERS[s["type"]][0], "hit": TOWERS[s["type"]][1], "wait": randf()})
	var list := []
	for i in n:
		var a := way + (i - n * 0.5) * 0.07
		var r := 52.0 + (i % 3) * 3.0
		var c := Raider.new()
		c.raids = self
		var home := Vector3(at.x + cos(a) * r, 0, at.z + sin(a) * r)
		home.y = main.chunks.ground_height(home.x, home.z)
		c.setup(who(main.age), home, KEY, 9200 + i)
		c.info = c.info.duplicate()
		c.info["hp"] = int(float(c.info["hp"]) * (0.8 + 0.14 * main.age))
		c.info["drops"] = {"coin": 2 + main.age}
		c.hp = float(c.info["hp"])
		c.manager = main.creatures
		c.angry = true
		main.creatures.add_child(c)
		list.append(c)
	party = list
	main.creatures._by_chunk[KEY] = list.duplicate()
	main.creatures._kept[KEY] = true
	main.audio.play("rumble", 1.0)
	main.adventure.say("%d %s are coming!" % [n, name_of(main.age).to_lower()], Color(1.0, 0.45, 0.35))


## A storage chest to rob, or the totem when there are none.
func goal_for(r: Raider) -> Vector3:
	var best: Vector3 = main.tribe.totem_position()
	var near := INF
	for c in main.tribe._of("chest"):
		var p: Vector3 = main.state.structure_position(c)
		var d := Gatherer._flat_dist(p, r.position)
		if d < near and not Village.chest_inventory(c).to_data().all(func(s) -> bool: return s == null):
			near = d
			best = p
	return best


## Lifts a thing or two from the nearest chest.
func steal(r: Raider) -> bool:
	for c in main.tribe._of("chest"):
		if Gatherer._flat_dist(main.state.structure_position(c), r.position) > 4.0:
			continue
		var inv := Village.chest_inventory(c)
		for s in inv.slots:
			if s != null:
				var id: String = s["id"]
				var n := mini(3, int(s["count"]))
				inv.remove(id, n)
				c["items"] = inv.to_data()
				r.loot[id] = int(r.loot.get(id, 0)) + n
				return true
	return false


## Is there a wall between here and there?
func walled(from: Vector3, to: Vector3) -> bool:
	var p := Vector2(to.x, to.z)
	var o := Vector2(from.x, from.z)
	for w in _walls:
		if w.has_point(p) and not w.has_point(o):
			return true
	return false


func got_away(r: Raider) -> void:
	for id in r.loot:
		stolen[id] = int(stolen.get(id, 0)) + int(r.loot[id])
	party.erase(r)
	if main.creatures._by_chunk.has(KEY):
		main.creatures._by_chunk[KEY].erase(r)
	r.mode = "dead"
	r.queue_free()
	if party.is_empty():
		_over()


## Called for every raider that falls: what it took goes back in the chests.
func fell(r: Raider) -> void:
	beaten += 1
	for id in r.loot:
		Village.deliver(main.state, id, int(r.loot[id]))
	r.loot.clear()


## Towers loose an arrow (or a shell, later on) at the nearest raider.
func _shoot(dt: float) -> void:
	for t in _towers:
		t["wait"] -= dt
		if t["wait"] > 0.0:
			continue
		var best: Raider = null
		var near: float = t["reach"]
		for r in party:
			if is_instance_valid(r) and r.alive():
				var d := Gatherer._flat_dist(t["pos"], r.position)
				if d < near:
					near = d
					best = r
		if best == null:
			continue
		t["wait"] = 1.7
		var from: Vector3 = t["pos"] + Vector3(0, 4.6, 0)
		PowerFx.bolt(main, from, best.position + Vector3(0, 1.0, 0), Color(1.0, 0.8, 0.4))
		main.audio.play("bow" if main.age < 5 else "shot", 0.5)
		hit(best, float(t["hit"]) * (1.0 + 0.3 * main.age), from)


## A guard or a tower lands a blow.
func hit(r: Creature, amount: float, from: Vector3) -> void:
	if is_instance_valid(r) and r.alive() and r.hurt(amount, from):
		main._on_kill(r)


func _over() -> void:
	var d := data()
	d["next"] = main._day() + GAP + randi() % 2
	party = []
	main.creatures._kept.erase(KEY)
	main.creatures._by_chunk.erase(KEY)
	if beaten == 0 and stolen.is_empty():
		return
	if stolen.is_empty():
		d["won"] = int(d["won"]) + 1
		main.audio.play("level_up", 0.9)
		main.tribe.celebrate()
		main.player.gesture("cheer")
		main.adventure.give({"coin": 8 + 5 * main.age + beaten * 2}, "The village is safe!")
		for v in main.tribe.village.villagers:
			v["happiness"] = minf(100.0, float(v["happiness"]) + 10.0)
	else:
		var parts := []
		for id in stolen:
			parts.append("%d %s" % [int(stolen[id]), ItemDB.item_name(id).to_lower()])
		main.adventure.say("They got away with %s" % ", ".join(parts), Color(1.0, 0.6, 0.45))
	main.save_game()


## Four legs, a platform with a rail, a thatched roof, a ladder, and a brazier.
static func build_tower(root: Node3D) -> void:
	var wood := Color(0.48, 0.33, 0.2)
	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:
			Parts.tube(root, 0.13, 6.0, Vector3(x * 1.1, 3.0, z * 1.1), wood)
			Parts.box(root, Vector3(0.5, 0.3, 0.5), Vector3(x * 1.1, 0.12, z * 1.1), Color(0.5, 0.5, 0.52))
		Parts.box(root, Vector3(0.1, 2.9, 0.1), Vector3(x * 1.1, 2.0, 0), wood.darkened(0.15)).rotation.x = 0.75
		Parts.box(root, Vector3(0.1, 2.9, 0.1), Vector3(0, 2.0, x * 1.1), wood.darkened(0.15)).rotation.z = 0.75
	Parts.box(root, Vector3(2.9, 0.16, 2.9), Vector3(0, 3.7, 0), wood.lightened(0.1))
	for a in 4:
		var side := Parts.joint(root, Vector3.ZERO)
		side.rotation.y = a * PI / 2.0
		for k in 7:
			Parts.box(side, Vector3(0.3, 0.8 + 0.07 * (k % 2), 0.07), Vector3(-1.2 + k * 0.4, 4.15, 1.38), wood.lightened(0.05 * (k % 3)))
	for k in 5:
		var w := 1.85 - k * 0.36
		Parts.loft(root, [[5.75 + k * 0.28, w, w], [5.95 + k * 0.28, w * 0.86, w * 0.86], [6.1 + k * 0.28, w * 0.7, w * 0.7]], Color(0.74, 0.6, 0.34).darkened(0.07 * (k % 2)), false, 12, MeshKit.FUR, 3.0)
	for x in [-0.28, 0.28]:
		Parts.box(root, Vector3(0.07, 3.9, 0.07), Vector3(x, 1.85, 1.45), wood.darkened(0.1)).rotation.x = -0.05
	for k in 9:
		Parts.box(root, Vector3(0.6, 0.06, 0.06), Vector3(0, 0.35 + k * 0.4, 1.52 - k * 0.02), wood.lightened(0.12))
	Parts.tube(root, 0.16, 0.3, Vector3(0.75, 4.75, 0.75), Color(0.2, 0.2, 0.22), "y", 0.24)
	Parts.loft(root, [[4.88, 0.17, 0.17], [5.05, 0.13, 0.13], [5.3, 0.02, 0.02]], Color(1.0, 0.6, 0.2), false, 8).material_override = Humanoid._material(Color(1.0, 0.6, 0.2), true)
	(root.get_child(-1) as Node3D).position = Vector3(0.75, 0, 0.75)
