class_name ItemPixels
extends RefCounted
## The pixel art picture of every item, painted with PixelArt on a 32 x 32 grid (0,0 top left).
## c is the item's own colour, m the metal or stone it is made of.

const WOOD := Color(0.56, 0.36, 0.19)
const DARK_WOOD := Color(0.4, 0.25, 0.14)
const CORD := Color(0.8, 0.68, 0.44)
const BONE := Color(0.93, 0.89, 0.78)
const LEAF := Color(0.33, 0.62, 0.22)
const STEEL := Color(0.66, 0.7, 0.77)
const GUNMETAL := Color(0.3, 0.32, 0.37)
const BRASS := Color(0.86, 0.64, 0.28)
const CLOTH := Color(0.86, 0.8, 0.66)
const PLATE := Color(0.88, 0.9, 0.93)
const RED := Color(0.8, 0.2, 0.16)
const SHINY := 0.8
const TALL := ["potion_swift", "potion_breath", "potion_stone"]    # square bottles


static func paint(id: String, shape: String, c: Color, m: Color) -> Image:
	var p := PixelArt.new()
	var metal := not (id.begins_with("flint") or id.begins_with("stone") or id.begins_with("hide") or id.begins_with("wooden"))
	var gloss := SHINY if metal else 0.0
	match shape:
		"stick":
			p.rod([6, 27, 13, 19, 25, 5], 3.6, 2.4, c)
			p.rod([16, 16, 23, 16], 2.2, 1.2, c, 0.0, 0.0, false)
			p.rod([11, 21, 9, 15], 2.0, 1.0, c, 0.0, 0.0, false)
			p.crease([8, 25, 13, 19], -1); p.crease([18, 13, 22, 9], -1)
			p.ball(25, 14.5, 2.2, 1.3, LEAF, 0, 0, -0.6)
		"flint":
			p.slab([5, 20, 10, 8, 18, 4, 26, 10, 27, 19, 20, 27, 10, 27], c, 2.0, 0.5)
			p.face([11, 10, 18, 6, 17, 14, 10, 17], c, 5); p.face([18, 6, 25, 11, 17, 14], c, 4)
			p.face([10, 17, 17, 14, 19, 22, 11, 25], c, 3); p.face([17, 14, 25, 11, 25, 19, 19, 22], c, 1.6)
			p.line([11, 10, 17, 6], c, 5); p.dots([13, 20, 14, 21, 21, 16], c, 4)
		"fiber":
			for k in 6:
				p.rod([9 + k * 2.6, 27, 10 + k * 2.2, 17, 5 + k * 4.3, 4 + absi(k - 2)], 2.4, 1.2, c.darkened(0.12 * (k % 2)).lerp(Color(0.85, 0.8, 0.4), 0.08 * k))
			p.rod([8, 19, 22, 19], 3.0, 3.0, CORD); p.crease([12, 18, 13, 20], -1.5); p.crease([17, 18, 18, 20], -1.5)
		"log":
			p.rod([7, 21, 21, 13], 11, 11, c.darkened(0.1), 0.0, 0.1)
			for k in 3:
				p.crease([4 + k, 17 + k * 3, 17 + k, 9 + k * 3], -1)
			p.ball(22.5, 12.8, 5.2, 6.4, Color(0.86, 0.66, 0.42), 0, 0, 0.5)
			p.ball(22.5, 12.8, 3.4, 4.4, Color(0.72, 0.5, 0.29), 0, 0, 0.5, false); p.ball(22.5, 12.8, 2.3, 3.2, Color(0.88, 0.69, 0.45), 0, 0, 0.5, false)
			p.dots([22, 12, 22, 13], Color(0.55, 0.35, 0.2), 2)
			p.rod([10, 15, 8, 10], 2.6, 2.2, c)
		"rock":
			_rock(p, c)
		"ore":
			_rock(p, Color(0.47, 0.47, 0.51))
			var f: Color = ItemIcons.ORE_FLECK.get(id, c)
			for q in [[10, 14, 2.6], [17, 9, 2.0], [19, 17, 3.0], [12, 22, 2.2], [24, 21, 1.8]]:
				p.slab([q[0] - q[2], q[1], q[0], q[1] - q[2], q[0] + q[2], q[1] - 0.4, q[0] + 0.5, q[1] + q[2]], f, 1.0, SHINY)
				p.dots([int(q[0]) - 1, int(q[1]) - 1], f, 5)
		"lumps":
			for q in [[4, 27, 6, 19, 12, 16, 16, 21, 14, 28], [15, 28, 17, 20, 24, 18, 28, 23, 26, 28], [10, 18, 12, 9, 19, 5, 24, 11, 21, 19, 15, 20]]:
				p.slab(q, c.lightened(0.12), 2.0, 0.9)
			if id == "charcoal":
				var ember := Color(0.55, 0.38, 0.27)
				p.line([13, 12, 20, 9], ember, 2); p.line([12, 15, 21, 12], ember, 2); p.line([7, 21, 12, 19], ember, 2); p.line([19, 23, 25, 21], ember, 2)
			else:
				p.line([13, 10, 18, 7], c.lightened(0.45), 4); p.line([7, 20, 11, 18], c.lightened(0.4), 4); p.line([19, 21, 23, 20], c.lightened(0.4), 4); p.dots([17, 13, 22, 24, 9, 24], c.lightened(0.5), 4)
		"berries":
			p.rod([15, 14, 17, 8, 21, 4], 1.6, 1.4, DARK_WOOD)
			p.ball(23.5, 9, 4.8, 2.5, LEAF, 0, 0, -0.5); p.crease([20, 10, 27, 7], -1)
			p.ball(11, 8.5, 4.4, 2.4, LEAF, 0, 0, 0.5); p.crease([8, 7, 14, 10], -1)
			for q in [[10, 17, 4.6], [21, 16.5, 4.6], [15.5, 23.5, 5.0]]:
				p.ball(q[0], q[1], q[2], q[2], c, 1.0)
				p.dots([int(q[0]), int(q[1] + q[2]) - 1], c, 0)
		"seeds":
			for q in [[9, 11, 0.6], [19, 8, -0.4], [14, 18, 0.2], [24, 17, 1.0], [8, 24, -0.7], [20, 25, 0.5]]:
				p.ball(q[0], q[1], 3.8, 2.5, c, 0.5, 0, q[2])
				p.crease([int(q[0]) - 1, int(q[1]), int(q[0]) + 2, int(q[1])], -1)
		"wheat":
			for k in 3:
				var x := 8.0 + k * 8.0
				var top := 5.0 + absi(k - 1) * 2.5
				p.rod([15.5 + (k - 1) * 1.6, 29, 15.5 + (k - 1) * 3.0, 20, x, top + 4], 1.6, 1.3, c.darkened(0.12))
				for j in 4:
					p.ball(x - 1.9, top + 2 + j * 2.7, 1.5, 2.0, c, 0, 0, 0.4); p.ball(x + 1.9, top + 2 + j * 2.7, 1.5, 2.0, c, 0, 0, -0.4)
				p.ball(x, top, 1.4, 2.2, c)
			p.rod([11, 23, 20, 23], 2.4, 2.4, CORD.darkened(0.2))
		"carrot":
			for q in [[14, 11, 5, 3], [15, 10, 12, 2], [17, 10, 20, 2], [16, 11, 7, 9]]:
				p.rod([q[0], q[1], q[2], q[3]], 1.6, 2.8, LEAF.lightened(0.06))
			p.rod([14, 12, 19, 19, 27, 28], 9.5, 1.0, c)
			p.crease([12, 16, 15, 15], -1); p.crease([19, 14, 21, 16], -1); p.crease([16, 21, 18, 20], -1); p.crease([22, 20, 24, 21], -1)
			p.crease([13, 9, 18, 16], 1)
		"potato":
			p.ball(18.5, 13.5, 8.6, 6.6, c.darkened(0.08), 0, 0.1, 0.4); p.ball(13, 19, 9.2, 7.2, c, 0, 0.1, 0.35)
			p.dots([9, 17, 15, 21, 18, 16, 11, 23, 23, 11, 19, 10], c, 1); p.dots([10, 18, 16, 22, 24, 12], c, 4)
			if id == "roast_potato":
				p.dots([7, 13, 12, 12, 20, 8, 17, 24], LEAF, 3); p.line([12, 15, 16, 18], Color(0.55, 0.3, 0.12), 3); p.line([9, 16, 13, 20], Color(0.55, 0.3, 0.12), 3)
		"pumpkin":
			p.rod([16, 10, 16.5, 6, 20, 3.5], 3.4, 2.2, LEAF.darkened(0.25))
			p.ball(6.8, 18.5, 4.6, 7.0, c.darkened(0.12)); p.ball(25.2, 18.5, 4.6, 7.0, c.darkened(0.12))
			p.ball(11, 18.8, 5.0, 8.2, c); p.ball(21, 18.8, 5.0, 8.2, c); p.ball(16, 19.2, 4.8, 8.8, c.lightened(0.04))
			p.ball(9.5, 8.8, 4.2, 2.0, LEAF, 0, 0, 0.25)
		"corn":
			p.rod([12, 23, 18, 12, 21.5, 5], 9.5, 4.0, c)
			for k in 7:
				for j in 4:
					p.crease([9 + k + j * 2, 21 - k * 2 + j, 9 + k + j * 2, 21 - k * 2 + j], -1.0)
			p.slab([4, 28, 5, 13, 9, 15, 13, 27], LEAF, 1.6); p.slab([9, 29, 16, 24, 24, 14, 24, 22, 17, 29], LEAF.lightened(0.08), 1.6)
			p.crease([6, 16, 9, 26], 1); p.crease([22, 18, 14, 27], -1)
		"egg":
			p.ball(16, 18.5, 8.0, 9.2, c); p.ball(16, 13.5, 6.4, 8.6, c, 0, 0, 0, false)
			p.dots([12, 11, 13, 10, 12, 12], c, 5); p.dots([19, 17, 14, 22, 20, 22, 17, 13, 12, 18], Color(0.75, 0.58, 0.4), 3)
		"jug":
			p.rod([21, 11, 27, 13, 26, 20, 22, 22], 2.4, 2.4, Color(0.7, 0.42, 0.27))
			p.ball(14.5, 20, 8.6, 8.4, Color(0.74, 0.45, 0.29), 0.3); p.slab([9, 6, 20, 6, 19, 14, 10, 14], Color(0.74, 0.45, 0.29), 2.4)
			p.ball(14.5, 6.6, 5.8, 2.4, Color(0.6, 0.35, 0.22)); p.ball(14.5, 6.8, 4.4, 1.6, c, 0.3)
			p.line([7, 19, 21, 19], Color(0.93, 0.87, 0.72), 3); p.line([8, 21, 21, 21], Color(0.35, 0.5, 0.68), 3)
			p.rod([10, 7, 9.6, 12], 1.8, 1.2, c, 0, 0, false)
		"wool":
			for q in [[9, 19, 5.6], [23, 19, 5.6], [11, 12, 5.4], [21, 12, 5.4], [16, 9, 5.0], [12, 23.5, 5.0], [20, 23.5, 5.0], [16, 17, 6.6]]:
				p.ball(q[0], q[1], q[2], q[2] * 0.95, c)
			for q in [[15, 15], [9, 18], [22, 13], [12, 11], [20, 22], [21, 18]]:
				p.crease([q[0], q[1], q[0] + 2, q[1], q[0] + 2, q[1] + 2], -1)
		"bowl":
			for q in [[11, 9, 10, 7, 11, 5, 10, 3], [16, 7, 17, 5, 16, 3, 17, 1], [21, 9, 20, 7, 21, 5, 20, 3]]:
				p.line(q, Color(0.72, 0.72, 0.74), 2)
			p.ball(16, 18.5, 12.2, 10, WOOD.lightened(0.05)); p.ball(16, 14.5, 12.4, 4.4, WOOD.lightened(0.16)); p.ball(16, 14.8, 10.4, 3.1, c, 0.3)
			p.slab([11, 27.5, 21, 27.5, 20, 29.5, 12, 29.5], DARK_WOOD, 0.8)
			if id == "meat_stew":
				p.ball(12, 14.5, 2.4, 1.5, Color(0.42, 0.2, 0.13)); p.ball(18, 13.6, 2.0, 1.3, Color(0.95, 0.55, 0.15)); p.ball(21, 15.4, 1.8, 1.2, Color(0.9, 0.78, 0.5)); p.dots([15, 16, 16, 13], LEAF, 4)
			else:
				p.line([12, 14, 15, 15, 19, 14], Color(1.0, 0.93, 0.75), 4); p.dots([18, 16, 20, 13, 13, 16], LEAF, 3)
		"omelette":
			p.ball(16, 18, 13.4, 10.2, PLATE, 0.2); p.ball(16, 17.4, 10.6, 7.6, PLATE.darkened(0.1), 0, 0, 0, false)
			p.ball(15.5, 16.8, 9.2, 5.8, c, 0.2, 0.05, -0.2); p.crease([8, 19, 15, 18, 23, 14], -1.4)
			p.dots([11, 15, 17, 14, 20, 17, 14, 20], Color(0.85, 0.25, 0.18), 3); p.dots([13, 14, 19, 13, 16, 16, 22, 15], LEAF, 3)
		"cheese":
			p.face([4, 17, 22, 7, 28, 12, 28, 14], c, 4.6); p.face([4, 17, 28, 13, 28, 24, 4, 26], c, 3); p.face([24, 13.5, 28, 13, 28, 24, 24, 24.4], c, 2)
			p.line([4, 17, 27, 13], c, 5)
			for q in [[9, 21.5, 2.0], [16, 19, 1.6], [21, 21.5, 2.2], [14, 24, 1.2]]:
				p.ball(q[0], q[1], q[2], q[2] * 0.9, c.darkened(0.22), 0, 0, 0, false); p.crease([int(q[0]) - 1, int(q[1]) - 1, int(q[0]), int(q[1]) - 1], -1)
			p.dots([18, 11, 22, 10], c, 3)
		"pie":
			p.slab([4, 18, 28, 18, 24, 26, 8, 26], STEEL, 1.5, SHINY)
			p.ball(16, 16.5, 13.0, 6.4, Color(0.87, 0.63, 0.34)); p.ball(16, 15.8, 10.4, 4.6, c)
			for k in 4:
				p.line([7 + k * 5, 14 + absi(k - 1), 10 + k * 4, 19], Color(0.93, 0.72, 0.42), 4)
			p.line([7, 15, 25, 15], Color(0.93, 0.72, 0.42), 4); p.line([8, 18, 24, 18], Color(0.93, 0.72, 0.42), 3)
			for k in 7:
				p.dots([5 + k * 3 + k / 2, 20 + (2 - absi(k - 3)) / 2], Color(0.95, 0.75, 0.46), 5)
		"cake":
			p.ball(16, 25.5, 13.4, 3.8, PLATE, 0.3)
			p.slab([6, 14, 26, 14, 26, 25, 6, 25], Color(0.94, 0.79, 0.5), 1.6); p.ball(16, 25, 10, 2.4, Color(0.94, 0.79, 0.5), 0, 0, 0, false)
			p.slab([6, 19, 26, 19, 26, 21, 6, 21], c, 0.4, 0, 0, false); p.ball(16, 13.5, 10.4, 3.8, c, 0.2)
			for k in 5:
				p.rod([7.5 + k * 4.2, 14.5, 7.5 + k * 4.2, 17 + (k % 2) * 1.6], 3.0, 2.4, c, 0, 0, false)
			for k in 3:
				p.ball(10.5 + k * 5.5, 10.2 + absi(k - 1) * 0.6, 2.2, 2.2, RED, 1.0)
			p.line([17, 7, 18, 4], LEAF.darkened(0.3), 3)
		"feast":
			p.ball(16, 21, 14.2, 7.6, STEEL.lightened(0.15), SHINY); p.ball(16, 20.4, 11.4, 5.6, STEEL, 0, 0, 0, false)
			p.ball(14, 15.5, 8.6, 6.8, c, 0.6, 0.05); p.rod([19, 15, 25, 8], 5.4, 2.0, c, 0.4); p.rod([24.5, 8.6, 27, 5.5], 1.8, 1.8, BONE); p.ball(27.4, 4.8, 1.6, 1.4, BONE)
			p.ball(23, 20.5, 3.0, 2.8, Color(0.98, 0.8, 0.22), 0.4); p.ball(6.5, 21, 2.6, 2.4, RED, 0.8); p.ball(19, 23.6, 2.4, 1.8, LEAF); p.ball(11.5, 23.8, 2.8, 1.7, LEAF.lightened(0.1)); p.crease([9, 13, 13, 11], 1)
		"fish":
			_fish(p, c, id)
		"fish_plate":
			p.ball(16, 20, 14.0, 7.6, Color(0.9, 0.9, 0.93), 0.5); p.ball(16, 19, 11.0, 5.2, Color(0.78, 0.8, 0.85), 0, 0, 0, false)
			_fish(p, c, id)
			p.ball(25, 21.5, 3.2, 2.2, Color(0.95, 0.85, 0.3), 0.2, 0, 0.4); p.ball(7, 22, 3.4, 2.0, LEAF, 0, 0, -0.5)
		"pearl":
			p.ball(16, 23, 13.0, 6.2, Color(0.72, 0.6, 0.62), 0.2, 0.1); p.ball(16, 21.5, 11.0, 4.4, Color(0.92, 0.84, 0.86), 0.5, 0, 0, false)
			for k in 5:
				p.crease([16, 28, 6 + k * 5, 20], -1)
			p.ball(16, 14.5, 7.2, 7.2, c, 1.0); p.dots([13, 11, 14, 11, 13, 12], Color.WHITE, 5)
		"herb":
			p.rod([16, 29, 16, 8], 2.0, 1.4, Color(0.4, 0.5, 0.3))
			for q in [[11, 22, -0.6], [21, 20, 0.6], [10.5, 15, -0.7], [21.5, 13, 0.7], [16, 6.5, 1.57]]:
				p.ball(q[0], q[1], 6.2, 3.0, c, 0, 0.15, -q[2]); p.crease([int(q[0]) - 3, int(q[1]), int(q[0]) + 3, int(q[1])], -1)
		"bloom":
			p.rod([16, 30, 16, 16], 2.2, 1.8, Color(0.3, 0.5, 0.22)); p.ball(11, 25, 4.8, 2.3, LEAF, 0, 0, 0.5); p.ball(21, 26, 4.8, 2.3, LEAF, 0, 0, -0.5)
			for k in 6:
				var a := k * TAU / 6.0
				p.ball(16 + cos(a) * 6.4, 12 + sin(a) * 6.0, 4.4, 3.2, c, 0.2, 0, -a)
			p.ball(16, 12, 3.8, 3.6, Color(1.0, 0.82, 0.3), 0.4)
		"bell":
			p.rod([9, 30, 12, 14, 20, 6], 2.0, 1.4, Color(0.32, 0.48, 0.34)); p.ball(8, 23, 5.6, 2.4, LEAF, 0, 0, -0.9)
			for q in [[13.5, 17, 1.0], [22, 14, 1.15], [18, 25, 0.85]]:
				p.slab([q[0] - 2.2 * q[2], q[1] - 5 * q[2], q[0] + 2.2 * q[2], q[1] - 5 * q[2], q[0] + 4.2 * q[2], q[1] + 1.4, q[0] + 5.2 * q[2], q[1] + 4 * q[2], q[0] - 5.2 * q[2], q[1] + 4 * q[2], q[0] - 4.2 * q[2], q[1] + 1.4], c, 1.8, 0.3)
				p.ball(q[0], q[1] + 4.6 * q[2], 1.3, 1.3, Color(1.0, 0.95, 0.7))
		"mushroom":
			for q in [[11, 13, 1.0], [23, 19, 0.66]]:
				p.rod([q[0], 29, q[0] + 0.6, q[1]], 4.6 * q[2], 3.6 * q[2], Color(0.86, 0.9, 0.86))
				p.ball(q[0], q[1], 9.6 * q[2], 6.2 * q[2], c, 0.6)
				p.dots([int(q[0]) - 3, int(q[1]) - 2, int(q[0]) + 2, int(q[1]) - 3, int(q[0]) + 4, int(q[1])], Color.WHITE, 5)
		"potion":
			p.rod([16, 9, 16, 3], 5.4, 5.4, Color(0.62, 0.42, 0.24)); p.rod([16, 14, 16, 8], 6.4, 5.6, Color(0.75, 0.88, 0.92), SHINY)
			if TALL.has(id):
				p.slab([10, 13, 22, 13, 24, 28, 8, 28], c, 3.0, SHINY); p.slab([11, 13, 21, 13, 21.6, 17, 10.4, 17], Color(0.78, 0.9, 0.95), 1.4, SHINY, 0, false)
			else:
				p.ball(16, 20.5, 10.6, 9.4, c, 1.0); p.ball(16, 14.6, 7.0, 2.6, Color(0.8, 0.92, 0.96), 0.6, 0, 0, false)
			p.dots([11, 19, 11, 20, 12, 18], Color.WHITE, 5); p.dots([19, 23, 17, 25, 20, 20], c.lightened(0.4), 5)
		"flatbread":
			p.ball(16, 18, 13.0, 8.6, c.darkened(0.1)); p.ball(16, 16.8, 12.6, 7.8, c, 0, 0.1)
			for q in [[10, 15, 2.2], [18, 13, 1.8], [21, 18, 2.4], [13, 20, 1.7]]:
				p.ball(q[0], q[1], q[2], q[2] * 0.7, Color(0.62, 0.38, 0.18), 0, 0.2, 0, false)
		"loaf":
			p.ball(16, 18.5, 13.4, 8.6, c, 0.2); p.slab([3.4, 18, 28.6, 18, 27.5, 26, 4.5, 26], c, 2.2, 0, 0, false)
			for k in 3:
				p.rod([8 + k * 6.4, 18, 11 + k * 6.4, 11.4], 2.6, 1.6, Color(0.96, 0.82, 0.56))
			if id == "corn_bread":
				p.dots([7, 21, 12, 22, 17, 20, 22, 23, 25, 19, 9, 24], Color(1.0, 0.9, 0.35), 4)
			else:
				p.dots([7, 20, 13, 23, 19, 22, 25, 21], Color(0.98, 0.92, 0.78), 4)
		"sack":
			var hemp := Color(0.78, 0.64, 0.42) if id != "cement" else Color(0.72, 0.7, 0.64)
			p.ball(16, 20.5, 11.0, 8.6, hemp, 0, 0.06); p.slab([8, 13, 24, 13, 27, 23, 25, 28, 7, 28, 5, 23], hemp, 3.0, 0, 0.06, false)
			p.slab([10, 11, 8.5, 4, 13, 6, 16, 3.6, 19.5, 6, 23.5, 4, 22, 11], hemp.lightened(0.06), 1.6)
			p.rod([10, 11.5, 22, 11.5], 2.4, 2.4, DARK_WOOD); p.rod([21, 12, 24, 16], 1.4, 1.2, DARK_WOOD)
			p.crease([10, 15, 8, 22], -1); p.crease([22, 15, 24, 22], -1)
			if id == "flour":
				for k in 3:
					p.ball(13.2, 18 + k * 2.4, 1.6, 1.0, Color(0.96, 0.92, 0.8), 0, 0, 0.6, false); p.ball(18.8, 18 + k * 2.4, 1.6, 1.0, Color(0.96, 0.92, 0.8), 0, 0, -0.6, false)
				p.line([16, 16, 16, 26], Color(0.96, 0.92, 0.8), 4)
			elif id == "gunpowder":
				p.ball(16, 19.5, 4.0, 3.6, Color(0.16, 0.15, 0.17), 0, 0, 0, false); p.slab([13.5, 21, 18.5, 21, 18, 25, 14, 25], Color(0.16, 0.15, 0.17), 0.3, 0, 0, false)
				p.dots([14, 19, 17, 19, 14, 20, 17, 20], hemp, 4)
			else:
				p.slab([10, 17, 22, 17, 22, 25, 10, 25], Color(0.42, 0.5, 0.6), 0.6, 0, 0, false); p.line([12, 19, 19, 19], PLATE, 4); p.line([12, 21, 17, 21], PLATE, 3)
		"block":
			p.face([4, 12, 16, 6, 28, 12, 16, 18], c.lightened(0.14), 4, 0.35); p.face([4, 12, 16, 18, 16, 28, 4, 22], c.lightened(0.1), 3, 0.3); p.face([16, 18, 28, 12, 28, 22, 16, 28], c.lightened(0.06), 1.6, 0.3)
			p.line([4, 12, 15, 17], c.lightened(0.3), 4)
		"axe":
			_haft(p, 7, 28, 21, 5, metal)
			if metal:
				p.slab([15.5, 9, 18, 3.6, 22, 3, 28, 6.4, 29.4, 13, 26.4, 19.6, 22.4, 15.4, 18, 13.4], m, 1.8, SHINY)
				p.line([28, 7, 29, 13, 26, 19], m, 5); p.rod([16, 9.5, 20, 12], 1.4, 1.4, m.darkened(0.3), 0, 0, false)
			else:
				p.slab([15, 8, 20, 3.4, 26, 5, 29, 11.4, 25.6, 18, 21, 14, 17.4, 13], m, 2.0, 0.3, 0.12); p.face([21, 6, 26, 7, 27, 11, 22, 11], m, 4.4); p.face([22, 11, 27, 11, 25, 16], m, 2)
				p.rod([15.2, 7.5, 20.5, 11.5], 2.2, 2.2, CORD); p.rod([20.5, 6.6, 16, 12.6], 1.6, 1.6, CORD.darkened(0.15))
		"pick":
			_haft(p, 8, 28, 19, 8, metal)
			p.rod([4, 12.5, 11, 6.2, 18, 5.4, 24, 9.6, 28, 17], 2.0, 2.0, m, gloss); p.rod([9, 7.6, 14, 5.4, 19, 5.4, 24, 9.4], 3.4, 4.0, m, gloss, 0.0 if metal else 0.1, false)
			p.dots([3, 13, 28, 18], m, 4)
			p.slab([15, 3.6, 20.6, 4.8, 19.4, 10.2, 14, 8.6], m.darkened(0.25) if metal else CORD, 1.0, gloss * 0.5)
		"spear":
			if id == "storm_spear":
				p.rod([4, 29, 21, 10], 2.4, 2.4, Color(0.3, 0.34, 0.48), SHINY); p.slab([19, 13, 20, 5, 29, 2, 26.4, 11.6], m, 1.6, SHINY); p.line([21, 10, 28, 3], Color.WHITE, 5)
				p.line([14, 6, 16, 9, 14, 10, 17, 13], Color(0.95, 0.97, 0.6), 5); p.line([26, 15, 24, 17, 27, 18, 25, 21], Color(0.95, 0.97, 0.6), 5)
			else:
				p.rod([4, 29, 22, 9], 2.6, 2.2, WOOD)
				if id == "fishing_spear":
					for q in [[22, 10, 25, 2], [22.4, 9.4, 29, 3], [23, 10, 30, 7]]:
						p.rod([q[0], q[1], q[2], q[3]], 1.8, 1.0, BONE)
				else:
					p.slab([20, 12, 20.4, 6, 29, 2.4, 26, 11.4], m, 1.6, gloss, 0.1); p.line([21, 10, 27, 4], m, 5)
				p.rod([18.6, 9.6, 22.4, 13], 2.2, 2.2, CORD); p.crease([17, 11, 21, 14], -1)
		"digging_stick":
			p.rod([5, 28, 14, 18, 23, 8], 3.4, 4.0, WOOD); p.slab([20, 9, 28, 3, 25, 12], Color(0.8, 0.6, 0.38), 1.0); p.rod([12, 15.4, 17.4, 20.4], 2.0, 2.0, CORD); p.crease([8, 25, 12, 20], -1)
		"net":
			p.rod([16, 22, 16, 30], 3.0, 3.0, WOOD)
			for k in 5:
				p.line([7 + k * 4, 5 + absi(k - 2) * 2, 9 + k * 3, 21 - absi(k - 2)], c, 4); p.line([5 + absi(k - 2), 6 + k * 4, 26 - absi(k - 2), 6 + k * 4], c, 3)
			for k in 22:
				var a := TAU * k / 22.0
				p.ball(16 + cos(a) * 11.4, 13.4 + sin(a) * 10.8, 1.5, 1.5, WOOD, 0, 0, 0, false)
		"club":
			p.rod([6, 28, 13, 20, 22, 9.5], 3.2, 9.5, WOOD if metal or id != "stone_club" else WOOD.darkened(0.1), 0, 0.06); p.crease([9, 24, 18, 11], -1); p.crease([15, 21, 24, 11], -1)
			p.rod([6.4, 24.6, 9.6, 27.4], 2.0, 2.0, CORD)
			if id == "stone_club":
				p.slab([14, 9, 19, 3, 26, 3.4, 29, 9, 26, 16, 19, 16], m, 2.4, 0, 0.14); p.rod([15.4, 6.4, 25.6, 15.4], 1.8, 1.8, CORD)
			else:
				for q in [[18, 9], [23, 7], [21, 13], [26, 11]]:
					p.ball(q[0], q[1], 1.5, 1.4, BONE)
		"sword":
			_sword(p, id, m)
		"helm":
			if id == "hide_hood":
				p.ball(16, 15, 11.4, 11.4, m, 0, 0.15); p.slab([5, 15, 27, 15, 25.6, 28, 6.4, 28], m, 2.4, 0, 0.15, false); p.ball(16, 18.6, 6.4, 7.8, Color(0.17, 0.12, 0.1), 0, 0, 0)
				for k in 9:
					p.ball(16 + cos(PI + k * PI / 8.0) * 7.6, 18 + sin(PI + k * PI / 8.0) * 9.0, 1.8, 1.8, Color(0.88, 0.78, 0.6), 0, 0.3, 0, false)
				p.slab([5.5, 9, 8, 2.6, 12, 6], m.darkened(0.1), 1.2); p.slab([26.5, 9, 24, 2.6, 20, 6], m.darkened(0.1), 1.2)
			else:
				if id == "steel_helm" or id == "bronze_helm":
					p.rod([16, 7, 17, 2.6, 24, 3.6, 28, 9, 28.5, 15], 3.4, 2.4, RED if id == "bronze_helm" else Color(0.22, 0.36, 0.66), 0, 0.2)
				p.ball(16, 16, 11.0, 11.4, m, SHINY); p.slab([5, 16, 27, 16, 26, 28, 19.6, 28.6, 18, 21, 14, 21, 12.4, 28.6, 6, 28], m, 1.8, SHINY, 0, false)
				p.slab([7.6, 16.6, 14.4, 17.2, 14.2, 20, 8, 19.6], Color(0.07, 0.07, 0.1), 0.1); p.slab([24.4, 16.6, 17.6, 17.2, 17.8, 20, 24, 19.6], Color(0.07, 0.07, 0.1), 0.1)
				p.rod([16, 5, 16, 22], 2.2, 2.0, m.lightened(0.12), SHINY); p.rod([5.6, 14.4, 26.4, 14.4], 2.0, 2.0, m.darkened(0.15), SHINY)
				p.dots([7, 24, 24, 24, 9, 14, 22, 14], BRASS, 5)
		"chest":
			_chest(p, id, m)
		"legs":
			p.slab([7, 5, 25, 5, 26, 28, 18.4, 28, 16.6, 13, 15.4, 13, 13.6, 28, 6, 28], m, 2.6, gloss, 0.0 if metal else 0.14)
			p.slab([6.6, 4, 25.4, 4, 25.4, 7.4, 6.6, 7.4], DARK_WOOD, 1.0); p.slab([14, 3.6, 18, 3.6, 18, 7.8, 14, 7.8], BRASS, 1.0, SHINY)
			if id == "weaver_boots":
				for q in [[8, 11, 13, 14], [8, 16, 13, 19], [19, 14, 24, 11], [19, 19, 24, 16]]:
					p.line([q[0], q[1], q[2], q[3]], Color(0.9, 0.9, 1.0), 4)
				p.dots([10, 24, 21, 24], Color(0.95, 0.3, 0.5), 4)
			elif metal:
				p.ball(9.8, 17.6, 3.8, 3.0, m.lightened(0.08), SHINY); p.ball(22.2, 17.6, 3.8, 3.0, m.lightened(0.08), SHINY)
				p.crease([7, 24, 13, 24], -1.5); p.crease([19, 24, 25, 24], -1.5)
			else:
				p.crease([10, 10, 9, 25], -1.4); p.crease([22, 10, 23, 25], -1.4); p.dots([9, 13, 9, 17, 9, 21, 23, 13, 23, 17, 23, 21], CORD, 4)
		"campfire":
			for q in [[5, 27], [11, 29], [21, 29], [27, 27]]:
				p.ball(q[0], q[1], 3.2, 2.2, Color(0.55, 0.55, 0.58), 0, 0.1)
			p.rod([6, 27, 25, 21], 4.0, 3.6, DARK_WOOD.lightened(0.08)); p.rod([26, 27, 7, 21], 4.0, 3.6, WOOD)
			p.slab([8, 23, 7, 15, 11, 17, 12, 8, 16, 2.4, 19, 9, 21, 14, 24.6, 11, 24, 23, 16, 26], Color(0.98, 0.42, 0.1), 1.0)
			p.face([10.6, 23, 11, 18, 14, 17, 16, 8.6, 19, 16, 22, 18, 21, 23, 16, 25], Color(1.0, 0.66, 0.14), 4); p.face([13, 23, 14.4, 18, 16.4, 14, 18.6, 19, 18.4, 23, 16, 24.4], Color(1.0, 0.93, 0.5), 5)
			p.dots([9, 9, 23, 6, 20, 3], Color(1.0, 0.7, 0.2), 4)
		"farm_plot":
			p.face([3, 19, 16, 13, 29, 19, 16, 25], c.lightened(0.05), 3.4, 0.4); p.face([3, 19, 16, 25, 16, 29, 3, 23], WOOD, 3); p.face([16, 25, 29, 19, 29, 23, 16, 29], WOOD, 1.6)
			for k in 3:
				p.crease([7 + k * 4, 18 + k * 2, 14 + k * 4, 15 + k * 2], -2)
			for q in [[9, 18], [16, 21], [16, 15], [23, 18]]:
				p.rod([q[0], q[1], q[0], q[1] - 7], 1.2, 1.2, LEAF); p.ball(q[0] - 2.2, q[1] - 7, 2.4, 1.4, LEAF.lightened(0.1), 0, 0, 0.5); p.ball(q[0] + 2.2, q[1] - 8, 2.4, 1.4, LEAF, 0, 0, -0.5)
		"crystal":
			for q in [[8.5, 27, 5, 18, 3.2, -0.35], [23, 27, 4.6, 16, 3.0, 0.35], [16, 28, 7.6, 25, 4.6, 0.0]]:
				_shard(p, Vector2(q[0], q[1]), q[2], q[3], q[5], c)
			p.dots([4, 6, 27, 5], c, 5); p.dots([3, 6, 5, 6, 4, 5, 4, 7], c, 4)
		"meat":
			p.rod([20, 20, 26, 26], 3.0, 2.6, BONE); p.ball(27.4, 24.8, 2.2, 2.0, BONE); p.ball(25, 27.4, 2.2, 2.0, BONE)
			p.ball(13, 13, 10.6, 8.8, c.darkened(0.08), 0.5, 0, 0.7); p.ball(11.8, 11.8, 7.6, 6.0, c.lightened(0.06), 0.4, 0, 0.7, false)
			if id == "raw_meat":
				p.line([7, 10, 11, 9, 15, 13], Color(0.98, 0.82, 0.78), 4); p.line([9, 15, 13, 17, 17, 19], Color(0.98, 0.82, 0.78), 3)
			else:
				p.line([6, 12, 12, 7], Color(0.28, 0.13, 0.08), 3); p.line([9, 16, 16, 9], Color(0.28, 0.13, 0.08), 3); p.line([13, 19, 19, 13], Color(0.28, 0.13, 0.08), 3)
		"pelt":
			p.slab([8, 3, 12, 6, 16, 4.6, 20, 6, 24, 3, 25, 10, 29.5, 13, 26, 18, 27.4, 26, 22, 28, 19.6, 24, 16, 29, 12.4, 24, 10, 28, 4.6, 26, 6, 18, 2.5, 13, 7, 10], c, 1.8, 0, 0.3)
			p.slab([12, 9, 20, 9, 22, 16, 19, 22, 13, 22, 10, 16], c.lightened(0.24), 1.2, 0, 0.2, false); p.crease([16, 8, 16, 23], -1)
		"clay":
			p.ball(16, 22, 12.6, 6.6, c, 0.2); p.ball(12, 16.6, 7.4, 6.0, c.lightened(0.04), 0.3); p.ball(20.4, 15, 6.0, 5.6, c, 0.3); p.crease([8, 21, 14, 23], -1); p.crease([20, 21, 25, 21], -1); p.dots([10, 13, 11, 12, 19, 11], c, 5)
		"brick":
			for q in [[3, 24], [15, 24], [9, 15]]:
				p.face([q[0], q[1] - 5, q[0] + 4, q[1] - 8, q[0] + 15, q[1] - 8, q[0] + 11, q[1] - 5], c, 4.4, 0.2, true); p.face([q[0], q[1] - 5, q[0] + 11, q[1] - 5, q[0] + 11, q[1] + 1, q[0], q[1] + 1], c, 3, 0.25); p.face([q[0] + 11, q[1] - 5, q[0] + 15, q[1] - 8, q[0] + 15, q[1] - 2, q[0] + 11, q[1] + 1], c, 1.5, 0.15)
				p.line([q[0], q[1] - 5, q[0] + 10, q[1] - 5], c, 5); p.crease([q[0], q[1], q[0] + 10, q[1]], -1)
		"ingot":
			p.face([5, 13, 9, 8, 27, 8, 24, 13], c, 4, 0.0); p.face([3, 23, 5, 13, 24, 13, 25, 23], c, 3); p.face([24, 13, 27, 8, 29, 17, 25, 23], c, 1.2)
			p.line([5, 13, 23, 13], c, 5); p.line([24, 13, 27, 9], c, 5); p.line([4, 22, 24, 22], c, 1); p.face([8, 14.6, 12, 14.6, 9, 21, 5.6, 21], c, 5); p.face([13.6, 14.6, 15, 14.6, 12, 21, 10.8, 21], c, 4.4)
			p.line([12, 10, 21, 10], c, 2); p.line([12, 11, 20, 11], c, 5)
		"coin":
			var disc := []
			for k in 24:
				disc.append_array([15.5 + cos(k * TAU / 24.0) * 11.8, 15.5 + sin(k * TAU / 24.0) * 11.8])
			p.ball(18, 18, 11.4, 11.4, c.darkened(0.3)); p.slab(disc, c, 2.2, SHINY); p.ball(15.5, 15.5, 8.6, 8.6, c.darkened(0.14), 0, 0, 0, false)
			p.face([15.5, 7, 21, 9, 24, 15.5, 21, 22, 15.5, 24, 10, 22, 7, 15.5, 10, 9], c.darkened(0.1), 2.4)
			p.slab([15, 8, 17, 12.6, 22, 13, 18.4, 16.4, 19.6, 21.6, 15, 18.8, 10.4, 21.6, 11.6, 16.4, 8, 13, 13, 12.6], c.lightened(0.15), 1.0, 0.4)
			p.line([7, 10, 11, 6], c, 5); p.dots([26, 5, 25, 5, 27, 5, 26, 4, 26, 6], Color.WHITE, 5)
		"gear":
			var pts := []
			for k in 32:
				var a := (k + 0.5) * TAU / 32.0
				var r := 13.4 if (k % 4) < 2 else 10.0
				pts.append_array([16 + cos(a) * r, 16 + sin(a) * r])
			p.slab(pts, c, 1.4, 0.5); p.ball(16, 16, 6.8, 6.8, Color(0.24, 0.17, 0.1), 0, 0, 0, false)
			for k in 4:
				p.rod([16, 16, 16 + cos(k * PI / 2) * 7.4, 16 + sin(k * PI / 2) * 7.4], 2.4, 2.4, c, 0.3, 0, false)
			p.ball(16, 16, 3.6, 3.6, c, SHINY); p.ball(16, 16, 1.6, 1.6, Color(0.1, 0.09, 0.09), 0, 0, 0, false)
		"plate":
			for k in 3:
				var y := 24.0 - k * 5.4
				p.face([3, y, 12, y - 6, 29, y - 6, 20, y], c, 3.4 + k * 0.5, 0.0, true); p.face([3, y, 20, y, 20, y + 3, 3, y + 3], c, 2); p.face([20, y, 29, y - 6, 29, y - 3, 20, y + 3], c, 1)
				p.line([3, int(y), 19, int(y)], c, 5)
			p.face([12, 12, 16, 8, 19, 8, 15, 12], c, 5); p.dots([8, 11, 24, 9, 12, 9, 18, 12], c, 1)
		"piston":
			p.rod([16, 4, 16, 16], 4.4, 4.4, STEEL, SHINY); p.ball(16, 5, 4.6, 4.0, STEEL, SHINY); p.ball(16, 5, 1.8, 1.6, Color(0.12, 0.12, 0.14), 0, 0, 0, false)
			p.drum(7, 15, 25, 27.4, c, SHINY, 1.8)
			for y in [17, 20, 26]:
				p.line([8, y, 23, y], GUNMETAL, 1); p.line([9, y + 1, 14, y + 1], c, 5)
		"wire":
			for k in 5:
				var e := 9.8 - k * 0.1
				for q in 26:
					var a := TAU * q / 26.0
					p.ball(16 + cos(a) * e, 22 - k * 3.0 + sin(a) * 4.6, 1.3, 1.3, c, SHINY, 0, 0, false)
			p.rod([25.6, 10, 28, 6, 26, 3], 1.8, 1.6, c, SHINY)
		"magnet":
			p.rod([8, 25, 7.4, 13, 11, 7.6, 16, 6, 21, 7.6, 24.6, 13, 24, 25], 7.2, 7.2, c, 0.5)
			p.slab([4, 21, 11.8, 21, 11.8, 28, 4, 28], PLATE, 1.6, 0.5); p.slab([20.2, 21, 28, 21, 28, 28, 20.2, 28], PLATE, 1.6, 0.5)
			p.line([14, 24, 15, 22, 16, 25, 17, 23], Color(1.0, 0.95, 0.5), 5)
		"glass":
			p.slab([5, 7, 22, 3, 27, 25, 10, 29], c, 1.4, 0.4); p.face([8, 10, 13, 8.6, 13.6, 12, 9.6, 17], Color.WHITE, 5); p.face([11, 23, 20, 7, 22, 6.6, 12, 26], Color.WHITE, 5); p.face([19, 24, 24, 15, 24.6, 18, 21, 24.4], c, 4.6)
		"circuit":
			p.slab([3, 7, 29, 7, 29, 25, 3, 25], c, 1.0); 
			for q in [[5, 10, 12, 10, 12, 13], [5, 22, 9, 22, 9, 17, 11, 17], [20, 15, 24, 15, 24, 10, 27, 10], [18, 20, 18, 23, 26, 23], [14, 11, 14, 9, 20, 9]]:
				p.line(q, BRASS, 4)
			p.slab([11, 12, 21, 12, 21, 21, 11, 21], Color(0.17, 0.18, 0.21), 1.2, 0.4); p.dots([13, 14], PLATE, 4)
			p.rod([25, 14, 25, 19], 2.6, 2.6, RED, 0.4); p.ball(7, 13.5, 1.8, 1.8, STEEL, SHINY); p.dots([5, 10, 5, 22, 27, 10, 26, 23], BRASS, 5)
			for k in 7:
				p.dots([7 + k * 3, 25, 7 + k * 3, 24], BRASS, 4)
		"bow":
			p.line([8, 4, 28, 24], Color(0.95, 0.92, 0.8), 4)
			p.rod([7, 4, 6, 10, 9, 18, 14, 23, 22, 26, 28, 25], 2.4, 2.4, c, 0.2); p.rod([6.4, 9, 8.4, 17, 14.6, 23.4, 22, 25.8], 3.4, 3.4, c, 0.2, 0, false)
			p.rod([9, 18.4, 13.4, 22.8], 4.4, 4.4, DARK_WOOD); p.crease([9, 21, 12, 18], 1); p.crease([11, 23, 14, 20], 1)
			p.rod([6, 6, 9, 5.6], 1.4, 1.4, RED); p.rod([26, 24, 26.4, 27], 1.4, 1.4, RED)
		"arrow":
			p.rod([6, 26, 24, 8], 2.0, 2.0, c); p.slab([21.6, 7, 29, 3, 25, 10.4], Color(0.42, 0.45, 0.51), 1.0, 0.6); p.line([23, 7, 27, 4], STEEL, 5)
			p.slab([4, 23, 8, 18, 12, 18, 8, 23], Color(0.93, 0.92, 0.88), 0.9); p.slab([9, 28, 14, 24, 14, 20, 9, 24], RED, 0.9); p.crease([6, 22, 10, 19], -1)
		"balls":
			for q in [[10, 21.5], [22, 21.5], [16, 11.5]]:
				p.ball(q[0], q[1], 6.0, 6.0, c, 1.0)
		"cartridge":
			for k in 3:
				var x := 8.0 + k * 8.0
				p.rod([x, 8, x, 12], 2.0, 5.4, Color(0.8, 0.46, 0.28), SHINY); p.ball(x, 7, 1.8, 3.2, Color(0.8, 0.46, 0.28), SHINY, 0, 0, false)
				p.slab([x - 3, 12, x + 3, 12, x + 3, 27, x - 3, 27], c, 1.8, SHINY); p.line([int(x) - 3, 25, int(x) + 2, 25], c, 1); p.slab([x - 3.4, 26.4, x + 3.4, 26.4, x + 3.4, 28.8, x - 3.4, 28.8], c, 0.8, SHINY)
		"gun":
			_gun(p, id, c)
		"wafer":
			p.ball(16, 16, 13.4, 13.4, c, 0.4)
			for y in 6:
				for x in 6:
					if Vector2(x - 2.5, y - 2.5).length() < 3.2:
						p.face([6 + x * 3.4, 6 + y * 3.4, 8.8 + x * 3.4, 6 + y * 3.4, 8.8 + x * 3.4, 8.8 + y * 3.4, 6 + x * 3.4, 8.8 + y * 3.4], Color.from_hsv(0.52 + 0.05 * (x + y), 0.42, 0.78), 2 + (x * 2 + y) % 3)
		"chip":
			for k in 6:
				var o := 6 + k * 4
				p.line([o, 2, o, 29], BRASS, 4); p.line([2, o, 29, o], BRASS, 3)
			p.slab([5, 5, 27, 5, 27, 27, 5, 27], c.lightened(0.08), 1.6, 0.3); p.slab([9, 9, 23, 9, 23, 23, 9, 23], STEEL, 1.4, SHINY)
			p.face([12, 12, 20, 12, 20, 20, 12, 20], Color(0.3, 0.85, 0.95), 3); p.face([14, 14, 18, 14, 18, 18, 14, 18], Color(0.75, 1.0, 1.0), 5); p.dots([7, 7], PLATE, 5)
		"canister":
			p.slab([12, 2.6, 20, 2.6, 20, 7, 12, 7], GUNMETAL, 1.2, SHINY); p.rod([9, 4, 23, 4], 1.6, 1.6, STEEL, SHINY)
			p.drum(7.5, 9.5, 24.5, 27, c, SHINY, 2.6)
			p.face([7.6, 15, 24.4, 15, 24.4, 21, 7.6, 21], Color(0.96, 0.95, 0.88), 4)
			if id == "helium":
				p.ball(13.4, 18, 1.8, 1.8, Color(0.25, 0.6, 0.6), 0, 0, 0, false); p.ball(18, 18, 2.4, 2.4, Color(0.25, 0.6, 0.6), 0, 0, 0, false)
			else:
				p.face([16, 15.4, 19, 19, 17.6, 20.8, 14.4, 20.8, 13, 19], Color(0.95, 0.4, 0.1), 3); p.dots([16, 19, 15, 20, 16, 20], Color(1, 0.85, 0.3), 5)
			p.crease([8, 22, 23, 22], -1)
		"crown":
			p.slab([4, 24, 3, 9, 9.6, 16, 16, 4.6, 22.4, 16, 29, 9, 28, 24], c, 1.8, SHINY)
			p.slab([4, 22, 28, 22, 28, 27.6, 4, 27.6], c.darkened(0.08), 1.6, SHINY)
			for q in [[3.6, 8, 1.8], [16, 4, 2.2], [28.4, 8, 1.8]]:
				p.ball(q[0], q[1], q[2], q[2], Color(0.95, 0.95, 1.0), 0.8)
			for k in 3:
				p.ball(9 + k * 7, 24.8, 2.0, 1.8, [RED, Color(0.65, 0.35, 1.0), Color(0.2, 0.6, 0.9)][k], 1.0)
			p.ball(16, 16, 2.4, 3.0, Color(0.65, 0.35, 1.0), 1.0)
		"hammer":
			_haft(p, 6, 29, 18, 13, true)
			p.slab([10, 9, 17, 3, 27, 14, 20, 20], c, 2.2, SHINY); p.rod([12.4, 5.4, 15, 8.4], 1.6, 1.6, c.lightened(0.1), SHINY, 0, false); p.crease([14, 6, 23, 17], -1.6); p.crease([11, 10, 20, 19], -1)
			p.rod([10.6, 8.4, 5, 7, 3.6, 3], 3.4, 1.0, BONE); p.rod([25.6, 15.4, 28.6, 20, 27.4, 24.6], 3.4, 1.0, BONE)
		"fist":
			p.rod([14, 20, 14, 29], 11, 12, c.darkened(0.12), SHINY); p.slab([6, 5, 24, 5, 25, 19, 6, 19], c, 2.4, SHINY)
			for k in 4:
				p.rod([8.4 + k * 4.6, 6, 8.4 + k * 4.6, 13], 4.2, 4.2, c.lightened(0.04), SHINY)
			p.rod([24, 12, 26.6, 17, 21, 19], 4.4, 4.0, c, SHINY); p.ball(14, 24.6, 3.4, 3.2, Color(0.12, 0.1, 0.1)); p.ball(14, 24.6, 2.3, 2.2, Color(1.0, 0.6, 0.18), 0.5, 0, 0, false)
			p.rod([20.6, 27, 25, 25.4, 25.6, 21.4], 2.4, 2.4, BRASS, SHINY); p.dots([8, 16, 13, 16, 18, 16, 22, 16], BRASS, 5); p.ball(28, 4.6, 2.2, 1.8, PLATE); p.ball(26, 2.8, 1.6, 1.4, PLATE)
		"raft":
			for k in 5:
				p.rod([3.4 + k * 0.6, 17 + k * 2.6, 25.4 + k * 0.8, 17 + k * 2.6], 3.6, 3.6, c.darkened(0.06 * (k % 2))); p.ball(26 + k * 0.7, 17 + k * 2.6, 1.3, 1.7, Color(0.86, 0.66, 0.42), 0, 0, 0, false)
			p.rod([9, 15.4, 11, 28.6], 1.6, 1.6, CORD); p.rod([20, 15.4, 22, 28.6], 1.6, 1.6, CORD)
			p.rod([15, 19, 15, 2.6], 2.0, 1.6, DARK_WOOD.lightened(0.1)); p.slab([16.4, 3.4, 25, 6, 23.6, 13.4, 16.4, 14], CLOTH, 1.8); p.crease([17, 9, 24, 9], -1)
		"sail_boat":
			p.rod([15, 23, 15, 2], 1.8, 1.4, DARK_WOOD.lightened(0.1)); p.slab([16.6, 3, 27.6, 19, 16.6, 20.4], c, 1.8); p.slab([13.6, 6, 5, 19.6, 13.6, 20], CLOTH, 1.6)
			p.face([17, 10, 21, 10.6, 23, 13.6, 17, 13], CLOTH, 4); p.slab([2.6, 21.4, 29.4, 21.4, 25, 28.6, 7, 28.6], WOOD, 1.8); p.line([4, 23, 27, 23], Color(0.92, 0.88, 0.76), 4); p.crease([6, 26, 25, 26], -1)
			p.face([15, 1.4, 20, 2.4, 15, 4], RED, 3)
		"motor_boat":
			p.slab([10.6, 14.6, 14, 8.6, 20, 8.6, 21.6, 14.6], Color(0.55, 0.8, 0.93), 1.0, 0.5); p.line([13, 13, 15, 10], Color.WHITE, 5)
			p.slab([2.4, 14, 29.6, 13, 24, 23.6, 5, 23.6], c, 1.8, 0.3); p.face([3.6, 17.4, 27.4, 17, 26, 19.6, 4.2, 19.8], Color(0.16, 0.38, 0.72), 3); p.slab([0.8, 11, 5.4, 11, 5.4, 20, 2, 20], GUNMETAL, 1.4, SHINY)
			for k in 7:
				p.ball(3 + k * 4.2, 25.6 + (k % 2), 2.6, 1.5, Color(0.55, 0.8, 0.95) if k % 2 else PLATE, 0, 0, 0, false)
		"motorcar":
			p.slab([8.4, 15, 12, 6.6, 21, 6.6, 25, 15], c, 1.8, 0.5); p.slab([10.8, 14, 13, 8.6, 16, 8.6, 16, 14], Color(0.62, 0.84, 0.95), 0.8, 0.3); p.slab([17.4, 14, 17.4, 8.6, 20, 8.6, 22.6, 14], Color(0.62, 0.84, 0.95), 0.8, 0.3)
			p.slab([2, 14.4, 28, 14, 30, 17, 30, 23, 2, 23], c, 2.0, 0.6); p.line([3, 19, 29, 19], c, 5); p.rod([1.6, 23, 30.4, 23], 1.8, 1.8, STEEL, SHINY)
			for x in [8.4, 23.6]:
				p.ball(x, 23.4, 4.8, 4.8, Color(0.14, 0.14, 0.16)); p.ball(x, 23.4, 2.6, 2.6, STEEL, SHINY, 0, 0, false)
			p.ball(28.8, 17, 1.4, 1.6, Color(1.0, 0.93, 0.6), 0.8); p.dots([3, 17, 3, 16], RED, 4); p.dots([17, 17, 18, 17], STEEL, 5)
		_:
			_shard(p, Vector2(16, 28), 9.0, 24.0, 0.0, c)
	return p.finish()


