class_name Gatherer
extends Node
## Finds what the player can use nearby and does it RuneScape style: one attempt every TICK seconds
## until the node runs out, the bag fills or the player walks away.

signal message(text: String)
signal xp_gained(skill: String, amount: int)
signal changed
## A chest, bed or totem was used.
signal used(structure: Dictionary)
## A planned (ghost) building was tapped.
signal ghost_used(ghost: Dictionary)
## The way into a cave, or out of one, was used.
signal opened(target: Dictionary)
## You have more than one kind of seed: which goes in this plot?
signal choose_crop(plot: Dictionary, crops: Array)
## There is more than one dish you could cook here.
signal choose_dish(fire: Dictionary, recipes: Array)
## Something was gathered: used for trophies.
signal gained(item: String, count: int)
## A line went into the water (see FishingGame).
signal cast
## A tree or anything else with wood in it was cut right through.
signal felled(target: Dictionary)

const USABLE := {"campfire": true, "farm_plot": true, "chest": true, "bed": true, "totem": true,
	"reed_basket": true, "fire_circle": true, "time_machine": true, "grave": true,
	"library": true, "kiln": true, "furnace": true, "blast_furnace": true, "anvil": true, "trader": true, "windmill": true, "market": true, "grand_exchange": true, "foundry": true, "factory": true, "storage_container": true,
	"miner": true, "smelter": true, "constructor": true, "assembler": true, "rocket": true, "waystone": true, "cauldron": true, "caravan_post": true, "trophy_wall": true}
## Structures that open a screen (or sleep) instead of being worked.
const OPENS := ["chest", "reed_basket", "storage_container", "bed", "totem", "fire_circle", "library", "kiln", "furnace", "blast_furnace", "anvil", "windmill", "foundry", "factory", "trader", "market", "grand_exchange", "time_machine", "grave",
	"miner", "smelter", "constructor", "assembler", "rocket", "waystone", "cauldron", "caravan_post", "trophy_wall"]
## Bigger structures can be used from further away.
const REACH := {"fire_circle": 3.2, "time_machine": 3.6, "library": 3.2, "trader": 2.8, "kiln": 2.6, "furnace": 2.6, "blast_furnace": 2.8, "windmill": 3.0, "market": 3.0, "grand_exchange": 4.5, "foundry": 2.8, "factory": 3.4, "rocket": 5.5, "caravan_post": 3.4}

const TICK := 1.2
const STRUCTURE_REACH := 2.6

var player: Player
var chunks: ChunkManager
var state: WorldState
var inventory: Inventory
var skills: Skills
var structures: Structures
var research: Research
var rng := RandomNumberGenerator.new()

var busy := false
var target := {}
var _timer := 0.0
## Seconds left of finishing the last stroke after the tree or rock has gone.
var settling := 0.0
## The cave you are in, or null on the surface.
var cave: Cave = null
var reel := false            # fish with the reeling game rather than by themselves
var luck := 1.0              # above 1 with a lucky potion: more extras, and rarer fish
var dish := ""               # what is being cooked


## Nearest usable thing within reach of pos, or an empty dictionary.
func find_target(pos: Vector3) -> Dictionary:
	var best := {}
	var best_d := INF
	var center := ChunkManager.chunk_coord(pos)
	var around := [cave]
	if cave == null:
		around = []
		for dz in range(-1, 2):
			for dx in range(-1, 2):
				around.append(chunks.get_chunk(center + Vector2i(dx, dz)))
	for ch in around:
		if ch == null:
			continue
		for id in ch.props.size():
			if ch.hidden.has(id):
				continue
			var p: Dictionary = ch.props[id]
			var r := Harvest.rule(p["type"])
			if r.is_empty():
				continue
			var d := _flat_dist(pos, p["pos"])
			if d < _reach(r) and d < best_d:
				best_d = d
				best = {"kind": "prop", "type": p["type"], "pos": p["pos"], "chunk": ch.coord, "id": id, "rule": r}
	if cave != null:
		if not best.is_empty():
			best["label"] = label_for(best)
		return best
	for s in state.structures:
		if not USABLE.has(s["type"]):
			continue
		var sp := state.structure_position(s)
		var d := _flat_dist(pos, sp)
		if d < REACH.get(s["type"], STRUCTURE_REACH) and d < best_d:
			best_d = d
			best = {"kind": "structure", "type": s["type"], "pos": sp, "structure": s}
	for g in state.ghosts:
		var gp := state.structure_position(g)
		var d := _flat_dist(pos, gp)
		if d < Ghosts.reach(g) and d < best_d:
			best_d = d
			best = {"kind": "ghost", "type": g["type"], "pos": gp, "ghost": g}
	if not best.is_empty():
		best["label"] = label_for(best)
	return best


