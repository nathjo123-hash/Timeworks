class_name Isles
extends Node3D
## Treasure islands. Once you have a boat, the nearest ones show on your map; each has a buried chest, and a
## pair of guards who would rather you left it there.

const FIND := 2000.0
const SEE := 90.0

var main: Node3D
var _found: Array = []        # Vector3 of each island, nearest first
var _shown := {}              # index -> Node3D
var _t := 0.0
var _guards := {}             # index -> the two on guard
var _scan := 0


func opened() -> Array:
	var a: Dictionary = main.state.adventure
	if not a.has("isles"):
		a["isles"] = []
	return a["isles"]


func has_boat() -> bool:
	return Stable.BOATS.any(func(b: String) -> bool: return main.adventure.stable.rides().has(b))


## A place is an island when it is dry, and there is deep water all round it.
static func is_isle(gen: WorldGen, x: float, z: float) -> bool:
	var h := gen.height(x, z)
	if h < 1.2 or h > 14.0:
		return false
	for r in [70.0, 95.0]:
		for k in 14:
			var a := k * TAU / 14.0
			if gen.height(x + cos(a) * r, z + sin(a) * r) > WorldGen.SEA_LEVEL - 0.8:
				return false
	return true


## The islands in one ring of the map: the search is spread over many frames, one ring at a time.
static func in_ring(gen: WorldGen, r: float) -> Array:
	var out := []
	var n := int(TAU * r / 34.0)
	for i in n:
		var a := i * TAU / n
		var x := cos(a) * r
		var z := sin(a) * r
		if is_isle(gen, x, z):
			var p := Vector3(x, gen.height(x, z), z)
			if out.all(func(q: Vector3) -> bool: return Gatherer._flat_dist(q, p) > 110.0):
				out.append(p)
	return out


func places() -> Array:
	if not has_boat():
		return []
	var out := []
	for i in _found.size():
		if not opened().has(_key(_found[i])) and out.size() < 3:
			out.append({"kind": "treasure_isle", "pos": _found[i]})
	return out


static func _key(p: Vector3) -> String:
	return "%d:%d" % [int(p.x), int(p.z)]


func _process(delta: float) -> void:
	_t += delta
	if _t < 0.25:
		return
	_t = 0.0
	if not has_boat():
		return
	var r := 200.0 + _scan * 34.0
	if r < FIND and _found.size() < 12:
		_scan += 1
		for p in in_ring(main.gen, r):
			if _found.all(func(q: Vector3) -> bool: return Gatherer._flat_dist(q, p) > 110.0):
				_found.append(p)
	if main.cave != null:
		return
	for i in _found.size():
		var near: bool = Gatherer._flat_dist(main.player.global_position, _found[i]) < SEE
		if near and not _shown.has(i):
			_shown[i] = _build(i)
		elif not near and _shown.has(i):
			_shown[i].queue_free()
			_shown.erase(i)


func target(at: Vector3) -> Dictionary:
	for i in _shown:
		var p: Vector3 = _found[i]
		if Gatherer._flat_dist(at, p) < 2.8 and not opened().has(_key(p)):
			return {"type": "treasure", "pos": Vector3(p.x, main.chunks.ground_height(p.x, p.z), p.z), "isle": i, "label": "Open", "name": "Buried treasure"}
	return {}


## Better the further you had to sail, and the further on you are.
static func treasure(p: Vector3, age: int) -> Dictionary:
	var far := clampf(Vector2(p.x, p.z).length() / 400.0, 0.5, 3.0)
	var out := {"coin": int((40 + 25 * age) * far), "ember_shard": int(3 * far), "rune_shard": int((1 + age) * far)}
	var extra: Array = [["bronze_bar", 6], ["bronze_bar", 6], ["iron_bar", 6], ["steel_bar", 5], ["clockwork_gear", 4], ["steel_plate", 8], ["copper_wire", 20], ["circuit_board", 4], ["processor", 2]][clampi(age - 1, 0, 8)]
	out[extra[0]] = int(extra[1])
	return out


func use(t: Dictionary) -> void:
	var p: Vector3 = _found[t["isle"]]
	opened().append(_key(p))
	main.audio.play("level_up", 0.9)
	for k in 3:
		PixelFx.play(main, "gold", t["pos"] + Vector3(0, 0.6 + k * 0.4, 0), 2.6, k * 0.2)
	main.adventure.give(treasure(p, main.age), "Treasure!")
	main.skills.add_xp("arcana", 80)
	_shown[t["isle"]].queue_free()
	_shown[t["isle"]] = _build(t["isle"])
	main.save_game()


## A flag, a dug hole and a chest; guards when it hasn't been opened.
func _build(i: int) -> Node3D:
	var p: Vector3 = _found[i]
	var done := opened().has(_key(p))
	var root := Node3D.new()
	root.position = Vector3(p.x, main.gen.height(p.x, p.z), p.z)
	add_child(root)
	var n := Node3D.new()
	root.add_child(n)
	var mi := MeshInstance3D.new()
	mi.mesh = PropMeshes.get_mesh("treasure_open" if done else "treasure")
	root.add_child(mi)
	Parts.loft(n, [[0.0, 1.5, 1.4], [0.05, 1.35, 1.25], [0.1, 0.9, 0.85]], Color(0.78, 0.66, 0.44))
	Parts.tube(n, 0.05, 3.2, Vector3(1.5, 1.6, -0.6), Color(0.35, 0.24, 0.15)).rotation.z = 0.08
	Parts.box(n, Vector3(1.0, 0.6, 0.03), Vector3(0.92, 2.8, -0.6), Color(0.1, 0.1, 0.12), false, MeshKit.CLOTH).rotation.z = 0.05
	Parts.loft(n, [[0.0, 0.1, 0.03], [0.1, 0.14, 0.035], [0.2, 0.1, 0.03]], Color(0.93, 0.92, 0.88)).position = Vector3(0.92, 2.72, -0.57)
	for k in 2:
		Parts.box(n, Vector3(0.55, 0.05, 0.02), Vector3(0.92, 2.7, -0.565), Color(0.93, 0.92, 0.88)).rotation.z = 0.5 - k
	for k in 4:   # an old wreck's ribs
		Parts.loft(n, [[0.0, 0.07, 0.07], [0.8, 0.06, 0.06, 0.22], [1.6, 0.04, 0.04, 0.2]], Color(0.4, 0.32, 0.24)).position = Vector3(-3.6, -0.2, -1.6 + k * 0.9)
	MeshKit.bake(n, 0.3, 0.08, false)
	if not done and not _guards.get(i, []).any(func(g) -> bool: return is_instance_valid(g)):
		_guards[i] = []
		for k in 2:
			var a := k * PI + 0.6
			_guards[i].append(main.creatures.spawn("bandit" if main.age < 5 else "raider", p + Vector3(cos(a), 0, sin(a)) * 5.0))
	return root
