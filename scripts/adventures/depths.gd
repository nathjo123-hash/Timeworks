class_name Depths
extends Node3D
## Under the water: diving, holding your breath, and the sunken boats with chests in them.

const BREATH := 25.0
const HURT := 9.0          # health a second once it has run out
const FIND := 1100.0
const SEE := 80.0
const MOST := 14
const REACH := 3.4

var main: Node3D
var breath := BREATH
var _found: Array = []        # Vector3 on the sea bed
var _shown := {}
var _ring := 0
var _t := 0.0
var _veil: ColorRect
var _bar: BreathBar
var _bubbles := 0.0


func _ready() -> void:
	_veil = ColorRect.new()
	_veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_veil.color = Color(0.02, 0.22, 0.34, 0.5)
	_veil.visible = false
	main.hud._root.add_child(_veil)
	main.hud._root.move_child(_veil, 0)
	_bar = BreathBar.new()
	main.hud._root.add_child(_bar)


func opened() -> Array:
	if not main.state.adventure.get("sunken") is Array:
		main.state.adventure["sunken"] = []
	return main.state.adventure["sunken"]


static func _key(p: Vector3) -> String:
	return "%d:%d" % [int(p.x), int(p.z)]


## A place for a wreck: sea bed deep enough to need a dive, but not so deep you can't get back up.
static func is_spot(gen: WorldGen, x: float, z: float) -> bool:
	var h := gen.height(x, z)
	return h < -4.5 and h > -14.0 and absf(gen.height(x + 3.0, z) - h) < 1.6 and absf(gen.height(x, z + 3.0) - h) < 1.6


static func in_ring(gen: WorldGen, r: float) -> Array:
	var n := int(TAU * r / 40.0)
	for i in n:       # one to a ring, somewhere different each time
		var a := (i + gen.world_seed % 97 + r) * 2.399
		var x := cos(a) * r
		var z := sin(a) * r
		if is_spot(gen, x, z):
			return [Vector3(x, gen.height(x, z), z)]
	return []


func most() -> float:
	return BREATH * (3.0 if main.vitals.potion("breath") else 1.0)


## Wrecks show on the map once you've been near, or have a boat to look for them with.
func places() -> Array:
	var out := []
	var at: Vector3 = main.player.global_position
	for p in _found:
		if not opened().has(_key(p)) and (main.state.seen.has(WorldMap.cell_of(p)) or main.adventure.isles.has_boat()) and Gatherer._flat_dist(p, at) < 500.0:
			out.append({"kind": "sunken", "pos": p})
	return out


func press() -> void:
	main.player.diving = not main.player.diving
	main.audio.play("splash", 0.8)


func under() -> bool:
	return main.cave == null and main.player.is_inside_tree() and main.player.global_position.y < WorldGen.SEA_LEVEL - Player.SWIM_DEPTH - 0.5


func _process(delta: float) -> void:
	var p: Player = main.player
	var swimming: bool = (p.afloat() or p.is_swimming()) and main.cave == null and not p.floating
	if p.diving and not swimming:
		p.diving = false
	main.hud.set_dive(swimming, p.diving)
	var below := under()
	if below:
		breath = maxf(0.0, breath - delta)
		if breath <= 0.0:
			main.vitals.health -= HURT * delta
			if main.vitals.health <= 0.0:
				p.diving = false
				breath = most()
				main._die("You ran out of air")
		_bubbles -= delta
		if _bubbles <= 0.0:
			_bubbles = 0.7
			PixelFx.play(main, "poof", p.global_position + Vector3(0, 1.7, 0), 0.4)
	else:
		breath = minf(most(), breath + delta * 12.0)
	_bar.show_breath(breath / most(), below or breath < most() - 0.5)
	var eye: Vector3 = main.rig.camera.global_position
	_veil.visible = main.cave == null and eye.y < WorldGen.SEA_LEVEL - 0.05 and main.gen.height(eye.x, eye.z) < WorldGen.SEA_LEVEL
	if _veil.visible:
		_veil.color.a = clampf(0.38 - eye.y * 0.02, 0.38, 0.62)
	_t += delta
	if _t < 0.3:
		return
	_t = 0.0
	var r := 90.0 + _ring * 40.0
	if r < FIND and _found.size() < MOST:
		_ring += 1
		for q in in_ring(main.gen, r):
			if _found.all(func(o: Vector3) -> bool: return Gatherer._flat_dist(o, q) > 70.0):
				_found.append(q)
	for i in _found.size():
		var near: bool = main.cave == null and Gatherer._flat_dist(p.global_position, _found[i]) < SEE
		if near and not _shown.has(i):
			_shown[i] = _build(i)
		elif not near and _shown.has(i):
			_shown[i].queue_free()
			_shown.erase(i)