func label_for(t: Dictionary) -> String:
	if t["kind"] == "prop":
		return t["rule"]["action"]
	if t["kind"] == "ghost":
		return "Build"
	var s: Dictionary = t["structure"]
	match s["type"]:
		"campfire":
			return "Cook"
		"chest", "reed_basket", "storage_container":
			return "Open"
		"fire_circle", "library":
			return "Research"
		"kiln", "furnace", "blast_furnace", "anvil", "windmill", "foundry", "factory":
			return "Work"
		"miner", "smelter", "constructor", "assembler":
			return "Check"
		"trader", "market", "grand_exchange":
			return "Trade"
		"waystone":
			return "Travel"
		"cauldron":
			return "Brew"
		"caravan_post":
			return "Caravan"
		"trophy_wall":
			return "Look"
		"time_machine":
			return "Machine"
		"rocket":
			return "Launch"
		"grave":
			return "Grave"
		"bed":
			return "Sleep"
		"totem":
			return "Tribe"
	var p := state.crop_progress(s)
	if p < 0.0:
		return "Plant"
	return "Harvest" if p >= 1.0 else "Growing"


## Why a tree, rock or plant can't be worked yet, in a few words, or "".
func problem_for(t: Dictionary) -> String:
	if t.get("kind", "") != "prop":
		return t.get("problem", "")
	var r: Dictionary = t["rule"]
	if r.has("research") and research != null and not research.is_done(r["research"]):
		return "Learn %s first" % Research.node(r["research"])["name"]
	if r["tool"] != "" and not inventory.has_tool(r["tool"]):
		return "Needs %s" % Harvest.TOOL_NAMES.get(r["tool"], r["tool"])
	if r["skill"] != "" and skills.level(r["skill"]) < r["level"]:
		return "Needs %s %d" % [r["skill"].capitalize(), r["level"]]
	return ""


## What a target is called.
static func name_of(t: Dictionary) -> String:
	if t["kind"] == "adventure":
		return t["name"]
	if t["kind"] == "ghost":
		return "%s (planned)" % BuildPieces.PIECES[t["type"]]["name"]
	if t["kind"] == "structure":
		return BuildPieces.PIECES.get(t["type"], {}).get("name", str(t["type"]).capitalize())
	return {"fiber": "Plant fibre", "stick": "Stick", "ruin": "Old ruin", "cave_mouth": "Cave", "cave_exit": "Way out", "glow_mushroom": "Glowing mushroom", "moon_rock": "Moon rock", "ice_vent": "Frozen vent"}.get(t["type"], str(t["type"]).left(1).to_upper() + str(t["type"]).replace("_", " ").substr(1))


func start(t: Dictionary) -> void:
	stop()
	if t.is_empty():
		return
	player.face_point(t["pos"])
	if t["kind"] == "ghost":
		ghost_used.emit(t["ghost"])
		return
	if t["kind"] == "structure":
		if t["type"] in OPENS:
			used.emit(t["structure"])
			return
		if t["type"] == "farm_plot":
			_use_farm(t["structure"])
			return
		var can := dishes()
		if can.is_empty():
			message.emit("Nothing to cook. Raw fish, raw meat, or 3 wheat at Cooking 5")
			return
		if can.size() > 1 and not can.has(dish):
			choose_dish.emit(t, can)
			return
		if can.size() == 1:
			dish = can[0]
	else:
		var r: Dictionary = t["rule"]
		if r.has("opens"):
			opened.emit(t)
			return
		if problem_for(t) != "":
			Settings.buzz(30)
		if r.has("research") and research != null and not research.is_done(r["research"]):
			message.emit("Your power core hums: \"Learn %s at your research building before you mine this\"" % Research.node(r["research"])["name"])
			return
		if r["tool"] != "" and not inventory.has_tool(r["tool"]):
			message.emit("You need %s" % Harvest.TOOL_NAMES.get(r["tool"], r["tool"]))
			return
		if r["skill"] != "" and skills.level(r["skill"]) < r["level"]:
			message.emit("You need %s level %d" % [r["skill"].capitalize(), r["level"]])
			return
		if inventory.is_full_for(r["item"]):
			message.emit("Your bag is full")
			return
		if Harvest.is_instant(r):
			target = t
			player.gesture("pick")
			_gather()
			target = {}
			changed.emit()
			return
	target = t
	busy = true
	_timer = 0.0
	player.mark = {}
	if reeling():
		cast.emit()
	var kind := work_kind(t)
	if Toil.strikes(kind):      # stand where the tool will reach, and let the blows do the rest
		var home = _place(t["chunk"])
		player.mark = Toil.contact(kind, home.props[t["id"]], t["id"], player.global_position)
		var spot := Toil.place(kind, player.mark)
		player.step_to(spot[0], spot[1])
	changed.emit()


