class_name Stable
extends Node3D
## Taming and riding. One pet runs with you; horses, cars and boats come when you tap Ride.

const TAME_REACH := 3.6
## Making or taming these adds them for good: item id -> ride.
const FROM_ITEM := {"motorcar": "car", "raft": "raft", "sail_boat": "sail_boat", "motor_boat": "motor_boat"}
const HORSE_FOOD := [{"wheat": 3}, {"carrot": 3}, {"berries": 12}]
const BOATS := ["motor_boat", "sail_boat", "raft"]

var main: Node3D
var pet: Pet = null
var mount: Mount = null
var riding := false
var _pick: ChoicePanel
var _shore := 0.0


func _ready() -> void:
	if data().has("pet"):
		_bring_pet()
	main.hud.ride_pressed.connect(press)
	_pick = ChoicePanel.new()
	main.hud.add_child(_pick)
	_pick.closed.connect(main.hud.close_panel)
	_pick.picked.connect(func(id: String) -> void:
		main.hud.close_panel()
		get_on(id))


func data() -> Dictionary:
	return main.state.adventure


func rides() -> Dictionary:
	if not data().has("rides"):
		data()["rides"] = {}
	return data()["rides"]


## What you could get on here and now, best first.
func ready_here() -> Array:
	var have := rides()
	if main.cave is Moon:
		return ["rover"] if main.adventure.space.has("rover_bay") else []
	if main.cave != null:
		return []
	if by_water():
		return BOATS.filter(func(b: String) -> bool: return have.has(b)).slice(0, 1)
	return ["car", "horse"].filter(func(r: String) -> bool: return have.has(r))


func by_water() -> bool:
	if main.player.is_swimming():
		return true
	return _water_spot() != Vector3.INF


## Water deep enough to float in, a few steps from here.
func _water_spot() -> Vector3:
	var p: Vector3 = main.player.global_position
	if p.y > WorldGen.SEA_LEVEL + 2.0:
		return Vector3.INF
	for r in [2.0, 4.0, 6.0]:
		for k in 8:
			var a := k * TAU / 8.0 + 0.2
			var x: float = p.x + cos(a) * r
			var z: float = p.z + sin(a) * r
			if main.chunks.ground_height(x, z) < WorldGen.SEA_LEVEL - 1.1:
				return Vector3(x, WorldGen.SEA_LEVEL, z)
	return Vector3.INF


func press() -> void:
	if riding:
		get_off()
		return
	var list := ready_here()
	if list.is_empty():
		return
	if list.size() == 1:
		get_on(list[0])
		return
	_pick.show_choices("What will you ride?", list.map(func(r: String) -> Dictionary:
		return {"id": r, "name": Mount.KINDS[r]["name"], "text": "%.1f times as fast as walking" % float(Mount.KINDS[r]["speed"])}))
	main.hud.open_panel(_pick)


func get_on(id: String) -> void:
	if riding or main.build.active:
		return
	main.gatherer.stop()
	var k: Dictionary = Mount.KINDS[id]
	if k.has("boat"):
		var spot: Vector3 = main.player.global_position if main.player.is_swimming() else _water_spot()
		if spot == Vector3.INF:
			return
		main.player.global_position = Vector3(spot.x, WorldGen.SEA_LEVEL + 0.1, spot.z)
		main.player.velocity = Vector3.ZERO
	if is_instance_valid(mount):
		mount.queue_free()
	mount = Mount.new(id, int(rides().get("horse", {}).get("coat", 0)) if id == "horse" else 0)
	main.player.add_child(mount)
	main.player.riding = k["pose"]
	main.player.ride_speed = float(k["speed"])
	main.player.seat = Vector2(float(k["seat"]), float(k["back"]))
	main.player.floating = k.has("boat")
	riding = true
	_shore = 0.0
	PixelFx.play(main, "poof" if not k.has("boat") else "splash", main.player.global_position + Vector3(0, 0.3, 0), 2.2)
	main.audio.play("splash" if k.has("boat") else ("machine_start" if id in ["car", "rover"] else "footstep"), 0.9)
	main._refresh_target()


## ashore puts you on dry land in front of the boat.
func get_off(ashore := Vector3.INF) -> void:
	if not riding:
		return
	riding = false
	var p: Player = main.player
	p.riding = ""
	p.ride_speed = 1.0
	p.seat = Vector2.ZERO
	p.floating = false
	p.jog = Vector2.ZERO
	if ashore != Vector3.INF:
		p.global_position = ashore
	if is_instance_valid(mount):
		mount.queue_free()
	mount = null
	main._refresh_target()


