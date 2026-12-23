class_name Pens
extends Node3D
## Animal pens. Lead a wild cow, sheep or hen home with something to eat, keep the trough full, and it gives
## you milk, wool or eggs. Two of a kind in a fed pen have a young one now and then.

const GIVES := {"cow": "milk", "sheep": "wool", "chicken": "egg"}
const EVERY := {"cow": 150.0, "sheep": 220.0, "chicken": 100.0}
const ROOM := 6
const BABY := 900.0
const FEED := ["wheat", "corn", "carrot", "berries"]
const TROUGH := 40
const SEE := 55.0
const LEAD_REACH := 3.4
const COATS := {"cow": [Color(0.45, 0.28, 0.18), Color(0.93, 0.9, 0.85), Color(0.2, 0.15, 0.13)], "sheep": [Color(0.93, 0.9, 0.83), Color(0.36, 0.3, 0.27)], "chicken": [Color(0.72, 0.42, 0.22), Color(0.93, 0.9, 0.86), Color(0.25, 0.2, 0.2)]}

var main: Node3D
var _pens: Array = []
var _t := 0.0
var _herds := {}         # instance id of the pen dict's node key -> {root, list}


## Works out what a pen has made since it was last looked at. Pure: s is the pen, now the world clock.
static func grow(s: Dictionary, now: float) -> void:
	var list: Array = s.get("animals", [])
	var last := float(s.get("t", now))
	s["t"] = now
	if list.is_empty():
		return
	var ready: Dictionary = s.get("ready", {})
	for a in list:
		var due := float(a.get("due", 0.0)) + (now - last)
		var every: float = EVERY[a["type"]]
		while due >= every:
			due -= every
			if int(s.get("feed", 0)) <= 0:
				due = 0.0
				break
			s["feed"] = int(s["feed"]) - 1
			var id: String = GIVES[a["type"]]
			ready[id] = mini(40, int(ready.get(id, 0)) + 1)
		a["due"] = due
	s["ready"] = ready
	if int(s.get("feed", 0)) > 0 and list.size() < ROOM:
		for type in GIVES:
			if list.filter(func(a) -> bool: return a["type"] == type).size() < 2:
				continue
			var wait := float(s.get("baby", 0.0)) + (now - last)
			if wait >= BABY:
				wait = 0.0
				list.append({"type": type, "coat": int(now) % 3, "due": 0.0, "born": now})
			s["baby"] = wait
			break


func _process(delta: float) -> void:
	_t += delta
	if _t >= 1.0:
		_t = 0.0
		_pens = main.state.structures.filter(func(s) -> bool: return s["type"] == "animal_pen")
		for s in _pens:
			grow(s, main.state.clock)
		_show()
	for k in _herds:
		for a in _herds[k]["list"]:
			_graze(a, delta)


## Bodies for the animals in pens near you.
func _show() -> void:
	var near := {}
	for i in _pens.size():
		var s: Dictionary = _pens[i]
		var p: Vector3 = main.state.structure_position(s)
		if main.cave != null or Gatherer._flat_dist(p, main.player.global_position) > SEE:
			continue
		var key := "%d:%d" % [int(p.x * 10.0), int(p.z * 10.0)]
		var animals: Array = s.get("animals", [])
		near[key] = true
		if _herds.has(key) and _herds[key]["list"].size() == animals.size():
			continue
		if _herds.has(key):
			_herds[key]["root"].queue_free()
		var root := Node3D.new()
		root.position = p
		root.rotation.y = float(s.get("rot", 0.0))
		add_child(root)
		var list := []
		for a in animals:
			var coats: Array = COATS[a["type"]]
			var m := CreatureModel.new(a["type"], coats[int(a.get("coat", 0)) % coats.size()], list.size())
			var young: bool = main.state.clock - float(a.get("born", -9999.0)) < 600.0
			m.scale = Vector3.ONE * float(Livestock.TYPES[a["type"]]["size"]) * (0.6 if young else 0.95)
			m.position = Vector3(randf_range(-2.6, 2.6), 0, randf_range(-2.6, 2.6))
			root.add_child(m)
			list.append({"m": m, "to": m.position, "wait": randf_range(0, 4)})
		_herds[key] = {"root": root, "list": list}
	for k in _herds.keys():
		if not near.has(k):
			_herds[k]["root"].queue_free()
			_herds.erase(k)


func _graze(a: Dictionary, delta: float) -> void:
	var m: CreatureModel = a["m"]
	a["wait"] -= delta
	var d: Vector3 = a["to"] - m.position
	var speed := 0.0
	if a["wait"] <= 0.0 and d.length() < 0.2:
		a["wait"] = randf_range(2.0, 7.0)
		a["to"] = Vector3(randf_range(-2.7, 2.7), 0, randf_range(-2.7, 2.7))
	elif a["wait"] <= 0.0:
		speed = 0.8
		m.position += d.normalized() * speed * delta
		m.rotation.y = lerp_angle(m.rotation.y, atan2(-d.x, -d.z), clampf(delta * 4.0, 0.0, 1.0))
	m.animate(delta, speed)


func _food() -> String:
	for f in FEED:
		if main.inventory.count(f) > 0:
			return f
	return ""


## The nearest pen with room for one more.
func _open_pen(at: Vector3) -> Dictionary:
	var best := {}
	var near := INF
	for s in _pens:
		if s.get("animals", []).size() >= ROOM:
			continue
		var d := Gatherer._flat_dist(at, main.state.structure_position(s))
		if d < near:
			near = d
			best = s
	return best


