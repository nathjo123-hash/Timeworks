class_name Beasts
extends RefCounted
## Bodies for every animal, each drawn as one skin (see Pelt). Measurements are metres, facing -z, feet at 0.
## trunk: rings from the rump to the top of the neck: [z, y, half width, half height, joint] where joint runs from
## 0 (hips) through 1 (chest) to 2 (neck). skull and jaw: rings from the back of the head to the nose, in the
## head's own space: [z, half width, half height, lift]. legs: [x, z, hip height, ankle height, how far the toes
## reach in front of the ankle, how far the ankle stands in front of the hip].

const SCALE := 11
const FLEECE := 12
const FEATHER := 13
const WET := 14
const HORN := 15

const BODY := {
	"deer": {
		"trunk": [[.55, 1.17, .03, .05, 0], [.51, 1.15, .09, .12, 0], [.40, 1.10, .145, .18, 0], [.22, 1.075, .148, .18, .3], [.02, 1.055, .15, .188, 1], [-.2, 1.045, .15, .205, 1], [-.36, 1.07, .132, .208, 1], [-.47, 1.15, .098, .178, 1.25], [-.54, 1.28, .068, .125, 1.75], [-.6, 1.42, .053, .088, 2], [-.65, 1.54, .046, .068, 2], [-.67, 1.61, .04, .05, 2]],
		"neck": [1.18, -.44], "head": [1.6, -.675], "nod": -.28,
		"skull": [[.06, .03, .04, -.01], [.025, .058, .066, -.005], [-.05, .068, .076, -.02], [-.14, .054, .062, -.035], [-.22, .037, .043, -.045], [-.29, .034, .036, -.052], [-.325, .026, .027, -.055], [-.34, .011, .012, -.055]],
		"jaw": [[-.05, .03, .02, -.082], [-.16, .028, .02, -.086], [-.28, .021, .014, -.086], [-.312, .008, .007, -.083]],
		"eye": [.058, .006, -.078, .019], "ear": [Vector3(.048, .045, .01), Vector3(.62, .75, .1), .17, .038],
		"front": [.095, -.37, .96, .14, .035, 0.0], "back": [.1, .37, 1.02, .42, .03, -.05], "foot": "cloven"},
	"boar": {
		"trunk": [[.5, .70, .04, .06, 0], [.46, .68, .12, .15, 0], [.34, .64, .18, .22, 0], [.12, .635, .19, .235, .4], [-.1, .66, .205, .265, 1], [-.28, .70, .21, .29, 1], [-.42, .71, .195, .27, 1.2], [-.53, .69, .165, .22, 1.7], [-.6, .66, .13, .165, 2]],
		"neck": [.68, -.38], "head": [.68, -.57], "nod": -.32,
		"skull": [[.07, .09, .11, 0], [-.02, .132, .15, 0], [-.12, .122, .132, -.015], [-.22, .088, .1, -.035], [-.32, .063, .07, -.05], [-.41, .055, .056, -.055], [-.445, .062, .062, -.052], [-.462, .056, .056, -.052], [-.466, .03, .03, -.052]],
		"jaw": [[-.08, .075, .035, -.115], [-.24, .046, .026, -.118], [-.37, .033, .018, -.112], [-.41, .012, .01, -.106]],
		"eye": [.098, .035, -.165, .017], "ear": [Vector3(.085, .11, -.0), Vector3(.45, 1.0, -.1), .15, .05],
		"front": [.13, -.33, .56, .075, .03, 0.0], "back": [.13, .32, .58, .19, .025, -.03], "foot": "cloven"},
	"dire_wolf": {
		"trunk": [[.5, .90, .03, .05, 0], [.46, .88, .08, .11, 0], [.35, .85, .125, .16, 0], [.16, .85, .115, .148, .4], [-.02, .835, .13, .172, 1], [-.2, .82, .152, .21, 1], [-.34, .835, .152, .215, 1], [-.45, .89, .132, .19, 1.3], [-.54, .97, .108, .155, 1.8], [-.61, 1.04, .09, .122, 2], [-.66, 1.08, .075, .09, 2]],
		"neck": [.88, -.41], "head": [1.08, -.635], "nod": -.12,
		"skull": [[.06, .045, .05, 0], [.01, .09, .09, 0], [-.07, .1, .093, -.005], [-.13, .082, .078, -.02], [-.18, .054, .058, -.035], [-.26, .042, .043, -.042], [-.335, .037, .036, -.044], [-.362, .02, .02, -.044]],
		"jaw": [[-.06, .055, .025, -.084], [-.18, .037, .02, -.086], [-.29, .027, .014, -.08], [-.33, .011, .008, -.077]],
		"eye": [.058, .026, -.135, .017], "ear": [Vector3(.058, .075, .0), Vector3(.24, 1.0, .02), .125, .044],
		"front": [.1, -.33, .72, .1, .05, .01], "back": [.1, .34, .78, .235, .03, -.05], "foot": "paw"},
	"sabre_tooth": {
		"trunk": [[.57, .87, .03, .05, 0], [.53, .86, .095, .125, 0], [.4, .825, .15, .18, 0], [.18, .815, .14, .17, .4], [-.03, .80, .155, .188, 1], [-.22, .805, .178, .222, 1], [-.38, .835, .178, .228, 1.05], [-.5, .88, .155, .2, 1.4], [-.59, .94, .125, .165, 1.9], [-.66, .99, .1, .13, 2]],
		"neck": [.86, -.45], "head": [1.0, -.665], "nod": -.06,
		"skull": [[.06, .05, .06, 0], [0, .115, .108, 0], [-.09, .124, .113, 0], [-.155, .1, .095, -.015], [-.21, .08, .076, -.03], [-.265, .07, .06, -.038], [-.297, .046, .04, -.038], [-.308, .02, .02, -.035]],
		"jaw": [[-.07, .075, .03, -.1], [-.18, .054, .022, -.102], [-.25, .04, .016, -.096], [-.278, .015, .01, -.09]],
		"eye": [.066, .03, -.16, .018], "ear": [Vector3(.082, .085, .0), Vector3(.5, .85, .05), .075, .042],
		"front": [.13, -.37, .68, .1, .06, .015], "back": [.12, .38, .75, .215, .04, -.05], "foot": "paw"},
	"cave_bear": {
		"trunk": [[.56, .84, .05, .08, 0], [.52, .82, .16, .2, 0], [.38, .79, .24, .275, 0], [.15, .775, .25, .285, .4], [-.08, .79, .26, .3, 1], [-.26, .85, .262, .335, 1], [-.4, .875, .235, .305, 1.1], [-.52, .87, .19, .235, 1.6], [-.62, .88, .155, .185, 2]],
		"neck": [.86, -.4], "head": [.9, -.615], "nod": -.12,
		"skull": [[0.067, 0.090, 0.090, 0], [-0.011, 0.168, 0.157, 0], [-0.112, 0.174, 0.160, -0.006], [-0.202, 0.134, 0.129, -0.028], [-0.269, 0.090, 0.087, -0.050], [-0.370, 0.075, 0.069, -0.056], [-0.431, 0.063, 0.055, -0.056], [-0.450, 0.029, 0.028, -0.054]],
		"jaw": [[-0.101, 0.090, 0.039, -0.140], [-0.258, 0.058, 0.029, -0.140], [-0.370, 0.045, 0.020, -0.130], [-0.409, 0.017, 0.011, -0.123]],
		"eye": [.078, .022, -.215, .022], "ear": [Vector3(.12, .12, .01), Vector3(.5, .85, .0), .085, .055],
		"front": [.18, -.34, .66, .1, .075, .02], "back": [.18, .34, .66, .13, .07, 0.0], "foot": "paw"},
	"mammoth": {
		"trunk": [[.64, 1.08, .06, .1, 0], [.6, 1.06, .2, .26, 0], [.45, 1.04, .31, .37, 0], [.2, 1.06, .335, .41, .4], [-.05, 1.12, .345, .45, 1], [-.28, 1.18, .34, .48, 1], [-.46, 1.2, .29, .42, 1.2], [-.58, 1.22, .24, .34, 1.8], [-.66, 1.25, .2, .27, 2]],
		"neck": [1.22, -.45], "head": [1.32, -.68], "nod": 0.0,
		"skull": [[.1, .12, .16, .06], [0, .22, .28, .08], [-.1, .235, .315, .1], [-.2, .2, .275, .06], [-.3, .15, .2, -.03], [-.37, .13, .15, -.1], [-.41, .1, .1, -.12], [-.43, .04, .04, -.12]],
		"jaw": [[-.1, .1, .05, -.24], [-.24, .07, .045, -.27], [-.34, .03, .025, -.26]],
		"eye": [.155, .05, -.25, .02], "ear": [Vector3(.2, .1, .0), Vector3(.55, -.65, .5), .24, .11],
		"front": [.24, -.38, 1.0, .17, .05, 0.0], "back": [.23, .4, .98, .2, .05, 0.0], "foot": "pad"},
	"dragon": {
		"trunk": [[.74, .86, .1, .11, 0], [.64, .85, .14, .16, 0], [.48, .82, .19, .21, 0], [.25, .805, .195, .212, .4], [0, .8, .205, .23, 1], [-.25, .81, .215, .26, 1], [-.45, .85, .2, .25, 1.05], [-.6, .94, .15, .2, 1.3], [-.7, 1.08, .11, .145, 1.8], [-.77, 1.24, .09, .11, 2], [-.84, 1.39, .078, .092, 2], [-.92, 1.48, .066, .075, 2]],
		"neck": [.94, -.56], "head": [1.49, -.93], "nod": -.3,
		"skull": [[.08, .05, .05, 0], [.02, .11, .1, 0], [-.08, .125, .108, 0], [-.17, .1, .088, -.012], [-.28, .074, .064, -.028], [-.42, .066, .05, -.032], [-.5, .062, .046, -.028], [-.53, .03, .025, -.03]],
		"jaw": [[-.06, .085, .035, -.1], [-.22, .06, .026, -.096], [-.4, .05, .018, -.084], [-.485, .02, .01, -.076]],
		"eye": [.084, .045, -.17, .02], "ear": [Vector3(.1, .03, .03), Vector3(.8, .35, .55), .15, .05],
		"front": [.17, -.42, .68, .1, .07, .02], "back": [.18, .46, .74, .2, .05, -.04], "foot": "claw"},
	"horse": {
		"trunk": [[.60, 1.13, .04, .06, 0], [.56, 1.12, .12, .15, 0], [.44, 1.085, .183, .222, 0], [.25, 1.065, .186, .22, .3], [.05, 1.05, .182, .224, 1], [-.15, 1.045, .182, .234, 1], [-.32, 1.07, .17, .25, 1], [-.45, 1.14, .14, .235, 1.2], [-.55, 1.28, .1, .19, 1.7], [-.64, 1.43, .078, .148, 2], [-.71, 1.56, .066, .115, 2], [-.75, 1.65, .055, .085, 2]],
		"neck": [1.16, -.46], "head": [1.64, -.745], "nod": -.6,
		"skull": [[.05, .035, .05, -.02], [.015, .068, .09, -.035], [-.08, .08, .118, -.055], [-.2, .066, .095, -.05], [-.32, .05, .068, -.045], [-.42, .053, .06, -.05], [-.48, .044, .048, -.052], [-.502, .02, .024, -.052]],
		"jaw": [[-.1, .045, .03, -.145], [-.26, .034, .022, -.116], [-.4, .036, .02, -.108], [-.455, .014, .01, -.1]],
		"eye": [.066, -.01, -.13, .021], "ear": [Vector3(.04, .045, .0), Vector3(.18, 1.0, -.08), .12, .034],
		"front": [.105, -.4, .98, .15, .045, 0.0], "back": [.115, .41, 1.06, .43, .04, -.05], "foot": "hoof"},
	"cow": {
		"trunk": [[.58, .98, .05, .07, 0], [.55, .95, .15, .17, 0], [.44, .89, .232, .245, 0], [.2, .86, .245, .275, .4], [-.05, .85, .25, .28, 1], [-.28, .865, .23, .282, 1], [-.42, .9, .185, .26, 1.1], [-.52, .96, .14, .205, 1.6], [-.62, 1.02, .11, .158, 2], [-.69, 1.06, .09, .118, 2]],
		"neck": [.94, -.4], "head": [1.07, -.695], "nod": -.5,
		"skull": [[.05, .07, .06, 0], [0, .11, .1, -.02], [-.1, .118, .118, -.04], [-.2, .098, .1, -.045], [-.3, .08, .08, -.05], [-.38, .086, .076, -.055], [-.42, .072, .06, -.055], [-.436, .034, .03, -.055]],
		"jaw": [[-.08, .07, .035, -.135], [-.22, .052, .026, -.13], [-.35, .05, .02, -.12], [-.395, .02, .01, -.112]],
		"eye": [.1, .0, -.14, .021], "ear": [Vector3(.105, .015, .02), Vector3(1.0, .05, .12), .16, .05],
		"front": [.15, -.36, .78, .12, .03, 0.0], "back": [.15, .38, .84, .32, .03, -.045], "foot": "cloven"},
	"sheep": {
		"trunk": [[.42, .64, .06, .08, 0], [.38, .62, .17, .19, 0], [.26, .6, .232, .248, 0], [.08, .6, .25, .265, .4], [-.1, .6, .25, .265, 1], [-.26, .62, .222, .245, 1], [-.36, .68, .165, .2, 1.4], [-.42, .76, .125, .155, 2], [-.46, .82, .085, .11, 2]],
		"neck": [.68, -.3], "head": [.84, -.45], "nod": -.42,
		"skull": [[.05, .04, .05, 0], [0, .068, .073, -.005], [-.08, .07, .076, -.02], [-.16, .053, .058, -.035], [-.23, .043, .044, -.045], [-.262, .03, .03, -.047], [-.274, .012, .012, -.045]],
		"jaw": [[-.06, .035, .02, -.082], [-.16, .03, .018, -.086], [-.23, .022, .012, -.082], [-.25, .008, .006, -.079]],
		"eye": [.061, .01, -.095, .016], "ear": [Vector3(.062, .015, .01), Vector3(1.0, -.2, .1), .11, .03],
		"front": [.11, -.24, .5, .09, .025, 0.0], "back": [.12, .23, .53, .2, .02, -.03], "foot": "cloven"},
}