static func _rock(p: PixelArt, c: Color) -> void:
	p.slab([3, 22, 5, 13, 12, 6, 21, 5, 28, 12, 29.4, 21, 25, 27, 8, 27.6], c, 3.0, 0, 0.12)
	p.face([7, 13, 13, 7.4, 20, 7, 16, 13, 10, 16], c, 4.4, 0.12); p.face([20, 7, 26, 12.6, 22, 17, 16, 13], c, 3.4, 0.12); p.face([22, 17, 26, 13, 28, 21, 24, 25], c, 1.8, 0.12)
	p.crease([10, 16, 13, 21, 11, 25], -1.5); p.crease([22, 17, 20, 22], -1.3); p.dots([8, 14, 14, 9], c, 5)


static func _shard(p: PixelArt, foot: Vector2, wide: float, tall: float, lean: float, c: Color) -> void:
	var up := Vector2(0, -1).rotated(lean)
	var side := up.orthogonal() * wide * 0.5
	var tip := foot + up * tall
	var neck := foot + up * tall * 0.68
	var q := func(list: Array) -> Array:
		var out := []
		for v: Vector2 in list:
			out.append_array([v.x, v.y])
		return out
	var mid := foot + side * 0.25
	p.slab(q.call([foot - side * 0.7, neck - side, tip, neck + side, foot + side * 0.7]), c, 1.0, 0.5)
	p.face(q.call([foot - side * 0.6, neck - side * 0.9, neck - side * 0.1, mid - side * 0.35]), c, 2.0 if side.x < 0.0 else 4.6)
	p.face(q.call([mid, neck + side * 0.1, neck + side * 0.9, foot + side * 0.6]), c, 4.6 if side.x < 0.0 else 2.0)
	p.face(q.call([neck - side * 0.9, tip, neck]), c, 4.0)
	p.face(q.call([neck + side * 0.9, tip, neck]), c, 5.0 if side.x < 0.0 else 2.6)


