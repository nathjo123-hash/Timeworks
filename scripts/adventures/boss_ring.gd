class_name BossRing
extends Node3D
## The nine rings of standing stones where the great enemies wait. A ring is built as you come near, and the
## boss in it stands up when you step inside.

const SEE := 100.0
const WAKE := 60.0

var main: Node3D
var bar: BossBar
var _card: BossCard
var _t := 0.0
var _lairs := {}            # boss id -> Vector3
var _rings := {}            # boss id -> Node3D


func _ready() -> void:
	bar = BossBar.new()
	main.hud._root.add_child(bar)
	main.creatures.killed.connect(_on_killed)
	main.creatures.boss_woke.connect(func(b: Boss) -> void:
		main.audio.play("rumble", 1.0, 0.0)
		main.hud.guide.say("%s. %s" % [b.info["name"], b.info["text"]])
		_enter(b))
	main.creatures.boss_noise.connect(func(s: String) -> void:
		main.audio.play(s, 0.9)
		if s == "rumble":
			main.rig.kick(1.2))


func lair(id: String) -> Vector3:
	if not _lairs.has(id):
		# Settled once and saved, so a ring never moves or lands on something you have built.
		var kept: Dictionary = main.state.adventure.get("lairs", {})
		if not kept.has(id):
			var p := Bosses.lair(main.gen, id, main.state.structures.map(func(s) -> Vector3: return main.state.structure_position(s)))
			kept[id] = [p.x, p.y, p.z]
			main.state.adventure["lairs"] = kept
		_lairs[id] = Vector3(kept[id][0], kept[id][1], kept[id][2])
	return _lairs[id]


## Bosses you could face now: from your age or before, and not beaten yet.
func open() -> Array:
	return Bosses.ORDER.filter(func(id: String) -> bool: return int(Bosses.ALL[id]["age"]) <= main.age and not main.state.beaten.has(id))


## Just the nearest, for the compass.
func nearest() -> Array:
	var list := places()
	var at: Vector3 = main.player.global_position
	list.sort_custom(func(a, b) -> bool: return Gatherer._flat_dist(a["pos"], at) < Gatherer._flat_dist(b["pos"], at))
	return list.slice(0, 1)


func places() -> Array:
	return open().map(func(id: String) -> Dictionary: return {"kind": "boss", "pos": lair(id)})


func _process(delta: float) -> void:
	var b: Boss = main.creatures.boss
	var on: bool = b != null and is_instance_valid(b) and b.fighting() and main.cave == null
	bar.show_boss(b if on else null)
	main.hud.toasts.position.y = maxf(215.0 if on else 130.0, main.hud.guide.bottom() + 12.0)
	main.rig.watch(b.position if on else Vector3.INF, delta)
	if b != null and is_instance_valid(b) and b.alive():   # don't fill the screen when it gets behind you
		var eye: Vector3 = main.rig.camera.global_position
		b._model.visible = eye.distance_to(b.position + Vector3(0, 1.4, 0)) > 1.1 + float(b.info["size"]) * 0.75
	_t += delta
	if _t < 0.5:
		return
	_t = 0.0
	if main.cave != null:
		return
	var at: Vector3 = main.player.global_position
	var a: Dictionary = main.state.adventure
	if int(a.get("boss_told", 0)) < main.age and (main.age > 1 or main.skills.level("combat") >= 5):
		a["boss_told"] = main.age
		var now := Bosses.for_age(main.age)
		main.hud.toasts.show_text("%s has been seen. Look for the skull on your map" % Bosses.ALL[now]["name"], Color(1.0, 0.6, 0.45))
	for id in Bosses.ORDER:
		if int(Bosses.ALL[id]["age"]) > main.age:
			break
		var d := Gatherer._flat_dist(at, lair(id))
		if d < SEE and not _rings.has(id):
			_rings[id] = _build(id)
		elif d > SEE + 30.0 and _rings.has(id):
			_rings[id].queue_free()
			_rings.erase(id)
		if d < WAKE and (b == null or not is_instance_valid(b)) and Bosses.is_waiting(main.state, id):
			main.creatures.add_boss(id, Vector3(lair(id).x, main.chunks.ground_height(lair(id).x, lair(id).z), lair(id).z))
			b = main.creatures.boss
		elif b != null and is_instance_valid(b) and b.type == id and d > SEE:
			main.creatures.remove_boss()
			b = null