## How many looks each kind comes in; the rest have one.
const FORMS := {"deer": 2, "horse": 3, "sheep": 2, "chicken": 3}


## Works out the skins of everything that can turn up, away from the main thread, so nothing stutters when the first
## wolf comes over the hill.
static func prepare() -> int:
	return WorkerThreadPool.add_task(func() -> void:
		for table: Dictionary in [Creatures.TYPES, Livestock.TYPES]:
			for t: String in table:
				if BODY.has(t) or t in ["rift_raptor", "chicken"]:
					for form in int(FORMS.get(t, 1)):
						CreatureModel.new(t, table[t]["colour"], form).free())


static func build(m: CreatureModel, t: String, sh: Dictionary, main: Color, form: int) -> Pelt:
	form = posmod(form, int(FORMS.get(t, 1)))
	var hostile := Creatures.is_hostile(t) and not m.tame_
	var pelt := Pelt.new(m, "%s %s %s %d" % [t, main.to_html(), m.tame_, form])
	if t == "rift_raptor":
		_raptor(m, pelt, main)
	elif t == "chicken":
		_chicken(m, pelt, main, form)
	else:
		_beast(m, pelt, t, sh, main, hostile, form)
	return pelt


# --- Four legs ---

static func _beast(m: CreatureModel, p: Pelt, t: String, sh: Dictionary, main: Color, hostile: bool, form: int) -> void:
	var b: Dictionary = BODY[t].duplicate(true)
	# The top of the neck goes with the head, so the two never part when it stretches down to graze.
	var top := []
	for r in b["trunk"]:
		if float(r[4]) >= 2.0:
			top.append(r)
	for i in top.size():
		top[i][4] = 2.0 + 0.85 * pow((i + 1.0) / top.size(), 1.3)
	var belly: Color = sh["belly"]
	var dark: Color = sh["dark"]
	var by: float = float(sh["leg"]) + float(sh["h"]) * 0.5
	m._body_y = by
	m._body = p.joint(m, Vector3(0, by, 0))
	m._loin = p.joint(m._body, Vector3(0, 0, 0.05))
	m._neck = p.joint(m._body, Vector3(0, b["neck"][0] - by, b["neck"][1]))
	m._head = p.joint(m._neck, Vector3(0, b["head"][0] - b["neck"][0], b["head"][1] - b["neck"][1]), Vector3(b["nod"], 0, 0))
	var face := {"deer": belly, "dire_wolf": belly, "sabre_tooth": belly, "cave_bear": main.lerp(Color(0.62, 0.46, 0.32), 0.55), "horse": main.darkened(0.45), "sheep": dark.lightened(0.12), "cow": Color(0.92, 0.86, 0.78)}
	# Trunk and neck.
	var pts := []
	var sizes := []
	var on := []
	for r in b["trunk"]:
		pts.append(Vector3(0, r[1], r[0]))
		sizes.append([r[2], r[3]])
		on.append(_spine(m, float(r[4])))
	var kind := MeshKit.FUR
	var o := {"sides": 18, "steps": 2, "kind": kind, "under": belly}
	var coat := main
	match t:
		"deer":
			var rump: float = pts[0].z
			o["paint"] = func(q: Vector3, n: Vector3) -> Color:
				var c := main.darkened(0.12 * clampf(n.y, 0.0, 1.0)).lerp(belly, smoothstep(0.25, 0.8, -n.y))
				c = c.lerp(Color(0.95, 0.91, 0.84), smoothstep(rump - 0.1, rump - 0.03, q.z) * smoothstep(1.0, 1.08, q.y))
				return c.lerp(belly, smoothstep(0.0, 0.8, -n.z) * smoothstep(1.15, 1.3, q.y) * smoothstep(1.5, 1.38, q.y) * 0.8)
			if form % 2 == 1:
				o["mark"] = [2, Color(0.95, 0.88, 0.74), 0.85]
		"dire_wolf":
			o["paint"] = func(q: Vector3, n: Vector3) -> Color:
				return main.darkened(0.45 * smoothstep(0.35, 0.95, n.y)).lerp(belly, smoothstep(0.0, 0.7, -n.y + 0.25 * smoothstep(-0.3, -0.6, q.z)))
			o["lump"] = 0.006
		"sabre_tooth":
			o["mark"] = [1, dark, 0.85]
		"cave_bear":
			o["lump"] = 0.012
			o["paint"] = func(q: Vector3, n: Vector3) -> Color:
				return main.lightened(0.12 * smoothstep(0.3, 0.9, n.y) * smoothstep(0.1, -0.3, q.z)).darkened(0.3 * smoothstep(0.2, 0.9, -n.y))
		"mammoth":
			o["lump"] = 0.016
			o["under"] = main.darkened(0.3)
			o["sides"] = 20
		"boar":
			o["lump"] = 0.005
			o["paint"] = func(_q: Vector3, n: Vector3) -> Color:
				return main.darkened(0.3 * smoothstep(0.4, 0.95, n.y)).lerp(belly, smoothstep(0.2, 0.8, -n.y))
		"dragon":
			o["kind"] = SCALE
			o["paint"] = func(_q: Vector3, n: Vector3) -> Color:
				return main.darkened(0.35 * smoothstep(0.4, 0.95, n.y)).lerp(belly, smoothstep(0.45, 0.8, -n.y - 0.0))
		"horse":
			o["under"] = main.darkened(0.12)
			if main.v > 0.7:
				o["mark"] = [4, main.darkened(0.3), 0.8]
		"cow":
			o["mark"] = [3, Color(0.94, 0.91, 0.86) if main.v < 0.6 else Color(0.2, 0.13, 0.1), 1.0]
		"sheep":
			o["kind"] = FLEECE
			o["lump"] = 0.02
			o["sides"] = 22
			o["steps"] = 3
			o["under"] = main.darkened(0.15)
	p.tube(pts, sizes, on, coat, o)
	var girth := 0.0
	for r in b["trunk"]:
		girth = maxf(girth, r[2])
	m._girth = girth * 1.02
	# Legs.
	var low := main.darkened(0.12)
	match t:
		"horse":
			low = dark if main.v < 0.7 else main.darkened(0.55)
		"deer", "sabre_tooth":
			low = main.lerp(belly, 0.35)
		"dire_wolf":
			low = main.lerp(belly, 0.7)
		"cow":
			low = Color(0.9, 0.87, 0.82)
		"sheep":
			low = dark
		"boar":
			low = main.darkened(0.45)
		"mammoth":
			low = main.darkened(0.2)
	var claw := Color(0.9, 0.88, 0.8) if t in ["cave_bear", "dragon"] else dark
	for x in [-1.0, 1.0]:
		for back in [true, false]:
			_leg(m, p, b["back"] if back else b["front"], x, back, float(sh["thick"]), float(sh["h"]), b["foot"], main if t != "sheep" else main.darkened(0.08), low, claw if b["foot"] in ["paw", "claw", "pad"] else dark, o)
	_face(m, p, t, b, main, belly, dark, hostile, face.get(t, main), form)
	_trim(m, p, t, b, sh, main, belly, dark, form)