static func _haft(p: PixelArt, x0: float, y0: float, x1: float, y1: float, bound: bool) -> void:
	p.rod([x0, y0, x1, y1], 3.4, 2.8, WOOD)
	var d := Vector2(x1 - x0, y1 - y0)
	if bound:
		var a := Vector2(x0, y0) + d * 0.02
		p.rod([a.x, a.y, a.x + d.x * 0.24, a.y + d.y * 0.24], 3.6, 3.6, Color(0.36, 0.2, 0.15))
		for k in 3:
			var s := Vector2(x0, y0) + d * (0.06 + k * 0.08)
			p.crease([s.x - 1, s.y - 1.4, s.x + 1, s.y], 1.4)
	else:
		p.crease([x0 + d.x * 0.15, y0 + d.y * 0.15, x0 + d.x * 0.45, y0 + d.y * 0.45], -1)


static func _fish(p: PixelArt, c: Color, id: String) -> void:
	p.slab([23, 15.6, 30, 8.6, 28.4, 16, 30, 23.6, 23, 17.4], c.darkened(0.12), 1.2)
	p.slab([11, 11, 16, 5.4, 21, 7, 21, 12], c.darkened(0.12), 1.2); p.slab([12, 20, 15, 25.6, 18, 20], c.darkened(0.12), 1.0)
	p.ball(14, 16, 11.8, 6.6, c, 0.5)
	if id in ["raw_fish", "silver_trout", "river_salmon", "golden_carp", "coelacanth"]:
		p.ball(13, 19.4, 8.6, 2.6, Color(0.9, 0.93, 0.95), 0, 0, 0, false)
		for k in 3:
			for j in 3:
				p.crease([12 + k * 4 - (j % 2) * 2, 12 + j * 2, 13 + k * 4 - (j % 2) * 2, 12 + j * 2], -1)
	else:
		var bar := Color(0.33, 0.17, 0.09) if id == "cooked_fish" else Color(0.55, 0.28, 0.12)
		for k in 4:
			p.line([10 + k * 4, 12, 8 + k * 4, 19], bar, 3)
	match id:      # each rare fish has its own markings
		"silver_trout":
			p.line([7, 16, 22, 16], Color(0.95, 0.55, 0.6), 3.4)
		"river_salmon":
			p.dots([11, 11, 14, 12, 17, 11, 20, 13, 13, 14, 18, 14], Color(0.3, 0.12, 0.14), 2)
		"golden_carp":
			p.slab([10, 11, 13, 3.4, 19, 4.4, 22, 11], c.lightened(0.15), 1.2, 0.5); p.rod([4, 18, 1.5, 22], 1.2, 0.8, c)
		"coelacanth":
			p.ball(18, 24, 3.0, 5.0, c.darkened(0.2), 0, 0, 0.5); p.ball(9, 24, 2.6, 4.6, c.darkened(0.2), 0, 0, 0.3)
			p.dots([10, 11, 13, 13, 16, 11, 19, 14, 12, 16, 16, 17, 20, 17, 21, 12], Color(0.85, 0.9, 0.95), 4)
	p.crease([8, 12, 9, 16, 8, 20], -1.5); p.dots([5, 14, 6, 14, 5, 15, 6, 15], Color(0.96, 0.96, 0.92), 4); p.dots([5, 15], Color(0.05, 0.05, 0.08), 1); p.crease([3, 18, 5, 18], -2)


