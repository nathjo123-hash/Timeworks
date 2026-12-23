class_name Crops
extends RefCounted
## What can grow in a farm plot. seed is the thing you plant; time is how long it takes compared with wheat.

const ALL := {
	"wheat": {"name": "Wheat", "seed": "wheat_seeds", "level": 1, "gives": [2, 4], "seeds": [1, 2], "time": 1.0, "xp": 40},
	"carrot": {"name": "Carrots", "seed": "carrot_seeds", "level": 1, "gives": [2, 4], "seeds": [1, 2], "time": 0.8, "xp": 45},
	"potato": {"name": "Potatoes", "seed": "potato", "level": 3, "gives": [3, 5], "seeds": [0, 0], "time": 1.1, "xp": 55},
	"pumpkin": {"name": "Pumpkins", "seed": "pumpkin_seeds", "level": 6, "gives": [1, 2], "seeds": [1, 2], "time": 1.6, "xp": 90},
	"corn": {"name": "Corn", "seed": "corn_seeds", "level": 9, "gives": [2, 5], "seeds": [1, 2], "time": 1.3, "xp": 80},
}


## The crops you have seeds for and know how to grow.
static func plantable(inv: Inventory, level: int) -> Array:
	return ALL.keys().filter(func(c: String) -> bool: return level >= int(ALL[c]["level"]) and inv.count(ALL[c]["seed"]) > 0)


static func grow_time(crop: String) -> float:
	return float(ALL.get(crop, {}).get("time", 1.0))


## Nine plants of a crop, p of the way grown.
static func build(root: Node3D, crop: String, p: float) -> void:
	var green := Color(0.3, 0.55, 0.2)
	var ripe := smoothstep(0.75, 1.0, p)
	for i in 3:
		for j in 3:
			var n := Node3D.new()
			n.position = Vector3(-0.6 + i * 0.6, 0.12, -0.6 + j * 0.6)
			n.rotation.y = (i * 3 + j) * 1.3
			root.add_child(n)
			match crop:
				"carrot":
					for k in 5:
						var a := k * TAU / 5.0
						var leaf := Parts.box(n, Vector3(0.035, 0.42 * p + 0.06, 0.035), Vector3(cos(a) * 0.07, 0.2 * p, sin(a) * 0.07), green.lightened(0.1 * (k % 2)))
						leaf.rotation = Vector3(sin(a) * 0.35, 0, -cos(a) * 0.35)
						Parts.box(n, Vector3(0.12, 0.03, 0.05), Vector3(cos(a) * 0.15 * p, 0.36 * p, sin(a) * 0.15 * p), green.lightened(0.18)).rotation.y = -a
					if ripe > 0.0:
						Parts.tube(n, 0.055, 0.09, Vector3(0, 0.03, 0), Color(0.95, 0.48, 0.12), "y", 0.07)
				"potato":
					for k in 6:
						var a := k * TAU / 6.0
						Parts.box(n, Vector3(0.2, 0.05, 0.13) * (0.35 + 0.65 * p), Vector3(cos(a) * 0.13 * p, 0.12 * p + 0.05 * (k % 3), sin(a) * 0.13 * p), Color(0.2, 0.42, 0.16).lightened(0.06 * (k % 3))).rotation = Vector3(0.2, -a, 0.35)
					if ripe > 0.0:
						Parts.box(n, Vector3(0.07, 0.05, 0.07), Vector3(0, 0.34, 0), Color(0.95, 0.93, 0.98))
						Parts.box(n, Vector3(0.12, 0.07, 0.09), Vector3(0.17, 0.02, 0.05), Color(0.72, 0.56, 0.34))
				"pumpkin":
					if (i + j) % 2 == 1:
						for k in 4:
							var a := k * TAU / 4.0
							Parts.box(n, Vector3(0.26, 0.03, 0.22) * (0.3 + 0.7 * p), Vector3(cos(a) * 0.15, 0.1 * p + 0.03, sin(a) * 0.15), green.darkened(0.12 * (k % 2))).rotation = Vector3(0.15, -a, 0.2)
						continue
					var r := 0.05 + 0.19 * smoothstep(0.3, 1.0, p)
					var c := green.lerp(Color(0.95, 0.5, 0.1), ripe)
					for k in 6:
						var a := k * TAU / 6.0
						Parts.loft(n, [[0.0, r * 0.3, r * 0.3], [r * 0.45, r * 0.58, r * 0.58], [r * 1.0, r * 0.55, r * 0.55], [r * 1.35, r * 0.2, r * 0.2]], c.darkened(0.08 * (k % 2)), false, 8).position = Vector3(cos(a) * r * 0.45, 0, sin(a) * r * 0.45)
					Parts.tube(n, 0.025, 0.1, Vector3(0, r * 1.4, 0), Color(0.35, 0.4, 0.16))
				"corn":
					var h := 0.15 + 1.35 * p
					Parts.tube(n, 0.03, h, Vector3(0, h * 0.5, 0), green.lightened(0.08), "y", 0.018)
					for k in 5:
						var a := k * 2.4
						var leaf := Parts.box(n, Vector3(0.36, 0.02, 0.06) * (0.3 + 0.7 * p), Vector3(cos(a) * 0.15 * p, h * (0.25 + 0.13 * k), sin(a) * 0.15 * p), green)
						leaf.rotation = Vector3(0, -a, 0.55)
					if ripe > 0.0:
						Parts.loft(n, [[0.0, 0.03, 0.03], [0.07, 0.055, 0.055], [0.17, 0.05, 0.05], [0.25, 0.015, 0.015]], Color(0.98, 0.82, 0.25), false, 8).position = Vector3(0.07, h * 0.55, 0)
					Parts.box(n, Vector3(0.05, 0.14, 0.05), Vector3(0, h + 0.05, 0), Color(0.85, 0.72, 0.4))
				_:
					var gold := green.lerp(Color(0.88, 0.72, 0.3), smoothstep(0.6, 1.0, p))
					for k in 3:
						var h2 := lerpf(0.15, 0.85, p) * (0.9 + 0.1 * k)
						var at := Vector3(cos(k * 2.1) * 0.09, 0, sin(k * 2.1) * 0.09)
						Parts.box(n, Vector3(0.022, h2, 0.022), at + Vector3(0, h2 * 0.5, 0), gold.darkened(0.1)).rotation.z = 0.06 * (k - 1)
						if p > 0.55:
							Parts.loft(n, [[0.0, 0.02, 0.02], [0.06, 0.042, 0.042], [0.16, 0.036, 0.036], [0.24, 0.006, 0.006]], gold, false, 6).position = at + Vector3(0, h2 - 0.04, 0)
