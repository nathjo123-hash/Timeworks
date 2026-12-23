class_name Gestures
extends RefCounted
## Small things people do with their hands: when greeting, when working at something, and when left standing.
## Each changes the pose p (see Humanoid.animate): angles for arm, elbow, arm_z [left, right], and "hands",
## places for the hands to reach in the chest's own space, as [where, which way the elbow points, how firmly].

## How long each lasts.
const TIMES := {"wave": 1.7, "cheer": 1.9, "eat": 1.8, "pick": 0.6, "scratch": 2.0, "stretch": 2.8, "hips": 3.6, "talk": 2.6, "nod": 1.0, "place": 0.7,
	"cross": 5.0, "watch": 3.4, "straps": 2.4, "lookout": 3.6, "kick": 1.7, "yawn": 2.8, "shoulders": 3.0, "dust": 1.7, "inspect": 3.4, "twirl": 1.3, "shiver": 2.8, "pant": 3.4,
	"wipe": 1.9, "draw": 0.42, "craft": 1.5, "use": 0.65, "warm": 3.2, "sit": 1000.0,
	"laugh": 2.2, "shrug": 1.3, "point": 1.9, "think": 2.8, "salute": 1.6, "listen": 2.4, "hammer": 1.5, "stoke": 2.4}
## Things done to pass the time: these stop as soon as you move.
const IDLE := ["scratch", "stretch", "hips", "cross", "watch", "straps", "lookout", "kick", "yawn", "shoulders", "dust", "inspect", "twirl", "shiver", "pant", "wipe", "warm", "sit"]


## What to do next while standing about. traveller has the gear; held is the kind of thing in the hand,
## last the few things just done.
static func pick(traveller: bool, held: String, mood: String, last: Array) -> String:
	var from := ["scratch", "stretch", "hips", "lookout", "kick", "shoulders", "yawn"]
	if held == "":
		from += ["cross", "dust"]
	if traveller:
		from += ["straps", "watch", "watch"] if held == "" else ["inspect", "inspect"]
		if held in ["sword", "blade", "axe", "club", "stone_club", "stick"]:
			from += ["twirl", "twirl"]
	match mood:
		"cold":
			from = ["shiver", "warm"] if held == "" else ["shiver", "shoulders"]
		"hurt":
			from = ["pant", "wipe"]
		"hot":
			from += ["wipe", "wipe"]
		"night":
			from += ["yawn", "yawn"]
	var fresh := from.filter(func(g: String) -> bool: return not g in last)
	if not fresh.is_empty():   # nothing they have only just done
		from = fresh
	return from[randi() % from.size()]


