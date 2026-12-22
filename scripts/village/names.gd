class_name VillagerNames
extends RefCounted
## Welsh names for the tribe, picked in order. Once every name is taken, newcomers get a proper
## Welsh family name: "ap" (son of) or "ferch" (daughter of), as in "Rhys ap Dafydd".

## Women's and men's names, alternating. The first 30 are the ones earlier versions used, in the
## same order, so older villages keep their familiar faces.
const NAMES := [
	"Bryn", "Nia", "Cai", "Elin", "Gwil", "Mabli", "Dai", "Seren", "Iolo", "Lowri",
	"Twm", "Eira", "Hywel", "Megan", "Rhys", "Ffion", "Aled", "Glesni", "Emrys", "Tegan",
	"Idris", "Heledd", "Osian", "Morwen", "Taliesin", "Branwen", "Dewi", "Catrin", "Gethin", "Alys",
	"Owain", "Angharad", "Dafydd", "Bethan", "Gareth", "Carys", "Gruffudd", "Cerys", "Ifan", "Delyth",
	"Llew", "Eluned", "Macsen", "Gwen", "Math", "Gwenllian", "Meic", "Haf", "Morgan", "Lleucu",
	"Llŷr", "Mali", "Peredur", "Manon", "Rhodri", "Mererid", "Tomos", "Nesta", "Wyn", "Non",
	"Elis", "Olwen", "Huw", "Rhiannon", "Ianto", "Siân", "Siôn", "Sioned", "Steffan", "Tesni",
	"Trystan", "Gwawr", "Cadfan", "Awen", "Cynan", "Enfys", "Deiniol", "Dilys", "Geraint", "Efa",
	"Gwion", "Elain", "Hefin", "Lili", "Ieuan", "Mair", "Madog", "Meinir", "Prys", "Rhian",
	"Tudur", "Tirion", "Bedwyr", "Llinos", "Caradog", "Briallen", "Dyfan", "Ffraid", "Islwyn", "Annest",
]
const MEN := [
	"Bryn", "Cai", "Gwil", "Dai", "Iolo", "Twm", "Hywel", "Rhys", "Aled", "Emrys", "Idris", "Osian",
	"Taliesin", "Dewi", "Gethin", "Owain", "Dafydd", "Gareth", "Gruffudd", "Ifan", "Llew", "Macsen",
	"Math", "Meic", "Morgan", "Llŷr", "Peredur", "Rhodri", "Tomos", "Wyn", "Elis", "Huw", "Ianto",
	"Siôn", "Steffan", "Trystan", "Cadfan", "Cynan", "Deiniol", "Geraint", "Gwion", "Hefin", "Ieuan",
	"Madog", "Prys", "Tudur", "Bedwyr", "Caradog", "Dyfan", "Islwyn",
]


static func is_man(n: String) -> bool:
	return MEN.has(n)


## taken is an Array or (faster for a big town) a Dictionary of names in use.
static func pick(taken) -> String:
	for n in NAMES:
		if not taken.has(n):
			return n
	# Everyone's used: name them after a father, the Welsh way.
	for father in MEN:
		for n in NAMES:
			if n == father:
				continue
			var candidate := "%s %s %s" % [n, "ap" if is_man(n) else "ferch", father]
			if not taken.has(candidate):
				return candidate
	var i := 2
	while true:
		for n in NAMES:
			var candidate := "%s %d" % [n, i]
			if not taken.has(candidate):
				return candidate
		i += 1
	return "Villager"
