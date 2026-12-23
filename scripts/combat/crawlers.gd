class_name Crawlers
extends RefCounted
## Bodies for the many-legged bosses: the Weaver (a great spider), her pale cousins on the Moon, and Unit Zero, a
## walking war machine. Each is one skin over joints that BossModel turns (see Pelt).

const LEGS := {
	# where each leg joins, how long its two bones are, and where its foot likes to stand (for the right-hand side)
	"spider": {"high": 1.3, "coxa": .2, "bones": [1.35, 2.15], "hips": [[.44, .02, -.72], [.5, .02, -.4], [.5, .02, -.06], [.44, .02, .26]], "feet": [[1.35, -2.35], [2.25, -1.0], [2.3, .75], [1.5, 2.2]]},
	"machine": {"high": 1.85, "coxa": .28, "bones": [1.25, 1.75], "hips": [[.72, -.18, -.78], [.72, -.18, .78]], "feet": [[1.75, -1.75], [1.75, 1.75]]},
}


static func build(m: BossModel, t: String) -> Pelt:
	var p := Pelt.new(m, "crawler " + t)
	if t == "rogue_machine":
		_machine(m, p)
	elif t == "moon_crawler":
		_spider(m, p, Color(0.5, 0.53, 0.62), Color(0.74, 0.77, 0.85), Color(0.35, 0.8, 1.0), Color(0.35, 0.95, 1.0), true)
	else:
		_spider(m, p, Color(0.13, 0.1, 0.13), Color(0.3, 0.21, 0.2), Color(0.86, 0.16, 0.1), Color(1.0, 0.25, 0.12), false)
	return p


## The joints of every leg, already bent the way it stands.
static func _legs(m: BossModel, p: Pelt, how: Dictionary) -> void:
	for side in [-1.0, 1.0]:
		for i in how["hips"].size():
			var h: Array = how["hips"][i]
			var f: Array = how["feet"][i]
			var at := Vector3(side * float(h[0]), h[1], h[2])
			var home := Vector3(side * float(f[0]), 0.0, f[1])
			var pose := BossModel.reach(at + Vector3(0, how["high"], 0), home, how["coxa"], how["bones"][0], how["bones"][1])
			var hip := p.joint(m._body, at, Vector3(0, pose.x, 0))
			var thigh := p.joint(hip, Vector3(how["coxa"], 0, 0), Vector3(0, 0, pose.y))
			var shin := p.joint(thigh, Vector3(how["bones"][0], 0, 0), Vector3(0, 0, pose.z))
			var pad: Node3D = null
			if m.type == "rogue_machine":
				pad = p.joint(shin, Vector3(how["bones"][1], 0, 0), Vector3(0, 0, -pose.y - pose.z))
			m._legs.append({"pad": pad, "hip": hip, "thigh": thigh, "shin": shin, "at": at, "home": home, "foot": home, "from": home, "to": home, "step": 1.0,
				"coxa": how["coxa"], "a": how["bones"][0], "b": how["bones"][1], "side": side, "front": i == 0, "set": (i + (1 if side > 0.0 else 0)) % 2})


