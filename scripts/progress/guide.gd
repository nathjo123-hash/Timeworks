class_name Guide
extends RefCounted
## The power core's goals, in order. Each goal is met when a fact reaches its minimum.
## A goal stays met once it has been met (spending items later never sends you back), and the
## hint is always the first goal not yet met, so doing things out of order is fine.

const GOALS := [
	{"id": "axe", "fact": "axe", "min": 1, "hint": "Grab sticks, flint and fibre from the ground, then open your Bag and craft a flint axe."},
	{"id": "logs", "fact": "log", "min": 5, "hint": "Chop a tree with your axe. Five logs will do for now."},
	{"id": "campfire", "fact": "campfire", "min": 1, "hint": "Make a campfire in the Bag and place it. Fire means cooked food."},
	{"id": "totem", "fact": "totem", "min": 1, "hint": "Tap Build and place a totem. That's where your tribe will gather."},
	{"id": "first_villager", "fact": "villagers", "min": 1, "hint": "Build a bed and a chest near the totem and put 10 food in the chest. Someone will join you in the morning."},
	{"id": "fire_circle", "fact": "fire_circle", "min": 1, "hint": "Build a fire circle. It's where your tribe learns new things."},
	{"id": "researched", "fact": "researched", "min": 1, "hint": "Tap the fire circle and start some research. Storytelling is a good first step."},
	{"id": "weapon", "fact": "weapon", "min": 1, "hint": "Make a weapon: a wooden club or a flint spear. The wild isn't all friendly out past the camp."},
	{"id": "hunt", "fact": "kills", "min": 1, "hint": "Hunt a deer or a boar. Tap Attack when you're close. Meat cooks on a campfire and hides make armour."},
	{"id": "armour", "fact": "armour", "min": 1, "hint": "Make some hide armour. Wolves, sabre-tooths and bears guard the far-off places."},
	{"id": "ember_lore", "fact": "ember_lore", "min": 1, "hint": "Research Ember lore. I can feel warm rocks somewhere out there... they could power the machine."},
	{"id": "ember_shards", "fact": "ember_shards", "min": 3, "hint": "Ember rocks glow orange, far from the camp. Purple time rifts have lots of them, but they're guarded. Mine 3 ember shards with a pick (Mining 5)."},
	{"id": "ember_core_research", "fact": "ember_core_research", "min": 1, "hint": "Research The Ember Core. You'll need Stone building and Weaving first."},
	{"id": "core_built", "fact": "core_step", "min": 3, "hint": "Build the Ember Core at the time machine, under the blue light. It takes three big steps."},
	{"id": "village_30", "fact": "villagers", "min": 30, "hint": "The Ember Core is ready! Now grow the tribe to 30 people: more beds, more food, more chests."},
	{"id": "bronze", "fact": "age", "min": 2, "hint": "Everything's ready. Tap the time machine and take your tribe into the Bronze Age!"},
]
## Stage 5 saves stored goal numbers in this order.
const LEGACY := ["axe", "logs", "campfire", "totem", "first_villager", "fire_circle", "researched",
	"ember_lore", "ember_shards", "ember_core_research", "core_built", "village_30", "bronze"]
const DONE_HINT := "Keep going! Study at the library, build the next part at the time machine, and grow your tribe. Villagers at the totem have jobs for you too."
const INTRO := "Bzzt... you're alive! I'm the power core from your time machine. It's wrecked, but together we can rebuild it."
const PRAISE := ["Nice work!", "Brilliant!", "That's the way!", "Good, good!", "You're a natural!"]

var passed := {}        # goal id -> true
var index := 0          # first goal not yet met


func hint() -> String:
	return GOALS[index]["hint"] if index < GOALS.size() else DONE_HINT


static func met(goal: Dictionary, facts: Dictionary) -> bool:
	return int(facts.get(goal["fact"], 0)) >= int(goal["min"])


## Marks every goal that is met now. Returns how many were newly met.
func update(facts: Dictionary) -> int:
	var newly := 0
	for g in GOALS:
		if not passed.has(g["id"]) and met(g, facts):
			passed[g["id"]] = true
			newly += 1
	_find_index()
	return newly


func _find_index() -> void:
	if passed.has(GOALS.back()["id"]):
		index = GOALS.size()        # past the age-up, the early hints don't matter any more
		return
	index = 0
	while index < GOALS.size() and passed.has(GOALS[index]["id"]):
		index += 1


func to_data() -> Array:
	var out := []
	for g in GOALS:
		if passed.has(g["id"]):
			out.append(g["id"])
	return out


## Accepts goal ids, or the goal numbers Stage 5 saved.
func from_data(d) -> void:
	passed.clear()
	if d is Array:
		for v in d:
			if v is String:
				passed[v] = true
			elif (v is int or v is float) and int(v) >= 0 and int(v) < LEGACY.size():
				passed[LEGACY[int(v)]] = true
	_find_index()


func praise() -> String:
	return PRAISE[index % PRAISE.size()]