## Which joints carry a ring part way along the back.
static func _spine(m: CreatureModel, at: float) -> Array:
	if at <= 0.0:
		return [m._loin]
	if at < 1.0:
		return [m._loin, m._body, at]
	if at <= 1.0:
		return [m._body]
	if at < 2.0:
		return [m._body, m._neck, at - 1.0]
	return [m._neck, m._head, at - 2.0]


static func _leg(m: CreatureModel, p: Pelt, g: Array, x: float, back: bool, thick: float, tall: float, style: String, c: Color, low: Color, nail: Color, coat: Dictionary) -> void:
	var by := m._body_y
	var ankle: float = g[3]
	var toe: float = g[4]
	var ahead: float = g[5]
	var down: float = float(g[2]) - ankle
	var all := Vector2(ahead, down).length() * (1.1 if back else (1.03 if thick < 0.17 else 1.06))
	var a := all * (0.5 if back else 0.52)
	var b := all - a
	var bent := Limbs.leg(a, b, ahead, down, 1.0)
	var hip := p.joint(m._body, Vector3(x * float(g[0]), float(g[2]) - by, g[1]), Vector3(bent.x, 0, 0))
	var knee := p.joint(hip, Vector3(0, -a, 0), Vector3(bent.y, 0, 0))
	var foot := p.joint(knee, Vector3(0, -b, 0), Vector3(-bent.x - bent.y, 0, 0))
	m._legs.append({"hip": hip, "knee": knee, "foot": foot, "a": a, "b": b, "h": down, "f": ankle, "toe": toe, "ahead": ahead, "back": back})
	if p.ready:
		return
	var h := p.rest(hip).origin
	var k := p.rest(knee).origin
	var f := p.rest(foot).origin
	var ground := Vector3(f.x, 0.0, f.z - toe * 0.5)
	var into := Vector3(-x * thick * 0.35, 0, 0)
	var u := thick
	var ham := lerpf(1.0, 0.72, smoothstep(0.13, 0.19, thick))      # heavy legs are thick already
	var pts := []
	var sizes := []
	var on := []
	var body := m._body
	var fetlock := Vector3(f.x, minf(ankle * 0.4, 0.075 + thick * 0.2), lerpf(f.z, ground.z, 0.55))
	if style in ["paw", "claw"]:
		fetlock.y = 0.05 + thick * 0.08
	elif style == "talon":
		fetlock = Vector3(f.x, 0.036, f.z - 0.012)
	if style == "pad":
		pts = [h + into * 2.0 + Vector3(0, tall * 0.2, 0), h, h.lerp(k, 0.6), k, k.lerp(f, 0.6), f, Vector3(f.x, 0.05, ground.z), Vector3(f.x, 0.0, ground.z)]
		sizes = [[u * .5, u * .8], [u * .72, u * 1.0], [u * .62, u * .8], [u * .54, u * .62], [u * .48, u * .54], [u * .5, u * .56], [u * .58, u * .66], [u * .54, u * .62]]
		on = [[body], [body, hip, .6], [hip], [hip, knee, .5], [knee], [knee, foot, .5], [foot], [foot]]
	elif back:
		pts = [h + into * 1.6 + Vector3(0, tall * 0.34, -0.01), h + into * 0.5 + Vector3(0, tall * 0.12, 0), h.lerp(k, 0.42), h.lerp(k, 0.9) + Vector3(0, 0, 0.01), k.lerp(f, 0.42), k.lerp(f, 0.82), f + Vector3(0, 0, u * 0.08), f.lerp(fetlock, 0.45), fetlock]
		sizes = [[u * .4, u * .9], [u * .85 * ham, u * 1.75 * ham], [u * .84 * ham, u * 1.5 * ham], [u * .64, u * 1.02], [u * .46, u * .68], [u * .32, u * .44], [u * .33, u * .47], [u * .28, u * .33], [u * .33, u * .37]]
		on = [[body], [body, hip, .5], [hip], [hip, knee, .4], [knee], [knee, foot, .1], [knee, foot, .5], [foot], [foot]]
	else:
		pts = [h + into * 1.6 + Vector3(0, tall * 0.4, -0.02), h + into * 0.5 + Vector3(0, tall * 0.18, -0.01), h, h.lerp(k, 0.5), h.lerp(k, 0.88), k, k.lerp(f, 0.5), f, f.lerp(fetlock, 0.6), fetlock]
		sizes = [[u * .35, u * .8], [u * .74, u * 1.25], [u * .76, u * 1.12], [u * .58, u * .76], [u * .43, u * .5], [u * .42, u * .47], [u * .32, u * .35], [u * .35, u * .4], [u * .3, u * .33], [u * .33, u * .37]]
		on = [[body], [body, hip, .5], [hip], [hip], [hip, knee, .25], [hip, knee, .5], [knee], [knee, foot, .5], [foot], [foot]]
	var o := {"sides": 12, "steps": 2, "kind": coat.get("kind", MeshKit.FUR)}
	if coat.get("kind") == FLEECE:
		o["kind"] = MeshKit.FUR
	if coat.has("mark") and int(coat["mark"][0]) in [1, 3, 4]:
		o["mark"] = [coat["mark"][0], coat["mark"][1], float(coat["mark"][2]) * (0.0 if int(coat["mark"][0]) == 3 else 0.8)]
	var from := f.y + (0.12 if back else 0.2) * float(g[2])
	o["paint"] = func(q: Vector3, n: Vector3) -> Color:
		var col := c.lerp(low, smoothstep(from + 0.12, from - 0.12, q.y))
		return col.darkened(0.18 * clampf(-n.x * x, 0.0, 1.0))      # the inside of a leg is in shade
	p.tube(pts, sizes, on, c, o)
	match style:
		"hoof":
			p.tube([fetlock + Vector3(0, 0.006, -0.002), Vector3(f.x, 0.055, ground.z + 0.004), Vector3(f.x, 0.022, ground.z - 0.008), Vector3(f.x, 0.0, ground.z - 0.014)], [[u * .33, u * .36], [u * .4, u * .46], [u * .47, u * .56], [u * .5, u * .6]], [[foot]], nail, {"kind": HORN, "sides": 12, "steps": 1})
		"cloven":
			for q in [-1.0, 1.0]:
				p.tube([fetlock + Vector3(q * u * .12, 0.008, 0), Vector3(f.x + q * u * .2, 0.045, ground.z), Vector3(f.x + q * u * .23, 0.0, ground.z - 0.012)], [[u * .22, u * .37], [u * .22, u * .43], [u * .23, u * .56]], [[foot]], nail, {"kind": HORN, "sides": 8, "steps": 1})
		"paw", "claw":
			var paint := low
			p.tube([Vector3(f.x, 0.05, f.z + u * .42), Vector3(f.x, 0.05, f.z + u * .2), Vector3(f.x, 0.046, ground.z), Vector3(f.x, 0.035, ground.z - u * .45), Vector3(f.x, 0.03, ground.z - u * .62)], [[u * .2, .025], [u * .42, .046], [u * .56, .046], [u * .56, .036], [u * .4, .025]], [[foot]], paint, {"kind": o["kind"], "sides": 12, "steps": 1})
			for q in 4:
				var s := (q - 1.5) / 1.5
				var at := Vector3(f.x + s * u * .42, 0.026, ground.z - u * (.72 - absf(s) * .16))
				p.ball(at, Vector3(u * .17, 0.026, u * .26), [foot], paint, {"kind": o["kind"], "sides": 6, "rings": 4})
				var big := 1.7 if style == "claw" or thick > 0.17 else 1.0
				p.spike([at + Vector3(0, 0.008, -u * .16), at + Vector3(0, 0.004, -u * .16 - 0.022 * big), at + Vector3(0, -0.02, -u * .16 - 0.036 * big)], 0.007 * big, 0.006 * big, [foot], nail, {"kind": HORN})
		"pad":
			for q in 4:
				var an := (q - 1.5) * 0.5
				p.ball(Vector3(f.x + sin(an) * u * .5, 0.035, ground.z - cos(an) * u * .6), Vector3(.034, .036, .02), [foot], Color(0.75, 0.68, 0.55), {"kind": HORN, "sides": 6, "rings": 4})


static func _rings(p: Pelt, rings: Array, on: Array, c: Color, o: Dictionary) -> void:
	var pts := []
	var sizes := []
	for r in rings:
		pts.append(Vector3(0, r[3], r[0]))
		sizes.append([r[1], r[2]])
	p.tube(pts, sizes, [on], c, o)


