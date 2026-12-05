class_name Guide
extends RefCounted
## The power core's goals, in order. Each goal is met when a fact reaches its minimum.
## A goal stays met once it has been met (spending items later never sends you back), and the
## hint is always the first goal not yet met, so doing things out of order is fine.

const GOALS := [
	{"fact": "axe", "min": 1, "hint": "Grab sticks, flint and fibre from the ground, then open your Bag and craft a flint axe."},
	{"fact": "log", "min": 5, "hint": "Chop a tree with your axe. Five logs will do for now."},
	{"fact": "campfire", "min": 1, "hint": "Make a campfire in the Bag and place it. Fire means cooked food."},
	{"fact": "totem", "min": 1, "hint": "Tap Build and place a totem. That's where your tribe will gather."},
	{"fact": "villagers", "min": 1, "hint": "Build a bed and a chest near the totem and put 10 food in the chest. Someone will join you in the morning."},
	{"fact": "fire_circle", "min": 1, "hint": "Build a fire circle. It's where your tribe learns new things."},
	{"fact": "researched", "min": 1, "hint": "Tap the fire circle and start some research. Storytelling is a good first step."},
	{"fact": "ember_lore", "min": 1, "hint": "Research Ember lore. I can feel warm rocks somewhere out there... they could power the machine."},
	{"fact": "ember_shards", "min": 3, "hint": "Ember rocks glow orange, far from the camp. Mine 3 ember shards with a pick (Mining 5)."},
	{"fact": "ember_core_research", "min": 1, "hint": "Research The Ember Core. You'll need Stone building and Weaving first."},
	{"fact": "core_step", "min": 3, "hint": "Build the Ember Core at the time machine, under the blue light. It takes three big steps."},
	{"fact": "villagers", "min": 30, "hint": "The Ember Core is ready! Now grow the tribe to 30 people: more beds, more food, more chests."},
	{"fact": "age", "min": 2, "hint": "Everything's ready. Tap the time machine and take your tribe into the Bronze Age!"},
]
const DONE_HINT := "Welcome to the Bronze Age! Copper, tin and furnaces are coming in a future update. Keep growing your tribe."
const INTRO := "Bzzt... you're alive! I'm the power core from your time machine. It's wrecked, but together we can rebuild it."
const PRAISE := ["Nice work!", "Brilliant!", "That's the way!", "Good, good!", "You're a natural!"]

var passed := {}        # goal index -> true
var index := 0          # first goal not yet met


func hint() -> String:
	return GOALS[index]["hint"] if index < GOALS.size() else DONE_HINT


static func met(goal: Dictionary, facts: Dictionary) -> bool:
	return int(facts.get(goal["fact"], 0)) >= int(goal["min"])


## Marks every goal that is met now. Returns how many were newly met.
func update(facts: Dictionary) -> int:
	var newly := 0
	for i in GOALS.size():
		if not passed.has(i) and met(GOALS[i], facts):
			passed[i] = true
			newly += 1
	_find_index()
	return newly


func _find_index() -> void:
	if passed.has(GOALS.size() - 1):
		index = GOALS.size()        # past the age-up, the early hints don't matter any more
		return
	index = 0
	while index < GOALS.size() and passed.has(index):
		index += 1


func to_data() -> Array:
	var out := passed.keys()
	out.sort()
	return out


func from_data(d) -> void:
	passed.clear()
	if d is Array:
		for i in d:
			if int(i) >= 0 and int(i) < GOALS.size():
				passed[int(i)] = true
	_find_index()


func praise() -> String:
	return PRAISE[index % PRAISE.size()]
