class_name Vitals
extends RefCounted
## Health and food. Food empties over 20 minutes; starving hurts, being fed heals.

const MAX := 100.0
const FOOD_DRAIN := MAX / 1200.0
const STARVE_DAMAGE := 1.0
const REGEN := 0.5

var health := MAX
var food := MAX


## Advances time. Returns true when health reaches zero.
func tick(delta: float) -> bool:
	food = maxf(0.0, food - FOOD_DRAIN * delta)
	if food <= 0.0:
		health -= STARVE_DAMAGE * delta
	elif food > MAX * 0.5:
		health = minf(MAX, health + REGEN * delta)
	return health <= 0.0


func eat(food_amount: float, heal: float) -> void:
	food = minf(MAX, food + food_amount)
	health = minf(MAX, health + heal)


func reset() -> void:
	health = MAX
	food = MAX


func to_data() -> Dictionary:
	return {"health": health, "food": food}


func from_data(d: Dictionary) -> void:
	health = clampf(float(d.get("health", MAX)), 1.0, MAX)
	food = clampf(float(d.get("food", MAX)), 0.0, MAX)