## Skull, jaw, eyes with lids, ears, nose and teeth.
static func _face(m: CreatureModel, p: Pelt, t: String, b: Dictionary, main: Color, belly: Color, dark: Color, hostile: bool, muzzle: Color, form: int) -> void:
	var skull: Array = b["skull"]
	var jaw: Array = b["jaw"]
	var tip: float = skull[-1][0]
	var hinge := Vector3(0, float(jaw[0][3]) + 0.03, float(jaw[0][0]))
	m._jaw = p.joint(m._head, hinge)
	var e: Array = b["eye"]
	m._lids = p.joint(m._head, Vector3(0, e[1], e[2]))
	var ear: Array = b["ear"]
	for x in [-1.0, 1.0]:
		var at: Vector3 = ear[0]
		m._ears.append(p.joint(m._head, Vector3(at.x * x, at.y, at.z)))
	if p.ready:
		return
	var xf := p.rest(m._head)
	var back := xf.affine_inverse()
	var bare := main if t != "sheep" else dark
	var kind := SCALE if t == "dragon" else MeshKit.FUR
	var bites := t in ["dire_wolf", "sabre_tooth", "cave_bear", "dragon", "boar"]
	var brow := float(e[2])
	var paint := func(q: Vector3, n: Vector3) -> Color:
		var l: Vector3 = back * q
		var ln: Vector3 = back.basis * n
		var c := bare
		match t:
			"dire_wolf":
				c = bare.darkened(0.3 * smoothstep(0.4, 1.0, ln.y)).lerp(belly, smoothstep(0.35, -0.45, ln.y) * smoothstep(0.02, -0.08, l.z))
			"deer":
				c = bare.lerp(dark, 0.45 * smoothstep(0.5, 1.0, ln.y) * smoothstep(-0.05, -0.2, l.z)).lerp(belly, smoothstep(0.0, -0.7, ln.y))
				c = c.lerp(belly, smoothstep(0.035, 0.018, absf(l.z - tip - 0.055)) * 0.8)
			"horse":
				c = bare.lerp(muzzle, smoothstep(tip + 0.17, tip + 0.05, l.z))
				if form % 3 == 1:                             # a blaze down the face
					c = c.lerp(Color(0.95, 0.93, 0.9), smoothstep(0.026, 0.014, absf(l.x)) * smoothstep(0.3, 0.8, ln.y) * smoothstep(0.0, -0.08, l.z))
			"cow":
				c = bare.lerp(muzzle, maxf(smoothstep(0.045, 0.03, absf(l.x)) * smoothstep(0.2, 0.7, ln.y), smoothstep(tip + 0.13, tip + 0.08, l.z)))
			"boar":
				c = bare.lerp(dark, 0.4 * smoothstep(brow, tip, l.z))
			"dragon":
				c = bare.darkened(0.3 * smoothstep(0.3, 0.9, ln.y)).lerp(belly, smoothstep(-0.2, -0.8, ln.y))
			"mammoth":
				c = bare.darkened(0.25 * smoothstep(0.3, 1.0, ln.y))
			_:
				c = bare.lerp(muzzle, smoothstep(brow + 0.01, brow - 0.07, l.z) * (0.9 if t == "cave_bear" else smoothstep(0.5, -0.3, ln.y)))
		if bites and ln.y < -0.75 and l.z < brow and absf(l.x) < 0.04:
			c = Color(0.3, 0.07, 0.07)                      # the roof of its mouth
		return c
	var o := {"xf": xf, "sides": 16, "kind": kind, "paint": paint, "steps": 2}
	if t == "sabre_tooth":
		o["mark"] = [1, dark, 0.35]
	_rings(p, skull, [m._head], bare, o)
	var chin := belly if t in ["deer", "dire_wolf", "sabre_tooth", "dragon"] else bare.darkened(0.1).lerp(muzzle, 0.5 if t in ["cow", "horse", "cave_bear"] else 0.0)
	_rings(p, jaw, [m._jaw], chin, {"xf": xf, "sides": 10, "kind": kind, "steps": 2})
	if bites:
		var mid: Array = jaw[1]
		p.ball(Vector3(0, float(mid[3]) + float(mid[2]) * 0.85, lerpf(float(mid[0]), float(jaw[2][0]), 0.5)), Vector3(float(mid[1]) * 0.55, 0.008, absf(float(jaw[2][0]) - float(mid[0])) * 0.8), [m._jaw], Color(0.78, 0.3, 0.32), {"xf": xf, "kind": WET})
	# Nose.
	var nr: Array = skull[-3]
	if t in ["dire_wolf", "sabre_tooth", "cave_bear", "deer", "sheep"]:
		var ny := float(nr[3]) + float(nr[2]) * 0.55
		var pad := Color(0.75, 0.42, 0.4) if t == "sabre_tooth" else Color(0.05, 0.045, 0.05)
		p.ball(Vector3(0, ny, tip + 0.012), Vector3(float(nr[1]) * 0.62, float(nr[2]) * 0.46, 0.02), [m._head], pad, {"xf": xf, "kind": WET})
	elif t in ["horse", "cow", "boar", "dragon"]:
		if t == "boar":
			p.ball(Vector3(0, -0.052, tip + 0.002), Vector3(0.06, 0.06, 0.012), [m._head], Color(0.78, 0.52, 0.5), {"xf": xf, "kind": WET, "sides": 12})
		if t == "cow":
			p.ball(Vector3(0, -0.04, tip + 0.012), Vector3(0.062, 0.045, 0.018), [m._head], Color(0.72, 0.5, 0.47), {"xf": xf, "kind": WET, "sides": 12})
		for x in [-1.0, 1.0]:
			var s: Array = {"horse": [.036, -.035, .022, .012, .016, .02], "cow": [.045, -.035, .002, .014, .012, .01], "boar": [.022, -.05, -.008, .011, .018, .008], "dragon": [.038, .0, .025, .01, .01, .018]}[t]
			p.ball(Vector3(x * s[0], s[1], tip + s[2]), Vector3(s[3], s[4], s[5]), [m._head], Color(0.06, 0.03, 0.03), {"xf": xf, "sides": 6, "kind": MeshKit.PLAIN})
	# Eyes: hunters look ahead with bright eyes, grazers out to the sides with dark ones.
	var r: float = e[3]
	var wide_at := _surface(skull, float(e[2]) - r * 0.3, float(e[1])) - r * 0.12
	for x in [-1.0, 1.0]:
		var at := Vector3(x * wide_at, e[1], e[2])
		var hunter := bites and t != "boar"
		if hunter:
			var iris := CreatureModel.HOSTILE_EYES if hostile else Color(0.78, 0.5, 0.15)
			p.ball(at, Vector3(r, r, r), [m._head], iris, {"xf": xf, "kind": WET, "glow": 0.9 if hostile else 0.0})
			p.ball(at + Vector3(x * r * 0.35, 0, -r * 0.7), Vector3(r * (.3 if t != "cave_bear" else .45), r * .62, r * .42), [m._head], Color(0.03, 0.02, 0.02), {"xf": xf, "kind": WET, "sides": 6})
			p.ball(at + Vector3(x * r * 0.3, r * 0.42, -r * 0.95), Vector3.ONE * r * 0.17, [m._head], Color.WHITE, {"xf": xf, "kind": MeshKit.PLAIN, "sides": 4, "rings": 3, "glow": 0.4})
		else:
			p.ball(at, Vector3(r * 0.95, r, r * 1.1), [m._head], Color(0.09, 0.045, 0.025), {"xf": xf, "kind": WET})
			p.ball(at + Vector3(x * r * 0.72, r * 0.42, -r * 0.4), Vector3.ONE * r * 0.24, [m._head], Color.WHITE, {"xf": xf, "kind": MeshKit.PLAIN, "sides": 4, "rings": 3, "glow": 0.4})
		p.lid(at, r * 1.16, [m._lids], bare.darkened(0.3), xf)
	# Ears, pale inside.
	var i := 0
	for x in [-1.0, 1.0]:
		var at := Vector3(ear[0].x * x, ear[0].y, ear[0].z)
		var way := Vector3(ear[1].x * x, ear[1].y, ear[1].z).normalized()
		var long: float = ear[2]
		var wide: float = ear[3]
		var flat := way.cross(Vector3.BACK).normalized() if absf(way.x) > 0.75 else Vector3.RIGHT
		var inner := bare.lerp(Color(0.8, 0.6, 0.54), 0.35) if t != "mammoth" else bare.darkened(0.2)
		var shade := bare.darkened(0.15)
		var fw := flat.cross(way).normalized()
		if fw.z > 0.0:
			fw = -fw
		var tint := func(_q: Vector3, n: Vector3) -> Color:
			return shade.lerp(inner, smoothstep(0.35, 0.85, (back.basis * n).dot(fw)))
		var pts := [at - way * 0.02, at + way * long * 0.12, at + way * long * 0.42 - fw * 0.008, at + way * long * 0.75, at + way * long]
		var shape := [[wide * .55, .014], [wide * .85, .016], [wide, .011], [wide * .68, .007], [wide * .08, .004]]
		if t in ["cave_bear", "sabre_tooth", "mammoth"]:
			shape = [[wide * .7, .016], [wide * .95, .018], [wide * 1.05, .013], [wide * .85, .01], [wide * .3, .006]]
		if t == "dragon":
			shape = [[wide * .3, .012], [wide * .6, .01], [wide, .006], [wide * .8, .005], [wide * .1, .004]]
		p.tube(pts, shape, [[m._head, m._ears[i], 0.3], [m._ears[i]], [m._ears[i]]], shade, {"xf": xf, "across": flat, "paint": tint, "sides": 8, "kind": MeshKit.PLAIN if t != "dragon" else SCALE, "steps": 2})
		i += 1
	# Teeth.
	var ivory := Color(0.96, 0.93, 0.84)
	for x in [-1.0, 1.0]:
		match t:
			"dire_wolf", "cave_bear":
				var z := tip + 0.05
				p.spike([Vector3(x * .026, -.07, z), Vector3(x * .027, -.09, z - .002), Vector3(x * .025, -.112, z + .008)], .008, .007, [m._head], ivory, {"xf": xf, "kind": HORN})
				p.spike([Vector3(x * .02, -.075, z - .016), Vector3(x * .021, -.055, z - .018)], .006, .006, [m._jaw], ivory, {"xf": xf, "kind": HORN})
				for q in 4:
					p.spike([Vector3(x * (.03 + q * .003), -.07, z + .03 + q * .02), Vector3(x * (.03 + q * .003), -.086, z + .032 + q * .02)], .007, .005, [m._head], ivory, {"xf": xf, "kind": HORN})
			"sabre_tooth":
				p.spike([Vector3(x * .042, -.07, tip + .045), Vector3(x * .044, -.14, tip + .036), Vector3(x * .043, -.21, tip + .044), Vector3(x * .04, -.275, tip + .068)], .016, .01, [m._head], ivory, {"xf": xf, "kind": HORN, "sides": 6, "steps": 2})
			"boar":
				p.spike([Vector3(x * .05, -.1, tip + .1), Vector3(x * .085, -.085, tip + .075), Vector3(x * .1, -.04, tip + .07), Vector3(x * .092, .012, tip + .09)], .014, .013, [m._head], ivory, {"xf": xf, "kind": HORN, "sides": 6, "steps": 2})
			"dragon":
				for q in 6:
					var z := tip + .035 + q * .045
					p.spike([Vector3(x * (.05 + q * .003), -.065 + q * .001, z), Vector3(x * (.05 + q * .003), -.1 + (q % 2) * .012, z + .003)], .008, .007, [m._head], ivory, {"xf": xf, "kind": HORN})


## How far out from the middle the side of the head is, at one place along it and one height.
static func _surface(rings: Array, z: float, y: float) -> float:
	for i in rings.size() - 1:
		var a: Array = rings[i]
		var b: Array = rings[i + 1]
		if z <= float(a[0]) and z >= float(b[0]):
			var u := (float(a[0]) - z) / (float(a[0]) - float(b[0]))
			var up := (y - lerpf(a[3], b[3], u)) / lerpf(a[2], b[2], u)
			return lerpf(a[1], b[1], u) * sqrt(maxf(0.05, 1.0 - up * up))
	return float(rings[2][1])