func stop() -> void:
	if busy:
		busy = false
		target = {}
		dish = ""
		changed.emit()


## An axe or pick has landed: that is the moment something comes away.
func land_blow() -> void:
	if busy and target.get("kind", "") == "prop" and Toil.strikes(work_kind(target)):
		_timer = 0.0
		_gather()
		if not busy:
			settling = 0.3


func _process(delta: float) -> void:
	settling = maxf(0.0, settling - delta)
	if not busy:
		return
	if player.move_input.length() > 0.2 or not _still_valid():
		stop()
		return
	if player.is_stepping():
		return
	if reeling():
		return
	_timer += delta
	# Blows do their own counting (see land_blow); this is only in case one never lands.
	var every := TICK * 2.0 if Toil.strikes(work_kind(target)) else TICK
	if _timer >= every:
		_timer -= every
		if target["kind"] == "prop":
			_gather()
		else:
			_cook()


## The chunk or cave that owns a prop.
func _place(c: Vector2i) -> Node3D:
	return cave if cave != null and cave.coord == c else chunks.get_chunk(c)


func _still_valid() -> bool:
	if target.is_empty():
		return false
	if _flat_dist(player.global_position, target["pos"]) > 3.5:
		return false
	if target["kind"] == "prop":
		var ch = _place(target["chunk"])
		return ch != null and not ch.hidden.has(target["id"])
	return true


func reeling() -> bool:
	return reel and target.get("kind", "") == "prop" and target["rule"]["action"] == "Fish"


## The reeling game was won: size is 0 to 1.
func land_fish(id: String, size: float) -> void:
	if not busy or target.get("kind", "") != "prop":
		return
	var r: Dictionary = target["rule"]
	var n := 1
	if id == "raw_fish":
		n = 2 + int(size * 2.0) + skills.level("fishing") / 15
	if rng.randf() < 0.25 * Perks.rank(skills, "fishing", "a"):
		n += 1
	var left := inventory.add(id, n)
	message.emit("+%d %s%s" % [n - left, ItemDB.item_name(id), "" if id == "raw_fish" else "! A rare one"])
	var xp := int(r["xp"]) * (2 + int(FishingGame.fight(id) * 2.0 - 2.0) * 2)
	skills.add_xp("fishing", xp)
	xp_gained.emit("fishing", xp)
	gained.emit(id, n - left)
	if left > 0:
		message.emit("Your bag is full")
		stop()


func _gather() -> void:
	var r: Dictionary = target["rule"]
	if inventory.is_full_for(r["item"]):
		message.emit("Your bag is full")
		stop()
		return
	var lvl := skills.level(r["skill"]) if r["skill"] != "" else 1
	var chance := minf(0.95, Harvest.success_chance(lvl, r["level"]) + inventory.tool_power(r["tool"]) + 0.07 * Perks.rank(skills, r["skill"], "b") * (1.0 if r["skill"] in ["woodcutting", "mining"] else 0.0))
	if not Harvest.is_instant(r) and rng.randf() > chance:
		return
	var amount := rng.randi_range(r["amount"][0], r["amount"][1])
	if r["skill"] in ["woodcutting", "mining", "fishing"] and rng.randf() < 0.2 * Perks.rank(skills, r["skill"], "a"):
		amount += 1
	var left := inventory.add(r["item"], amount)
	message.emit("+%d %s" % [amount - left, ItemDB.item_name(r["item"])])
	gained.emit(r["item"], amount - left)
	if r["xp"] > 0:
		skills.add_xp(r["skill"], r["xp"])
		xp_gained.emit(r["skill"], r["xp"])
	for extra in r.get("extra", {}):
		if rng.randf() < r["extra"][extra] * luck and inventory.add(extra, 1) == 0:
			message.emit("+1 %s" % ItemDB.item_name(extra))
	if rng.randf() < r["deplete"]:
		if r["skill"] == "woodcutting":
			felled.emit(target)
		state.deplete(target["chunk"], target["id"], r["regrow"])
		var ch = _place(target["chunk"])
		if ch:
			ch.set_hidden(target["id"], true)
		stop()