func _on_killed(c: Creature) -> void:
	if not c is Boss:
		return
	var id := c.type
	var prize := Bosses.reward(main.state, id)
	var first: bool = not main.state.beaten.has(id)
	main.state.beaten[id] = main.state.clock
	main.creatures._kept.erase(c.chunk)
	main.creatures._by_chunk.erase(c.chunk)
	main.creatures.boss = null
	for k in 5:
		PixelFx.play(main, "party", c.position + Vector3(randf_range(-4, 4), randf_range(3, 6), randf_range(-4, 4)), 5.0, k * 0.3)
	main.audio.play("level_up", 1.0, 0.0)
	main.player.gesture("cheer")
	main.skills.add_xp("combat", int(Bosses.ALL[id]["hp"]))
	main.adventure.give(prize, "%s is beaten!" % c.info["name"])
	if first:
		main.hud.guide.say("You beat %s! You found the %s. Its ring is quiet now, but it will be back in three days for another go." % [c.info["name"], ItemDB.item_name(Bosses.ALL[id]["loot"])])
		main.adventure.story.boss_beaten(id)
	main.save_game()


## The first time you meet, the camera swings round it and its name comes up. It waits for you to look.
func _enter(b: Boss) -> void:
	var a: Dictionary = main.state.adventure
	if a.get("met_bosses", []).has(b.type):
		return
	a["met_bosses"] = a.get("met_bosses", []) + [b.type]
	var card := BossCard.new()
	_card = card
	card.main = main
	card.boss = b
	card.title = b.info["name"]
	var g: String = StoryText.BOSSES[b.type]["guards"]
	card.sub = "Guards " + (g if g.begins_with("Silas") else g[0].to_lower() + g.substr(1))
	card.colour = Bosses.ALL[b.type]["bolt"]
	main.hud.add_child(card)
	main.adventure.story.later(StoryText.BOSSES[b.type]["before"])


func entering() -> bool:
	return is_instance_valid(_card) and not _card.is_queued_for_deletion()


## Ten leaning stones with a rune on each, a cracked floor, and four fires.
func _build(id: String) -> Node3D:
	var at := lair(id)
	var c: Color = Bosses.ALL[id]["bolt"]
	main._clear_ground(Rect2(at.x - Bosses.ARENA, at.z - Bosses.ARENA, Bosses.ARENA * 2.0, Bosses.ARENA * 2.0))
	var root := Node3D.new()
	root.position = at
	add_child(root)
	var stones := Node3D.new()
	root.add_child(stones)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(id)
	for i in 10:
		var a := i * TAU / 10.0 + 0.2
		var p := Vector3(cos(a), 0, sin(a)) * Bosses.ARENA
		p.y = main.gen.height(at.x + p.x, at.z + p.z) - at.y - 0.3
		var tall := rng.randf_range(2.6, 4.2)
		var n := Node3D.new()
		n.position = p
		n.rotation = Vector3(rng.randf_range(-0.09, 0.09), -a + PI * 0.5, rng.randf_range(-0.09, 0.09))
		stones.add_child(n)
		var stone := MeshKit.add_loft(n, MeshKit.smooth([[0.0, 0.72, 0.46], [tall * 0.3, 0.68, 0.42], [tall * 0.75, 0.56, 0.36], [tall * 0.95, 0.42, 0.3], [tall, 0.12, 0.1]]), Color(0.46, 0.45, 0.47).darkened(rng.randf() * 0.15), Vector3.ZERO, false, 3.2, 14)
		stone.set_meta("kind", MeshKit.ROCK)
		for k in 3:
			var g := MeshInstance3D.new()
			var b := BoxMesh.new()
			b.size = [Vector3(0.34, 0.07, 0.06), Vector3(0.07, 0.5, 0.06), Vector3(0.24, 0.07, 0.06)][k]
			g.mesh = b
			g.position = Vector3(0, tall * 0.5 + [0.25, 0.0, -0.2][k], 0.4)
			g.material_override = Humanoid._material(c, true)
			n.add_child(g)
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(1.3, tall, 0.85)
		cs.shape = shape
		cs.position.y = tall * 0.5
		body.add_child(cs)
		root.add_child(body)
		body.position = p
		body.rotation.y = n.rotation.y
	MeshKit.bake(stones, 0.3, 0.08, false)
	for i in 4:
		var a := i * TAU / 4.0 + 0.5
		var l := OmniLight3D.new()
		l.light_color = c
		l.light_energy = 1.6
		l.omni_range = 9.0
		l.distance_fade_enabled = true
		l.distance_fade_begin = 40.0
		l.distance_fade_length = 12.0
		l.position = Vector3(cos(a) * 10.5, 1.8 + main.gen.height(at.x + cos(a) * 10.5, at.z + sin(a) * 10.5) - at.y, sin(a) * 10.5)
		root.add_child(l)
	return root