static func _sword(p: PixelArt, id: String, m: Color) -> void:
	var guard := BRASS if m.s < 0.3 else m.darkened(0.35)
	var grip := Color(0.36, 0.2, 0.15)
	var gem := Color(0, 0, 0, 0)
	match id:
		"steel_sword":
			gem = Color(0.25, 0.5, 0.9)
		"dragon_blade":
			gem = Color(1.0, 0.85, 0.3)
			grip = Color(0.18, 0.12, 0.13)
		"lunar_blade":
			gem = Color(0.55, 0.8, 1.0)
			guard = Color(0.5, 0.55, 0.75)
			grip = Color(0.2, 0.22, 0.36)
	# The two sides of the blade catch the light differently.
	p.face([10, 19.6, 23, 5, 29, 3, 11.8, 21.4], m, 4.4)
	p.face([11.8, 21.4, 29, 3, 27, 9, 13.4, 23], m, 2.4)
	p.line([13, 19, 27, 4], m, 5)
	if id == "dragon_blade":
		for q in [[17, 11, 14, 8, 20, 9], [21, 7, 19, 3.4, 24, 5.4], [21, 15, 25, 17, 23, 12]]:
			p.face(q, Color(1.0, 0.72, 0.2), 4)
	elif id == "lunar_blade":
		p.dots([15, 17, 19, 13, 23, 9], Color.WHITE, 5); p.dots([26, 14, 10, 8, 29, 11], Color(0.8, 0.9, 1.0), 5)
	elif id == "bronze_sword":
		p.crease([14, 19, 22, 10], -1)
	p.rod([4.6, 27.8, 11, 21.4], 3.2, 3.2, grip); p.crease([5, 26, 7, 28], 1.4); p.crease([7, 24, 9, 26], 1.4)
	p.rod([6.4, 17.2, 15.4, 26], 3.2, 3.2, guard, SHINY); p.ball(6.2, 17, 1.9, 1.9, guard, SHINY); p.ball(15.6, 26.2, 1.9, 1.9, guard, SHINY)
	p.ball(4, 28.4, 2.4, 2.4, guard, SHINY)
	if gem.a > 0.0:
		p.ball(11, 21.6, 1.8, 1.8, gem, 1.0)


