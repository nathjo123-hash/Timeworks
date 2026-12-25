class_name Powers
extends RefCounted
## Ancient power: what the time machine's core lets you do. It fills up slowly on its own, or at once from
## ember and rune shards, and every use teaches Arcana. The Stone Age calls it magic. By the Industrial Age
## your people know it for what it is, and the same powers go by their proper names.

signal changed

const ORDER := ["bolt", "mend", "quake", "ward", "growth", "recall", "storm"]
## names: [ancient, scientific]. needs: the research that opens it. cost in power, wait in seconds.
const ALL := {
	"bolt": {"names": ["Fire bolt", "Plasma bolt"], "short": ["Fire", "Plasma"], "needs": "ember_lore", "level": 1, "cost": 12, "wait": 1.0, "colour": Color(1.0, 0.5, 0.15),
		"text": "Hits the creature in front of you from up to 16 m away."},
	"mend": {"names": ["Mend", "Nano-mend"], "short": ["Mend", "Nano"], "needs": "ember_core", "level": 3, "cost": 25, "wait": 8.0, "colour": Color(0.4, 1.0, 0.55),
		"text": "Closes your wounds."},
	"quake": {"names": ["Earth shake", "Shock wave"], "short": ["Shake", "Shock"], "needs": "arcana_lore", "level": 6, "cost": 30, "wait": 6.0, "colour": Color(0.95, 0.75, 0.35),
		"text": "Hurts everything within 7 m and throws it back."},
	"ward": {"names": ["Stone ward", "Energy shield"], "short": ["Ward", "Shield"], "needs": "arcana_lore", "level": 10, "cost": 30, "wait": 25.0, "colour": Color(0.4, 0.8, 1.0),
		"text": "For 12 seconds, only a third of each hit gets through."},
	"growth": {"names": ["Green hand", "Growth ray"], "short": ["Grow", "Grow"], "needs": "milling", "level": 14, "cost": 40, "wait": 30.0, "colour": Color(0.6, 0.95, 0.3),
		"text": "Crops within 12 m jump half way to ripe."},
	"recall": {"names": ["The way home", "Teleport"], "short": ["Home", "Teleport"], "needs": "rune_lens", "level": 18, "cost": 60, "wait": 60.0, "colour": Color(0.7, 0.45, 1.0),
		"text": "Takes you to your bed from anywhere, even out of a cave."},
	"storm": {"names": ["Storm call", "Tesla storm"], "short": ["Storm", "Tesla"], "needs": "electricity", "level": 25, "cost": 70, "wait": 15.0, "colour": Color(0.6, 0.75, 1.0),
		"text": "Lightning strikes every creature within 14 m."},
}
const SCIENCE_AGE := 6
const BASE := 50.0
const PER_LEVEL := 2.0
const REFILL := 0.5                     # power a second, for nothing
const SHARDS := {"ember_shard": 40.0, "rune_shard": 80.0}
const XP_PER_POWER := 2
const WARD_TIME := 12.0
const WARD_LETS := 0.33

var power := BASE
var picked := "bolt"
var ward := 0.0                          # seconds of ward left
var _wait := {}                          # id -> seconds until it can be used again


static func title(id: String, age: int, brief := false) -> String:
	return ALL[id]["short" if brief else "names"][1 if age >= SCIENCE_AGE else 0]


static func most(arcana: int) -> float:
	return BASE + PER_LEVEL * (arcana - 1)


## Powers the tribe has learned about, whether or not your Arcana is good enough yet.
static func known(research: Research) -> Array:
	return ORDER.filter(func(id: String) -> bool: return research.is_done(ALL[id]["needs"]))


func tick(delta: float, arcana: int) -> void:
	if power < full(arcana):
		power = minf(full(arcana), power + REFILL * delta)
	ward = maxf(0.0, ward - delta)
	for id in _wait.keys():
		_wait[id] -= delta
		if _wait[id] <= 0.0:
			_wait.erase(id)


## The most you can hold now, perks and all.
func full(arcana: int) -> float:
	return most(arcana) + extra


var extra := 0.0        # more power, and shorter waits, from perks
var quick := 1.0


func waiting(id: String) -> float:
	return float(_wait.get(id, 0.0))


## Why a power can't be used now, or "".
func problem(id: String, research: Research, arcana: int) -> String:
	var p: Dictionary = ALL[id]
	if not research.is_done(p["needs"]):
		return "Learn %s first" % Research.node(p["needs"])["name"]
	if arcana < int(p["level"]):
		return "Needs Arcana %d" % p["level"]
	if waiting(id) > 0.0:
		return "Ready in %d s" % ceili(waiting(id))
	if power < float(p["cost"]):
		return "Not enough power. Tap an ember or rune shard to fill up"
	return ""


## Spends the power. Returns the Arcana XP it earned.
func use(id: String) -> int:
	power -= float(ALL[id]["cost"])
	_wait[id] = float(ALL[id]["wait"]) * quick
	if id == "ward":
		ward = WARD_TIME
	changed.emit()
	return int(ALL[id]["cost"]) * XP_PER_POWER


## Fills up from one shard. False when it is full already.
func feed(shard: String, arcana: int) -> bool:
	if not SHARDS.has(shard) or power >= full(arcana) - 1.0:
		return false
	power = minf(full(arcana), power + float(SHARDS[shard]))
	changed.emit()
	return true


static func bolt_damage(arcana: int) -> float:
	return 14.0 + 0.7 * arcana


static func quake_damage(arcana: int) -> float:
	return 16.0 + 0.8 * arcana


static func storm_damage(arcana: int) -> float:
	return 45.0 + 1.2 * arcana


static func mending(arcana: int) -> float:
	return 30.0 + arcana


func to_data() -> Dictionary:
	return {"power": power, "picked": picked}


func from_data(d: Dictionary) -> void:
	power = clampf(float(d.get("power", BASE)), 0.0, 200.0)
	picked = str(d.get("picked", "bolt"))
	if not ALL.has(picked):
		picked = "bolt"
