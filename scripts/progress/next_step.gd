class_name NextStep
extends RefCounted
## Works out the one thing to do next in any age, from what you have: which topic to study, which part
## of the time machine to feed and what is missing, whether the tribe is big enough, or time to go.
## Pure rules, so the power core always has something useful to say after the Stone Age.

const BUILDING_FOR := {"kiln": "kiln", "furnace": "bellows furnace", "blast_furnace": "blast furnace", "anvil": "anvil",
	"windmill": "windmill", "foundry": "foundry", "factory": "factory"}
const PLACES := {"copper_rock": "copper rocks, outside or in caves", "tin_rock": "tin rocks", "iron_rock": "iron rocks, or deep caves", "coal_rock": "coal rocks, or deep caves",
	"ember_rock": "glowing ember rocks", "ruin": "old ruins", "clay_pit": "clay pits near water", "rock": "grey rocks",
	"pine": "trees", "fishing_spot": "ripples by the shore", "berry_bush": "berry bushes", "stick": "the ground",
	"flint": "the ground", "fiber": "the ground", "wild_wheat": "wild wheat"}


## {key, text}. The key changes when the job changes, so the game knows when to speak up.
static func plan(age: int, research: Research, tm: Dictionary, inv: Inventory, state: WorldState,
		people: int, space: int, has_building: Callable, been_home := false) -> Dictionary:
	var part := Ages.part_for(age)
	var part_name := Ages.part_name(part)
	if not Ages.part_complete(tm, part):
		if not research.part_unlocked(part):
			return _study(research, Research.unlocked_by("parts", part), inv, state, has_building, part_name)
		return _build_part(tm, part, inv, state)
	if Ages.is_last(age):
		if been_home:
			return {"key": "free", "text": "You've done it all! Build whatever you like: bigger factories, a prettier city, every skill to 50."}
		return {"key": "home", "text": "The machine is whole. Tap it whenever you're ready to go home."}
	var needed := int(Ages.info(age)["village"])
	if people < needed:
		var why := "New people come each morning when there's food in the chests: 10 for each of them."
		if space <= people:
			why = "There's no room for anyone new. Add beds near the totem" + (", or leave more flat ground around it for homes." if age >= Village.HOMES_COUNT_AGE else ".")
		return {"key": "grow:%d" % age, "text": "The %s is built! Now grow the tribe: %d of %d people. %s" % [part_name, people, needed, why]}
	return {"key": "go:%d" % age, "text": "Everything's ready. Tap the time machine and step into the %s!" % Ages.age_name(age + 1)}


## Every topic still to learn before `goal`, in an order that works.
static func path_to(goal: String, research: Research) -> Array:
	var want := {}
	var look := [goal]
	while not look.is_empty():
		var id: String = look.pop_back()
		if want.has(id) or research.is_done(id):
			continue
		want[id] = true
		look.append_array(Research.node(id)["needs"])
	return Research.ORDER.filter(func(id: String) -> bool: return want.has(id))


static func _study(research: Research, goal: String, inv: Inventory, state: WorldState, has_building: Callable, part_name: String) -> Dictionary:
	if research.current != "":
		return {"key": "wait:" + research.current, "text": "The tribe is studying %s (%d%%). Scholars make it go faster. Meanwhile, keep the chests filling up." % [
			Research.node(research.current)["name"], int(research.fraction() * 100.0)]}
	var path := path_to(goal, research)
	for id in path:
		if research.can_start(id) != "":
			continue
		var node := Research.node(id)
		var hall := Research.building_for(id)
		if hall != "" and not has_building.call(hall):
			return {"key": "hall:" + hall, "text": "Build a %s (%s). That's where %s is studied." % [
				BuildPieces.PIECES[hall]["name"].to_lower(), BuildPieces.cost_text(hall), node["name"]]}
		var short := missing(node["cost"], inv, state)
		var tail := " Tap the research building to start." if short.is_empty() else " " + missing_text(short)
		return {"key": "study:%s:%d" % [id, 1 if short.is_empty() else 0],
			"text": "Next, study %s. %d more to learn before the %s.%s" % [node["name"], path.size(), part_name, tail]}
	return {"key": "study", "text": "Keep studying: the %s needs more research." % part_name}


static func _build_part(tm: Dictionary, part: String, inv: Inventory, state: WorldState) -> Dictionary:
	var i := Ages.part_step(tm, part)
	var steps := Ages.steps(part)
	var short := missing(steps[i]["needs"], inv, state)
	var title := "%s, step %d of %d: %s." % [Ages.part_name(part), i + 1, steps.size(), steps[i]["name"]]
	if short.is_empty():
		return {"key": "give:%s:%d" % [part, i], "text": title + " You have everything. Take it to the time machine, under the blue light."}
	return {"key": "gather:%s:%d" % [part, i], "text": title + " " + missing_text(short)}


## What a cost still needs, counting the bag and the village chests.
static func missing(cost: Dictionary, inv: Inventory, state: WorldState) -> Dictionary:
	var out := {}
	var have := Cost.stock(inv, state)
	for id in cost:
		var short := int(cost[id]) - int(have.get(id, 0))
		if short > 0:
			out[id] = short
	return out


static func missing_text(short: Dictionary) -> String:
	var parts := []
	for id in short:
		parts.append("%d %s" % [short[id], ItemDB.item_name(id).to_lower()])
	var first: String = short.keys()[0]
	var how := where(first)
	return "Still needed: %s.%s" % [", ".join(parts), (" %s: %s." % [ItemDB.item_name(first), how]) if how != "" else ""]


## Where an item comes from, in a few words ("" when it isn't made or found).
static func where(id: String) -> String:
	for prop in PLACES:
		var r := Harvest.rule(prop)
		if r.get("item", "") == id:
			var level := " (%s %d)" % [str(r["skill"]).capitalize(), int(r["level"])] if int(r["level"]) > 1 else ""
			return "from %s%s" % [PLACES[prop], level]
	for made in Smelting.RECIPES:
		var r := Smelting.find(made)
		if r["out"].has(id):
			return "made at the %s (%s %d)" % [BUILDING_FOR[r["machine"]], str(r["skill"]).capitalize(), int(r["level"])]
	var rec := Recipes.find(id)
	if not rec.is_empty():
		return "cooked at a campfire" if rec.get("station", "") == "campfire" else "crafted in your bag"
	for c in Creatures.TYPES:
		if Creatures.TYPES[c]["drops"].has(id):
			return "from hunting"
	return ""
