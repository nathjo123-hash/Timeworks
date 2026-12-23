class_name Livestock
extends RefCounted
## Tame animals: the ones you keep in a pen for food and wool, and the ones that follow or carry you.

const TYPES := {
	"horse": {"name": "Wild horse", "temper": "flee", "hp": 45, "hit": 0, "level": 6, "speed": 6.5, "drops": {"raw_meat": 3, "hide": 2}, "colour": Color(0.5, 0.32, 0.2), "size": 1.15},
	"cow": {"name": "Cow", "temper": "defend", "hp": 40, "hit": 4, "level": 3, "speed": 2.6, "drops": {"raw_meat": 5, "hide": 2}, "colour": Color(0.45, 0.28, 0.18), "size": 1.1},
	"sheep": {"name": "Sheep", "temper": "flee", "hp": 20, "hit": 0, "level": 1, "speed": 3.0, "drops": {"raw_meat": 2, "wool": 1}, "colour": Color(0.93, 0.9, 0.83), "size": 1.0},
	"chicken": {"name": "Chicken", "temper": "flee", "hp": 6, "hit": 0, "level": 1, "speed": 2.6, "drops": {"raw_meat": 1}, "colour": Color(0.72, 0.42, 0.22), "size": 1.2},
}
