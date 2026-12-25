class_name Travel
extends Node3D
## Getting about: waystones you hop between, and caravans you load up and send off to trade.

## Where a caravan can go: {name, age, time in seconds, takes, brings, risk of being robbed}.
const ROUTES := [
	{"id": "coast", "name": "The fishing coast", "age": 3, "time": 480.0, "takes": {"log": 30, "bread": 0, "hide": 6}, "brings": {"coin": 60, "raw_fish": 10}, "risk": 0.08},
	{"id": "hills", "name": "The hill forts", "age": 3, "time": 780.0, "takes": {"bronze_bar": 6, "cooked_meat": 8}, "brings": {"coin": 120, "iron_ore": 12, "rune_shard": 1}, "risk": 0.18},
	{"id": "castle", "name": "The king's castle", "age": 4, "time": 900.0, "takes": {"bread": 14, "iron_bar": 6}, "brings": {"coin": 210, "steel_bar": 4}, "risk": 0.15},
	{"id": "south", "name": "The spice road", "age": 5, "time": 1200.0, "takes": {"steel_bar": 6, "wool": 8}, "brings": {"coin": 340, "rune_shard": 6, "firebloom": 6}, "risk": 0.25},
	{"id": "mills", "name": "The mill towns", "age": 6, "time": 900.0, "takes": {"coal": 30, "clockwork_gear": 3}, "brings": {"coin": 380, "steel_plate": 8}, "risk": 0.12},
	{"id": "port", "name": "The great port", "age": 7, "time": 1200.0, "takes": {"steel_plate": 10, "copper_wire": 20}, "brings": {"coin": 620, "magnet": 3, "ember_shard": 6}, "risk": 0.14},
	{"id": "city", "name": "The far city", "age": 8, "time": 1080.0, "takes": {"glass": 12, "circuit_board": 4}, "brings": {"coin": 780, "copper_wire": 40}, "risk": 0.1},
	{"id": "coastbase", "name": "The launch site", "age": 9, "time": 1200.0, "takes": {"light_alloy": 4, "processor": 1}, "brings": {"coin": 900, "rocket_fuel": 12, "silicon": 10}, "risk": 0.1},
]
const ROB := 0.35         # what bandits take from a caravan with no guard

var main: Node3D
var _t := 0.0
var _carts := {}          # structure id -> Node3D on the road


func stones() -> Array:
	return main.state.structures.filter(func(s) -> bool: return s["type"] == "waystone")


## What a waystone is called: what it stands by.
func name_of(s: Dictionary) -> String:
	var p: Vector3 = main.state.structure_position(s)
	var totem := Village.totem(main.state)
	var home: Vector3 = main.state.structure_position(totem) if not totem.is_empty() else main.player.spawn_point
	var d := Gatherer._flat_dist(p, home)
	var land: String = ["Sea", "Beach", "Grassland", "Forest", "Hill", "Mountain", "Desert", "Snow", "Marsh"][main.gen.biome(p.x, p.z)]
	if d < Village.RADIUS and not totem.is_empty():
		return "Village stone"
	var ways := ["north", "north-east", "east", "south-east", "south", "south-west", "west", "north-west"]
	var a := atan2(p.x - home.x, -(p.z - home.z))
	return "%s stone, %d m %s of home" % [land, int(d), ways[posmod(roundi(a / (TAU / 8.0)), 8)]]


func use_stone(s: Dictionary) -> void:
	var others := stones().filter(func(o) -> bool: return not is_same(o, s))
	if others.is_empty():
		main.hud.toasts.show_text("Build a second waystone somewhere far off, and you can hop between them")
		return
	var at: Vector3 = main.state.structure_position(s)
	others.sort_custom(func(a, b) -> bool: return Gatherer._flat_dist(main.state.structure_position(a), at) < Gatherer._flat_dist(main.state.structure_position(b), at))
	main.adventure.story._ask("Where to?", others.map(func(o) -> Dictionary:
		return {"id": str(others.find(o)), "name": name_of(o), "text": "%d m from here" % int(Gatherer._flat_dist(main.state.structure_position(o), at)), "button": "Go"}),
		func(id: String) -> void: hop(others[int(id)]))


