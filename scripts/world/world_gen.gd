class_name WorldGen
extends RefCounted
## Pure world maths from a seed: heights, biomes, ground colours and props.
## Safe to call from worker threads (noise objects are only read after _init).

enum Biome { OCEAN, BEACH, GRASSLAND, FOREST, HILLS, MOUNTAINS, DESERT, TUNDRA, SWAMP }

const SEA_LEVEL := 0.0
const ISLE_CELL := 230.0
const SPAWN_SAFE_RADIUS := 60.0
const SPAWN_BLEND_RADIUS := 170.0
const PROP_CELL := 4.0
## Ember rocks: a few chunks get a small cluster, never near spawn. Added after the normal props
## so older saves' prop ids stay the same.
const EMBER_CHANCE := 1.0 / 12.0
const EMBER_MIN_DIST := 80.0
## Time rifts: at most one per RIFT_REGION x RIFT_REGION chunks, never near spawn. Each has a ring
## of ember rocks (added after everything else in its chunk) and rift raptors guarding it.
const RIFT_REGION := 8
const RIFT_CHANCE := 0.6
const RIFT_MIN_DIST := 250.0
const RIFT_EMBERS := 6
## Creatures: chance per chunk of a group of animals, and of guardians in the danger rings.
const ANIMAL_CHANCE := 0.12
const GUARDIAN_CHANCE := 0.1
const GUARDIAN_PER_RING := 0.03
## Ore sites (copper and tin) and clay pits. Appended after every older prop so saved prop ids
## never move. Ore gets richer further out; rings 1 and 2 are guarded by bandits, ring 3 by trolls.
const ORE_CHANCE := [0.07, 0.12, 0.15, 0.18]
const ORE_MIN_DIST := 60.0
const CLAY_CHANCE := 0.3
## Iron rock sites and golem-guarded ruins. Both only exist beyond the safe start area.
const IRON_CHANCE := [0.0, 0.1, 0.13, 0.16]
const RUIN_CHANCE := [0.0, 0.05, 0.07, 0.09]
const COAL_CHANCE := [0.0, 0.1, 0.13, 0.16]
const IRON_MIN_DIST := 90.0
## Caves: at most one per CAVE_REGION x CAVE_REGION chunks, never right by the start.
const CAVE_REGION := 5
const CAVE_CHANCE := 0.75
const CAVE_MIN_DIST := 90.0

## Chance per 4 m cell of each prop type, by biome.
const PROP_TABLE := {
	Biome.GRASSLAND: {"oak": 0.04, "pine": 0.01, "berry_bush": 0.03, "rock": 0.02, "stick": 0.02, "flint": 0.012, "fiber": 0.05, "wild_wheat": 0.03},
	Biome.FOREST: {"pine": 0.13, "oak": 0.09, "berry_bush": 0.03, "rock": 0.02, "stick": 0.05, "fiber": 0.03, "flint": 0.01},
	Biome.HILLS: {"pine": 0.05, "rock": 0.06, "boulder": 0.03, "flint": 0.03, "fiber": 0.02, "stick": 0.01},
	Biome.MOUNTAINS: {"rock": 0.06, "boulder": 0.06, "pine": 0.02, "flint": 0.02},
	Biome.DESERT: {"cactus": 0.03, "rock": 0.02, "boulder": 0.01, "flint": 0.02, "dead_tree": 0.01},
	Biome.TUNDRA: {"pine": 0.04, "dead_tree": 0.02, "rock": 0.03, "boulder": 0.02, "stick": 0.01},
	Biome.SWAMP: {"dead_tree": 0.05, "oak": 0.02, "fiber": 0.08, "berry_bush": 0.02, "stick": 0.03},
	Biome.BEACH: {"palm": 0.03, "rock": 0.01, "stick": 0.01, "flint": 0.02},
	Biome.OCEAN: {},
}

var world_seed: int
var _cont := FastNoiseLite.new()
var _hill := FastNoiseLite.new()
var _mount := FastNoiseLite.new()
var _temp := FastNoiseLite.new()
var _moist := FastNoiseLite.new()
## Rivers wind through worlds made since they were added. Older worlds keep the land they were built on.
var rivers := false
var _river := FastNoiseLite.new()
## Waterfalls: the steepest drop in a chunk now and then gets one.
const FALL_CHANCE := 0.3
const FALL_DROP := 4.2