static func _spider(m: BossModel, p: Pelt, dark: Color, hair: Color, mark: Color, eyes: Color, pale: bool) -> void:
	var how: Dictionary = LEGS["spider"]
	var high: float = how["high"]
	m._high = high
	m._body = p.joint(m, Vector3(0, high, 0))
	m._tail = p.joint(m._body, Vector3(0, .08, .38), Vector3(.12, 0, 0))
	m._head = p.joint(m._body, Vector3(0, .02, -.82))
	for x in [-1.0, 1.0]:
		m._jaws.append(p.joint(m._head, Vector3(x * .13, -.06, -.26)))
	for x in [-1.0, 1.0]:
		m._palps.append(p.joint(m._head, Vector3(x * .26, -.06, -.14), Vector3(0, -x * .25, 0)))
	_legs(m, p, how)
	if p.ready:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var kind := MeshKit.FUR if not pale else Beasts.SCALE
	# The great round abdomen, with a warning down its back.
	var tf := p.rest(m._tail)
	var warn := func(q: Vector3, n: Vector3) -> Color:
		var l := tf.affine_inverse() * q
		var c := dark.lerp(hair, .35 * smoothstep(.2, .9, absf(n.x)))
		if n.y > .15:
			var u := (l.z - .35) / 1.75
			var wide := .08 + .3 * absf(sin(u * PI * 2.0)) * (1.0 - u * .5)
			c = c.lerp(mark, smoothstep(wide + .04, wide - .02, absf(l.x)) * smoothstep(.0, .08, u) * smoothstep(1.0, .9, u))
		return c
	p.tube([Vector3(0, .0, -.05), Vector3(0, .04, .12), Vector3(0, .2, .45), Vector3(0, .36, .95), Vector3(0, .38, 1.45), Vector3(0, .26, 1.9), Vector3(0, .08, 2.2), Vector3(0, .0, 2.32)],
		[[.13, .13], [.2, .19], [.66, .6], [.98, .88], [.95, .86], [.62, .58], [.22, .22], [.06, .06]], [[m._body], [m._body, m._tail, .5], [m._tail]], dark, {"xf": tf, "sides": 26, "steps": 4, "paint": warn, "kind": kind, "lump": .012})
	for x in [-1.0, 0.0, 1.0]:      # spinnerets
		p.spike([Vector3(x * .08, .02, 2.2), Vector3(x * .13, -.02, 2.36), Vector3(x * .12, -.05, 2.46)], .05, .05, [m._tail], dark.lightened(.1), {"xf": tf, "sides": 6})
	for i in 90 if not pale else 0:       # coarse hair standing off it
		var a := rng.randf_range(-2.2, 2.2)
		var z := rng.randf_range(.35, 2.0)
		var r := .9 * sin(clampf((z + .15) / 2.35, 0.0, 1.0) * PI) + .08
		var d := Vector3(sin(a), cos(a) * .9, 0)
		var at := Vector3(0, .3, z) + d * r
		p.spike([at - d * .06, at + d * .1 + Vector3(0, 0, .06), at + d * .15 + Vector3(0, -.02, .17)], .012, .012, [m._tail], hair.darkened(rng.randf() * .3), {"xf": tf, "sides": 3})
	var bf := p.rest(m._body)
	if pale:      # moon crystals growing out of its back
		for i in 9:
			var a := (i % 3 - 1) * .6
			var z := .5 + (i / 3) * .5
			var d := Vector3(sin(a), cos(a), .25).normalized()
			var at := Vector3(0, .36, z) + Vector3(sin(a) * .85, cos(a) * .78, 0)
			p.spike([at - d * .1, at + d * .22, at + d * rng.randf_range(.38, .6)], .09, .09, [m._tail], mark, {"xf": tf, "sides": 6, "kind": Beasts.WET, "glow": .5})
	# The front half: a shield ridged from the middle.
	p.tube([Vector3(0, .06, .42), Vector3(0, .07, .22), Vector3(0, .08, -.1), Vector3(0, .1, -.42), Vector3(0, .1, -.72), Vector3(0, .05, -.92)], [[.1, .1], [.34, .22], [.52, .3], [.52, .32], [.38, .3], [.24, .2]], [[m._body]], hair,
		{"xf": bf, "sides": 22, "steps": 3, "kind": kind, "paint": func(q: Vector3, n: Vector3) -> Color:
			var l := bf.affine_inverse() * q
			var ray := absf(sin(atan2(l.x, l.z + .15) * 5.0))
			return hair.lerp(dark, .55 * smoothstep(.75, .98, ray) + .5 * smoothstep(.2, -.6, n.y))})
	var hf := p.rest(m._head)
	p.tube([Vector3(0, .05, .14), Vector3(0, .07, -.04), Vector3(0, .07, -.2), Vector3(0, .02, -.32), Vector3(0, -.02, -.36)], [[.25, .2], [.31, .26], [.28, .24], [.16, .15], [.05, .05]], [[m._head]], hair.darkened(.2), {"xf": hf, "sides": 16, "kind": kind})
	for e in [[.085, .135, -.27, .062], [.2, .15, -.2, .046], [.075, .25, -.19, .04], [.2, .26, -.08, .034]]:
		for x in [-1.0, 1.0]:
			p.ball(Vector3(x * float(e[0]), e[1], e[2]), Vector3.ONE * float(e[3]), [m._head], eyes, {"xf": hf, "kind": Beasts.WET, "glow": 1.0})
			p.ball(Vector3(x * float(e[0]) * 1.05, float(e[1]) + .015, float(e[2]) - float(e[3]) * .75), Vector3.ONE * float(e[3]) * .3, [m._head], Color.WHITE, {"xf": hf, "kind": MeshKit.PLAIN, "sides": 5, "rings": 3, "glow": .5})
	for i in 2:
		var x := -1.0 if i == 0 else 1.0
		var jf := p.rest(m._jaws[i])
		p.tube([Vector3(0, .06, .06), Vector3(0, .0, -.04), Vector3(x * .01, -.14, -.12), Vector3(x * .0, -.27, -.13)], [[.08, .08], [.1, .11], [.1, .1], [.06, .06]], [[m._head, m._jaws[i], .4], [m._jaws[i]]], dark.lightened(.06), {"xf": jf, "sides": 10, "kind": kind})
		p.spike([Vector3(0, -.24, -.14), Vector3(-x * .02, -.38, -.16), Vector3(-x * .06, -.5, -.08), Vector3(-x * .08, -.56, .02)], .045, .045, [m._jaws[i]], Color(0.09, 0.05, 0.05), {"xf": jf, "sides": 8, "steps": 2, "kind": Beasts.WET})
		p.spike([Vector3(-x * .078, -.545, .0), Vector3(-x * .08, -.58, .04)], .012, .012, [m._jaws[i]], mark, {"xf": jf, "kind": Beasts.WET, "glow": .6})
		var pf := p.rest(m._palps[i])
		p.tube([Vector3(0, 0, .05), Vector3(x * .06, .12, -.16), Vector3(x * .07, .02, -.42), Vector3(x * .02, -.2, -.6), Vector3(x * .0, -.26, -.68)], [[.06, .06], [.065, .065], [.055, .055], [.06, .06], [.03, .03]], [[m._head, m._palps[i], .5], [m._palps[i]]], hair, {"xf": pf, "sides": 8, "steps": 2, "kind": kind})
	for l in m._legs:
		var h: Vector3 = p.rest(l["hip"]).origin
		var t: Vector3 = p.rest(l["thigh"]).origin
		var k: Vector3 = p.rest(l["shin"]).origin
		var f: Vector3 = p.rest(l["shin"]) * Vector3(l["b"], 0, 0)
		var flat := Vector3(f.x - h.x, 0, f.z - h.z).normalized()
		var across := flat.cross(Vector3.UP).normalized()
		var thigh: Node3D = l["thigh"]
		var shin: Node3D = l["shin"]
		var o := {"sides": 10, "steps": 2, "across": across, "kind": kind, "paint": func(q: Vector3, n: Vector3) -> Color:
			var far := (q - k).length()
			var band := smoothstep(.09, .05, absf(far - .22)) + smoothstep(.1, .06, absf(q.distance_to(f) - .7))
			return hair.lerp(dark, .5 + .4 * smoothstep(.4, -.4, n.y)).lerp(mark.darkened(.1), clampf(band, 0.0, 1.0) * .85)}
		p.tube([h, t, t.lerp(k, .2), t.lerp(k, .55), t.lerp(k, .9), k, k.lerp(f, .18), k.lerp(f, .5), k.lerp(f, .8), f], [[.13, .13], [.13, .13], [.145, .15], [.12, .125], [.088, .09], [.1, .1], [.095, .1], [.062, .066], [.036, .038], [.008, .008]],
			[[m._body, l["hip"], .5], [l["hip"], thigh, .6], [thigh], [thigh], [thigh, shin, .2], [thigh, shin, .5], [shin]], hair, o)
		for i in 26:      # bristles
			var u := rng.randf()
			var low := i % 2 == 0
			var at := t.lerp(k, u) if not low else k.lerp(f, u * .8)
			var way := (k - t).normalized() if not low else (f - k).normalized()
			var a := rng.randf() * TAU
			var up := across.cross(way).normalized()
			var d := across * cos(a) + up * sin(a)
			var r := (.12 if not low else lerpf(.09, .035, u))
			p.spike([at + d * r * .7, at + d * (r + .07) + way * .05, at + d * (r + .09) + way * .13], .009, .009, [thigh if not low else shin], hair.darkened(rng.randf() * .4), {"sides": 3})