func hop(s: Dictionary) -> void:
	var b = main.creatures.boss
	if b != null and is_instance_valid(b) and b.fighting():
		main.hud.toasts.show_text("Not in the middle of a fight!")
		return
	main.adventure.stable.get_off()
	main.gatherer.stop()
	main.audio.play("glow", 1.0)
	PowerFx.motes(main, main.player.global_position, Extras.GLOW, 40, 1.2, 3.0)
	main.hud.fade()
	var p: Vector3 = main.state.structure_position(s)
	for k in 8:
		var q := p + Vector3(cos(k * TAU / 8.0), 0, sin(k * TAU / 8.0)) * 2.0
		if main.gen.height(q.x, q.z) > WorldGen.SEA_LEVEL + 0.2 and not BuildGrid.conflicts("chest", q, 0.0, main.state.structures):
			p = q
			break
	main.player.global_position = Vector3(p.x, p.y + 0.5, p.z)
	main.player.velocity = Vector3.ZERO
	main.rig.global_position = main.player.global_position
	main.chunks.update_now()
	main.player.global_position.y = main.chunks.ground_height(p.x, p.z) + 0.3
	PowerFx.motes(main, main.player.global_position, Extras.GLOW, 40, 1.2, 3.0)


func places() -> Array:
	return stones().map(func(s) -> Dictionary: return {"kind": "waystone", "pos": main.state.structure_position(s)})


# --- caravans ---

static func route(id: String) -> Dictionary:
	for r in ROUTES:
		if r["id"] == id:
			return r
	return {}


static func routes(age: int) -> Array:
	return ROUTES.filter(func(r) -> bool: return int(r["age"]) <= age)


static func takes(r: Dictionary) -> Dictionary:
	var out := {}
	for id in r["takes"]:
		if int(r["takes"][id]) > 0:
			out[id] = int(r["takes"][id])
	return out


## What comes back: all of it, or less when bandits caught an unguarded caravan. More from a well known route.
static func returns(r: Dictionary, robbed: bool, trips: int) -> Dictionary:
	var out := {}
	for id in r["brings"]:
		var n := float(r["brings"][id]) * (1.0 + minf(0.5, trips * 0.05) if id == "coin" else 1.0)
		out[id] = maxi(1, int(n * ((1.0 - ROB) if robbed else 1.0)))
	return out


func known() -> Dictionary:
	if not main.state.adventure.get("routes") is Dictionary:
		main.state.adventure["routes"] = {}
	return main.state.adventure["routes"]


func use_post(s: Dictionary) -> void:
	var trip = s.get("trip")
	if trip is Dictionary:
		var left: float = float(trip["back"]) - main.state.clock
		if left > 0.0:
			main.hud.toasts.show_text("Your caravan is on the road to %s. Back in about %d min" % [route(trip["route"])["name"].to_lower(), ceili(left / 60.0)])
			return
		_unload(s)
		return
	var guards: int = main.tribe.village.villagers.filter(func(v) -> bool: return v["job"] == "guard" and Village.can_work(v)).size()
	var list := []
	for r in routes(main.age):
		var need := takes(r)
		var ok: bool = need.keys().all(func(id: String) -> bool: return Cost.count(id, main.inventory, main.state) >= int(need[id]))
		list.append({"id": r["id"], "name": "%s   ·   %d min" % [r["name"], int(r["time"] / 60.0)], "text": "Takes %s\nBrings %s%s" % [AdRewards.text(need), AdRewards.text(returns(r, false, int(known().get(r["id"], 0)))),
			"" if guards > 0 else "\nNo guards in the village: bandits might take some of it (%d%%)" % int(float(r["risk"]) * 100.0)], "button": "Send", "off": not ok})
	main.adventure.story._ask("Send a caravan", list, func(id: String) -> void: send(s, id))


func send(s: Dictionary, id: String) -> void:
	var r := route(id)
	if r.is_empty() or not Cost.pay(takes(r), main.inventory, main.state):
		main.hud.toasts.show_text("You haven't got the goods for that")
		return
	var guarded: bool = main.tribe.village.villagers.any(func(v) -> bool: return v["job"] == "guard" and Village.can_work(v))
	s["trip"] = {"route": id, "back": main.state.clock + float(r["time"]), "robbed": not guarded and randf() < float(r["risk"])}
	main.audio.play("place", 0.9)
	main.hud.toasts.show_text("The caravan sets off for %s" % r["name"].to_lower(), Color(1.0, 0.85, 0.4))
	_drive(s, true)
	main.save_game()


func _unload(s: Dictionary) -> void:
	var trip: Dictionary = s["trip"]
	var r := route(trip["route"])
	s.erase("trip")
	if r.is_empty():
		return
	main.adventure.give(returns(r, trip["robbed"], int(known().get(r["id"], 0))), "The caravan brought")
	known()[r["id"]] = int(known().get(r["id"], 0)) + 1
	main.tally("caravan")
	main.audio.play("coin", 1.0)
	if trip["robbed"]:
		main.hud.guide.say("Bandits caught them on the road and took some of it. A guard in the village would ride along.")
	main.skills.add_xp("crafting", 60)
	_clear(s)
	main.save_game()


