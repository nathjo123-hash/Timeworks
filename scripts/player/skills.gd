class_name Skills
extends RefCounted
## RuneScape-style skills capped at level 50.

signal leveled(skill: String, level: int)
signal xp_changed(skill: String, xp: int)

const NAMES := ["woodcutting", "mining", "fishing", "farming", "cooking", "combat", "smithing", "crafting", "arcana"]
const MAX_LEVEL := 50

static var _table: PackedInt32Array

var _xp := {}


## Perks chosen: skill -> ["a", "b", ...] (see Perks).
var perks := {}


func _init() -> void:
	for n in NAMES:
		_xp[n] = 0


static func xp_for_level(l: int) -> int:
	if _table.is_empty():
		_table.resize(MAX_LEVEL + 1)
		var points := 0.0
		_table[0] = 0
		_table[1] = 0
		for lvl in range(1, MAX_LEVEL):
			points += floorf(lvl + 300.0 * pow(2.0, lvl / 7.0))
			_table[lvl + 1] = int(floorf(points / 4.0))
	return _table[clampi(l, 1, MAX_LEVEL)]


static func level_for_xp(xp_amount: int) -> int:
	var l := 1
	while l < MAX_LEVEL and xp_amount >= xp_for_level(l + 1):
		l += 1
	return l


func level(skill: String) -> int:
	return level_for_xp(_xp.get(skill, 0))


func xp(skill: String) -> int:
	return _xp.get(skill, 0)


## Adds XP and returns how many levels were gained.
func add_xp(skill: String, amount: int) -> int:
	var before := level(skill)
	_xp[skill] = _xp.get(skill, 0) + amount
	var after := level(skill)
	xp_changed.emit(skill, _xp[skill])
	if after > before:
		leveled.emit(skill, after)
	return after - before


func to_data() -> Dictionary:
	return _xp.duplicate()


func from_data(d: Dictionary) -> void:
	for n in NAMES:
		_xp[n] = int(d.get(n, 0))