static func apply(what: String, q: float, t: float, g: float, p: Dictionary) -> void:
	var arm: Array = p["arm"]
	var elbow: Array = p["elbow"]
	var arm_z: Array = p["arm_z"]
	match what:
		"wave":
			arm[1] = lerpf(arm[1], 2.55, g)
			elbow[1] = lerpf(elbow[1], 0.55 + sin(t * 13.0) * 0.1, g)
			arm_z[1] = lerpf(arm_z[1], 0.45 + sin(t * 13.0) * 0.32, g)
			p["tip"] += 0.03 * g
			p["look"] *= 1.0 - g
			p["sway"] -= 0.02 * g
			p["smile"] = g
		"cheer":   # both fists up, bouncing
			var hop := absf(sin(t * 7.5)) * g
			for i in 2:
				arm[i] = lerpf(arm[i], 2.75 + hop * 0.25, g)
				elbow[i] = lerpf(elbow[i], 0.55 - hop * 0.4, g)
				arm_z[i] = lerpf(arm_z[i], -0.35 if i == 0 else 0.35, g)
			p["nod"] = 0.2 * g
			p["drop"] += (0.1 * (1.0 - hop) - 0.13 * hop) * g
			p["lift"] = [maxf(0.0, hop * 0.13 * g), maxf(0.0, hop * 0.13 * g)]
			p["toe"] = [-0.5 * hop, -0.5 * hop]
			p["mouth"] = 0.8 * g
			p["fist"] = true
			p["smile"] = g
		"eat":     # up to the mouth, a bite, and chewing
			var bite := smoothstep(0.1, 0.25, q) * (1.0 - smoothstep(0.32, 0.42, q)) + smoothstep(0.45, 0.55, q) * (1.0 - smoothstep(0.62, 0.72, q))
			p["hands"][0] = [Vector3(-0.03, lerpf(0.42, 0.575, bite), lerpf(-0.27, -0.185, bite)), Vector3(-1, -0.8, 0), g]
			p["nod"] = -0.1 * bite * g
			p["mouth"] = maxf(bite * 0.7, 0.16 * (0.5 + 0.5 * sin(t * 15.0))) * g
			p["fist"] = true
			p["look"] *= 1.0 - g
		"pick", "place":   # down on bent knees and up again
			g = sin(q * PI)
			p["drop"] += 0.34 * g
			p["tip"] -= 0.75 * g
			p["fore"][0] += 0.16 * g
			p["fore"][1] -= 0.18 * g
			p["toe"][1] = -0.5 * g
			arm[0] = lerpf(arm[0], 1.0, g)
			arm[1] = lerpf(arm[1], 1.0, g if what == "place" else g * 0.35)
			elbow[0] = lerpf(elbow[0], 0.15, g)
			elbow[1] = lerpf(elbow[1], 0.2, g)
			p["nod"] = -0.15 * g
		"scratch":
			p["hands"][0] = [Vector3(-0.1, 0.8 + sin(t * 17.0) * 0.014, 0.03), Vector3(-1, 0.4, -0.3), g]
			p["nod"] = -0.1 * g
			p["roll"] = 0.13 * g
			p["look"] = lerpf(p["look"], -0.25, g)
			p["brow"] = 0.6 * g
		"stretch":   # right up on the toes, then a lean each way
			var up := smoothstep(0.08, 0.35, q) * (1.0 - smoothstep(0.78, 0.98, q))
			for i in 2:
				arm[i] = lerpf(arm[i], 3.0, up)
				elbow[i] = lerpf(elbow[i], 0.25, up)
				arm_z[i] = lerpf(arm_z[i], -0.22 if i == 0 else 0.22, up)
			p["tip"] += 0.16 * up
			p["nod"] = 0.25 * up
			p["bend"] = sin(smoothstep(0.3, 0.8, q) * TAU) * 0.16 * up
			p["drop"] -= 0.035 * up
			p["toe"] = [-0.35 * up, -0.35 * up]
			p["shut"] = smoothstep(0.3, 0.6, up)
			p["mouth"] = 0.25 * up
		"hips":
			for i in 2:
				var x := -1.0 if i == 0 else 1.0
				p["hands"][i] = [Vector3(x * 0.205, 0.0, -0.03), Vector3(x, -0.1, 0.55), g]
			p["look"] = lerpf(p["look"], sin(t * 1.6) * 0.6, g)
			p["tip"] += 0.05 * g
			p["fist"] = true
		"talk":
			arm[0] = lerpf(arm[0], 0.75 + sin(t * 4.1) * 0.25, g)
			arm[1] = lerpf(arm[1], 0.55 + sin(t * 3.3 + 1.0) * 0.3, g)
			elbow[0] = lerpf(elbow[0], 1.15 + sin(t * 5.2) * 0.3, g)
			elbow[1] = lerpf(elbow[1], 1.1 + cos(t * 4.4) * 0.3, g)
			arm_z[0] = lerpf(arm_z[0], -0.25, g)
			arm_z[1] = lerpf(arm_z[1], 0.25, g)
			p["nod"] = sin(t * 6.0) * 0.07 * g
			p["look"] *= 1.0 - g
			p["mouth"] = maxf(0.0, sin(t * 11.0)) * 0.5 * g
		"laugh":   # head back, shoulders going, a hand to the belly
			var ha := absf(sin(t * 10.0))
			p["nod"] = (0.24 + ha * 0.07) * g
			p["tip"] += (0.07 - ha * 0.05) * g
			p["drop"] += ha * 0.014 * g
			p["hands"][0] = [Vector3(-0.03, 0.1 + ha * 0.01, -0.165), Vector3(-1, -0.4, 0.3), g]
			p["mouth"] = (0.55 + 0.35 * ha) * g
			p["shut"] = 0.75 * g
			p["smile"] = g
			p["look"] *= 1.0 - g
		"shrug":
			for i in 2:
				var x := -1.0 if i == 0 else 1.0
				if i == 0 or p["free_right"]:
					p["hands"][i] = [Vector3(x * 0.31, 0.2, -0.24), Vector3(x, -1.0, 0.3), g]
			p["roll"] = 0.14 * g
			p["drop"] -= 0.012 * g
			p["brow"] = -0.9 * g
			p["look"] *= 1.0 - g
		"point":   # over there!
			var i := 1 if p["free_right"] else 0
			var x := 1.0 if i == 1 else -1.0
			p["hands"][i] = [Vector3(x * 0.42, 0.5, -0.4), Vector3(x, -0.6, 0.1), g]
			p["look"] = lerpf(p["look"], -x * 0.65, g)
			p["twist"] = lerpf(p["twist"], -x * 0.2, g)
			p["mouth"] = 0.35 * g * maxf(0.0, sin(t * 9.0))
		"think":   # chin in hand
			var i := 1 if p["free_right"] else 0
			var x := 1.0 if i == 1 else -1.0
			p["hands"][i] = [Vector3(x * 0.025, 0.545, -0.2), Vector3(x * 0.6, -1.0, 0), g]
			if p["free_right"]:
				p["hands"][0] = [Vector3(0.11, 0.24, -0.19), Vector3(-1, -0.6, 0.1), g]
			p["nod"] = 0.05 * g
			p["roll"] = -x * 0.1 * g
			p["look"] = lerpf(p["look"], sin(t * 1.2) * 0.35, g)
			p["brow"] = -0.5 * g
		"salute":
			var i := 1 if p["free_right"] else 0
			var x := 1.0 if i == 1 else -1.0
			p["hands"][i] = [Vector3(x * 0.115, 0.735, -0.115), Vector3(x, 0.05, -0.1), g]
			p["tip"] += 0.05 * g
			p["look"] *= 1.0 - g
			p["wide"] = lerpf(p["wide"], 0.0, g)
		"listen":  # head on one side, a slow nod
			p["roll"] = 0.12 * g
			p["nod"] = -0.13 * maxf(0.0, sin(t * 4.0)) * g
			p["look"] *= 1.0 - g
			p["brow"] = -0.4 * g
		"hammer":  # knocking something into place
			var beat := fposmod(t * 2.6, 1.0)
			var up := smoothstep(0.1, 0.7, beat) * (1.0 - smoothstep(0.8, 0.95, beat))
			p["hands"][0] = [Vector3(-0.1, 0.24, -0.4), Vector3(-1, -0.7, 0), g]
			p["hands"][1] = [Vector3(0.12, 0.3 + up * 0.38, -0.36 + up * 0.18), Vector3(1, -0.4, 0.2), g]
			p["point"] = [0.1 + up * 1.5, g]
			p["tip"] -= 0.15 * g
			p["nod"] = -0.15 * g
			p["fist"] = true
			p["both"] = 0.0
			p["look"] *= 1.0 - g
		"stoke":   # crouched at the fire, holding the hands out to it
			var rub := sin(t * 6.0) * 0.02
			p["drop"] += 0.3 * g
			p["tip"] -= 0.3 * g
			p["fore"][0] += 0.14 * g
			p["fore"][1] -= 0.18 * g
			p["toe"][1] = -0.6 * g
			for i in 2:
				p["hands"][i] = [Vector3((-0.09 if i == 0 else 0.09) + rub, 0.24, -0.42), Vector3(-1.0 if i == 0 else 1.0, -0.8, 0), g]
			p["look"] *= 1.0 - g
		"nod":
			p["nod"] = -absf(sin(t * 9.0)) * 0.25 * g
		"cross":   # arms folded, a foot tapping
			p["hands"][0] = [Vector3(0.115, 0.265, -0.185), Vector3(-1, -0.75, 0.1), g]
			p["hands"][1] = [Vector3(-0.115, 0.305, -0.215), Vector3(1, -0.75, 0.1), g]
			p["look"] = lerpf(p["look"], sin(t * 1.1) * 0.45, g)
			p["toe"][1] = maxf(0.0, sin(t * 8.0)) * 0.3 * g * float(q > 0.3)
			p["tip"] += 0.05 * g
			p["fist"] = true
		"watch":   # the wrist computer: arm across, a few taps, a nod
			var tap := maxf(0.0, sin(t * 9.0)) * float(q > 0.25 and q < 0.75)
			p["hands"][0] = [Vector3(0.05, 0.31, -0.29), Vector3(-1, -0.35, 0.0), g]
			p["hands"][1] = [Vector3(0.045, 0.375 - tap * 0.025, -0.345 + tap * 0.012), Vector3(1, -0.5, 0.0), g * smoothstep(0.12, 0.3, q)]
			p["nod"] = -0.34 * g - 0.12 * sin(smoothstep(0.76, 0.9, q) * TAU)
			p["look"] = lerpf(p["look"], 0.1, g)
			p["brow"] = 0.35 * g
		"straps":  # both thumbs in the straps and a hitch of the pack
			var hitch := sin(smoothstep(0.35, 0.6, q) * PI)
			for i in 2:
				var x := -1.0 if i == 0 else 1.0
				p["hands"][i] = [Vector3(x * 0.115, 0.31 + hitch * 0.03, -0.17), Vector3(x, -1.0, 0.0), g]
			p["drop"] += (0.05 * sin(smoothstep(0.2, 0.4, q) * PI) - 0.03 * hitch) * g
			p["toe"] = [-0.3 * hitch, -0.3 * hitch]
			p["hitch"] = hitch * g
			p["fist"] = true
		"lookout": # a hand to shade the eyes
			p["hands"][1 if p["free_right"] else 0] = [Vector3(0.09 if p["free_right"] else -0.09, 0.765, -0.17), Vector3(1.0 if p["free_right"] else -1.0, 0.1, -0.2), g]
			p["look"] = lerpf(p["look"], sin(q * TAU) * 0.75, g)
			p["twist"] = lerpf(p["twist"], sin(q * TAU) * 0.2, g)
			p["tip"] -= 0.1 * g
			p["fore"][0] += 0.08 * g
			p["brow"] = -0.7 * g
		"kick":    # scuffing at a stone
			var k := smoothstep(0.35, 0.5, q) * (1.0 - smoothstep(0.6, 0.85, q))
			var back := smoothstep(0.1, 0.3, q) * (1.0 - smoothstep(0.35, 0.45, q))
			p["fore"][1] = lerpf(p["fore"][1], -0.22, back) + 0.42 * k
			p["lift"][1] = 0.09 * back + 0.13 * k
			p["toe"][1] = -0.35 * back + 0.25 * k
			p["sway"] -= 0.055 * g
			p["nod"] = -0.35 * g
			p["look"] *= 1.0 - g
			arm[0] += 0.3 * k
			arm_z[0] -= 0.25 * k
			arm_z[1] += 0.2 * k
		"yawn":
			var wide := smoothstep(0.18, 0.4, q) * (1.0 - smoothstep(0.68, 0.85, q))
			var i := 1 if p["free_right"] else 0
			p["hands"][i] = [Vector3(0.03 if i == 1 else -0.03, 0.6, -0.225), Vector3(1.0 if i == 1 else -1.0, -0.5, 0), g]
			if p["free_right"]:
				arm[0] = lerpf(arm[0], 2.5, wide)
				arm_z[0] = lerpf(arm_z[0], -0.75, wide)
				elbow[0] = lerpf(elbow[0], 0.9, wide)
			p["nod"] = 0.22 * wide
			p["tip"] += 0.09 * wide
			p["mouth"] = wide
			p["shut"] = wide
			p["brow"] = wide
		"shoulders":   # rolls the neck, and works the shoulders loose
			var a := t * 3.4
			p["nod"] = cos(a) * 0.22 * g
			p["roll"] = sin(a) * 0.24 * g
			p["look"] *= 1.0 - g
			for i in 2:
				arm[i] += sin(a * 1.4 + i * 0.6) * 0.22 * g
				arm_z[i] += (-1.0 if i == 0 else 1.0) * (0.14 + 0.12 * cos(a * 1.4)) * g
				elbow[i] = lerpf(elbow[i], 0.75, g)
			p["shut"] = float(q > 0.2 and q < 0.6)
		"dust":    # brushes the palms together
			var rub := sin(t * 19.0) * 0.045
			p["hands"][0] = [Vector3(-0.022, 0.22 + rub, -0.3), Vector3(-1, -0.7, 0), g]
			p["hands"][1] = [Vector3(0.022, 0.22 - rub, -0.3), Vector3(1, -0.7, 0), g]
			p["nod"] = -0.22 * g
			p["look"] *= 1.0 - g
		"inspect": # holds up what you carry and turns it to the light
			p["hands"][1] = [Vector3(0.13, 0.34, -0.33), Vector3(1, -0.8, 0), g]
			p["point"] = [1.15 + sin(t * 2.0) * 0.12, g]
			p["spin"] = sin(q * TAU) * 1.1 * g
			p["both"] = 0.0
			p["nod"] = -0.12 * g
			p["look"] = lerpf(p["look"], -0.2, g)
			p["brow"] = 0.4 * g
		"twirl":   # round once or twice in the fingers
			p["hands"][1] = [Vector3(0.25, 0.2, -0.3), Vector3(1, -0.5, 0.2), g]
			p["wheel"] = -TAU * 2.0 * smoothstep(0.15, 0.85, q)
			p["both"] = 0.0
			p["smile"] = g
		"shiver":  # hugging yourself
			var j := sin(t * 47.0) * 0.007 * g
			p["hands"][0] = [Vector3(0.15 + j, 0.33, -0.17), Vector3(-1, -0.9, 0), g]
			p["hands"][1] = [Vector3(-0.15 + j, 0.29, -0.2), Vector3(1, -0.9, 0), g if p["free_right"] else 0.0]
			p["sway"] += j
			p["tip"] -= 0.14 * g
			p["drop"] += 0.035 * g
			p["nod"] = -0.1 * g
			p["bend"] = j * 2.0
			p["brow"] = 0.8 * g
			p["shut"] = 0.35 * g
		"warm":    # rubs the hands and blows on them
			var blow := smoothstep(0.55, 0.68, q)
			var rub := sin(t * 21.0) * 0.03 * (1.0 - blow)
			var y := lerpf(0.27, 0.55, blow)
			p["hands"][0] = [Vector3(-0.02, y + rub, lerpf(-0.28, -0.235, blow)), Vector3(-1, -0.8, 0), g]
			p["hands"][1] = [Vector3(0.02, y - rub, lerpf(-0.28, -0.235, blow)), Vector3(1, -0.8, 0), g]
			p["nod"] = -0.18 * g
			p["mouth"] = 0.35 * blow * g
			p["drop"] += 0.02 * g
			p["look"] *= 1.0 - g
		"pant":    # bent over, hands on the knees
			var puff := sin(t * 5.6)
			p["tip"] -= (0.62 - puff * 0.045) * g
			p["pitch"] -= 0.12 * g
			p["drop"] += 0.13 * g
			p["wide"] += 0.06 * g
			p["knees"] = g
			p["nod"] = (0.25 + puff * 0.05) * g
			p["mouth"] = (0.35 + 0.25 * puff) * g
			p["brow"] = 0.8 * g
		"wipe":    # the back of a hand across the brow
			var i := 1 if p["free_right"] else 0
			var x := 1.0 if i == 1 else -1.0
			p["hands"][i] = [Vector3(x * lerpf(-0.09, 0.13, smoothstep(0.25, 0.7, q)), 0.745, -0.175), Vector3(x, 0.15, -0.2), g]
			p["nod"] = 0.1 * g
			p["look"] *= 1.0 - g
			p["shut"] = float(q > 0.25 and q < 0.65)
			p["mouth"] = 0.2 * g
		"draw":    # over the shoulder for it, and out in front
			var out := smoothstep(0.35, 0.95, q)
			p["hands"][1] = [Vector3(0.17, 0.52, 0.1).lerp(Vector3(0.26, 0.2, -0.3), out), Vector3(1, 0.5, 0.3), 1.0 - smoothstep(0.85, 1.0, q)]
			p["point"] = [lerpf(2.7, 0.3, out), 1.0]
			p["both"] = 0.0
			p["twist"] = -0.25 * (1.0 - out)
			p["quick"] = true
		"craft":   # tapping something together in front of you
			var beat := absf(sin(t * 8.5))
			p["hands"][0] = [Vector3(-0.055, 0.19, -0.31), Vector3(-1, -0.7, 0), g]
			p["hands"][1] = [Vector3(0.05, 0.24 + beat * 0.13, -0.3 + beat * 0.03), Vector3(1, -0.6, 0.1), g]
			p["tip"] -= 0.14 * g
			p["nod"] = -0.28 * g
			p["look"] *= 1.0 - g
			p["fist"] = true
			p["both"] = 0.0
			p["brow"] = 0.3 * g
		"use":     # reaches out and presses
			var i := 1 if p["free_right"] else 0
			g = sin(q * PI)
			p["hands"][i] = [Vector3(0.1 if i == 1 else -0.1, 0.36, -0.47), Vector3(1.0 if i == 1 else -1.0, -0.8, 0), g]
			p["tip"] -= 0.12 * g
			p["fore"][0] += 0.08 * g
			p["look"] *= 1.0 - g
		"sit":     # down on the ground, legs crossed, until you move
			var s := smoothstep(0.0, 0.9, t)
			p["sat"] = s
			p["hands"][0] = [Vector3(-0.21, 0.02, -0.27), Vector3(-1, 0.1, 0.4), s]
			p["hands"][1] = [Vector3(0.21, 0.02, -0.27), Vector3(1, 0.1, 0.4), s]
			p["tip"] += (-0.1 + sin(t * 1.5) * 0.015) * s
			p["look"] = lerpf(p["look"], sin(t * 0.4) * 0.5, s)
			p["nod"] = (0.06 + sin(t * 0.27) * 0.12) * s