func target(at: Vector3) -> Dictionary:
	for i in _shown:
		var p: Vector3 = _found[i]
		if not opened().has(_key(p)) and Gatherer._flat_dist(at, p) < REACH:
			if absf(at.y - p.y) < 3.2:
				return {"type": "sunken", "pos": p + Vector3(0, 0.4, 0), "index": i, "label": "Open", "name": "Sunken chest", "pull": 1.0}
			return {"type": "sunken", "pos": Vector3(p.x, WorldGen.SEA_LEVEL, p.z), "index": -1, "label": "Dive", "name": "Something down there"}
	return {}


static func treasure(p: Vector3, age: int) -> Dictionary:
	var deep := clampf(-p.y / 7.0, 0.7, 2.0)
	return {"coin": int((30 + 22 * age) * deep), "pearl": 1 + int(deep), "ember_shard": int(2 * deep), "rune_shard": int((1 + age * 0.6) * deep)}


func use(t: Dictionary) -> void:
	if int(t["index"]) < 0:
		if main.player.afloat():
			main.player.diving = true
		return
	var p: Vector3 = _found[t["index"]]
	opened().append(_key(p))
	main.audio.play("level_up", 0.8)
	PixelFx.play(main, "gold", p + Vector3(0, 1.0, 0), 2.4)
	main.adventure.give(treasure(p, main.age), "Sunken treasure!")
	main.tally("sunken")
	main.skills.add_xp("fishing", 120)
	_shown[t["index"]].queue_free()
	_shown[t["index"]] = _build(t["index"])
	main.save_game()


## A broken boat on its side, half in the sand, with its chest.
func _build(i: int) -> Node3D:
	var p: Vector3 = _found[i]
	var root := Node3D.new()
	root.position = p
	root.rotation.y = i * 1.7
	add_child(root)
	root.add_child(wreck())
	var mi := MeshInstance3D.new()
	mi.mesh = PropMeshes.get_mesh("treasure_open" if opened().has(_key(p)) else "treasure")
	root.add_child(mi)
	return root


static func wreck() -> Node3D:
	var n := Node3D.new()
	var old := Color(0.36, 0.3, 0.24)
	var hull := Parts.joint(n, Vector3(2.3, 0.75, 0))
	hull.rotation = Vector3(0.1, 0.35, 0.62)       # over on her side, bow in the air
	Parts.hull(hull, [[2.7, 0.55, -0.45, 0.62], [1.6, 0.95, -0.72, 0.5], [0.2, 1.1, -0.8, 0.45], [-1.3, 0.9, -0.72, 0.55], [-2.4, 0.45, -0.45, 0.75], [-3.0, 0.05, 0.1, 0.95]], old, old.darkened(0.35), -0.35)
	for k in 5:      # ribs where the planks have gone
		for x in [-1.0, 1.0]:
			if (k + int(x)) % 3 != 0:
				var rib := Parts.box(hull, Vector3(0.09, 0.75, 0.11), Vector3(x * (1.05 - absf(k - 2) * 0.12), 0.65, 1.6 - k * 0.8), old.lightened(0.05))
				rib.rotation.z = -x * 0.18
	for q in [[Vector3(-1.3, 0.06, 1.7), 0.5], [Vector3(-1.0, 0.05, -1.4), 1.9], [Vector3(0.3, 0.06, 2.6), 2.6]]:
		Parts.box(n, Vector3(0.22, 0.06, 1.5), q[0], old).rotation = Vector3(0.04, q[1], 0.05)
	var mast := Parts.tube(n, 0.09, 4.2, Vector3(-0.6, 0.35, 1.8), old)
	mast.rotation = Vector3(1.3, 0.6, 0.1)
	for k in 9:      # weed
		var a := k * 2.4
		var tall := 0.8 + 0.5 * fposmod(k * 0.62, 1.0)
		Parts.loft(n, [[0.0, 0.05, 0.02], [tall * 0.5, 0.07, 0.02, 0.1], [tall, 0.01, 0.01, 0.02]], Color(0.15, 0.4, 0.25)).position = Vector3(cos(a) * (1.4 + k * 0.2), 0, sin(a) * (1.4 + k * 0.2))
	MeshKit.bake(n, 0.2, 0.05, false)
	return n


## A row of bubbles that go out as your air does.
class BreathBar extends Control:
	var _share := 1.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size = Vector2(420, 40)
		visible = false

	func show_breath(u: float, on: bool) -> void:
		visible = on
		if not on:
			return
		position = Vector2((get_viewport_rect().size.x - size.x) * 0.5, get_viewport_rect().size.y * 0.7)
		if absf(u - _share) > 0.01:
			_share = u
			queue_redraw()

	func _draw() -> void:
		for i in 10:
			var c := Vector2(21 + i * 42, 20)
			var on := _share * 10.0 > i
			draw_circle(c, 15.0, Color(0.5, 0.85, 1.0, 0.85) if on else Color(0.05, 0.12, 0.18, 0.6), true, -1.0, true)
			draw_arc(c, 15.0, 0.0, TAU, 20, Color(1, 1, 1, 0.8 if on else 0.3), 2.0, true)
			if on:
				draw_circle(c + Vector2(-5, -5), 3.5, Color(1, 1, 1, 0.9), true, -1.0, true)
