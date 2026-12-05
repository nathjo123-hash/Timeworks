class_name Research
extends RefCounted
## The research tree: what each topic costs, needs and unlocks, and the topic being studied now.
## Research only moves while there is a research building, and each scholar adds SCHOLAR_BONUS speed.

const SCHOLAR_BONUS := 0.5

const NODES := {
	"storytelling": {"name": "Storytelling", "age": 1, "tier": 1, "needs": [], "cost": {"berries": 10, "stick": 5}, "time": 60.0,
		"jobs": ["scholar"], "text": "Elders pass on what they know. Unlocks the Scholar job: scholars speed up research."},
	"stone_tools": {"name": "Stone tools", "age": 1, "tier": 1, "needs": [], "cost": {"stone": 10, "flint": 8}, "time": 120.0,
		"recipes": ["stone_axe", "stone_pick", "stone_club"], "text": "Ground stone heads. Unlocks the stone axe, stone pick and stone club."},
	"weaving": {"name": "Weaving", "age": 1, "tier": 1, "needs": [], "cost": {"fiber": 20}, "time": 90.0,
		"recipes": ["fishing_net"], "pieces": ["reed_basket"], "text": "Twisting fibre into cord. Unlocks the fishing net and the reed basket."},
	"stone_building": {"name": "Stone building", "age": 1, "tier": 2, "needs": ["stone_tools"], "cost": {"stone": 25, "log": 10}, "time": 150.0,
		"pieces": ["stone_floor", "stone_wall"], "text": "Stacking stone. Unlocks stone floors and stone walls."},
	"ember_lore": {"name": "Ember lore", "age": 1, "tier": 2, "needs": ["storytelling"], "cost": {"flint": 10, "cooked_fish": 5}, "time": 120.0,
		"mining": ["ember_rock"], "text": "Old tales of rocks that burn without fire. Lets you mine glowing ember rocks."},
	"ember_core": {"name": "The Ember Core", "age": 1, "tier": 3, "needs": ["ember_lore", "stone_building", "weaving"],
		"cost": {"ember_shard": 3, "stone": 20}, "time": 240.0,
		"parts": ["ember_core"], "text": "How to wake an ember heart. Lets you build the Ember Core at the time machine."},
}
const ORDER := ["storytelling", "stone_tools", "weaving", "stone_building", "ember_lore", "ember_core"]

var done: Array = []
var current := ""
var progress := 0.0


static func node(id: String) -> Dictionary:
	return NODES.get(id, {})


## "" when the topic can start now, otherwise the reason it can't.
func can_start(id: String) -> String:
	if not NODES.has(id):
		return "Unknown topic"
	if done.has(id):
		return "Already known"
	if current != "":
		return "Already studying %s" % NODES[current]["name"]
	for n in NODES[id]["needs"]:
		if not done.has(n):
			return "Needs %s first" % NODES[n]["name"]
	return ""


func start(id: String, inv: Inventory, state: WorldState) -> bool:
	if can_start(id) != "":
		return false
	if not Cost.pay(NODES[id]["cost"], inv, state):
		return false
	current = id
	progress = 0.0
	return true


static func speed(scholars: int) -> float:
	return 1.0 + SCHOLAR_BONUS * maxi(scholars, 0)


## Moves the current topic on. Returns its id when it finishes, else "".
func tick(delta: float, scholars: int, has_building: bool) -> String:
	if current == "" or not has_building:
		return ""
	progress += delta * speed(scholars)
	if progress < float(NODES[current]["time"]):
		return ""
	var finished := current
	done.append(finished)
	current = ""
	progress = 0.0
	return finished


func fraction() -> float:
	if current == "":
		return 0.0
	return clampf(progress / float(NODES[current]["time"]), 0.0, 1.0)


func is_done(id: String) -> bool:
	return done.has(id)


## Things no topic lists are always open.
func _unlocked(key: String, thing: String) -> bool:
	for id in NODES:
		if (NODES[id].get(key, []) as Array).has(thing):
			return done.has(id)
	return true


func recipe_unlocked(recipe_id: String) -> bool:
	return _unlocked("recipes", recipe_id)


func piece_unlocked(piece_id: String) -> bool:
	return _unlocked("pieces", piece_id)


func job_unlocked(job: String) -> bool:
	return _unlocked("jobs", job)


func prop_unlocked(prop: String) -> bool:
	return _unlocked("mining", prop)


func part_unlocked(part: String) -> bool:
	return _unlocked("parts", part)


## Topic that unlocks something, for hints ("" when nothing does).
static func unlocked_by(key: String, thing: String) -> String:
	for id in NODES:
		if (NODES[id].get(key, []) as Array).has(thing):
			return id
	return ""


func age_complete(age: int) -> bool:
	for id in NODES:
		if int(NODES[id]["age"]) == age and not done.has(id):
			return false
	return true


func to_data() -> Dictionary:
	return {"done": done.duplicate(), "current": current, "progress": progress}


func from_data(d: Dictionary) -> void:
	done.clear()
	for id in d.get("done", []):
		if NODES.has(str(id)) and not done.has(str(id)):
			done.append(str(id))
	current = str(d.get("current", ""))
	if not NODES.has(current) or done.has(current):
		current = ""
	progress = float(d.get("progress", 0.0)) if current != "" else 0.0