## What makes each one itself: antlers, manes, tusks, fleece, wings and tails.
static func _trim(m: CreatureModel, p: Pelt, t: String, b: Dictionary, sh: Dictionary, main: Color, belly: Color, dark: Color, form: int) -> void:
	var trunk: Array = b["trunk"]
	var end: Array = trunk[1]
	var root := Vector3(0, float(end[1]) + float(end[3]) * 0.55, float(trunk[0][0]) - 0.03)
	# Tail: [points behind and below the root, thickness], in three jointed lengths.
	var tail := {
		"deer": [[Vector3(0, -.01, .05), Vector3(0, -.06, .09), Vector3(0, -.13, .1)], [.03, .05, .04, .008]],
		"sheep": [[Vector3(0, -.02, .05), Vector3(0, -.09, .08), Vector3(0, -.15, .08)], [.04, .06, .05, .01]],
		"cave_bear": [[Vector3(0, -.02, .03), Vector3(0, -.06, .05), Vector3(0, -.1, .055)], [.04, .045, .035, .01]],
		"boar": [[Vector3(0, -.05, .06), Vector3(0, -.16, .08), Vector3(0, -.26, .08)], [.02, .014, .01, .008]],
		"cow": [[Vector3(0, -.08, .05), Vector3(0, -.3, .07), Vector3(0, -.52, .06)], [.03, .018, .012, .01]],
		"mammoth": [[Vector3(0, -.1, .06), Vector3(0, -.3, .09), Vector3(0, -.48, .09)], [.045, .032, .022, .016]],
		"horse": [[Vector3(0, -.03, .08), Vector3(0, -.26, .15), Vector3(0, -.55, .13)], [.035, .05, .05, .02]],
		"dire_wolf": [[Vector3(0, -.07, .13), Vector3(0, -.19, .28), Vector3(0, -.33, .4)], [.035, .07, .075, .012]],
		"sabre_tooth": [[Vector3(0, -.12, .17), Vector3(0, -.29, .34), Vector3(0, -.3, .6)], [.04, .032, .027, .026]],
		"dragon": [[Vector3(0, -.12, .45), Vector3(0, -.32, .95), Vector3(0, -.36, 1.5)], [.11, .085, .052, .014]],
	}[t] as Array
	if t == "dragon":
		root = Vector3(0, .86, .72)
	var t1 := p.joint(m._loin, root - p.rest(m._loin).origin)
	var t2 := p.joint(t1, tail[0][0])
	var t3 := p.joint(t2, tail[0][1] - tail[0][0])
	m._tail = t1
	m._tail2 = t2
	m._tail3 = t3
	var xf := p.rest(m._head)
	if t == "mammoth":
		m._trunk = p.joint(m._head, Vector3(0, -.12, -.36))
		m._trunk2 = p.joint(m._trunk, Vector3(0, -.32, -.1))
		m._trunk3 = p.joint(m._trunk2, Vector3(0, -.3, .0))
	if t == "dragon":
		for x in [-1.0, 1.0]:
			var wing := p.joint(m._body, Vector3(x * .15, .2, -.3), Vector3(0.15, 0, x * 0.55))
			m._wings.append(wing)
			m._tips.append(p.joint(wing, Vector3(x * 0.95, 0.0, 0.0), Vector3(0, -x * 0.55, -x * 0.2)))
	if p.ready:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var tw: Array = tail[1]
	var tp := [root - Vector3(0, 0, .05), root, root + tail[0][0], root + tail[0][1], root + tail[0][2]]
	var tone := func(q: Vector3, n: Vector3) -> Color:
		if t == "dire_wolf":
			return main.darkened(0.3 * smoothstep(0.2, 0.9, n.y)).lerp(belly, maxf(smoothstep(0.0, 0.8, -n.y), 0.0) * 0.7).lerp(dark, smoothstep(root.z + .28, root.z + .36, q.z))
		if t == "deer":
			return main.lerp(Color(0.96, 0.93, 0.88), smoothstep(0.3, -0.3, n.y))
		if t == "sabre_tooth":
			return main.lerp(dark, smoothstep(root.z + .5, root.z + .54, q.z))
		if t == "dragon":
			return main.darkened(0.3 * smoothstep(0.3, 0.9, n.y)).lerp(belly, smoothstep(0.5, 0.85, -n.y))
		return dark if t == "horse" else main
	p.tube(tp, [[tw[0], tw[0]], [tw[0], tw[0]], [tw[1], tw[1]], [tw[2], tw[2]], [tw[3], tw[3]]], [[m._loin], [m._loin, t1, .6], [t1, t2, .5], [t2, t3, .5], [t3]], main, {"paint": tone, "sides": 10, "steps": 3, "kind": SCALE if t == "dragon" else (FLEECE if t == "sheep" else MeshKit.FUR), "mark": [1, dark, 0.7] if t == "sabre_tooth" else [0, dark, 0.0]})
	var tuft: Vector3 = root + tail[0][2]
	if t in ["cow", "boar", "mammoth"]:
		for i in 7:
			var a := i * 0.9
			p.spike([tuft + Vector3(0, .04, 0), tuft + Vector3(cos(a) * .02, -.05, sin(a) * .02), tuft + Vector3(cos(a) * .012, -.13, sin(a) * .015)], .012, .012, [t3], dark)
	match t:
		"deer":
			if form % 2 == 0:
				_antlers(m, p, xf)
		"dire_wolf":
			# Coarse hair standing out round the neck and along the shoulders.
			for ring in 5:
				for i in 13:
					var a := lerpf(-2.6, 2.6, i / 12.0) + rng.randf_range(-.08, .08)
					var at: Array = trunk[6 + mini(ring, 3)]
					var c := Vector3(0, at[1], float(at[0]) - (0.05 if ring == 4 else 0.0))
					var d := Vector3(sin(a), cos(a), 0)
					var foot := c + Vector3(d.x * float(at[2]) * .93, d.y * float(at[3]) * .93, 0)
					var long := rng.randf_range(.09, .14)
					p.spike([foot, foot + d * long * .32 + Vector3(0, -.01, long * .5), foot + d * long * .36 + Vector3(0, -.035, long * 1.1)], .016, .034, _spine(m, at[4]), main.darkened(0.35 * clampf(d.y, 0, 1)).lerp(belly, smoothstep(0.1, 0.9, -d.y) * .8).darkened(rng.randf() * .12), {"across": Vector3(d.y, -d.x, 0)})
			for x in [-1.0, 1.0]:
				for i in 5:      # cheeks
					var at := Vector3(x * .078, -.055 + i * .022, -.03)
					p.spike([at, at + Vector3(x * .035, -.012, .035), at + Vector3(x * .045, -.03, .09)], .016, .02, [m._head], main.lerp(belly, .75 - i * .16), {"xf": xf})
			for i in 9:      # and a full brush of a tail
				var u := i / 8.0
				var at := root + (tail[0][0] as Vector3).lerp(tail[0][2], u)
				for x in [-1.0, 0.0, 1.0]:
					p.spike([at + Vector3(x * .045, -.02, 0), at + Vector3(x * .07, -.075, .05), at + Vector3(x * .045, -.12, .13)], .02, .026, [t2 if u < .5 else t3], main.lerp(belly, .35).lerp(dark, smoothstep(.6, .9, u)))
		"cave_bear":
			for i in 26:
				var u := rng.randf()
				var x := -1.0 if i % 2 == 0 else 1.0
				var at := Vector3(x * lerpf(.17, .23, sin(u * PI)), lerpf(.66, .6, u), lerpf(-.42, .4, u))
				p.spike([at + Vector3(0, .06, 0), at + Vector3(x * .02, -.03, .02), at + Vector3(x * .005, -.12, .045)], .02, .045, [m._body] if u < .5 else [m._loin], main.darkened(rng.randf_range(.12, .3)), {"across": Vector3.BACK})
		"mammoth":
			_mammoth(m, p, xf, main, rng)
		"horse":
			_horse(m, p, b, xf, dark if main.v < 0.7 else Color(0.9, 0.87, 0.8), rng, tail, root)
		"cow":
			var horn := Color(0.88, 0.83, 0.7)
			for x in [-1.0, 1.0]:
				p.spike([Vector3(x * .06, .055, .01), Vector3(x * .13, .085, .0), Vector3(x * .185, .12, -.03), Vector3(x * .2, .19, -.06)], .022, .022, [m._head], horn, {"xf": xf, "kind": HORN, "sides": 8, "steps": 2})
			for i in 6:
				p.spike([Vector3((i - 2.5) * .02, .07, .0), Vector3((i - 2.5) * .024, .065, -.07), Vector3((i - 2.5) * .018, .03, -.12)], .014, .018, [m._head], main.lightened(.08), {"xf": xf})
			p.tube([Vector3(0, .66, .36), Vector3(0, .6, .3), Vector3(0, .57, .22), Vector3(0, .6, .12)], [[.05, .04], [.115, .075], [.12, .07], [.05, .03]], [[m._loin]], Color(0.9, 0.66, 0.6), {"kind": MeshKit.PLAIN, "sides": 12})
			for x in [-1.0, 1.0]:
				for z in [.27, .2]:
					p.tube([Vector3(x * .05, .54, z), Vector3(x * .053, .49, z)], [[.014, .014], [.01, .01]], [[m._loin]], Color(0.86, 0.58, 0.53), {"kind": MeshKit.PLAIN, "sides": 6, "steps": 1})
			p.tube([Vector3(0, .82, -.62), Vector3(0, .72, -.56), Vector3(0, .62, -.46), Vector3(0, .62, -.34)], [[.02, .05], [.022, .08], [.024, .07], [.02, .03]], [[m._neck], [m._neck, m._body, .5], [m._body], [m._body]], main.darkened(.08), {"sides": 8})
		"sheep":
			p.tube([Vector3(0, .02, .07), Vector3(0, .055, .03), Vector3(0, .07, -.03), Vector3(0, .055, -.075)], [[.05, .04], [.082, .062], [.075, .05], [.04, .025]], [[m._head]], main, {"xf": xf, "kind": FLEECE, "lump": .012, "sides": 14})
			if form % 2 == 0:       # a ram's curl
				for x in [-1.0, 1.0]:
					var curl := []
					for i in 9:
						var a := 1.2 - i * .62
						var rr := .085 - i * .004
						curl.append(Vector3(x * (.055 + i * .009), .015 + sin(a) * rr, .045 - cos(a) * rr * -1.0))
					p.spike(curl, .026, .022, [m._head], Color(0.74, 0.66, 0.5), {"xf": xf, "kind": HORN, "sides": 8, "steps": 2})
		"boar":
			for i in 20:
				var u := i / 19.0
				var z := lerpf(-.56, .3, u)
				var y := lerpf(.9, .95, sin(u * 2.4)) - .1 * u
				for x in [-1.0, 1.0]:
					p.spike([Vector3(x * .02, y - .03, z), Vector3(x * .032, y + .045 * (1.0 - u * .4), z + .03), Vector3(x * .03, y + .075 * (1.0 - u * .4) + rng.randf() * .015, z + .075)], .014, .013, _spine(m, lerpf(1.7, .3, u)), dark.lightened(rng.randf() * .08))
		"sabre_tooth":
			for i in 14:       # a short bristling collar
				var a := lerpf(-2.4, 2.4, i / 13.0)
				var d := Vector3(sin(a), cos(a), 0)
				var foot := Vector3(d.x * .13, .92 + d.y * .175, -.53)
				p.spike([foot, foot + d * .025 + Vector3(0, 0, .05), foot + d * .02 + Vector3(0, -.02, .12)], .018, .038, [m._body, m._neck, .6], main.darkened(.14 + .1 * clampf(d.y, 0, 1)).lerp(belly, smoothstep(.1, .9, -d.y)), {"across": Vector3(d.y, -d.x, 0)})
		"dragon":
			_dragon(m, p, b, xf, main, belly, dark, root, tail)