static func _chest(p: PixelArt, id: String, m: Color) -> void:
	var body := [8, 5, 12.6, 4, 16, 7, 19.4, 4, 24, 5, 28.6, 9, 26, 15, 24.6, 14, 25, 28, 7, 28, 7.4, 14, 6, 15, 3.4, 9]
	match id:
		"tusker_cloak":
			p.slab([8, 6, 24, 6, 29, 28, 24, 26.6, 20, 29.4, 16, 26.8, 12, 29.4, 8, 26.6, 3, 28], m, 2.6, 0, 0.22); p.crease([12, 13, 9, 26], -1.4); p.crease([20, 13, 23, 26], -1.4); p.crease([16, 14, 16, 26], -1.2)
			for k in 7:
				p.ball(8 + k * 2.7, 8 + 2.4 * sin(k * PI / 6.0), 2.8, 2.6, Color(0.78, 0.66, 0.5), 0, 0.3)
			p.rod([13, 12, 10, 14, 10.6, 18], 2.2, 1.0, BONE); p.rod([19, 12, 22, 14, 21.4, 18], 2.2, 1.0, BONE); p.ball(16, 12, 2.0, 2.0, BRASS, SHINY)
		"wool_coat":
			p.slab([3, 9, 8, 5, 24, 5, 29, 9, 29, 22, 25, 22, 25, 29, 7, 29, 7, 22, 3, 22], m, 2.4, 0, 0.1); p.crease([7, 12, 7, 22], -2); p.crease([24, 12, 24, 22], -2); p.crease([16, 10, 16, 28], -2)
			p.rod([10, 5, 13, 9, 19, 9, 22, 5], 4.4, 4.4, Color(0.95, 0.93, 0.87), 0, 0.2); p.dots([18, 14, 18, 18, 18, 22], BRASS, 5); p.rod([3.4, 22, 7, 22], 2.8, 2.8, Color(0.95, 0.93, 0.87)); p.rod([25, 22, 28.6, 22], 2.8, 2.8, Color(0.95, 0.93, 0.87))
		"hide_vest":
			p.slab(body, m, 2.4, 0, 0.16); p.slab([12.6, 4, 16, 7, 19.4, 4, 18, 14, 16, 16, 14, 14], Color(0.22, 0.15, 0.11), 0.5); p.crease([16, 16, 16, 27], -2)
			for k in 3:
				p.line([14, 17 + k * 4, 17, 18 + k * 4], CORD, 4)
			for k in 6:
				p.ball(8 + k * 3.2, 28, 1.9, 1.4, Color(0.88, 0.78, 0.6), 0, 0.3, 0, false)
		"lunar_suit":
			p.slab([3, 10, 8, 6, 24, 6, 29, 10, 29, 23, 24.6, 23, 24, 29, 8, 29, 7.4, 23, 3, 23], m, 2.6, 0.2); p.crease([7, 13, 7, 23], -1.4); p.crease([24, 13, 24, 23], -1.4)
			p.ball(16, 6.8, 7.0, 3.4, STEEL, SHINY); p.ball(16, 6.8, 4.8, 1.8, Color(0.12, 0.14, 0.2), 0, 0, 0, false); p.slab([10.4, 13.4, 21.6, 13.4, 21.6, 21, 10.4, 21], Color(0.5, 0.55, 0.65), 1.2, 0.3)
			p.dots([13, 16, 13, 17], RED, 4); p.dots([16, 16, 16, 17], Color(0.3, 0.9, 0.5), 4); p.line([18, 16, 20, 16], Color(0.4, 0.8, 1.0), 5); p.line([18, 18, 20, 18], Color(0.4, 0.8, 1.0), 4); p.line([3, 20, 6, 20], Color(0.95, 0.5, 0.15), 3); p.line([25, 20, 28, 20], Color(0.95, 0.5, 0.15), 3)
		_:
			p.slab(body, m, 2.4, SHINY); p.ball(6, 9.6, 4.0, 4.4, m.lightened(0.05), SHINY, 0, 0.5); p.ball(26, 9.6, 4.0, 4.4, m.lightened(0.05), SHINY, 0, -0.5)
			p.crease([10, 15, 13, 17, 16, 15, 19, 17, 22, 15], -1.6); p.crease([16, 9, 16, 24], -1); p.crease([17, 9, 17, 24], 1)
			for y in [19, 22]:
				p.crease([9, y, 23, y], -1.4); p.crease([9, y + 1, 14, y + 1], 1)
			p.crease([12, 7, 16, 9, 20, 7], 1.4)
			p.slab([7, 25.4, 25, 25.4, 25, 28.4, 7, 28.4], Color(0.36, 0.2, 0.15), 0.8); p.slab([14, 25, 18, 25, 18, 28.8, 14, 28.8], BRASS, 0.9, SHINY)
			if id == "knight_shield":
				p.ball(16, 14.6, 4.6, 4.6, Color(0.15, 0.13, 0.12))
				for k in 8:
					p.ball(16 + cos(k * PI / 4) * 3.2, 14.6 + sin(k * PI / 4) * 3.2, 1.0, 1.0, BRASS, 0, 0, 0, false)
				p.ball(16, 14.6, 2.0, 2.0, Color(0.35, 0.85, 1.0), 1.0)
			elif id == "steel_cuirass":
				p.face([16, 9.4, 19, 13, 16, 17.4, 13, 13], Color(0.22, 0.4, 0.75), 3)