func _cook_recipe() -> Dictionary:
	var r := Recipes.find(dish)
	return r if Recipes.can_craft(r, inventory, true, skills, research) else {}


## Everything you could cook on a fire right now.
func dishes() -> Array:
	return Recipes.ALL.filter(func(r: Dictionary) -> bool: return r.get("station", "") == "campfire" and Recipes.can_craft(r, inventory, true, skills, research)).map(func(r: Dictionary) -> String: return r["id"])


func _cook() -> void:
	var r := _cook_recipe()
	if r.is_empty():
		message.emit("Finished cooking")
		dish = ""
		stop()
		return
	var burn := clampf(0.5 - 0.03 * skills.level("cooking"), 0.02, 0.5) * (1.0 - minf(1.0, 0.25 * Perks.rank(skills, "cooking", "a")))
	if rng.randf() < burn:
		for id in r["needs"]:
			inventory.remove(id, r["needs"][id])
		if r["out"] == "cooked_fish":
			inventory.add("burnt_fish", 1)
		message.emit("You burnt the %s" % ItemDB.item_name(r["out"]).to_lower())
		return
	if not Recipes.craft(r, inventory):
		message.emit("Your bag is full")
		stop()
		return
	skills.add_xp("cooking", r["xp"])
	xp_gained.emit("cooking", r["xp"])
	message.emit("+1 %s" % ItemDB.item_name(r["out"]))


func _use_farm(s: Dictionary) -> void:
	var p := state.crop_progress(s)
	if p < 0.0:
		var can := Crops.plantable(inventory, skills.level("farming"))
		if can.is_empty():
			message.emit("You need seeds. Pick wild wheat, or look in the long grass")
		elif can.size() == 1:
			plant(s, can[0])
		else:
			choose_crop.emit(s, can)
		return
	if p < 1.0:
		message.emit("Still growing (%d%%)" % int(p * 100.0))
		return
	var crop := str(s["crop"])
	var c: Dictionary = Crops.ALL.get(crop, Crops.ALL["wheat"])
	var got := {crop: rng.randi_range(c["gives"][0], c["gives"][1])}
	var seeds := rng.randi_range(c["seeds"][0], c["seeds"][1])
	if rng.randf() < 0.25 * Perks.rank(skills, "farming", "a"):
		got[crop] += maxi(1, int(got[crop]) / 2)
	if rng.randf() < 0.25 * Perks.rank(skills, "farming", "b"):
		seeds += 1
	if seeds > 0:
		got[c["seed"]] = seeds
	if not inventory.fits(got):
		message.emit("Your bag is full. The %s will wait" % str(c["name"]).to_lower())
		return
	var parts := []
	for id in got:
		inventory.add(id, got[id])
		parts.append("+%d %s" % [got[id], ItemDB.item_name(id)])
	s["crop"] = ""
	if player:
		player.gesture("pick")
	skills.add_xp("farming", int(c["xp"]))
	xp_gained.emit("farming", int(c["xp"]))
	message.emit(", ".join(parts))
	if structures:
		structures.update_crop(s)
	changed.emit()


func plant(s: Dictionary, crop: String) -> void:
	if state.crop_progress(s) >= 0.0 or not inventory.remove(Crops.ALL[crop]["seed"], 1):
		return
	state.plant(s, crop)
	if player:
		player.gesture("place")
	message.emit("Planted %s" % str(Crops.ALL[crop]["name"]).to_lower())
	skills.add_xp("farming", 4)
	xp_gained.emit("farming", 4)
	if structures:
		structures.update_crop(s)
	changed.emit()


## How the body moves while working on a target (see Humanoid.work_kind).
static func work_kind(t: Dictionary) -> String:
	if t.get("kind", "") != "prop":
		return "stir"
	return {"Chop": "chop", "Mine": "mine", "Dig": "dig", "Fish": "fish"}.get(t["rule"]["action"], "hammer")


static func _reach(r: Dictionary) -> float:
	if r["action"] in ["Enter", "Leave"]:
		return 3.6
	if r["action"] == "Fish":
		return 3.2
	if r["tool"] == "axe":
		return 2.6
	return 2.1


static func _flat_dist(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
