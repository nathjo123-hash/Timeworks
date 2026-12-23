class_name CavePlan
extends RefCounted
## The layout of one cave, worked out from the world seed: rooms joined by tunnels, what grows and glitters
## in them, and what guards the way. Pure maths, in metres from the cave's way in at (0, 0).

const CELL := 1.25          # floor grid
const REACH := 4.0          # rock kept round the edge of the rooms
const WALL := 9.0
## By danger ring: how many rooms, what ore, and who lives there.
const ORES := [["copper_rock", "rock", "tin_rock"], ["iron_rock", "tin_rock", "copper_rock"], ["iron_rock", "coal_rock", "ember_rock"], ["iron_rock", "coal_rock", "ruin", "ember_rock"]]
const GUARDS := [["dire_wolf"], ["bandit", "dire_wolf"], ["troll", "cave_bear"], ["stone_golem", "troll", "cave_bear"]]
const LIGHTS := [Color(0.35, 0.85, 1.0), Color(0.55, 1.0, 0.6), Color(0.85, 0.5, 1.0), Color(1.0, 0.65, 0.3)]

var ring := 0
var rooms: Array = []       # {at: Vector2, r}
var tunnels: Array = []     # {a: Vector2, b: Vector2, w}
var props: Array = []       # {type, pos (y 0 at floor level), rot, scale}
var creatures: Array = []   # {type, home, id}
var lights: Array = []      # {at: Vector3, colour}
var low := Vector2.ZERO     # the corners of the grid
var high := Vector2.ZERO
var _rough := FastNoiseLite.new()


func _init(s: int, danger: int) -> void:
	ring = clampi(danger, 0, 3)
	var rng := RandomNumberGenerator.new()
	rng.seed = s
	_rough.seed = s
	_rough.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_rough.frequency = 0.11
	rooms.append({"at": Vector2.ZERO, "r": 4.6})
	var heading := rng.randf() * TAU
	var at := Vector2.ZERO
	for i in 3 + ring:
		heading += rng.randf_range(-0.7, 0.7)
		var r := rng.randf_range(5.0, 7.5) + (1.5 if i == 2 + ring else 0.0)
		var next := at + Vector2(cos(heading), sin(heading)) * (r + rng.randf_range(9.0, 13.0))
		tunnels.append({"a": at, "b": next, "w": rng.randf_range(1.9, 2.5)})
		rooms.append({"at": next, "r": r})
		if i > 0 and i < 2 + ring and rng.randf() < 0.6:   # a side room
			var side := heading + (PI / 2.0 if rng.randf() < 0.5 else -PI / 2.0)
			var sr := rng.randf_range(3.8, 5.0)
			var sp := next + Vector2(cos(side), sin(side)) * (r + sr + 4.0)
			tunnels.append({"a": next, "b": sp, "w": 1.8})
			rooms.append({"at": sp, "r": sr, "side": true})
		at = next
	low = Vector2(INF, INF)
	high = -low
	for m in rooms:
		low = low.min(m["at"] - Vector2.ONE * (m["r"] + REACH))
		high = high.max(m["at"] + Vector2.ONE * (m["r"] + REACH))
	_fill(rng)


## How far inside the rock a point is: below 0 is open cave, above 0 is wall.
func depth(x: float, z: float) -> float:
	var p := Vector2(x, z)
	var d := INF
	for m in rooms:
		d = minf(d, p.distance_to(m["at"]) - float(m["r"]))
	for t in tunnels:
		d = minf(d, p.distance_to(Geometry2D.get_closest_point_to_segment(p, t["a"], t["b"])) - float(t["w"]))
	# The way in is kept smooth; elsewhere the walls wander.
	return d + _rough.get_noise_2d(x, z) * 1.3 * clampf(p.length() / 8.0, 0.0, 1.0)


func floor_at(x: float, z: float) -> float:
	var d := depth(x, z)
	return _rough.get_noise_2d(x * 0.8 + 90.0, z * 0.8) * 0.5 + smoothstep(-1.3, 1.1, d) * WALL


## The roof: higher in the middle of big rooms.
func roof_at(x: float, z: float) -> float:
	var d := depth(x, z)
	return 3.2 + minf(maxf(-d, 0.0), 6.5) * 0.62 + _rough.get_noise_2d(x * 2.2 - 40.0, z * 2.2) * 0.9


## Open floor with room to stand.
func can_stand(x: float, z: float) -> bool:
	return depth(x, z) < -1.0


func _fill(rng: RandomNumberGenerator) -> void:
	_put("cave_exit", Vector2(0.0, -2.4), rng, 1.0)
	lights.append({"at": Vector3(0, 3.4, -1.6), "colour": Color(0.95, 0.93, 0.8)})
	var ores: Array = ORES[ring]
	for i in range(1, rooms.size()):
		var m: Dictionary = rooms[i]
		var last: bool = i == rooms.size() - 1 or (i == rooms.size() - 2 and rooms[-1].has("side"))
		var rich := 2 + ring / 2 + (2 if last else 0) + (1 if m.has("side") else 0)
		var start := rng.randf() * TAU
		for k in rich:   # ore along the walls
			var p := _by_wall(m, start + k * TAU / rich + rng.randf_range(-0.25, 0.25), rng)
			if p != Vector2.INF:
				_put(ores[rng.randi_range(0, ores.size() - 1)], p, rng, rng.randf_range(0.95, 1.25))
		for k in rng.randi_range(2, 4):
			var p := _by_wall(m, rng.randf() * TAU, rng)
			if p != Vector2.INF:
				_put("glow_mushroom", p, rng, rng.randf_range(0.8, 1.5))
		var c := _by_wall(m, start + PI / rich, rng)
		if c != Vector2.INF:
			var hue: Color = LIGHTS[rng.randi_range(0, LIGHTS.size() - 1)]
			_put("cave_crystal", c, rng, rng.randf_range(0.9, 1.3), {"colour": hue})
			lights.append({"at": Vector3(c.x, 1.3, c.y), "colour": hue})
		if last:
			_put("treasure", m["at"], rng, 1.0)
		if i == 1 and ring == 0:
			continue   # the first room of the caves near home is quiet
		var pack: Array = GUARDS[ring]
		for k in (2 if last else 1):
			var a := rng.randf() * TAU
			var h: Vector2 = m["at"] + Vector2(cos(a), sin(a)) * 2.2
			creatures.append({"type": pack[rng.randi_range(0, pack.size() - 1)], "home": Vector3(h.x, 0, h.y), "id": creatures.size()})


## A spot just in from the wall of a room, in the direction a, or INF when a tunnel leaves that way.
func _by_wall(m: Dictionary, a: float, rng: RandomNumberGenerator) -> Vector2:
	var out := Vector2(cos(a), sin(a))
	var k: float = m["r"]
	while k > 1.5:
		var p: Vector2 = m["at"] + out * k
		var d := depth(p.x, p.y)
		if d < -1.4:
			for t in tunnels:   # don't block the way through
				if p.distance_to(Geometry2D.get_closest_point_to_segment(p, t["a"], t["b"])) < 1.7:
					return Vector2.INF
			for q in props:
				if Vector2(q["pos"].x, q["pos"].z).distance_to(p) < 1.6:
					return Vector2.INF
			return p
		k -= 0.35
	return Vector2.INF


func _put(type: String, at: Vector2, rng: RandomNumberGenerator, size: float, extra := {}) -> void:
	var p := {"type": type, "pos": Vector3(at.x, floor_at(at.x, at.y), at.y), "rot": rng.randf() * TAU if type != "cave_exit" else 0.0, "scale": size}
	p.merge(extra)
	props.append(p)