func _process(delta: float) -> void:
	_t += delta
	if _t < 1.0 or main.cave != null:
		return
	_t = 0.0
	for s in main.state.structures:
		if s["type"] != "caravan_post":
			continue
		var trip = s.get("trip")
		if trip is Dictionary and float(trip["back"]) <= main.state.clock and not trip.get("told", false):
			trip["told"] = true
			main.audio.play("chime", 0.8, 0.0)
			main.hud.toasts.show_text("Your caravan is back from %s. Unload it at the caravan post" % route(trip["route"]).get("name", "the road").to_lower(), Color(1.0, 0.85, 0.4))
			_drive(s, false)


func _key(s: Dictionary) -> String:
	return "%d:%d" % [int(s["pos"][0]), int(s["pos"][2])]


func _clear(s: Dictionary) -> void:
	if _carts.has(_key(s)):
		_carts[_key(s)].queue_free()
		_carts.erase(_key(s))


## The cart rolls away down the road, or rolls up and waits to be unloaded.
func _drive(s: Dictionary, away: bool) -> void:
	_clear(s)
	var cart := cart_model()
	add_child(cart)
	_carts[_key(s)] = cart
	var rot := float(s.get("rot", 0.0))
	var near: Vector3 = main.state.structure_position(s) + Vector3(0.6, 0, 2.6).rotated(Vector3.UP, rot)
	var far := near + Vector3(34.0, 0, 6.0).rotated(Vector3.UP, rot)
	var from := near if away else far
	var to := far if away else near
	var wheels := cart.get_children().filter(func(c) -> bool: return c.has_meta("wheel"))
	var move := func(u: float) -> void:
		var p: Vector3 = from.lerp(to, u)
		p.y = maxf(main.chunks.ground_height(p.x, p.z), WorldGen.SEA_LEVEL)
		cart.position = p
		for w in wheels:
			w.rotation.x = u * 60.0
	cart.rotation.y = atan2(-(to - from).x, -(to - from).z)
	move.call(0.0)
	var tw := cart.create_tween()
	tw.tween_method(move, 0.0, 1.0, 16.0)
	if away:
		tw.tween_callback(func() -> void: _clear(s))


## A covered handcart piled with goods. Points towards -Z.
static func cart_model() -> Node3D:
	var root := Node3D.new()
	var n := Node3D.new()
	root.add_child(n)
	Parts.box(n, Vector3(1.3, 0.12, 2.2), Vector3(0, 0.75, 0), Extras.WOOD)
	for x in [-0.62, 0.62]:
		Parts.box(n, Vector3(0.07, 0.4, 2.2), Vector3(x, 1.0, 0), Extras.DARK)
	for k in 5:
		var a := k / 4.0
		var c := Parts.tube(n, 0.78, 0.44, Vector3(0, 1.15, -0.88 + a * 1.76), Color(0.9, 0.86, 0.75).darkened(0.05 * (k % 2)), "z", -1.0, MeshKit.CLOTH)
		c.scale = Vector3(0.9, 1.0, 1.0)
	for q in [Vector3(0.1, 1.0, 1.05), Vector3(-0.3, 1.0, 1.1)]:
		Parts.loft(n, [[-0.12, 0.17, 0.14], [0.05, 0.2, 0.17], [0.2, 0.1, 0.09]], Color(0.75, 0.55, 0.3), false, 10, MeshKit.CLOTH).position = q
	for x in [-0.4, 0.4]:
		Parts.box(n, Vector3(0.07, 0.07, 1.5), Vector3(x, 0.8, -1.7), Extras.WOOD)
	MeshKit.bake(n, 0.25, 0.04, false)
	for x in [-0.78, 0.78]:
		var w := Node3D.new()
		w.set_meta("wheel", true)
		w.position = Vector3(x, 0.55, 0.15)
		root.add_child(w)
		var rim := MeshInstance3D.new()
		var t := TorusMesh.new()
		t.inner_radius = 0.46
		t.outer_radius = 0.55
		t.rings = 20
		t.ring_segments = 6
		rim.mesh = t
		rim.rotation.z = PI * 0.5
		rim.material_override = Humanoid._material(Extras.DARK, false)
		w.add_child(rim)
		for k in 3:
			Parts.box(w, Vector3(0.05, 0.98, 0.06), Vector3.ZERO, Extras.WOOD).rotation.x = k * PI / 3.0
	return root