## Long guns lie from bottom left to top right.
static func _gun(p: PixelArt, id: String, c: Color) -> void:
	match id:
		"assault_rifle":
			p.rod([20, 12, 29, 3], 1.8, 1.8, GUNMETAL, SHINY); p.slab([2.6, 24, 7, 19, 11, 22, 6, 28.6], c.lightened(0.12), 1.4, 0.4); p.slab([8, 20, 18, 9, 22.6, 13, 12, 24], c.lightened(0.08), 1.6, 0.6)
			p.slab([13.6, 21.4, 17, 18, 21.4, 24, 18.6, 27.4], GUNMETAL, 1.2, 0.5); p.slab([9.6, 23, 12, 21.4, 13, 27, 10, 28], c, 1.0); p.slab([18.4, 9, 21, 6.4, 25, 10, 22, 13], GUNMETAL, 1.0, 0.4); p.rod([12, 12.6, 16, 8.6], 2.6, 2.6, GUNMETAL, SHINY); p.dots([25, 4, 26, 4], GUNMETAL, 3)
		"plasma_rifle":
			p.slab([2.6, 24, 8, 18, 12, 21, 6, 28.6], Color(0.82, 0.85, 0.92), 1.4, 0.4); p.slab([8, 19, 19, 7, 25, 12, 13, 24], Color(0.86, 0.89, 0.95), 1.8, 0.5); p.rod([12, 18, 21, 9.4], 3.0, 3.0, c, 1.0)
			for k in 3:
				p.rod([20 + k * 2.4, 7.4 - k * 2.0, 24.4 + k * 1.8, 11 - k * 2.0], 1.4, 1.4, GUNMETAL, SHINY)
			p.ball(28.4, 3.6, 2.4, 2.4, c, 1.0); p.slab([11, 22.4, 14, 20, 16, 26, 13, 27.6], GUNMETAL, 1.0, 0.4)
		_:
			var gold := BRASS if id != "rifle" else STEEL
			p.rod([12, 19.4, 29, 2.6], 2.0, 1.8, GUNMETAL.lightened(0.08), SHINY)
			p.rod([10, 22, 23.4, 9.4], 3.0, 2.4, c, 0.2); p.slab([2, 25, 9.6, 18.4, 12.6, 21, 5.4, 29.8], c, 1.6, 0.2); p.line([2, 25, 5, 29], gold, 3)
			p.rod([13.4, 21.6, 14.6, 24, 12, 25.4, 10.4, 23.8], 1.2, 1.2, gold)
			if id == "musket":
				p.slab([10, 16.6, 13, 14, 15, 17, 12.4, 19], BRASS, 1.0, SHINY); p.rod([11.6, 15.4, 9.6, 12.4], 1.6, 1.4, STEEL, SHINY); p.dots([19, 13, 24, 8, 20, 14, 25, 9], BRASS, 5)
			elif id == "repeater":
				p.slab([10.6, 18, 15.4, 13, 18.4, 16, 13.4, 21], BRASS, 1.2, SHINY); p.rod([14.4, 20.4, 18, 23.4, 14, 27, 11, 24.4], 1.4, 1.4, BRASS, SHINY); p.rod([18, 15.6, 27, 6.6], 1.6, 1.6, GUNMETAL, SHINY)
			else:
				p.rod([9.4, 14.6, 16.4, 8], 3.0, 3.0, GUNMETAL, SHINY); p.ball(17, 7.6, 1.9, 1.9, Color(0.5, 0.8, 0.95), 1.0); p.rod([13, 15.4, 10.8, 18.4], 1.4, 1.4, STEEL, SHINY); p.rod([14.4, 17.4, 17.4, 19.8], 1.4, 1.4, STEEL, SHINY); p.ball(17.8, 20.2, 1.3, 1.3, STEEL, SHINY)
