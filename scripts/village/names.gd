class_name VillagerNames
extends RefCounted
## Old Welsh-flavoured names for the tribe, picked in order and then repeated with numbers.

const NAMES := [
	"Bryn", "Nia", "Cai", "Elin", "Gwil", "Mabli", "Dai", "Seren", "Iolo", "Lowri",
	"Twm", "Eira", "Hywel", "Megan", "Rhys", "Ffion", "Aled", "Glesni", "Emrys", "Tegan",
	"Idris", "Heledd", "Osian", "Morwen", "Taliesin", "Branwen", "Dewi", "Catrin", "Gethin", "Alys",
]


static func pick(taken: Array) -> String:
	for n in NAMES:
		if not taken.has(n):
			return n
	var i := 2
	while true:
		for n in NAMES:
			var candidate := "%s %d" % [n, i]
			if not taken.has(candidate):
				return candidate
		i += 1
	return "Villager"