func _init(s: int, with_rivers := false) -> void:
	world_seed = s
	rivers = with_rivers
	_setup(_river, s + 5, 0.0017, 2, FastNoiseLite.FRACTAL_FBM)
	_setup(_cont, s, 0.0008, 3, FastNoiseLite.FRACTAL_FBM)
	_setup(_hill, s + 1, 0.006, 4, FastNoiseLite.FRACTAL_FBM)
	_setup(_mount, s + 2, 0.0025, 4, FastNoiseLite.FRACTAL_RIDGED)
	_setup(_temp, s + 3, 0.0007, 2, FastNoiseLite.FRACTAL_FBM)
	_setup(_moist, s + 4, 0.0009, 2, FastNoiseLite.FRACTAL_FBM)


static func _setup(n: FastNoiseLite, s: int, f: float, octaves: int, fractal: int) -> void:
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.seed = s
	n.frequency = f
	n.fractal_type = fractal
	n.fractal_octaves = octaves


func height(x: float, z: float) -> float:
	var c := _cont.get_noise_2d(x, z)
	var hills := _hill.get_noise_2d(x, z) * 6.0
	var ridge := clampf((_mount.get_noise_2d(x, z) + 1.0) * 0.5, 0.0, 1.0)
	var mask := smoothstep(0.2, 0.55, c)
	var h := c * 30.0 + 6.0 + hills + ridge * ridge * 70.0 * mask
	var d := sqrt(x * x + z * z)
	var safe := 4.0 + hills * 0.4
	h = lerpf(safe, h, smoothstep(SPAWN_SAFE_RADIUS, SPAWN_BLEND_RADIUS, d))
	if c < -0.24:
		h = _isle(x, z, c, h)
	if rivers and h > -2.0 and h < 24.0:
		# A bed two metres deep where the noise crosses zero, with banks that ease up to the land beside it.
		var r := absf(_river.get_noise_2d(x, z))
		if r < 0.17:
			var near := (1.0 - smoothstep(0.008, 0.17, r)) * (1.0 - smoothstep(14.0, 24.0, h)) * smoothstep(48.0, 95.0, d)
			h = lerpf(h, -1.9, near)
	return h


## Small islands out in deep water: some squares of open sea have one near their middle.
func _isle(x: float, z: float, c: float, h: float) -> float:
	var cx := floori(x / ISLE_CELL)
	var cz := floori(z / ISLE_CELL)
	var r := hash_chunk(world_seed + 5501, cx, cz)
	if r % 10 >= 7:
		return h
	var ox := (cx + 0.5) * ISLE_CELL + float((r / 16) % 80 - 40)
	var oz := (cz + 0.5) * ISLE_CELL + float((r / 2048) % 80 - 40)
	var d := Vector2(x - ox, z - oz).length() + _hill.get_noise_2d(x * 3.0, z * 3.0) * 9.0
	var wide := 24.0 + float((r / 300000) % 16)
	if d > wide + 26.0:
		return h
	var up := (1.0 - smoothstep(wide - 14.0, wide + 26.0, d)) * smoothstep(0.24, 0.32, -c)
	return lerpf(h, 4.6 + _hill.get_noise_2d(x * 2.0, z * 2.0) * 3.0, up)


func biome(x: float, z: float) -> int:
	return _biome_at(x, z, height(x, z))


func _biome_at(x: float, z: float, h: float) -> int:
	var t := _temp.get_noise_2d(x, z)
	var m := _moist.get_noise_2d(x, z)
	if x * x + z * z < SPAWN_BLEND_RADIUS * SPAWN_BLEND_RADIUS:
		return Biome.GRASSLAND if h > 1.5 else Biome.BEACH
	if h < SEA_LEVEL - 0.5:
		return Biome.OCEAN
	if h < 1.5:
		return Biome.SWAMP if (m > 0.2 and t > -0.1) else Biome.BEACH
	if h > 38.0:
		return Biome.MOUNTAINS
	if h > 22.0:
		return Biome.HILLS
	if t > 0.2 and m < -0.05:
		return Biome.DESERT
	if t < -0.25:
		return Biome.TUNDRA
	if m > 0.3 and t > 0.0 and h < 7.0:
		return Biome.SWAMP
	if m > 0.05:
		return Biome.FOREST
	return Biome.GRASSLAND