func _process(delta: float) -> void:
	main.hud.set_ride(riding or not ready_here_cached().is_empty(), "Get off" if riding else _label())
	if not riding or not is_instance_valid(mount):
		return
	var p: Player = main.player
	var speed := Vector2(p.velocity.x, p.velocity.z).length()
	mount.rotation.y = p.body_yaw()
	mount.animate(delta, speed)
	p.jog = mount.jog()
	if p.floating:
		_shore += delta
		var ahead: Vector3 = p.global_position + p.facing() * 2.4
		var h: float = main.chunks.ground_height(ahead.x, ahead.z)
		if _shore > 0.8 and p.move_input.length() > 0.3 and h > WorldGen.SEA_LEVEL - 0.45:
			get_off(Vector3(ahead.x, maxf(h, WorldGen.SEA_LEVEL - 0.4) + 0.3, ahead.z))
	elif p.is_swimming():
		main.adventure.say("%s stays on the bank" % ("Your horse" if mount.kind == "horse" else "The car"))
		get_off()


var _here: Array = []
var _here_t := 0


## ready_here looks at the ground all round, so it is only asked now and then.
func ready_here_cached() -> Array:
	var now := Time.get_ticks_msec()
	if now - _here_t > 300:
		_here_t = now
		_here = ready_here()
		main.creatures.tasty = Pens.FEED.any(func(f: String) -> bool: return main.inventory.count(f) > 0)
	return _here


func _label() -> String:
	var l := ready_here_cached()
	return "Ride" if l.size() != 1 else {"horse": "Ride", "car": "Drive", "rover": "Drive"}.get(l[0], "Sail")


## A car or boat from the bag: it is yours from now on, and never lost.
func unpack(item: String) -> bool:
	var ride: String = FROM_ITEM.get(item, "")
	if ride == "":
		return false
	rides()[ride] = {}
	main.adventure.say("The %s is yours. %s" % [ItemDB.item_name(item).to_lower(), "Tap Sail beside deep water" if Mount.KINDS[ride].has("boat") else "Tap Drive whenever you want it"])
	return true


func target(at: Vector3) -> Dictionary:
	if riding:
		return {}
	var best := {}
	var near := TAME_REACH
	for c in main.creatures.all():
		var pet_kind := Pet.KINDS.has(c.type)
		if c.type != "horse" and not (pet_kind and c.cid < 9000 and c.hp <= float(c.info["hp"]) * 0.5):
			continue
		var d := Gatherer._flat_dist(at, c.position)
		if d < near:
			near = d
			best = {"type": c.type, "pos": c.position, "creature": c, "label": "Tame", "name": c.info["name"], "pull": 3.0}
			best["problem"] = "Needs %s" % (_food_text() if c.type == "horse" else Cost.text(Pet.KINDS[c.type]["food"])) if _cost(c.type).is_empty() else ""
	return best


func _food_text() -> String:
	return "3 wheat or carrots"


## What taming would take from the bag, or {} when you haven't got it.
func _cost(type: String) -> Dictionary:
	for c in (HORSE_FOOD if type == "horse" else [Pet.KINDS[type]["food"]]):
		if Cost.have(c, main.inventory, null):
			return c
	return {}


func use(t: Dictionary) -> void:
	var c: Creature = t["creature"]
	if not is_instance_valid(c) or not c.alive():
		return
	var cost := _cost(c.type)
	if cost.is_empty():
		main.adventure.say("To tame it you need %s" % (_food_text() if c.type == "horse" else Cost.text(Pet.KINDS[c.type]["food"]).to_lower()), Color.WHITE)
		return
	if c.type != "horse" and main.skills.level("combat") < int(Pet.KINDS[c.type]["level"]):
		main.adventure.say("It won't follow you until you reach Combat %d" % int(Pet.KINDS[c.type]["level"]), Color.WHITE)
		return
	Cost.pay(cost, main.inventory, null)
	_take(c)
	main.audio.play("chime", 0.9)
	main.player.gesture("place")
	if c.type == "horse":
		var first := not rides().has("horse")
		rides()["horse"] = {"coat": absi(c.cid + c.chunk.x * 3 + c.chunk.y)}
		main.adventure.say("You tamed a horse!" if first else "You swapped horses")
		if first:
			main.hud.guide.say("The horse is yours. Tap Ride any time and it comes to you.")
		return
	var old: Dictionary = data().get("pet", {})
	data()["pet"] = {"type": c.type, "name": Pet.NAMES[randi() % Pet.NAMES.size()]}
	_bring_pet()
	main.adventure.say("%s the %s runs with you now" % [data()["pet"]["name"], c.info["name"].to_lower()])
	if not old.is_empty():
		main.adventure.say("%s goes back to the wild" % old["name"], Color.WHITE)
	else:
		main.hud.guide.say("%s will follow you and fight beside you, even in caves, and can never be hurt." % data()["pet"]["name"])


## The wild animal is gone from its place for a while.
func _take(c: Creature) -> void:
	PixelFx.play(main, "gold", c.position, 2.0)
	if c.cid < 9000:
		main.state.slay(c.chunk, c.cid, Creatures.RESPAWN)
	if main.creatures._by_chunk.has(c.chunk):
		main.creatures._by_chunk[c.chunk].erase(c)
	c.mode = "dead"
	c.queue_free()


func _bring_pet() -> void:
	if is_instance_valid(pet):
		pet.queue_free()
	pet = Pet.new()
	add_child(pet)
	pet.setup(data()["pet"], main)
