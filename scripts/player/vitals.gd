class_name Vitals
extends RefCounted
## Health and food. Food empties over 20 minutes; starving hurts, being fed heals.

const MAX := 100.0
const FOOD_DRAIN := MAX / 1200.0
const STARVE_DAMAGE := 1.0
const REGEN := 0.5

## What a good meal does for a while: walk faster, hit harder, or take less from each hit.
const MEALS := {"quick": "you move faster", "strong": "you hit harder", "tough": "hits hurt less", "all": "you move faster, hit harder and hits hurt less"}
const MEAL_TIME := 240.0

var meal := ""
var meal_left := 0.0
var potions := {}         # kind -> seconds left (see Potions)
var hearty := 1.0         # how much longer meals last, from a cooking perk
var health := MAX
var food := MAX
## Seconds of being well rested still to come, and how many times faster you heal while it lasts.
var rested := 0.0
var boost := 1.0


## Advances time. Returns true when health reaches zero.
func tick(delta: float) -> bool:
	rested = maxf(0.0, rested - delta)
	if meal != "":
		meal_left -= delta
		if meal_left <= 0.0:
			meal = ""
	for k in potions.keys():
		potions[k] -= delta
		if potions[k] <= 0.0:
			potions.erase(k)
	food = maxf(0.0, food - FOOD_DRAIN * delta)
	if food <= 0.0:
		health -= STARVE_DAMAGE * delta
	elif food > MAX * 0.5:
		health = minf(MAX, health + REGEN * (boost if rested > 0.0 else 1.0) * delta)
	return health <= 0.0


func eat(food_amount: float, heal: float) -> void:
	food = minf(MAX, food + food_amount)
	health = minf(MAX, health + heal)


func enjoy(kind: String) -> void:
	meal = kind
	meal_left = MEAL_TIME * hearty


func drink(kind: String) -> void:
	potions[kind] = Potions.TIME


func potion(kind: String) -> bool:
	return potions.has(kind)


## How much a meal helps with one thing now (1 = not at all).
func helped(kind: String, by: float) -> float:
	var out := by if meal == kind or meal == "all" else 1.0
	var p: Array = {"quick": ["swift", 1.3], "strong": ["might", 1.33], "tough": ["stone", 0.67]}.get(kind, ["", 1.0])
	return out * (float(p[1]) if potions.has(p[0]) else 1.0)


## A night in a home with this much comfort.
func rest(points: int) -> void:
	health = minf(MAX, health + Comfort.heal(points))
	rested = Comfort.rested(points)
	boost = Comfort.boost(points)


func reset() -> void:
	rested = 0.0
	potions.clear()
	meal = ""
	health = MAX
	food = MAX


func to_data() -> Dictionary:
	return {"health": health, "food": food, "rested": rested, "boost": boost, "meal": meal, "meal_left": meal_left, "potions": potions.duplicate()}


func from_data(d: Dictionary) -> void:
	health = clampf(float(d.get("health", MAX)), 1.0, MAX)
	food = clampf(float(d.get("food", MAX)), 0.0, MAX)
	rested = clampf(float(d.get("rested", 0.0)), 0.0, Comfort.RESTED_MOST)
	meal = str(d.get("meal", ""))
	if not MEALS.has(meal):
		meal = ""
	meal_left = clampf(float(d.get("meal_left", 0.0)), 0.0, MEAL_TIME * 3.0)
	potions.clear()
	if d.get("potions") is Dictionary:
		for k in d["potions"]:
			potions[str(k)] = clampf(float(d["potions"][k]), 0.0, Potions.TIME)
	boost = clampf(float(d.get("boost", 1.0)), 1.0, 4.0)