static func _antlers(m: CreatureModel, p: Pelt, xf: Transform3D) -> void:
	var bone := Color(0.72, 0.6, 0.43)
	var o := {"xf": xf, "kind": HORN, "sides": 6, "steps": 2}
	for x in [-1.0, 1.0]:
		var beam := [Vector3(x * .03, .05, .0), Vector3(x * .06, .13, .05), Vector3(x * .14, .24, .08), Vector3(x * .19, .36, .04), Vector3(x * .17, .47, -.03)]
		p.spike(beam, .018, .018, [m._head], bone, o)
		p.spike([Vector3(x * .04, .08, .015), Vector3(x * .055, .11, -.06), Vector3(x * .06, .17, -.11)], .011, .011, [m._head], bone, o)
		p.spike([beam[2] - Vector3(x * .02, .03, 0), Vector3(x * .145, .28, -.02), Vector3(x * .14, .35, -.07)], .011, .011, [m._head], bone, o)
		p.spike([beam[3] - Vector3(x * .01, .04, 0), Vector3(x * .235, .39, .07), Vector3(x * .26, .45, .07)], .01, .01, [m._head], bone.lightened(.1), o)


static func _mammoth(m: CreatureModel, p: Pelt, xf: Transform3D, main: Color, rng: RandomNumberGenerator) -> void:
	# Trunk, tusks, a crown of hair and a skirt of long locks.
	p.tube([Vector3(0, -.05, -.3), Vector3(0, -.14, -.39), Vector3(0, -.28, -.44), Vector3(0, -.44, -.46), Vector3(0, -.6, -.46), Vector3(0, -.74, -.46), Vector3(0, -.88, -.49), Vector3(0, -.97, -.56), Vector3(0, -.99, -.6)],
		[[.12, .13], [.115, .12], [.095, .1], [.082, .086], [.07, .073], [.06, .062], [.05, .052], [.043, .043], [.03, .03]],
		[[m._head], [m._head, m._trunk, .6], [m._trunk], [m._trunk, m._trunk2, .5], [m._trunk2], [m._trunk2, m._trunk3, .5], [m._trunk3], [m._trunk3], [m._trunk3]], main.darkened(.08), {"xf": xf, "sides": 12, "kind": MeshKit.FUR, "steps": 2})
	for x in [-1.0, 1.0]:
		p.spike([Vector3(x * .13, -.12, -.3), Vector3(x * .2, -.3, -.42), Vector3(x * .27, -.46, -.62), Vector3(x * .27, -.5, -.86), Vector3(x * .2, -.4, -1.06), Vector3(x * .1, -.24, -1.14)], .058, .058, [m._head], Color(0.93, 0.88, 0.74), {"xf": xf, "kind": HORN, "sides": 10, "steps": 3})
	for i in 24:
		var a := i * 2.4
		var r := .16 * sqrt((i + .5) / 24.0)
		var at := Vector3(cos(a) * r, .38 - r * .5, -.07 + sin(a) * r)
		p.spike([at, at + Vector3(cos(a) * .06, .035, sin(a) * .05 + .02), at + Vector3(cos(a) * .12, -.07, sin(a) * .1 + .05)], .03, .04, [m._head], main.darkened(rng.randf_range(.1, .3)), {"xf": xf})
	for row in 3:
		for i in 17:
			for x in [-1.0, 1.0]:
				var u := (i + rng.randf_range(-.3, .3) + row * .33) / 16.0
				var z := lerpf(-.52, .52, u)
				var bulge := .33 * sqrt(clampf(1.0 - pow(absf(z) / .7, 3.0), 0.05, 1.0))
				var y: float = [1.02, .88, .78][row] + .06 * (1.0 - u)
				var wide: float = bulge * [1.0, .93, .8][row]
				var long := rng.randf_range(.24, .34)
				var at := Vector3(x * wide, y, z)
				p.spike([at + Vector3(-x * .03, .07, 0), at + Vector3(x * .035, -long * .35, .01), at + Vector3(x * .02, -long * .75, .02), at + Vector3(-x * .015, -long * 1.1, .035)], .026, .05, _spine(m, 1.0 if u < .45 else .3), main.darkened(rng.randf_range(.02, .26)), {"across": Vector3.BACK})
	for i in 11:       # beard
		var at := Vector3(rng.randf_range(-.1, .1), -.24, lerpf(-.05, -.3, i / 10.0))
		p.spike([at, at + Vector3(0, -.12, .01), at + Vector3(0, -.24, .03)], .025, .035, [m._jaw], main.darkened(rng.randf_range(.1, .3)), {"xf": xf})


static func _horse(m: CreatureModel, p: Pelt, b: Dictionary, xf: Transform3D, hair: Color, rng: RandomNumberGenerator, tail: Array, root: Vector3) -> void:
	var trunk: Array = b["trunk"]
	# The mane falls to one side, in overlapping locks from the withers to between the ears.
	for i in 22:
		var u := i / 21.0 * 4.4 + 6.6
		var j := mini(int(u), trunk.size() - 2)
		var f := u - j
		var r0: Array = trunk[j]
		var r1: Array = trunk[j + 1]
		var c := Vector3(0, lerpf(r0[1], r1[1], f), lerpf(r0[0], r1[0], f))
		var way := Vector3(0, float(r1[1]) - float(r0[1]), float(r1[0]) - float(r0[0])).normalized()
		var up := Vector3.RIGHT.cross(way).normalized()
		if up.y < 0.0:
			up = -up
		var tall: float = lerpf(r0[3], r1[3], f)
		var wide: float = lerpf(r0[2], r1[2], f)
		var top := c + up * tall * .97
		var long := rng.randf_range(.2, .27) * lerpf(.7, 1.0, sin(i / 21.0 * PI))
		var side := c + up * tall * .45 + Vector3(wide * 1.02, 0, 0)
		var tint := hair.lightened(rng.randf() * .1)
		p.spike([top - up * .02, top + up * .025 + Vector3(wide * .45, 0, 0), side + Vector3(.012, 0, .02), side + Vector3(.0, -long * .55, .04)], .016, .036, _spine(m, lerpf(r0[4], r1[4], f)), tint, {"across": way, "steps": 2, "kind": MeshKit.HAIR})
		p.spike([top - up * .02, top + up * .025 - Vector3(wide * .5, 0, 0), c + up * tall * .55 - Vector3(wide * 1.03, 0, -.02), c + up * tall * .3 - Vector3(wide * 1.12, long * .2, -.035)], .014, .038, _spine(m, lerpf(r0[4], r1[4], f)), tint, {"across": way, "steps": 2, "kind": MeshKit.HAIR})
	for i in 5:
		p.spike([Vector3((i - 2) * .012, .05, .01), Vector3((i - 2) * .02, .068, -.05), Vector3((i - 2) * .022, .045, -.12), Vector3((i - 2) * .016, .02, -.18)], .012, .018, [m._head], hair, {"xf": xf, "kind": MeshKit.HAIR})
	for i in 15:
		var a := i * 2.4
		var r := .035 * sqrt((i + .5) / 15.0)
		var off := Vector3(cos(a) * r, 0, sin(a) * r)
		var long := rng.randf_range(.75, 1.0)
		var tp := [root + off * .5, root + tail[0][0] + off * 1.3 + Vector3(0, 0, .015), root + tail[0][1] + off * 1.7, root + (tail[0][2] as Vector3) * Vector3(1, long + .12, 1) + off * 1.2]
		p.tube(tp, [[.018, .018], [.024, .024], [.022, .022], [.003, .003]], [[m._tail], [m._tail, m._tail2, .5], [m._tail2, m._tail3, .5], [m._tail3]], hair.lightened(rng.randf() * .1), {"sides": 5, "steps": 2, "kind": MeshKit.HAIR})