func target(at: Vector3) -> Dictionary:
	var best := {}
	var near := INF
	for s in _pens:
		var p: Vector3 = main.state.structure_position(s)
		var d := Gatherer._flat_dist(at, p)
		if d < 5.2 and d < near and main.cave == null:
			near = d
			var ready: Dictionary = s.get("ready", {})
			var n: int = s.get("animals", []).size()
			best = {"type": "animal_pen", "pos": p, "pen": s, "label": "Collect" if not ready.is_empty() else "Feed", "name": "Pen: %d of %d, feed %d" % [n, ROOM, int(s.get("feed", 0))], "pull": 2.5}
			best["problem"] = "Lead an animal here" if n == 0 else ("The trough is empty" if int(s.get("feed", 0)) == 0 else "")
	if main.adventure.stable.riding:
		return best
	near = LEAD_REACH
	for c in main.creatures.all():
		if not GIVES.has(c.type):
			continue
		var d := Gatherer._flat_dist(at, c.position)
		if d < near:
			near = d
			best = {"type": c.type, "pos": c.position, "creature": c, "label": "Lead", "name": c.info["name"], "pull": 3.0,
				"problem": "Needs wheat or berries" if _food() == "" else ("Build a pen first" if _open_pen(at).is_empty() else "")}
	return best


func use(t: Dictionary) -> void:
	if t.has("creature"):
		_lead(t["creature"])
		return
	var s: Dictionary = t["pen"]
	grow(s, main.state.clock)
	var ready: Dictionary = s.get("ready", {})
	if not ready.is_empty():
		if not main.inventory.fits(ready):
			main.adventure.say("Your bag is full", Color.WHITE)
			return
		main.adventure.give(ready)
		var n := 0
		for id in ready:
			n += int(ready[id])
		s["ready"] = {}
		main.skills.add_xp("farming", n * 12)
		main.gatherer.xp_gained.emit("farming", n * 12)
		return
	var food := _food()
	if s.get("animals", []).is_empty():
		main.adventure.say("Lead a wild cow, sheep or hen here with some wheat or berries", Color.WHITE)
	elif int(s.get("feed", 0)) >= TROUGH:
		main.adventure.say("The trough is full", Color.WHITE)
	elif food == "":
		main.adventure.say("They eat wheat, corn, carrots and berries", Color.WHITE)
	else:
		var n := mini(10, mini(main.inventory.count(food), TROUGH - int(s.get("feed", 0))))
		main.inventory.remove(food, n)
		s["feed"] = int(s.get("feed", 0)) + n
		main.audio.play("place", 0.6)
		main.adventure.say("You put %d %s in the trough" % [n, ItemDB.item_name(food).to_lower()])


func _lead(c: Creature) -> void:
	var food := _food()
	var pen := _open_pen(main.player.global_position)
	if food == "":
		main.adventure.say("Hold out some wheat, corn, carrots or berries and it will follow you", Color.WHITE)
		return
	if pen.is_empty():
		main.adventure.say("It needs somewhere to live. Build a pen (Build, Farm)", Color.WHITE)
		return
	main.inventory.remove(food, 1)
	var list: Array = pen.get("animals", [])
	list.append({"type": c.type, "coat": absi(c.cid) % 3, "due": 0.0})
	pen["animals"] = list
	pen["t"] = main.state.clock
	if int(pen.get("feed", 0)) == 0:
		pen["feed"] = 5
	main.adventure.stable._take(c)
	main.audio.play("chime", 0.8)
	main.skills.add_xp("farming", 60)
	main.adventure.say("The %s trots off to your pen (%d of %d)" % [c.info["name"].to_lower(), list.size(), ROOM])


## Fences, a gate, a trough and a little shelter, 7.6 m square.
static func build(root: Node3D) -> void:
	var wood := Color(0.52, 0.36, 0.21)
	var half := 3.6
	for side in 4:
		var s := Parts.joint(root, Vector3.ZERO)
		s.rotation.y = side * PI / 2.0
		for i in 7:
			if side == 0 and (i == 3):
				continue
			Parts.tube(s, 0.075, 1.15, Vector3(-half + i * 1.2, 0.5, half), wood.darkened(0.12 * (i % 2)))
		for y in [0.45, 0.85]:
			if side == 0:   # a gate in the middle of the front
				for x in [-1.0, 1.0]:
					Parts.box(s, Vector3(2.4, 0.09, 0.06), Vector3(x * 2.4, y, half), wood.lightened(0.06))
				Parts.box(s, Vector3(2.2, 0.08, 0.05), Vector3(0, y, half + 0.04), wood.lightened(0.2))
			else:
				Parts.box(s, Vector3(half * 2.0, 0.09, 0.06), Vector3(0, y, half), wood.lightened(0.06 * (side % 2)))
	Parts.box(root, Vector3(2.0, 0.07, 0.05), Vector3(0, 0.65, half + 0.04), wood.lightened(0.2)).rotation.z = 0.2
	Parts.box(root, Vector3(1.8, 0.28, 0.5), Vector3(1.4, 0.3, 2.6), wood.darkened(0.2))
	Parts.box(root, Vector3(1.6, 0.05, 0.36), Vector3(1.4, 0.44, 2.6), Color(0.85, 0.72, 0.35))
	for x in [-3.2, -0.6]:
		Parts.tube(root, 0.08, 1.9, Vector3(x, 0.95, -1.6), wood)
		Parts.tube(root, 0.08, 1.5, Vector3(x, 0.75, -3.3), wood)
	Parts.box(root, Vector3(3.2, 0.12, 2.5), Vector3(-1.9, 1.85, -2.45), Color(0.72, 0.58, 0.32), false, MeshKit.FUR).rotation.x = 0.22
	for k in 9:
		Parts.box(root, Vector3(0.5, 0.05, 0.4), Vector3(-3.0 + (k % 3) * 1.0, 0.04, -3.0 + (k / 3) * 0.6), Color(0.84, 0.72, 0.38)).rotation.y = k * 0.7