func ground_colour(b: int, h: float) -> Color:
	match b:
		Biome.OCEAN:
			return Color(0.62, 0.58, 0.42)
		Biome.BEACH:
			return Color(0.86, 0.79, 0.55)
		Biome.FOREST:
			return Color(0.27, 0.48, 0.22)
		Biome.HILLS:
			return Color(0.47, 0.57, 0.31)
		Biome.MOUNTAINS:
			return Color(0.93, 0.94, 0.96) if h > 58.0 else Color(0.5, 0.48, 0.46)
		Biome.DESERT:
			return Color(0.88, 0.75, 0.48)
		Biome.TUNDRA:
			return Color(0.8, 0.84, 0.82)
		Biome.SWAMP:
			return Color(0.32, 0.4, 0.24)
	return Color(0.44, 0.64, 0.29)


## Props for one chunk, in a fixed order: a prop's index is its id.
func props_for_chunk(cx: int, cz: int, chunk_size: float) -> Array:
	var out := []
	var rng := RandomNumberGenerator.new()
	rng.seed = hash_chunk(world_seed, cx, cz)
	var cells := int(chunk_size / PROP_CELL)
	var ox := cx * chunk_size
	var oz := cz * chunk_size
	for j in cells:
		for i in cells:
			var jx := rng.randf()
			var jz := rng.randf()
			var roll := rng.randf()
			var rot := rng.randf() * TAU
			var scl := rng.randf_range(0.8, 1.25)
			var x := ox + (i + jx) * PROP_CELL
			var z := oz + (j + jz) * PROP_CELL
			x = minf(x, ox + chunk_size - 0.01)
			z = minf(z, oz + chunk_size - 0.01)
			if x * x + z * z < 16.0:
				continue
			var h := height(x, z)
			if h > SEA_LEVEL - 1.5 and h < SEA_LEVEL + 0.3:
				if roll < 0.03:
					out.append({"type": "fishing_spot", "pos": Vector3(x, SEA_LEVEL + 0.02, z), "rot": rot, "scale": 1.0})
				continue
			if h <= SEA_LEVEL + 0.3:
				continue
			var t := _pick(PROP_TABLE[_biome_at(x, z, h)], roll)
			if t != "":
				out.append({"type": t, "pos": Vector3(x, h, z), "rot": rot, "scale": scl})
	_add_ember_rocks(out, cx, cz, chunk_size)
	_add_rift(out, cx, cz, chunk_size)
	_add_ores(out, cx, cz, chunk_size)
	_add_clay(out, cx, cz, chunk_size)
	_add_iron(out, cx, cz, chunk_size)
	_add_ruins(out, cx, cz, chunk_size)
	_add_coal(out, cx, cz, chunk_size)
	_add_waterfall(out, cx, cz, chunk_size)
	_add_cave(out, cx, cz, chunk_size)
	return out