static func _dragon(m: CreatureModel, p: Pelt, b: Dictionary, xf: Transform3D, main: Color, belly: Color, dark: Color, root: Vector3, tail: Array) -> void:
	var horn := Color(0.24, 0.19, 0.17)
	for x in [-1.0, 1.0]:
		p.spike([Vector3(x * .055, .07, .0), Vector3(x * .085, .13, .1), Vector3(x * .11, .17, .23), Vector3(x * .1, .25, .36)], .032, .03, [m._head], horn, {"xf": xf, "kind": HORN, "sides": 8, "steps": 2})
		for i in 3:
			p.spike([Vector3(x * .09, .02 - i * .035, .0 - i * .02), Vector3(x * .15, .025 - i * .045, .08), Vector3(x * .17, .03 - i * .05, .14)], .013, .013, [m._head], horn, {"xf": xf, "kind": HORN})
		p.spike([Vector3(x * .06, .06, -.13), Vector3(x * .085, .085, -.1), Vector3(x * .1, .1, -.05)], .014, .02, [m._head], dark, {"xf": xf, "kind": HORN})
	# A crest of plates from the neck to the end of the tail.
	var trunk: Array = b["trunk"]
	for i in 20:
		var u := i / 19.0 * (trunk.size() - 2.2)
		var j := int(u)
		var f := u - j
		var r0: Array = trunk[j]
		var r1: Array = trunk[j + 1]
		var way := Vector3(0, float(r1[1]) - float(r0[1]), float(r1[0]) - float(r0[0])).normalized()
		var up := Vector3.RIGHT.cross(way).normalized()
		if up.y < 0.0:
			up = -up
		var at := Vector3(0, lerpf(r0[1], r1[1], f), lerpf(r0[0], r1[0], f)) + up * lerpf(r0[3], r1[3], f) * .94
		var tall := .07 + .06 * sin(i / 19.0 * PI)
		p.spike([at, at + up * tall * .6 - way * .025, at + up * tall - way * .07], .045, .012, _spine(m, lerpf(r0[4], r1[4], f)), dark, {"kind": HORN})
	for i in 9:
		var u := (i + .6) / 9.0
		var at: Vector3 = root + (Vector3.ZERO.lerp(tail[0][0], u * 3.0) if u < .333 else ((tail[0][0] as Vector3).lerp(tail[0][1], u * 3.0 - 1.0) if u < .666 else (tail[0][1] as Vector3).lerp(tail[0][2], u * 3.0 - 2.0)))
		var r := lerpf(.1, .02, u)
		p.spike([at + Vector3(0, r * .8, 0), at + Vector3(0, r + .05, .03), at + Vector3(0, r + .07, .08)], .03, .01, [m._tail if u < .33 else (m._tail2 if u < .66 else m._tail3)], dark, {"kind": HORN})
	var tip: Vector3 = root + tail[0][2]
	p.tube([tip - Vector3(0, 0, .06), tip + Vector3(0, .005, .02), tip + Vector3(0, .02, .1), tip + Vector3(0, .04, .24)], [[.016, .014], [.1, .014], [.075, .01], [.004, .004]], [[m._tail3]], dark, {"sides": 8, "kind": HORN})
	# Wings: an arm, three fingers and skin stretched between them.
	for i in 2:
		var x := -1.0 if i == 0 else 1.0
		var wf := p.rest(m._wings[i])
		var tf := p.rest(m._tips[i])
		var w := m._wings[i]
		var tp := m._tips[i]
		p.tube([Vector3(-x * .06, -.02, 0), Vector3(x * .12, 0, 0), Vector3(x * .5, .035, -.03), Vector3(x * .95, 0, 0)], [[.07, .07], [.055, .055], [.034, .034], [.032, .032]], [[m._body, w, .5], [w], [w], [w, tp, .4]], main.darkened(.25), {"xf": wf, "across": Vector3.BACK, "kind": SCALE, "sides": 8})
		p.spike([Vector3(0, .0, 0), Vector3(x * .5, .04, -.03), Vector3(x * 1.08, -.01, .1)], .028, .028, [tp], main.darkened(.3), {"xf": tf, "across": Vector3.BACK, "kind": SCALE, "sides": 7, "steps": 3})
		p.spike([Vector3(0, .02, 0), Vector3(-x * .02, .08, -.05), Vector3(-x * .01, .1, -.12)], .018, .018, [tp], horn, {"xf": tf, "kind": HORN})
		var ends := [Vector3(x * .0, 0, .92), Vector3(x * .4, 0, .82), Vector3(x * .78, 0, .56), Vector3(x * 1.08, -.01, .1)]
		for q in 3:
			var e: Vector3 = ends[q]
			p.spike([Vector3.ZERO, e * .5 + Vector3(0, .035, 0), e], .02, .02, [tp], main.darkened(.3), {"xf": tf, "across": Vector3.UP, "kind": SCALE, "sides": 6, "steps": 2})
		var skin := main.lerp(belly, .35)
		var rows := []
		for r in 6:
			var u := r / 5.0
			var row := []
			var trail := lerpf(.78, .92, u) * (1.0 - .16 * sin(u * PI))
			for k in 5:
				var d := k / 4.0
				row.append(wf * Vector3(x * u * .95, .0 - .05 * sin(d * PI) * sin(u * PI), d * trail - .02 * sin(u * PI)))
			rows.append(row)
		p.sheet(rows, [[w], [w], [w], [w], [w], [w, tp, .5]], skin, {"kind": MeshKit.PLAIN, "paint": func(q: Vector3, _n: Vector3) -> Color: return skin.darkened(.3 * clampf(1.0 - (wf.affine_inverse() * q).z * 1.3, 0, 1))})
		rows = []
		for q in 3:
			for s in (4 if q < 2 else 5):
				var u := s / 4.0
				var edge: Vector3 = (ends[q] as Vector3).lerp(ends[q + 1], u) * (1.0 - .2 * sin(u * PI))
				var row := []
				for k in 5:
					var d := k / 4.0
					row.append(tf * (edge * maxf(d, .02) + Vector3(0, .035 * sin(d * PI) - .03 * sin(d * PI) * sin(u * PI), 0)))
				rows.append(row)
		p.sheet(rows, [[tp]], skin, {"kind": MeshKit.PLAIN, "paint": func(q: Vector3, _n: Vector3) -> Color: return skin.darkened(.3 * clampf(1.0 - (tf.affine_inverse() * q).length() * 1.3, 0, 1))})


# --- Two legs ---

## A hen, or a cockerel with a sickle tail: soft round body, wings that lift, a comb and quick yellow feet.
static func _chicken(m: CreatureModel, p: Pelt, main: Color, form: int) -> void:
	var cock := form % 3 == 1
	m._body_y = 0.34
	m._girth = 0.13
	m._body = p.joint(m, Vector3(0, 0.34, 0))
	m._loin = p.joint(m._body, Vector3(0, 0, 0.05))
	m._neck = p.joint(m._body, Vector3(0, .09, -.13))
	m._head = p.joint(m._neck, Vector3(0, .15, -.05))
	m._jaw = p.joint(m._head, Vector3(0, -.008, -.045))
	m._lids = p.joint(m._head, Vector3(0, .016, -.03))
	m._tail = p.joint(m._loin, Vector3(0, .1, .16))
	for x in [-1.0, 1.0]:
		m._wings.append(p.joint(m._body, Vector3(x * .125, .06, -.09)))
	var red := Color(0.82, 0.12, 0.1)
	var yellow := Color(0.93, 0.68, 0.22)
	for x in [-1.0, 1.0]:
		var bent := Limbs.leg(.075, .08, -.02, .14, 1.0)
		var hip := p.joint(m._body, Vector3(x * .06, -.08, .02), Vector3(bent.x, 0, 0))
		var knee := p.joint(hip, Vector3(0, -.075, 0), Vector3(bent.y, 0, 0))
		var foot := p.joint(knee, Vector3(0, -.08, 0), Vector3(-bent.x - bent.y, 0, 0))
		m._legs.append({"hip": hip, "knee": knee, "foot": foot, "a": .075, "b": .08, "h": .14, "f": .12, "toe": .03, "ahead": -.02, "back": false})
		if p.ready:
			continue
		var h := p.rest(hip).origin
		var k := p.rest(knee).origin
		var f := p.rest(foot).origin
		p.tube([h + Vector3(0, .05, 0), h, k, k.lerp(f, .7), f], [[.04, .06], [.045, .065], [.034, .042], [.018, .02], [.011, .012]], [[m._body], [m._body, hip, .6], [hip, knee, .5], [knee], [knee, foot, .5]], main.lightened(.08), {"kind": FEATHER, "sides": 8})
		p.tube([f + Vector3(0, .015, 0), f.lerp(Vector3(f.x, .012, f.z), .5), Vector3(f.x, .012, f.z)], [[.011, .011], [.0085, .0085], [.011, .011]], [[foot]], yellow, {"kind": HORN, "sides": 6, "steps": 1})
		for q in [-1.0, 0.0, 1.0]:
			p.spike([Vector3(f.x, .012, f.z), Vector3(f.x + q * .022, .012, f.z - .035), Vector3(f.x + q * .036, .002, f.z - .07)], .009, .008, [foot], yellow, {"kind": HORN})
		p.spike([Vector3(f.x, .014, f.z), Vector3(f.x, .003, f.z + .035)], .008, .007, [foot], yellow, {"kind": HORN})
	if p.ready:
		return
	var ruff := Color(0.86, 0.5, 0.16) if cock else main.lightened(.18)
	p.tube([Vector3(0, .47, .25), Vector3(0, .43, .2), Vector3(0, .36, .1), Vector3(0, .33, 0), Vector3(0, .34, -.1), Vector3(0, .4, -.165), Vector3(0, .48, -.185), Vector3(0, .55, -.185), Vector3(0, .585, -.185)],
		[[.02, .03], [.075, .075], [.13, .125], [.148, .142], [.14, .14], [.098, .105], [.058, .064], [.043, .045], [.035, .035]],
		[[m._loin], [m._loin], [m._loin, m._body, .5], [m._body], [m._body], [m._body, m._neck, .5], [m._neck], [m._neck], [m._neck]], main,
		{"kind": FEATHER, "sides": 16, "steps": 2, "paint": func(q: Vector3, n: Vector3) -> Color: return main.lightened(.12 * clampf(-n.y, 0, 1)).lerp(ruff, smoothstep(.38, .47, q.y) * smoothstep(-.06, -.14, q.z))})
	for i in 12:
		var a := TAU * i / 12.0
		var d := Vector3(sin(a), 0, cos(a))
		p.spike([Vector3(0, .5, -.185) + d * .045, Vector3(0, .45, -.18) + d * .078, Vector3(0, .39, -.165) + d * .1], .012, .024, [m._neck, m._body, .3], ruff.darkened((i % 3) * .07), {"kind": FEATHER, "across": Vector3(d.z, 0, -d.x)})
	var xf := p.rest(m._head)
	_rings(p, [[.04, .025, .028, .0], [.015, .04, .042, .006], [-.025, .038, .04, .008], [-.05, .022, .024, .002], [-.058, .01, .01, .0]], [m._head], ruff, {"xf": xf, "kind": FEATHER, "sides": 12})
	p.spike([Vector3(0, .003, -.045), Vector3(0, .002, -.072), Vector3(0, -.008, -.092)], .012, .012, [m._head], yellow, {"xf": xf, "kind": HORN, "sides": 6})
	p.spike([Vector3(0, -.009, -.045), Vector3(0, -.011, -.08)], .006, .009, [m._jaw], yellow.darkened(.12), {"xf": xf, "kind": HORN})
	var tall := 1.6 if cock else 1.0
	for i in 5:
		var z := -.038 + i * .018
		p.spike([Vector3(0, .038, z), Vector3(0, .058 * lerpf(1.0, tall, .6), z + .004), Vector3(0, (.066 + .012 * sin(i * .8)) * lerpf(1.0, tall, .7), z + .012)], .013, .007, [m._head], red, {"xf": xf, "kind": MeshKit.PLAIN, "sides": 5})
	for x in [-1.0, 1.0]:
		p.ball(Vector3(x * .011, -.034 * lerpf(1.0, tall, .5), -.05), Vector3(.008, .018 * tall, .01), [m._jaw], red, {"xf": xf, "kind": MeshKit.PLAIN, "sides": 6})
		p.ball(Vector3(x * .034, .016, -.03), Vector3(.008, .009, .009), [m._head], Color(0.85, 0.45, 0.08), {"xf": xf, "kind": WET, "sides": 6})
		p.ball(Vector3(x * .04, .016, -.031), Vector3(.0045, .0055, .0055), [m._head], Color(0.03, 0.02, 0.02), {"xf": xf, "kind": WET, "sides": 6})
		p.lid(Vector3(x * .034, .016, -.03), .0105, [m._lids], ruff.darkened(.3), xf)
		var wing: Node3D = m._wings[0 if x < 0.0 else 1]
		var w := p.rest(wing).origin
		p.tube([w + Vector3(0, .02, -.02), w + Vector3(x * .02, -.005, .04), w + Vector3(x * .02, -.02, .13), w + Vector3(x * .004, .0, .24)], [[.012, .03], [.022, .075], [.018, .075], [.006, .02]], [[m._body, wing, .5], [wing]], main.darkened(.1), {"kind": FEATHER, "sides": 10, "steps": 3})
		for i in 5:
			var y := -.06 + i * .022
			p.spike([w + Vector3(x * .024, y, .06), w + Vector3(x * .022, y + .004, .15), w + Vector3(x * .006, y * .6 + .02, .25 - absf(i - 2) * .012)], .015, .006, [wing], main.darkened(.2 + .05 * (i % 2)), {"kind": FEATHER})
	var tc := Color(0.06, 0.13, 0.11) if cock else main.darkened(.28)
	var tr := p.rest(m._tail).origin
	for i in 9:
		var s := (i - 4) / 4.0
		var up := .2 - absf(s) * .05
		if cock:
			p.spike([tr + Vector3(s * .02, -.03, -.01), tr + Vector3(s * .05, up * .9, .05), tr + Vector3(s * .06, up * 1.15, .15), tr + Vector3(s * .06, up * .6, .25)], .024, .009, [m._tail], tc.lightened(.05 * (i % 3)), {"kind": FEATHER, "steps": 2})
		else:
			p.spike([tr + Vector3(s * .02, -.04, -.01), tr + Vector3(s * .04, up * .4, .06), tr + Vector3(s * .05, up * .85, .11)], .032, .01, [m._tail], tc.lightened(.06 * (i % 2)), {"kind": FEATHER, "steps": 2})


