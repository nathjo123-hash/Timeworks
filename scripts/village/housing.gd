class_name Housing
extends RefCounted
## Homes the tribe builds for itself around the totem. Pure rules: which style each age builds,
## how many people a home holds, how many homes the village needs, and where the plots are.
## Homes are ordinary structures of type "home" with a "style" and a "plot" [dx, dz] in plot units.

## Plots sit on a grid this many metres apart, in square rings around the totem.
const SPACING := 7.0
const MIN_RING := 2
const MAX_RING := 9
const MAX_HOMES := 60
## A home keeps this much clear ground around its middle.
const PLOT := 6.0
## How uneven a plot's ground may be before it is skipped.
const MAX_SLOPE := 1.6

## The style each age builds, by age (index 0 = Stone Age).
const STYLES := ["tent", "hut", "hut", "cottage", "cottage", "terrace", "terrace", "flat", "flat"]
const ORDER := ["tent", "hut", "cottage", "terrace", "flat"]
const CAPACITY := {"tent": 3, "hut": 4, "cottage": 5, "terrace": 7, "flat": 12}


static func style_for(age: int) -> String:
	return STYLES[clampi(age, 1, STYLES.size()) - 1]


static func capacity(style: String) -> int:
	return int(CAPACITY.get(style, 3))


## Is style a older than style b?
static func older(a: String, b: String) -> bool:
	return ORDER.find(a) < ORDER.find(b)


## How many homes the current population needs, built in this age's style.
static func homes_needed(villagers: int, age: int) -> int:
	if villagers <= 0:
		return 0
	return mini(MAX_HOMES, ceili(float(villagers) / capacity(style_for(age))))


## Every plot offset in build order: ring by ring outwards, each ring in a fixed turn.
static func plots() -> Array:
	var out := []
	for r in range(MIN_RING, MAX_RING + 1):
		var ring := []
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if maxi(absi(dx), absi(dz)) == r:
					ring.append(Vector2i(dx, dz))
		ring.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return atan2(a.y, a.x) < atan2(b.y, b.x))
		out.append_array(ring)
	return out


static func plot_position(center: Vector3, plot: Vector2i) -> Vector3:
	return Vector3(center.x + plot.x * SPACING, 0.0, center.z + plot.y * SPACING)


## Turned in quarter turns so the front door (local +z) faces the totem.
static func facing(center: Vector3, pos: Vector3) -> float:
	var d := center - pos
	if absf(d.x) > absf(d.z):
		return PI / 2.0 if d.x > 0.0 else -PI / 2.0
	return 0.0 if d.z > 0.0 else PI


static func plot_rect(pos: Vector3) -> Rect2:
	return Rect2(pos.x - PLOT * 0.5, pos.z - PLOT * 0.5, PLOT, PLOT)


## True when anything built or planned (on any layer) overlaps the plot, or the zones rule it out.
static func blocked(pos: Vector3, structures: Array, zones := {}) -> bool:
	var r := plot_rect(pos)
	if not zone_ok(pos, zones):
		return true
	for s in structures:
		var sp := Vector3(s["pos"][0], s["pos"][1], s["pos"][2])
		if r.intersects(BuildGrid.footprint(s["type"], sp, float(s.get("rot", 0.0)))):
			return true
	return false


## Homes never touch a factory zone, and once any town zone is marked their middle must be in one.
static func zone_ok(pos: Vector3, zones: Dictionary) -> bool:
	if zones.is_empty():
		return true
	var any_town := false
	for k in zones:
		if zones[k]["kind"] == "town":
			any_town = true
			break
	if any_town:
		var mid = zones.get(WorldState.zone_key(pos.x, pos.z))
		if mid == null or mid["kind"] != "town":
			return false
	var r := plot_rect(pos)
	var s := WorldState.ZONE_SIZE
	for i in range(floori(r.position.x / s), floori(r.end.x / s) + 1):
		for j in range(floori(r.position.y / s), floori(r.end.y / s) + 1):
			var z = zones.get("%d:%d" % [i, j])
			if z != null and z["kind"] == "factory":
				return false
	return true


static func homes(state: WorldState) -> Array:
	return state.structures.filter(func(s: Dictionary) -> bool: return s["type"] == "home")


## How many people the homes hold between them.
static func total_capacity(home_list: Array) -> int:
	var n := 0
	for h in home_list:
		n += capacity(str(h.get("style", "tent")))
	return n