## A waterfall down the steepest slope of a few in the chunk, when there is one steep enough. Only for show.
func _add_waterfall(out: Array, cx: int, cz: int, chunk_size: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash_chunk(world_seed + 8111, cx, cz)
	if rng.randf() >= FALL_CHANCE:
		return
	var best := FALL_DROP
	var found := {}
	for attempt in 8:
		var x := cx * chunk_size + rng.randf_range(6.0, chunk_size - 6.0)
		var z := cz * chunk_size + rng.randf_range(6.0, chunk_size - 6.0)
		var h := height(x, z)
		if h < SEA_LEVEL + 3.0 or x * x + z * z < 6400.0:
			continue
		var down := Vector2(height(x - 2.5, z) - height(x + 2.5, z), height(x, z - 2.5) - height(x, z + 2.5))
		if down.length() < 0.5:
			continue
		var way := down.normalized() * 2.5
		var low := height(x + way.x, z + way.y)
		var drop := height(x - way.x, z - way.y) - low
		if drop > best:
			best = drop
			found = {"type": "waterfall", "pos": Vector3(x + way.x, low, z + way.y), "rot": atan2(way.x, way.y), "scale": drop / 5.0}
	if not found.is_empty():
		out.append(found)


## The cave in a region of chunks, or {}: {chunk, key, pos, rot, ring}. The way in faces downhill.
func cave_in_region(rx: int, rz: int, chunk_size: float) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash_chunk(world_seed + 7103, rx, rz)
	if rng.randf() >= CAVE_CHANCE:
		return {}
	var best := {}
	var best_slope := -1.0
	for attempt in 6:   # caves belong in hillsides, so take the steepest of a few spots
		var cx := rx * CAVE_REGION + rng.randi_range(0, CAVE_REGION - 1)
		var cz := rz * CAVE_REGION + rng.randi_range(0, CAVE_REGION - 1)
		var x := cx * chunk_size + rng.randf_range(8.0, chunk_size - 8.0)
		var z := cz * chunk_size + rng.randf_range(8.0, chunk_size - 8.0)
		if x * x + z * z < CAVE_MIN_DIST * CAVE_MIN_DIST:
			continue
		var h := height(x, z)
		if h <= SEA_LEVEL + 1.5:
			continue
		var down := Vector2(height(x - 4.0, z) - height(x + 4.0, z), height(x, z - 4.0) - height(x, z + 4.0))
		if down.length() > best_slope and down.length() < 7.0:
			best_slope = down.length()
			best = {"chunk": Vector2i(cx, cz), "key": Vector2i(rx + Cave.KEYS, rz + Cave.KEYS), "pos": Vector3(x, h, z), "rot": atan2(down.x, down.y),
				"ring": clampi(Combat.ring(Vector3(x, 0, z)), 0, 3)}
	return best


func cave_for_chunk(cx: int, cz: int, chunk_size: float) -> Dictionary:
	var c := cave_in_region(floori(float(cx) / CAVE_REGION), floori(float(cz) / CAVE_REGION), chunk_size)
	if c.is_empty() or c["chunk"] != Vector2i(cx, cz):
		return {}
	return c


## The way into a cave, last of all. Trees and rocks where it stands give way (they keep their ids).
func _add_cave(out: Array, cx: int, cz: int, chunk_size: float) -> void:
	var c := cave_for_chunk(cx, cz, chunk_size)
	if c.is_empty():
		return
	var at: Vector3 = c["pos"]
	var front := at + Vector3(sin(c["rot"]), 0, cos(c["rot"])) * 3.5
	for p in out:
		if Vector2(p["pos"].x - at.x, p["pos"].z - at.z).length() < 4.5 or Vector2(p["pos"].x - front.x, p["pos"].z - front.z).length() < 3.0:
			p["type"] = "gone"
	out.append({"type": "cave_mouth", "pos": at + Vector3(0, -0.25, 0), "rot": c["rot"], "scale": 1.0})


## The ore site in a chunk, or {}: {kind, pos, count, guard, guard_count}. Pure and deterministic.
func ore_site(cx: int, cz: int, chunk_size: float) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash_chunk(world_seed + 6007, cx, cz)
	var center := Vector3((cx + 0.5) * chunk_size, 0.0, (cz + 0.5) * chunk_size)
	var ring := Combat.ring(center)
	var roll := rng.randf()
	var kind_roll := rng.randf()
	var x := cx * chunk_size + rng.randf_range(8.0, chunk_size - 8.0)
	var z := cz * chunk_size + rng.randf_range(8.0, chunk_size - 8.0)
	var extra := rng.randi_range(0, 2)
	if roll >= ORE_CHANCE[clampi(ring, 0, 3)] or x * x + z * z < ORE_MIN_DIST * ORE_MIN_DIST:
		return {}
	var h := height(x, z)
	if h <= SEA_LEVEL + 0.3:
		return {}
	# Tin only turns up outside the safe start area.
	var kind := "copper_rock" if (ring == 0 or kind_roll < 0.6) else "tin_rock"
	var guard := ""
	var guard_count := 0
	if ring >= 3 or (ring >= 2 and _biome_at(x, z, h) == Biome.MOUNTAINS):
		guard = "troll"
		guard_count = 1
	elif ring >= 1:
		guard = "bandit"
		guard_count = 1 + ring
	return {"kind": kind, "pos": Vector3(x, h, z), "count": 1 + ring + extra, "guard": guard, "guard_count": guard_count}


## A deterministic site for `kind` ("iron", "ruin" or "coal") in a chunk, or {}: {pos, count, guard, guard_count}.
func _special_site(kind: String, cx: int, cz: int, chunk_size: float) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash_chunk(world_seed + {"iron": 6101, "ruin": 6203, "coal": 6403}[kind], cx, cz)
	var center := Vector3((cx + 0.5) * chunk_size, 0.0, (cz + 0.5) * chunk_size)
	var ring := clampi(Combat.ring(center), 0, 3)
	var roll := rng.randf()
	var x := cx * chunk_size + rng.randf_range(8.0, chunk_size - 8.0)
	var z := cz * chunk_size + rng.randf_range(8.0, chunk_size - 8.0)
	var extra := rng.randi_range(0, 2)
	var chance: float = {"iron": IRON_CHANCE, "ruin": RUIN_CHANCE, "coal": COAL_CHANCE}[kind][ring]
	if roll >= chance or x * x + z * z < IRON_MIN_DIST * IRON_MIN_DIST:
		return {}
	var h := height(x, z)
	if h <= SEA_LEVEL + 0.3:
		return {}
	var guard := ""
	var guard_count := 0
	if kind == "ruin":
		guard = "stone_golem"
		guard_count = 1 + (1 if ring >= 3 else 0)
	elif ring >= 2:
		guard = "troll"
		guard_count = 1
	elif ring >= 1:
		guard = "bandit"
		guard_count = 2
	return {"pos": Vector3(x, h, z), "count": 3 if kind == "ruin" else 2 + extra, "guard": guard, "guard_count": guard_count}


func iron_site(cx: int, cz: int, chunk_size: float) -> Dictionary:
	return _special_site("iron", cx, cz, chunk_size)


func ruin_site(cx: int, cz: int, chunk_size: float) -> Dictionary:
	return _special_site("ruin", cx, cz, chunk_size)


func _add_iron(out: Array, cx: int, cz: int, chunk_size: float) -> void:
	var site := iron_site(cx, cz, chunk_size)
	if site.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash_chunk(world_seed + 6107, cx, cz)
	var c: Vector3 = site["pos"]
	for k in int(site["count"]):
		var a := rng.randf() * TAU
		var d := rng.randf_range(0.0, 3.2)
		var x := c.x + cos(a) * d
		var z := c.z + sin(a) * d
		var h := height(x, z)
		if h > SEA_LEVEL + 0.3:
			out.append({"type": "iron_rock", "pos": Vector3(x, h, z), "rot": rng.randf() * TAU, "scale": rng.randf_range(0.9, 1.2)})


func coal_site(cx: int, cz: int, chunk_size: float) -> Dictionary:
	return _special_site("coal", cx, cz, chunk_size)


func _add_coal(out: Array, cx: int, cz: int, chunk_size: float) -> void:
	var site := coal_site(cx, cz, chunk_size)
	if site.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash_chunk(world_seed + 6409, cx, cz)
	var c: Vector3 = site["pos"]
	for k in int(site["count"]):
		var a := rng.randf() * TAU
		var d := rng.randf_range(0.0, 3.2)
		var x := c.x + cos(a) * d
		var z := c.z + sin(a) * d
		var h := height(x, z)
		if h > SEA_LEVEL + 0.3:
			out.append({"type": "coal_rock", "pos": Vector3(x, h, z), "rot": rng.randf() * TAU, "scale": rng.randf_range(0.9, 1.2)})


func _add_ruins(out: Array, cx: int, cz: int, chunk_size: float) -> void:
	var site := ruin_site(cx, cz, chunk_size)
	if site.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash_chunk(world_seed + 6211, cx, cz)
	var c: Vector3 = site["pos"]
	for k in int(site["count"]):
		var a := k * TAU / 3.0 + rng.randf_range(-0.3, 0.3)
		var x := c.x + cos(a) * 3.0
		var z := c.z + sin(a) * 3.0
		var h := height(x, z)
		if h > SEA_LEVEL + 0.3:
			out.append({"type": "ruin", "pos": Vector3(x, h, z), "rot": rng.randf() * TAU, "scale": rng.randf_range(0.9, 1.15)})


func _add_ores(out: Array, cx: int, cz: int, chunk_size: float) -> void:
	var site := ore_site(cx, cz, chunk_size)
	if site.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash_chunk(world_seed + 6011, cx, cz)
	var c: Vector3 = site["pos"]
	for k in int(site["count"]):
		var a := rng.randf() * TAU
		var d := rng.randf_range(0.0, 3.2)
		var x := c.x + cos(a) * d
		var z := c.z + sin(a) * d
		var h := height(x, z)
		if h > SEA_LEVEL + 0.3:
			out.append({"type": site["kind"], "pos": Vector3(x, h, z), "rot": rng.randf() * TAU, "scale": rng.randf_range(0.9, 1.2)})


## Clay pits sit on low ground near water.
func _add_clay(out: Array, cx: int, cz: int, chunk_size: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash_chunk(world_seed + 3331, cx, cz)
	if rng.randf() >= CLAY_CHANCE:
		return
	for attempt in 10:
		var x := cx * chunk_size + rng.randf_range(4.0, chunk_size - 4.0)
		var z := cz * chunk_size + rng.randf_range(4.0, chunk_size - 4.0)
		var h := height(x, z)
		if h > SEA_LEVEL + 0.3 and h < SEA_LEVEL + 1.6 and x * x + z * z > 400.0:
			for k in rng.randi_range(2, 3):
				var px := x + rng.randf_range(-2.0, 2.0)
				var pz := z + rng.randf_range(-2.0, 2.0)
				var ph := height(px, pz)
				if ph > SEA_LEVEL + 0.3:
					out.append({"type": "clay_pit", "pos": Vector3(px, ph, pz), "rot": rng.randf() * TAU, "scale": rng.randf_range(0.9, 1.2)})
			return


## The rift in a region of chunks, or {} when it has none: {"chunk": Vector2i, "pos": Vector3}.
func rift_in_region(rx: int, rz: int, chunk_size: float) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash_chunk(world_seed + 4241, rx, rz)
	if rng.randf() >= RIFT_CHANCE:
		return {}
	var cx := rx * RIFT_REGION + rng.randi_range(0, RIFT_REGION - 1)
	var cz := rz * RIFT_REGION + rng.randi_range(0, RIFT_REGION - 1)
	var x := cx * chunk_size + rng.randf_range(10.0, chunk_size - 10.0)
	var z := cz * chunk_size + rng.randf_range(10.0, chunk_size - 10.0)
	if x * x + z * z < RIFT_MIN_DIST * RIFT_MIN_DIST:
		return {}
	var h := height(x, z)
	if h <= SEA_LEVEL + 0.5:
		return {}
	return {"chunk": Vector2i(cx, cz), "pos": Vector3(x, h, z)}


func rift_for_chunk(cx: int, cz: int, chunk_size: float) -> Dictionary:
	var r := rift_in_region(floori(float(cx) / RIFT_REGION), floori(float(cz) / RIFT_REGION), chunk_size)
	if r.is_empty() or r["chunk"] != Vector2i(cx, cz):
		return {}
	return r


func _add_rift(out: Array, cx: int, cz: int, chunk_size: float) -> void:
	var r := rift_for_chunk(cx, cz, chunk_size)
	if r.is_empty():
		return
	var c: Vector3 = r["pos"]
	for k in RIFT_EMBERS:
		var a := k * TAU / RIFT_EMBERS + 0.4
		var x := c.x + cos(a) * 6.0
		var z := c.z + sin(a) * 6.0
		var h := height(x, z)
		if h > SEA_LEVEL + 0.3:
			out.append({"type": "ember_rock", "pos": Vector3(x, h, z), "rot": a, "scale": 1.1})
	out.append({"type": "rift", "pos": c, "rot": 0.0, "scale": 1.0})


## Creatures that live in a chunk: [{type, home: Vector3, id}]. The id is the index in this list.
func creatures_for_chunk(cx: int, cz: int, chunk_size: float) -> Array:
	var out := []
	var rng := RandomNumberGenerator.new()
	rng.seed = hash_chunk(world_seed + 9173, cx, cz)
	var center := Vector3((cx + 0.5) * chunk_size, 0.0, (cz + 0.5) * chunk_size)
	var ring := Combat.ring(center)
	var roll := rng.randf()
	var pick := rng.randf()
	var count := rng.randi_range(1, 3)
	var bx := cx * chunk_size + rng.randf_range(5.0, chunk_size - 5.0)
	var bz := cz * chunk_size + rng.randf_range(5.0, chunk_size - 5.0)
	if roll < ANIMAL_CHANCE:
		var t := "deer" if pick < 0.65 else "boar"
		_add_group(out, rng, t, count if t == "deer" else 1, bx, bz)
	elif ring > 0 and roll < ANIMAL_CHANCE + GUARDIAN_CHANCE + GUARDIAN_PER_RING * ring:
		var t: String = Creatures.RING_GUARDIANS[ring]
		_add_group(out, rng, t, clampi(count, 2, 3) if t == "dire_wolf" else 1, bx, bz)
	var rift := rift_for_chunk(cx, cz, chunk_size)
	if not rift.is_empty():
		var c: Vector3 = rift["pos"]
		_add_group(out, rng, "rift_raptor", 3, c.x, c.z)
	# Bandits and trolls camp beside rich ore (added last so earlier creature ids never move).
	var site := ore_site(cx, cz, chunk_size)
	if not site.is_empty() and site["guard"] != "":
		var sp: Vector3 = site["pos"]
		_add_group(out, rng, site["guard"], int(site["guard_count"]), sp.x + 4.0, sp.z)
	# Iron guards, then golems at the ruins (fresh rngs, so nothing above shifts).
	for kind in ["iron", "ruin", "coal"]:
		var s2 := _special_site(kind, cx, cz, chunk_size)
		if not s2.is_empty() and s2["guard"] != "":
			var grng := RandomNumberGenerator.new()
			grng.seed = hash_chunk(world_seed + 6301 + {"iron": 0, "ruin": 7, "coal": 14}[kind], cx, cz)
			var gp: Vector3 = s2["pos"]
			_add_group(out, grng, s2["guard"], int(s2["guard_count"]), gp.x + 4.0, gp.z)
	# Farm animals and wild horses graze the open grass (last of all, for the same reason).
	var farm := RandomNumberGenerator.new()
	farm.seed = hash_chunk(world_seed + 8807, cx, cz)
	var luck := farm.randf()
	var away := Vector2(center.x, center.z).length()
	if luck < 0.12 and away > 40.0 and biome(center.x, center.z) == Biome.GRASSLAND:
		if luck < 0.03 and away > 90.0:
			_add_group(out, farm, "horse", 2, center.x, center.z)
		else:
			_add_group(out, farm, ["chicken", "sheep", "cow"][farm.randi_range(0, 2)], farm.randi_range(2, 3), center.x, center.z)
	return out


func _add_group(out: Array, rng: RandomNumberGenerator, type: String, n: int, bx: float, bz: float) -> void:
	for k in n:
		var x := bx + rng.randf_range(-3.0, 3.0)
		var z := bz + rng.randf_range(-3.0, 3.0)
		var h := height(x, z)
		if h > SEA_LEVEL + 0.3:
			out.append({"type": type, "home": Vector3(x, h, z), "id": out.size()})


func _add_ember_rocks(out: Array, cx: int, cz: int, chunk_size: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash_chunk(world_seed + 7919, cx, cz)
	if rng.randf() >= EMBER_CHANCE:
		return
	var n := rng.randi_range(1, 3)
	var bx := cx * chunk_size + rng.randf_range(6.0, chunk_size - 6.0)
	var bz := cz * chunk_size + rng.randf_range(6.0, chunk_size - 6.0)
	for k in n:
		var x := bx + rng.randf_range(-3.5, 3.5)
		var z := bz + rng.randf_range(-3.5, 3.5)
		var rot := rng.randf() * TAU
		var scl := rng.randf_range(0.9, 1.2)
		if x * x + z * z < EMBER_MIN_DIST * EMBER_MIN_DIST:
			continue
		var h := height(x, z)
		if h <= SEA_LEVEL + 0.3:
			continue
		out.append({"type": "ember_rock", "pos": Vector3(x, h, z), "rot": rot, "scale": scl})


static func _pick(table: Dictionary, roll: float) -> String:
	var acc := 0.0
	for t in table:
		acc += table[t]
		if roll < acc:
			return t
	return ""


static func hash_chunk(s: int, cx: int, cz: int) -> int:
	var h := s * 1000003
	h = (h ^ (cx * 73856093)) & 0x7fffffff
	h = (h ^ (cz * 19349663)) & 0x7fffffff
	return h