## The rift raptor: tail, body and neck in one long line, feathered arms, a killing claw, and rift light in its spines.
static func _raptor(m: CreatureModel, p: Pelt, main: Color) -> void:
	var dark := main.darkened(.45)
	var belly := main.lerp(Color(0.92, 0.88, 0.66), .6)
	var glow := CreatureModel.RIFT_GLOW
	m._body_y = .95
	m._girth = .19
	m._body = p.joint(m, Vector3(0, .95, 0))
	m._loin = p.joint(m._body, Vector3(0, 0, .1))
	m._neck = p.joint(m._body, Vector3(0, .1, -.36))
	m._head = p.joint(m._neck, Vector3(0, .42, -.2), Vector3(-.12, 0, 0))
	m._jaw = p.joint(m._head, Vector3(0, -.045, -.02))
	m._lids = p.joint(m._head, Vector3(0, .042, -.13))
	m._tail = p.joint(m._loin, Vector3(0, .03, .32))
	m._tail2 = p.joint(m._tail, Vector3(0, .0, .4))
	m._tail3 = p.joint(m._tail2, Vector3(0, .02, .4))
	for x in [-1.0, 1.0]:
		m._arms.append(p.joint(m._body, Vector3(x * .13, -.08, -.32), Vector3(.5, 0, 0)))
	for x in [-1.0, 1.0]:
		_leg(m, p, [x * x * .15, .06, .92, .27, .05, -.03], x, true, .098, .4, "talon", main, dark, Color(0.88, 0.85, 0.76), {"kind": SCALE, "mark": [1, dark, .8]})
	for l in m._legs:
		l["back"] = false
	if p.ready:
		return
	var o := {"kind": SCALE, "sides": 16, "steps": 3, "mark": [1, dark, .9], "paint": func(_q: Vector3, n: Vector3) -> Color: return main.darkened(.25 * smoothstep(.3, .9, n.y)).lerp(belly, smoothstep(.35, .8, -n.y))}
	p.tube([Vector3(0, 1.05, 1.72), Vector3(0, 1.02, 1.45), Vector3(0, .99, 1.1), Vector3(0, .98, .78), Vector3(0, .98, .5), Vector3(0, .97, .3), Vector3(0, .955, .08), Vector3(0, .935, -.14), Vector3(0, .97, -.32), Vector3(0, 1.08, -.43), Vector3(0, 1.22, -.49), Vector3(0, 1.36, -.53), Vector3(0, 1.45, -.56)],
		[[.006, .006], [.025, .028], [.05, .055], [.078, .085], [.115, .125], [.15, .175], [.17, .205], [.168, .205], [.135, .17], [.095, .125], [.074, .092], [.066, .078], [.055, .062]],
		[[m._tail3], [m._tail3], [m._tail2, m._tail3, .6], [m._tail, m._tail2, .5], [m._loin, m._tail, .7], [m._loin], [m._loin, m._body, .5], [m._body], [m._body, m._neck, .15], [m._body, m._neck, .6], [m._neck], [m._neck], [m._neck]], main, o)
	var xf := p.rest(m._head)
	_rings(p, [[.09, .04, .04, .0], [.03, .085, .08, .01], [-.07, .1, .088, .015], [-.16, .085, .076, .012], [-.27, .062, .056, .0], [-.38, .054, .044, -.004], [-.44, .044, .034, -.004], [-.465, .02, .016, -.006]], [m._head], main, {"xf": xf, "kind": SCALE, "sides": 16, "mark": [1, dark, .5], "paint": func(_q: Vector3, n: Vector3) -> Color:
		var ny: float = (xf.basis.inverse() * n).y
		return main.darkened(.2 * smoothstep(.3, .9, ny)).lerp(Color(0.32, 0.08, 0.08), smoothstep(-.7, -.85, ny))})
	_rings(p, [[.02, .07, .03, -.06], [-.12, .062, .028, -.072], [-.3, .048, .02, -.066], [-.41, .034, .014, -.056], [-.435, .012, .008, -.052]], [m._jaw], belly, {"xf": xf, "kind": SCALE, "sides": 12})
	p.ball(Vector3(0, -.046, -.24), Vector3(.03, .007, .13), [m._jaw], Color(0.78, 0.32, 0.4), {"xf": xf, "kind": WET})
	for x in [-1.0, 1.0]:
		p.ball(Vector3(x * .074, .042, -.13), Vector3(.02, .02, .022), [m._head], glow, {"xf": xf, "kind": WET, "glow": 1.0})
		p.ball(Vector3(x * .088, .042, -.142), Vector3(.008, .016, .01), [m._head], Color(0.04, 0.0, 0.06), {"xf": xf, "kind": WET, "sides": 6})
		p.lid(Vector3(x * .074, .042, -.13), .0245, [m._lids], dark, xf)
		p.spike([Vector3(x * .055, .075, -.17), Vector3(x * .085, .088, -.12), Vector3(x * .09, .11, -.04)], .014, .02, [m._head], dark, {"xf": xf, "kind": HORN})
		p.ball(Vector3(x * .024, .022, -.44), Vector3(.006, .006, .012), [m._head], Color(0.05, 0.03, 0.03), {"xf": xf, "sides": 5, "kind": MeshKit.PLAIN})
		for q in 7:
			var z := -.43 + q * .038
			p.spike([Vector3(x * (.034 + q * .003), -.03, z), Vector3(x * (.036 + q * .003), -.062 + (q % 2) * .01, z + .006)], .008, .006, [m._head], Color(0.95, 0.93, 0.84), {"xf": xf, "kind": HORN})
		var arm: Node3D = m._arms[0 if x < 0.0 else 1]
		var af := p.rest(arm)
		p.tube([Vector3(0, .05, 0), Vector3(0, 0, 0), Vector3(x * .02, -.12, .03), Vector3(x * .025, -.17, -.01), Vector3(x * .015, -.2, -.1), Vector3(x * .005, -.2, -.17)], [[.03, .04], [.042, .05], [.03, .034], [.026, .028], [.02, .02], [.022, .018]], [[m._body], [m._body, arm, .7], [arm]], main, {"xf": af, "kind": SCALE, "sides": 9, "steps": 2, "mark": [1, dark, .7]})
		for q in 3:
			var s := (q - 1) * .02
			p.spike([Vector3(x * .005 + s, -.2, -.17), Vector3(x * .005 + s * 1.6, -.205, -.215), Vector3(x * .005 + s * 1.7, -.24, -.24)], .01, .009, [arm], Color(0.88, 0.85, 0.76), {"xf": af, "kind": HORN})
		for q in 6:       # quills along the forearm
			var at := Vector3(x * .03, -.13 - q * .012, .03 - q * .026)
			p.spike([at, at + Vector3(x * .04, -.03, .07), at + Vector3(x * .05, -.09, .12)], .02, .006, [arm], dark.lerp(glow, .15), {"xf": af, "kind": FEATHER})
	# Spines, lit from inside.
	for i in 13:
		var z := lerpf(-.46, .95, i / 12.0)
		var on: Array = [m._neck] if z < -.42 else ([m._body] if z < .1 else ([m._loin] if z < .42 else ([m._tail] if z < .78 else [m._tail2])))
		var y := 1.165 if z < .1 else lerpf(1.165, 1.04, smoothstep(.1, .95, z))
		if z < -.3:
			y = lerpf(1.165, 1.28, smoothstep(-.3, -.46, z))
		var tall := .1 * sin(clampf(i + 1.5, 0, 14) / 14.0 * PI) + .02
		p.spike([Vector3(0, y - .02, z - .02), Vector3(0, y + tall * .6, z + .01), Vector3(0, y + tall, z + .05)], .034, .011, on, glow, {"kind": MeshKit.PLAIN, "glow": .9})
	for i in 7:
		var u := i / 6.0
		var s := (i % 3 - 1) * .02
		p.spike([Vector3(s, .07, .02 + u * .04), Vector3(s * 1.6, .12, .09 + u * .05), Vector3(s * 2.0, .125, .17 + u * .06)], .012, .014, [m._head], dark.lerp(glow, .25), {"xf": xf, "kind": FEATHER})
	for x in [-1.0, 1.0]:
		var foot: Node3D = m._legs[0 if x < 0.0 else 1]["foot"]
		var f := p.rest(foot).origin
		var nail := Color(0.88, 0.85, 0.76)
		for q in [-1.0, 0.0, 1.0]:
			var fwd := Vector3(q * .042, 0, -.13 if q == 0.0 else -.105)
			var at := Vector3(f.x, .035, f.z - .015)
			p.tube([at, at + fwd * .55 + Vector3(0, .0, 0), at + fwd + Vector3(0, -.012, 0)], [[.024, .026], [.02, .022], [.016, .018]], [[foot]], dark, {"kind": SCALE, "sides": 7})
			var e := at + fwd + Vector3(0, -.01, 0)
			if q * x < 0.0:       # the inside claw is held up off the ground
				p.spike([e, e + Vector3(0, .05, -.03), e + Vector3(0, .06, -.075), e + Vector3(0, .02, -.105)], .016, .011, [foot], nail, {"kind": HORN, "steps": 2})
			else:
				p.spike([e, e + Vector3(0, -.002, -.04), e + Vector3(0, -.02, -.06)], .012, .01, [foot], nail, {"kind": HORN})