static func _machine(m: BossModel, p: Pelt) -> void:
	var how: Dictionary = LEGS["machine"]
	m._high = how["high"]
	var olive := Color(0.4, 0.43, 0.3)
	var worn := olive.lightened(.12)
	var steel := Color(0.4, 0.42, 0.45)
	var black := Color(0.13, 0.13, 0.15)
	var hazard := Color(0.9, 0.62, 0.1)
	var red := Color(1.0, 0.2, 0.1)
	var hot := Color(1.0, 0.45, 0.12)
	m._body = p.joint(m, Vector3(0, m._high, 0))
	m._head = p.joint(m._body, Vector3(0, .5, -.12))
	for x in [-1.0, 1.0]:
		m._guns.append(p.joint(m._head, Vector3(x * .72, .12, -.25)))
	for x in [-1.0, 1.0]:
		m._barrels.append(p.joint(m._guns[0 if x < 0.0 else 1], Vector3(0, 0, -.42)))
	m._dish = p.joint(m._head, Vector3(.3, .5, .42))
	_legs(m, p, how)
	if p.ready:
		return
	var K := MeshKit.METAL
	# Hull: a wedge of armour over a dark frame, vents that glow behind, and a belt of cables.
	var h := Node3D.new()
	Parts.loft(h, [[1.25, .5, .3, .02], [1.15, .72, .42, .02], [.5, .86, .46, .0], [-.5, .86, .44, .0], [-1.1, .66, .3, -.04], [-1.42, .34, .14, -.1]], olive, true, 20, K, 5.0)
	Parts.loft(h, [[1.0, .6, .16, -.44], [.4, .74, .2, -.46], [-.5, .74, .2, -.46], [-1.0, .5, .14, -.4]], black, true, 14, K, 4.0)
	Parts.box(h, Vector3(1.36, .08, 1.5), Vector3(0, .47, .1), worn, false, K)
	for x in [-1.0, 1.0]:
		for z in [-.62, 0.0, .62]:      # side plates, standing off the hull
			var plate := Parts.box(h, Vector3(.07, .5, .56), Vector3(x * .92, -.02, z), worn if z != 0.0 else olive.darkened(.12), false, K)
			plate.rotation.z = x * .12
			for y in [-.18, .18]:
				Parts.tube(h, .028, .03, Vector3(x * (.965 - y * .1), y, z + .2), steel, "x", -1.0, K)
		Parts.box(h, Vector3(.02, .1, 1.7), Vector3(x * .985, .2, 0), hazard, false, K).rotation.z = x * .12
		for k in 7:
			var s := Parts.box(h, Vector3(.024, .1, .08), Vector3(x * .988, .2, -.72 + k * .24), black, false, K)
			s.rotation = Vector3(.6, 0, x * .12)
		# Exhausts, hot at the lip.
		Parts.tube(h, .1, .8, Vector3(x * .5, .75, 1.02), steel, "y", .085, K)
		Parts.tube(h, .12, .1, Vector3(x * .5, 1.14, 1.02), black, "y", -1.0, K)
		Parts.tube(h, .075, .02, Vector3(x * .5, 1.195, 1.02), hot, "y", -1.0, MeshKit.PLAIN, true)
		for k in 3:
			Parts.sweep(h, Parts.curve([Vector3(x * .3, -.3 - k * .05, -.9), Vector3(x * (.55 + k * .05), -.55 - k * .06, -.4), Vector3(x * (.5 + k * .06), -.6 - k * .05, .4), Vector3(x * .3, -.32, .95)], 4), Vector3.UP, Vector2(.032, .032), [black, Color(.5, .12, .08), black][k], 6)
	for k in 5:
		Parts.box(h, Vector3(.86, .045, .03), Vector3(0, -.16 + k * .09, 1.265), black, false, K)
	Parts.box(h, Vector3(.8, .42, .02), Vector3(0, .02, 1.245), hot, true)
	Parts.box(h, Vector3(.5, .05, .03), Vector3(0, .02, -1.38), red, true)
	for x in [-1.0, 1.0]:
		Parts.box(h, Vector3(.16, .12, .06), Vector3(x * .42, .02, -1.2), Color(1.0, .95, .8), true)
	p.solid(h, m._body)
	# Turret: a hooded eye, shoulder guns, missile racks and a turning dish.
	var t := Node3D.new()
	Parts.tube(t, .5, .16, Vector3(0, -.02, 0), black, "y", .46, K)
	Parts.loft(t, [[.62, .34, .2, .22], [.5, .5, .3, .24], [-.2, .54, .32, .24], [-.52, .42, .24, .2], [-.74, .22, .12, .14]], olive, true, 18, K, 4.5)
	Parts.box(t, Vector3(.62, .1, .5), Vector3(0, .56, .08), worn, false, K)
	Parts.tube(t, .19, .16, Vector3(0, .2, -.7), black, "z", -1.0, K)
	Parts.tube(t, .15, .05, Vector3(0, .2, -.785), steel, "z", -1.0, K)
	Parts.tube(t, .115, .05, Vector3(0, .2, -.8), red, "z", -1.0, MeshKit.PLAIN, true)
	Parts.tube(t, .045, .06, Vector3(0, .2, -.81), Color(1.0, .8, .6), "z", -1.0, MeshKit.PLAIN, true)
	var hood := Parts.box(t, Vector3(.5, .05, .26), Vector3(0, .41, -.74), olive.darkened(.1), false, K)
	hood.rotation.x = -.25
	for x in [-1.0, 1.0]:
		Parts.box(t, Vector3(.05, .05, .02), Vector3(x * .2, .3, -.68), red, true)
		Parts.box(t, Vector3(.2, .2, .3), Vector3(x * .56, .12, -.2), steel, false, K)
		var rack := Vector3(x * .42, .72, .3)
		Parts.box(t, Vector3(.4, .3, .5), rack, olive.darkened(.08), false, K)
		for q in 6:
			var at := rack + Vector3((q % 3 - 1) * .12, (q / 3) * .13 - .065, -.255)
			Parts.tube(t, .05, .03, at, black, "z", -1.0, K)
			Parts.tube(t, .032, .05, at, hazard, "z", .012, K)
	Parts.beam(t, Vector3(-.3, .55, .5), Vector3(-.34, 1.35, .62), .022, black, false, K)
	Parts.box(t, Vector3(.05, .05, .05), Vector3(-.34, 1.37, .62), red, true)
	p.solid(t, m._head)
	for i in 2:
		var g := Node3D.new()
		Parts.box(g, Vector3(.3, .3, .62), Vector3(0, 0, .02), olive, false, K)
		Parts.box(g, Vector3(.34, .08, .4), Vector3(0, .17, 0), worn, false, K)
		Parts.tube(g, .15, .14, Vector3(0, 0, -.34), steel, "z", -1.0, K)
		Parts.sweep(g, Parts.curve([Vector3(0, -.12, .2), Vector3(0, -.34, .25), Vector3((.36 if i == 0 else -.36), -.24, .3)], 4), Vector3.FORWARD, Vector2(.05, .03), hazard.darkened(.25), 4, 3.0, K)
		p.solid(g, m._guns[i])
		var b := Node3D.new()
		for q in 6:
			var a := q * TAU / 6.0
			Parts.tube(b, .034, .95, Vector3(cos(a) * .085, sin(a) * .085, -.45), black, "z", -1.0, K)
		for z in [-.18, -.62, -.9]:
			Parts.tube(b, .135, .05, Vector3(0, 0, z), steel, "z", -1.0, K)
		p.solid(b, m._barrels[i])
	var d := Node3D.new()
	Parts.tube(d, .03, .2, Vector3(0, .1, 0), steel, "y", -1.0, K)
	Parts.loft(d, [[-.02, .05, .05, .24], [.03, .16, .14, .25], [.07, .22, .2, .26], [.075, .2, .18, .26]], worn, true, 14, K)
	Parts.beam(d, Vector3(0, .25, .0), Vector3(0, .25, .2), .02, black)
	p.solid(d, m._dish)
	# Legs: a shoulder ball, a boxed thigh with a piston over it, and a blade of a shin on a wide foot.
	for l in m._legs:
		var a: float = l["a"]
		var b: float = l["b"]
		var hip := Node3D.new()
		Parts.tube(hip, .26, .34, Vector3(0, 0, 0), steel, "y", -1.0, K)
		Parts.tube(hip, .29, .08, Vector3(0, .15, 0), hazard, "y", -1.0, K)
		Parts.box(hip, Vector3(.4, .26, .3), Vector3(.2, 0, 0), black, false, K)
		p.solid(hip, l["hip"])
		var th := Node3D.new()
		Parts.tube(th, .19, .46, Vector3.ZERO, steel, "z", -1.0, K)
		Parts.box(th, Vector3(a - .16, .26, .24), Vector3(a * .5, 0, 0), black, false, K)
		Parts.box(th, Vector3(a - .34, .12, .36), Vector3(a * .5, .15, 0), olive, false, K)
		Parts.box(th, Vector3(.3, .13, .37), Vector3(a * .42, .155, 0), hazard, false, K)
		for z in [-.17, .17]:
			Parts.beam(th, Vector3(.16, -.1, z), Vector3(a * .62, -.13, z), .085, steel.darkened(.2), false, K)
			Parts.beam(th, Vector3(a * .5, -.125, z), Vector3(a - .04, -.08, z), .045, Color(.8, .82, .85), false, K)
		p.solid(th, l["thigh"])
		var sh := Node3D.new()
		Parts.tube(sh, .2, .42, Vector3.ZERO, steel, "z", -1.0, K)
		Parts.tube(sh, .11, .47, Vector3.ZERO, hazard, "z", -1.0, K)
		Parts.box(sh, Vector3(b * .72, .2, .2), Vector3(b * .4, 0, 0), black, false, K)
		var shield := Parts.box(sh, Vector3(b * .62, .09, .34), Vector3(b * .4, .15, 0), olive, false, K)
		shield.rotation.z = -.04
		Parts.beam(sh, Vector3(.1, -.14, 0), Vector3(b * .78, -.06, 0), .05, Color(.8, .82, .85), false, K)
		Parts.box(sh, Vector3(.34, .15, .18), Vector3(b * .86, 0, 0), steel, false, K)
		p.solid(sh, l["shin"])
		# The foot keeps flat to the ground, so it has a joint of its own.
		var toe := Node3D.new()
		Parts.tube(toe, .11, .26, Vector3(0, .1, 0), steel, "z", -1.0, K)
		Parts.tube(toe, .34, .09, Vector3(0, .045, 0), olive.darkened(.15), "y", .24, K)
		for q in 3:
			var an := q * TAU / 3.0
			Parts.box(toe, Vector3(.16, .08, .3), Vector3(sin(an) * .32, .04, cos(an) * .32), steel, false, K).rotation.y = an
		p.solid(toe, l["pad"])
