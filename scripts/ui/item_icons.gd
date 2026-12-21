class_name ItemIcons
extends RefCounted
## Little pictures of every item, drawn from simple shapes (no image files), in the item's own colours.
## Call draw() from any _draw(), or use an ItemIcon control. Shapes are laid out on a 1 x 1 square.

const OUTLINE := Color(0.06, 0.05, 0.04, 0.85)
const OUTLINE_PX := Color(0.08, 0.06, 0.05)
## Background for filled bag and chest slots: light enough that dark items (coal, flint) still show.
const SLOT_BG := Color(0.3, 0.28, 0.25)
const HANDLE := Color(0.52, 0.34, 0.18)
const BONE := Color(0.93, 0.9, 0.82)
const LEAF := Color(0.3, 0.6, 0.25)

## Metal colours for tools, weapons and armour, by the first word of the id.
const MATERIALS := {
	"flint": Color(0.34, 0.36, 0.4), "stone": Color(0.6, 0.6, 0.62), "bronze": Color(0.82, 0.58, 0.26),
	"iron": Color(0.55, 0.56, 0.6), "steel": Color(0.78, 0.82, 0.88), "hide": Color(0.62, 0.45, 0.3),
	"wooden": Color(0.55, 0.36, 0.2),
}

## Which picture each item uses (items not listed get a plain gem with their colour).
const SHAPES := {
	"stick": "stick", "flint": "flint", "fiber": "fiber", "log": "log", "stone": "rock",
	"berries": "berries", "wheat_seeds": "seeds", "wheat": "wheat",
	"raw_fish": "fish", "cooked_fish": "fish", "burnt_fish": "fish",
	"flatbread": "flatbread", "bread": "loaf", "flour": "sack", "cement": "sack", "asphalt": "block",
	"flint_axe": "axe", "stone_axe": "axe", "bronze_axe": "axe", "iron_axe": "axe", "steel_axe": "axe",
	"flint_pick": "pick", "stone_pick": "pick", "bronze_pick": "pick", "iron_pick": "pick", "steel_pick": "pick",
	"fishing_spear": "spear", "flint_spear": "spear", "digging_stick": "digging_stick", "fishing_net": "net",
	"wooden_club": "club", "stone_club": "club",
	"bronze_sword": "sword", "iron_sword": "sword", "steel_sword": "sword",
	"hide_hood": "helm", "bronze_helm": "helm", "iron_helm": "helm", "steel_helm": "helm",
	"hide_vest": "chest", "bronze_cuirass": "chest", "iron_cuirass": "chest", "steel_cuirass": "chest",
	"hide_leggings": "legs", "bronze_greaves": "legs", "iron_greaves": "legs", "steel_greaves": "legs",
	"campfire": "campfire", "farm_plot": "farm_plot",
	"ember_shard": "crystal", "rune_shard": "crystal",
	"raw_meat": "meat", "cooked_meat": "meat", "hide": "pelt",
	"copper_ore": "ore", "tin_ore": "ore", "iron_ore": "ore", "coal": "lumps", "charcoal": "lumps",
	"clay": "clay", "brick": "brick",
	"copper_bar": "ingot", "tin_bar": "ingot", "bronze_bar": "ingot", "iron_bar": "ingot", "steel_bar": "ingot",
	"coin": "coin", "clockwork_gear": "gear", "steel_plate": "plate", "piston": "piston",
	"copper_wire": "wire", "magnet": "magnet", "glass": "glass", "circuit_board": "circuit",
	"bow": "bow", "arrow": "arrow", "gunpowder": "sack", "musket_ball": "balls", "cartridge": "cartridge",
	"musket": "gun", "rifle": "gun", "repeater": "gun", "assault_rifle": "gun",
	"silicon": "wafer", "processor": "chip", "light_alloy": "plate", "rocket_fuel": "canister",
}

## Flecks shown in ore rocks.
const ORE_FLECK := {"copper_ore": Color(0.85, 0.5, 0.25), "tin_ore": Color(0.85, 0.88, 0.92), "iron_ore": Color(0.7, 0.32, 0.22)}


static func shape_of(id: String) -> String:
	return SHAPES.get(id, "gem")


static func material_colour(id: String) -> Color:
	var first := id.split("_")[0]
	return MATERIALS.get(first, ItemDB.colour(id))


## Pixel pictures: each item is painted once onto a PIXELS x PIXELS grid, outlined and shaded,
## then blown up SCALE times with hard edges so it stays crisp in any slot.
const PIXELS := 20
const SCALE := 5
static var _cache := {}


## Draws item id as pixel art into the square that fits inside r.
static func draw(ci: CanvasItem, id: String, r: Rect2) -> void:
	var side := minf(r.size.x, r.size.y)
	var box := Rect2(r.position + (r.size - Vector2(side, side)) * 0.5, Vector2(side, side))
	ci.draw_texture_rect(texture(id), box, false)


## Draws item id with smooth shapes instead of pixels (kept for very large pictures).
static func draw_smooth(ci: CanvasItem, id: String, r: Rect2) -> void:
	var side := minf(r.size.x, r.size.y)
	var box := Rect2(r.position + (r.size - Vector2(side, side)) * 0.5, Vector2(side, side))
	_paint(_Pen.new(ci, box), id)


## The pixel picture of an item (made once, then kept).
static func texture(id: String) -> ImageTexture:
	if not _cache.has(id):
		var img := pixel_image(id)
		img.resize(PIXELS * SCALE, PIXELS * SCALE, Image.INTERPOLATE_NEAREST)
		_cache[id] = ImageTexture.create_from_image(img)
	return _cache[id]


## The picture at its true size, PIXELS x PIXELS.
static func pixel_image(id: String) -> Image:
	var r := _Raster.new(PIXELS)
	_paint(r, id)
	r.finish()
	return r.img


static func _paint(p, id: String) -> void:
	var c := ItemDB.colour(id)
	var m := material_colour(id)
	match shape_of(id):
		"stick":
			p.line([Vector2(0.2, 0.82), Vector2(0.8, 0.18)], 0.09, c)
			p.line([Vector2(0.5, 0.5), Vector2(0.66, 0.56)], 0.05, c)
		"flint":
			p.poly([Vector2(0.2, 0.62), Vector2(0.38, 0.22), Vector2(0.7, 0.18), Vector2(0.84, 0.5), Vector2(0.6, 0.82), Vector2(0.3, 0.8)], c)
			p.poly([Vector2(0.4, 0.3), Vector2(0.66, 0.26), Vector2(0.56, 0.5)], c.lightened(0.35), false)
		"fiber":
			for k in 4:
				var x := 0.3 + k * 0.13
				p.line([Vector2(x, 0.85), Vector2(x - 0.04, 0.55), Vector2(x + 0.06, 0.18)], 0.045, c.darkened(0.1 * k))
		"log":
			p.rect(Rect2(0.12, 0.34, 0.66, 0.34), c)
			p.circle(Vector2(0.78, 0.51), 0.17, c.lightened(0.35))
			p.ring(Vector2(0.78, 0.51), 0.09, c.darkened(0.2), 0.025)
			p.line([Vector2(0.2, 0.45), Vector2(0.6, 0.45)], 0.025, c.darkened(0.25))
		"rock":
			_rock(p, c)
		"ore":
			_rock(p, Color(0.5, 0.5, 0.52))
			var f: Color = ORE_FLECK.get(id, c)
			for q in [Vector2(0.38, 0.45), Vector2(0.58, 0.38), Vector2(0.52, 0.62), Vector2(0.68, 0.56)]:
				p.circle(q, 0.06, f)
		"lumps":
			p.poly([Vector2(0.18, 0.7), Vector2(0.28, 0.48), Vector2(0.48, 0.5), Vector2(0.5, 0.78)], c)
			p.poly([Vector2(0.45, 0.45), Vector2(0.6, 0.24), Vector2(0.8, 0.36), Vector2(0.76, 0.62), Vector2(0.52, 0.66)], c)
			p.poly([Vector2(0.52, 0.8), Vector2(0.6, 0.66), Vector2(0.82, 0.68), Vector2(0.78, 0.84)], c.lightened(0.15))
			if id == "charcoal":   # burnt wood: show the grain
				p.line([Vector2(0.5, 0.36), Vector2(0.72, 0.42)], 0.02, Color(0.45, 0.32, 0.2), false)
				p.line([Vector2(0.24, 0.62), Vector2(0.44, 0.64)], 0.02, Color(0.45, 0.32, 0.2), false)
		"berries":
			p.poly([Vector2(0.5, 0.3), Vector2(0.7, 0.12), Vector2(0.78, 0.22), Vector2(0.58, 0.36)], LEAF)
			for q in [Vector2(0.38, 0.5), Vector2(0.6, 0.52), Vector2(0.48, 0.7)]:
				p.circle(q, 0.15, c)
				p.circle(q + Vector2(-0.05, -0.05), 0.04, c.lightened(0.5), false)
		"seeds":
			for q in [Vector2(0.35, 0.4), Vector2(0.6, 0.35), Vector2(0.45, 0.62), Vector2(0.68, 0.6)]:
				p.ellipse(q, Vector2(0.1, 0.07), c)
		"wheat":
			for k in 3:
				var x := 0.35 + k * 0.15
				p.line([Vector2(x, 0.88), Vector2(x, 0.4)], 0.035, c.darkened(0.2))
				for j in 3:
					p.ellipse(Vector2(x, 0.18 + j * 0.09), Vector2(0.05, 0.07), c)
		"fish":
			p.poly([Vector2(0.72, 0.5), Vector2(0.9, 0.32), Vector2(0.9, 0.68)], c.darkened(0.15))
			p.ellipse(Vector2(0.45, 0.5), Vector2(0.32, 0.18), c)
			p.poly([Vector2(0.38, 0.33), Vector2(0.52, 0.22), Vector2(0.58, 0.35)], c.darkened(0.15))
			p.circle(Vector2(0.25, 0.46), 0.035, OUTLINE, false)
		"flatbread":
			p.ellipse(Vector2(0.5, 0.55), Vector2(0.36, 0.22), c)
			for q in [Vector2(0.38, 0.5), Vector2(0.55, 0.6), Vector2(0.62, 0.47)]:
				p.circle(q, 0.03, c.darkened(0.3), false)
		"loaf":
			p.poly([Vector2(0.14, 0.72), Vector2(0.18, 0.46), Vector2(0.32, 0.32), Vector2(0.5, 0.28), Vector2(0.68, 0.32), Vector2(0.82, 0.46), Vector2(0.86, 0.72)], c)
			for k in 3:
				p.line([Vector2(0.32 + k * 0.16, 0.36), Vector2(0.4 + k * 0.16, 0.5)], 0.03, c.darkened(0.3))
		"sack":
			p.poly([Vector2(0.25, 0.85), Vector2(0.2, 0.5), Vector2(0.35, 0.28), Vector2(0.65, 0.28), Vector2(0.8, 0.5), Vector2(0.75, 0.85)], c)
			p.poly([Vector2(0.38, 0.28), Vector2(0.42, 0.14), Vector2(0.58, 0.14), Vector2(0.62, 0.28)], c.darkened(0.15))
			p.line([Vector2(0.36, 0.28), Vector2(0.64, 0.28)], 0.04, HANDLE)
		"block":
			p.poly([Vector2(0.18, 0.4), Vector2(0.5, 0.26), Vector2(0.82, 0.4), Vector2(0.5, 0.54)], c.lightened(0.25))
			p.poly([Vector2(0.18, 0.4), Vector2(0.5, 0.54), Vector2(0.5, 0.82), Vector2(0.18, 0.68)], c)
			p.poly([Vector2(0.5, 0.54), Vector2(0.82, 0.4), Vector2(0.82, 0.68), Vector2(0.5, 0.82)], c.darkened(0.2))
		"axe":
			p.line([Vector2(0.28, 0.88), Vector2(0.66, 0.16)], 0.08, HANDLE)
			p.poly([Vector2(0.52, 0.22), Vector2(0.78, 0.12), Vector2(0.86, 0.3), Vector2(0.8, 0.46), Vector2(0.6, 0.38)], m)
		"pick":
			p.line([Vector2(0.5, 0.9), Vector2(0.5, 0.24)], 0.08, HANDLE)
			p.poly([Vector2(0.12, 0.36), Vector2(0.3, 0.2), Vector2(0.5, 0.16), Vector2(0.7, 0.2), Vector2(0.88, 0.36), Vector2(0.68, 0.28), Vector2(0.5, 0.26), Vector2(0.32, 0.28)], m)
		"spear":
			p.line([Vector2(0.2, 0.86), Vector2(0.7, 0.3)], 0.06, HANDLE)
			p.poly([Vector2(0.64, 0.3), Vector2(0.86, 0.14), Vector2(0.72, 0.38)], m)
		"digging_stick":
			p.line([Vector2(0.25, 0.85), Vector2(0.68, 0.28)], 0.08, HANDLE)
			p.poly([Vector2(0.63, 0.3), Vector2(0.82, 0.14), Vector2(0.72, 0.36)], HANDLE.darkened(0.2))
		"net":
			p.ring(Vector2(0.5, 0.48), 0.32, HANDLE, 0.05)
			for k in 3:
				var o := -0.16 + k * 0.16
				p.line([Vector2(0.5 + o, 0.2), Vector2(0.5 + o, 0.76)], 0.02, c.lightened(0.3))
				p.line([Vector2(0.22, 0.48 + o), Vector2(0.78, 0.48 + o)], 0.02, c.lightened(0.3))
			p.line([Vector2(0.5, 0.8), Vector2(0.5, 0.95)], 0.06, HANDLE)
		"club":
			p.poly([Vector2(0.24, 0.86), Vector2(0.32, 0.9), Vector2(0.8, 0.34), Vector2(0.62, 0.16)], HANDLE)
			p.circle(Vector2(0.72, 0.25), 0.15, m)
		"sword":
			p.poly([Vector2(0.36, 0.56), Vector2(0.78, 0.14), Vector2(0.86, 0.22), Vector2(0.44, 0.64)], m)
			p.line([Vector2(0.28, 0.52), Vector2(0.48, 0.72)], 0.06, _guard(m))
			p.line([Vector2(0.38, 0.62), Vector2(0.2, 0.8)], 0.07, HANDLE)
		"helm":
			p.poly([Vector2(0.18, 0.66), Vector2(0.22, 0.4), Vector2(0.36, 0.24), Vector2(0.5, 0.2), Vector2(0.64, 0.24), Vector2(0.78, 0.4), Vector2(0.82, 0.66)], m)
			p.rect(Rect2(0.14, 0.62, 0.72, 0.1), m.darkened(0.2))
			if not id.begins_with("hide"):
				p.rect(Rect2(0.46, 0.36, 0.08, 0.3), m.darkened(0.3), false)
		"chest":
			p.poly([Vector2(0.2, 0.3), Vector2(0.38, 0.18), Vector2(0.5, 0.26), Vector2(0.62, 0.18), Vector2(0.8, 0.3),
				Vector2(0.74, 0.46), Vector2(0.72, 0.86), Vector2(0.28, 0.86), Vector2(0.26, 0.46)], m)
			p.line([Vector2(0.5, 0.3), Vector2(0.5, 0.82)], 0.03, m.darkened(0.25))
		"legs":
			p.poly([Vector2(0.24, 0.16), Vector2(0.76, 0.16), Vector2(0.74, 0.88), Vector2(0.56, 0.88), Vector2(0.5, 0.42), Vector2(0.44, 0.88), Vector2(0.26, 0.88)], m)
			p.rect(Rect2(0.24, 0.16, 0.52, 0.08), m.darkened(0.25))
		"campfire":
			p.line([Vector2(0.18, 0.84), Vector2(0.82, 0.66)], 0.08, HANDLE)
			p.line([Vector2(0.18, 0.66), Vector2(0.82, 0.84)], 0.08, HANDLE.darkened(0.15))
			p.poly([Vector2(0.3, 0.72), Vector2(0.38, 0.4), Vector2(0.5, 0.14), Vector2(0.62, 0.4), Vector2(0.7, 0.72)], Color(1.0, 0.5, 0.12))
			p.poly([Vector2(0.4, 0.72), Vector2(0.46, 0.5), Vector2(0.5, 0.36), Vector2(0.54, 0.5), Vector2(0.6, 0.72)], Color(1.0, 0.85, 0.3), false)
		"farm_plot":
			p.rect(Rect2(0.14, 0.5, 0.72, 0.34), Color(0.42, 0.29, 0.18))
			for k in 3:
				var x := 0.3 + k * 0.2
				p.line([Vector2(x, 0.56), Vector2(x, 0.34)], 0.03, LEAF)
				p.ellipse(Vector2(x - 0.05, 0.36), Vector2(0.05, 0.03), LEAF, false)
		"crystal":
			p.poly([Vector2(0.5, 0.1), Vector2(0.74, 0.4), Vector2(0.6, 0.88), Vector2(0.4, 0.88), Vector2(0.26, 0.4)], c)
			p.poly([Vector2(0.5, 0.1), Vector2(0.56, 0.42), Vector2(0.5, 0.88), Vector2(0.4, 0.88), Vector2(0.26, 0.4)], c.lightened(0.3), false)
		"meat":
			p.line([Vector2(0.62, 0.6), Vector2(0.84, 0.82)], 0.08, BONE)
			p.circle(Vector2(0.86, 0.78), 0.05, BONE)
			p.circle(Vector2(0.8, 0.86), 0.05, BONE)
			p.ellipse(Vector2(0.42, 0.42), Vector2(0.28, 0.22), c)
		"pelt":
			p.poly([Vector2(0.3, 0.14), Vector2(0.5, 0.22), Vector2(0.7, 0.14), Vector2(0.76, 0.36), Vector2(0.88, 0.5), Vector2(0.74, 0.62),
				Vector2(0.7, 0.86), Vector2(0.5, 0.78), Vector2(0.3, 0.86), Vector2(0.26, 0.62), Vector2(0.12, 0.5), Vector2(0.24, 0.36)], c)
		"clay":
			p.ellipse(Vector2(0.5, 0.58), Vector2(0.34, 0.24), c)
			p.ellipse(Vector2(0.44, 0.5), Vector2(0.14, 0.07), c.lightened(0.25), false)
		"brick":
			p.poly([Vector2(0.14, 0.44), Vector2(0.62, 0.3), Vector2(0.86, 0.4), Vector2(0.38, 0.56)], c.lightened(0.2))
			p.poly([Vector2(0.14, 0.44), Vector2(0.38, 0.56), Vector2(0.38, 0.76), Vector2(0.14, 0.64)], c.darkened(0.1))
			p.poly([Vector2(0.38, 0.56), Vector2(0.86, 0.4), Vector2(0.86, 0.6), Vector2(0.38, 0.76)], c)
		"ingot":
			p.poly([Vector2(0.12, 0.66), Vector2(0.26, 0.4), Vector2(0.74, 0.4), Vector2(0.88, 0.66)], c)
			p.poly([Vector2(0.26, 0.4), Vector2(0.74, 0.4), Vector2(0.68, 0.3), Vector2(0.32, 0.3)], c.lightened(0.3))
			p.line([Vector2(0.3, 0.5), Vector2(0.5, 0.5)], 0.03, c.lightened(0.45))
		"coin":
			p.circle(Vector2(0.5, 0.5), 0.34, c)
			p.ring(Vector2(0.5, 0.5), 0.24, c.darkened(0.25), 0.035)
			p.circle(Vector2(0.42, 0.4), 0.06, c.lightened(0.5), false)
		"gear":
			var pts := PackedVector2Array()
			for k in 32:   # eight teeth
				var a := (k + 0.5) * TAU / 32.0
				var rr := 0.4 if (k % 4) < 2 else 0.3
				pts.append(Vector2(0.5, 0.5) + Vector2(cos(a), sin(a)) * rr)
			p.poly(Array(pts), c)
			p.circle(Vector2(0.5, 0.5), 0.12, c.darkened(0.5))
		"plate":
			for k in 2:
				var y := 0.62 - k * 0.18
				p.poly([Vector2(0.12, y), Vector2(0.4, y - 0.14), Vector2(0.88, y - 0.14), Vector2(0.6, y)], c.lightened(0.12 * k))
				p.rect(Rect2(0.12, y, 0.48, 0.05), c.darkened(0.3), false)
		"piston":
			p.rect(Rect2(0.3, 0.42, 0.4, 0.42), Color(0.5, 0.53, 0.58))
			p.rect(Rect2(0.3, 0.42, 0.4, 0.07), Color(0.7, 0.72, 0.76), false)
			p.rect(Rect2(0.3, 0.62, 0.4, 0.05), Color(0.35, 0.37, 0.4), false)
			p.rect(Rect2(0.45, 0.12, 0.1, 0.32), Color(0.8, 0.8, 0.84))
			p.circle(Vector2(0.5, 0.14), 0.07, Color(0.8, 0.8, 0.84))
		"wire":
			for k in 4:
				p.ring(Vector2(0.32 + k * 0.12, 0.5), 0.18, c.darkened(0.08 * k), 0.04)
		"magnet":
			p.arc(Vector2(0.5, 0.42), 0.24, PI, TAU, c, 0.14)
			p.line([Vector2(0.26, 0.42), Vector2(0.26, 0.72)], 0.14, c)
			p.line([Vector2(0.74, 0.42), Vector2(0.74, 0.72)], 0.14, c)
			p.rect(Rect2(0.19, 0.7, 0.14, 0.12), Color(0.85, 0.86, 0.9), false)
			p.rect(Rect2(0.67, 0.7, 0.14, 0.12), Color(0.85, 0.86, 0.9), false)
		"glass":
			p.rect(Rect2(0.22, 0.14, 0.56, 0.72), Color(0.7, 0.88, 0.96, 0.75))
			p.line([Vector2(0.32, 0.4), Vector2(0.48, 0.24)], 0.04, Color(1, 1, 1, 0.9))
			p.line([Vector2(0.34, 0.56), Vector2(0.6, 0.3)], 0.03, Color(1, 1, 1, 0.7))
		"circuit":
			p.rect(Rect2(0.14, 0.22, 0.72, 0.56), c)
			p.rect(Rect2(0.4, 0.38, 0.22, 0.22), Color(0.12, 0.12, 0.14), false)
			for q in [[Vector2(0.2, 0.3), Vector2(0.4, 0.3), Vector2(0.4, 0.4)], [Vector2(0.62, 0.5), Vector2(0.8, 0.5)], [Vector2(0.3, 0.7), Vector2(0.3, 0.5), Vector2(0.4, 0.5)], [Vector2(0.62, 0.42), Vector2(0.72, 0.32), Vector2(0.8, 0.32)]]:
				p.line(q, 0.025, Color(0.95, 0.8, 0.35), false)
		"bow":
			p.arc(Vector2(0.62, 0.5), 0.36, PI * 0.62, PI * 1.38, c, 0.07)
			p.line([Vector2(0.39, 0.22), Vector2(0.39, 0.78)], 0.015, Color(0.9, 0.86, 0.7), false)
			p.rect(Rect2(0.22, 0.44, 0.06, 0.12), HANDLE.darkened(0.3), false)
		"arrow":
			p.line([Vector2(0.2, 0.8), Vector2(0.74, 0.26)], 0.04, c)
			p.poly([Vector2(0.7, 0.22), Vector2(0.86, 0.14), Vector2(0.78, 0.3)], Color(0.3, 0.32, 0.36))
			p.poly([Vector2(0.18, 0.72), Vector2(0.22, 0.62), Vector2(0.3, 0.7), Vector2(0.26, 0.8)], Color(0.9, 0.9, 0.88))
		"balls":
			for q in [Vector2(0.36, 0.6), Vector2(0.62, 0.6), Vector2(0.49, 0.38)]:
				p.circle(q, 0.13, c)
				p.circle(q + Vector2(-0.04, -0.04), 0.035, c.lightened(0.5), false)
		"cartridge":
			for k in 3:
				var x := 0.28 + k * 0.22
				p.rect(Rect2(x - 0.07, 0.42, 0.14, 0.42), c)
				p.poly([Vector2(x - 0.07, 0.42), Vector2(x - 0.05, 0.26), Vector2(x, 0.16), Vector2(x + 0.05, 0.26), Vector2(x + 0.07, 0.42)], Color(0.78, 0.45, 0.25))
		"gun":
			_gun(p, id)
		"wafer":
			p.circle(Vector2(0.5, 0.5), 0.36, c)
			for k in 3:
				p.line([Vector2(0.24, 0.32 + k * 0.18), Vector2(0.76, 0.32 + k * 0.18)], 0.02, c.lightened(0.35), false)
			p.rect(Rect2(0.42, 0.12, 0.16, 0.06), c.darkened(0.3), false)
		"chip":
			for k in 4:
				var o := 0.27 + k * 0.15
				p.line([Vector2(o, 0.1), Vector2(o, 0.9)], 0.04, Color(0.85, 0.75, 0.4))
				p.line([Vector2(0.1, o), Vector2(0.9, o)], 0.04, Color(0.85, 0.75, 0.4))
			p.rect(Rect2(0.2, 0.2, 0.6, 0.6), c)
			p.rect(Rect2(0.34, 0.34, 0.32, 0.32), Color(0.4, 0.42, 0.46), false)
		"canister":
			p.rect(Rect2(0.26, 0.26, 0.48, 0.62), c)
			p.rect(Rect2(0.26, 0.5, 0.48, 0.1), Color(0.95, 0.95, 0.9), false)
			p.rect(Rect2(0.42, 0.12, 0.16, 0.14), Color(0.3, 0.3, 0.32))
		_:
			p.poly([Vector2(0.5, 0.16), Vector2(0.8, 0.5), Vector2(0.5, 0.84), Vector2(0.2, 0.5)], c)
			p.poly([Vector2(0.5, 0.16), Vector2(0.6, 0.5), Vector2(0.5, 0.84), Vector2(0.2, 0.5)], c.lightened(0.25), false)


## The cross-guard of a sword: bronze on grey blades, a darker shade on coloured ones.
static func _guard(m: Color) -> Color:
	return Color(0.82, 0.58, 0.26) if m.s < 0.3 else m.darkened(0.3)


## Long guns lie diagonally, barrel to the top right: wooden stocks for the old ones, black metal for the assault rifle.
static func _gun(p, id: String) -> void:
	var metal := Color(0.24, 0.25, 0.28)
	if id == "assault_rifle":
		p.poly([Vector2(0.12, 0.74), Vector2(0.22, 0.86), Vector2(0.34, 0.74), Vector2(0.26, 0.64)], metal)        # stock
		p.poly([Vector2(0.26, 0.64), Vector2(0.62, 0.3), Vector2(0.72, 0.4), Vector2(0.36, 0.74)], metal)          # body
		p.line([Vector2(0.66, 0.34), Vector2(0.88, 0.12)], 0.04, metal.darkened(0.3))                              # barrel
		p.poly([Vector2(0.44, 0.6), Vector2(0.52, 0.52), Vector2(0.66, 0.68), Vector2(0.58, 0.76)], metal.darkened(0.25))   # magazine
		return
	var wood: Color = ItemDB.colour(id)
	p.line([Vector2(0.34, 0.66), Vector2(0.9, 0.1)], 0.035, metal)                                                 # barrel
	p.poly([Vector2(0.1, 0.8), Vector2(0.2, 0.92), Vector2(0.4, 0.72), Vector2(0.66, 0.42), Vector2(0.6, 0.36), Vector2(0.34, 0.6)], wood)   # stock
	p.rect(Rect2(0.36, 0.56, 0.08, 0.08), Color(0.85, 0.66, 0.3) if id == "musket" else metal, false)              # lock
	if id == "repeater":
		p.line([Vector2(0.4, 0.66), Vector2(0.46, 0.76), Vector2(0.54, 0.7)], 0.025, Color(0.85, 0.66, 0.3), false)   # lever


static func _rock(p, c: Color) -> void:
	p.poly([Vector2(0.14, 0.72), Vector2(0.2, 0.44), Vector2(0.42, 0.26), Vector2(0.66, 0.28), Vector2(0.84, 0.48), Vector2(0.82, 0.74), Vector2(0.5, 0.82)], c)
	p.poly([Vector2(0.3, 0.42), Vector2(0.44, 0.32), Vector2(0.6, 0.34), Vector2(0.46, 0.46)], c.lightened(0.25), false)


## Puts a picture, a name and a count on a bag or chest slot button. The button keeps no text of its own.
static func fill_slot(b: Button, id: String, count: int, name_size: int) -> void:
	b.text = ""
	var icon := ItemIcon.new()
	icon.id = id
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.set_anchors_preset(Control.PRESET_FULL_RECT)
	icon.offset_top = 4
	icon.offset_bottom = -(name_size + 8)
	b.add_child(icon)
	var name := Label.new()
	name.text = ItemDB.item_name(id)
	name.add_theme_font_size_override("font_size", name_size)
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name.clip_text = true
	name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	name.offset_top = -(name_size + 8)
	name.offset_left = 4
	name.offset_right = -4
	b.add_child(name)
	if count > 1:
		var n := Label.new()
		n.text = str(count)
		n.add_theme_font_size_override("font_size", name_size + 2)
		n.add_theme_color_override("font_outline_color", Color.BLACK)
		n.add_theme_constant_override("outline_size", 6)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		n.mouse_filter = Control.MOUSE_FILTER_IGNORE
		n.set_anchors_preset(Control.PRESET_TOP_WIDE)
		n.offset_right = -8
		n.offset_top = 2
		b.add_child(n)


## Draws on a 1 x 1 square inside box, with outlines so pictures read on any background.
class _Pen:
	var ci: CanvasItem
	var box: Rect2

	func _init(c: CanvasItem, b: Rect2) -> void:
		ci = c
		box = b

	func at(q: Vector2) -> Vector2:
		return box.position + q * box.size

	func w(t: float) -> float:
		return maxf(1.0, t * box.size.x)

	func poly(points: Array, col: Color, outline := true) -> void:
		var pts := PackedVector2Array()
		for q in points:
			pts.append(at(q))
		ci.draw_colored_polygon(pts, col)
		if outline:
			var loop := pts.duplicate()
			loop.append(pts[0])
			ci.draw_polyline(loop, OUTLINE, w(0.02), true)

	func line(points: Array, thick: float, col: Color, outline := true) -> void:
		var pts := PackedVector2Array()
		for q in points:
			pts.append(at(q))
		if outline:
			ci.draw_polyline(pts, OUTLINE, w(thick + 0.04), true)
		ci.draw_polyline(pts, col, w(thick), true)

	func rect(r: Rect2, col: Color, outline := true) -> void:
		var rr := Rect2(at(r.position), r.size * box.size)
		ci.draw_rect(rr, col)
		if outline:
			ci.draw_rect(rr, OUTLINE, false, w(0.02))

	func circle(q: Vector2, rad: float, col: Color, outline := true) -> void:
		if outline:
			ci.draw_circle(at(q), w(rad + 0.02), OUTLINE)
		ci.draw_circle(at(q), w(rad), col)

	func ring(q: Vector2, rad: float, col: Color, thick: float) -> void:
		ci.draw_arc(at(q), w(rad), 0.0, TAU, 32, OUTLINE, w(thick + 0.03), true)
		ci.draw_arc(at(q), w(rad), 0.0, TAU, 32, col, w(thick), true)

	func arc(q: Vector2, rad: float, from: float, to: float, col: Color, thick: float) -> void:
		ci.draw_arc(at(q), w(rad), from, to, 24, OUTLINE, w(thick + 0.04), true)
		ci.draw_arc(at(q), w(rad), from, to, 24, col, w(thick), true)

	func ellipse(q: Vector2, radii: Vector2, col: Color, outline := true) -> void:
		var pts := []
		for k in 16:
			var a := k * TAU / 16.0
			pts.append(q + Vector2(cos(a) * radii.x, sin(a) * radii.y))
		poly(pts, col, outline)


## Paints the same shapes as _Pen, but onto whole pixels with no smoothing. finish() then adds a dark
## outline round everything and a light top-left / dark bottom-right edge, like hand-made pixel art.
class _Raster:
	var n: int
	var img: Image
	## Unit square -> pixels, leaving one pixel each side for the outline.
	var k: float

	func _init(size: int) -> void:
		n = size
		k = float(size - 2)
		img = Image.create(size, size, false, Image.FORMAT_RGBA8)
		img.fill(Color(0, 0, 0, 0))

	## Centre of pixel (x, y) in unit-square coordinates.
	func _u(x: int, y: int) -> Vector2:
		return Vector2((x + 0.5 - 1.0) / k, (y + 0.5 - 1.0) / k)

	func _put(x: int, y: int, col: Color) -> void:
		if x < 0 or y < 0 or x >= n or y >= n:
			return
		if col.a < 0.99:
			col = img.get_pixel(x, y).blend(col) if img.get_pixel(x, y).a > 0.0 else col
		img.set_pixel(x, y, Color(col.r, col.g, col.b, 1.0 if col.a > 0.4 else 0.0))

	func _cover(test: Callable, col: Color) -> void:
		for y in n:
			for x in n:
				if test.call(_u(x, y)):
					_put(x, y, col)

	## Half a pixel, in unit coordinates: the least a line or dot is drawn at.
	func _half() -> float:
		return 0.5 / k

	func poly(points: Array, col: Color, _outline := true) -> void:
		var pts := PackedVector2Array()
		for q in points:
			pts.append(q)
		_cover(func(u: Vector2) -> bool: return Geometry2D.is_point_in_polygon(u, pts), col)

	func line(points: Array, thick: float, col: Color, _outline := true) -> void:
		var r := maxf(thick * 0.5, _half())
		_cover(func(u: Vector2) -> bool:
			for i in points.size() - 1:
				if u.distance_to(Geometry2D.get_closest_point_to_segment(u, points[i], points[i + 1])) <= r:
					return true
			return false, col)

	func rect(rr: Rect2, col: Color, _outline := true) -> void:
		_cover(func(u: Vector2) -> bool: return rr.grow(0.001).has_point(u), col)

	func circle(q: Vector2, rad: float, col: Color, _outline := true) -> void:
		var r := maxf(rad, _half())
		_cover(func(u: Vector2) -> bool: return u.distance_to(q) <= r, col)

	func ring(q: Vector2, rad: float, col: Color, thick: float) -> void:
		var h := maxf(thick * 0.5, _half())
		_cover(func(u: Vector2) -> bool: return absf(u.distance_to(q) - rad) <= h, col)

	func arc(q: Vector2, rad: float, from: float, to: float, col: Color, thick: float) -> void:
		var h := maxf(thick * 0.5, _half())
		_cover(func(u: Vector2) -> bool:
			if absf(u.distance_to(q) - rad) > h:
				return false
			var a := fposmod((u - q).angle() - from, TAU)
			return a <= fposmod(to - from, TAU) + 0.05 or is_equal_approx(fposmod(to - from, TAU), 0.0), col)

	func ellipse(q: Vector2, radii: Vector2, col: Color, _outline := true) -> void:
		var rx := maxf(radii.x, _half())
		var ry := maxf(radii.y, _half())
		_cover(func(u: Vector2) -> bool:
			var d := (u - q) / Vector2(rx, ry)
			return d.length_squared() <= 1.0, col)

	func finish() -> void:
		var src := img.duplicate()
		var solid := func(x: int, y: int) -> bool:
			return x >= 0 and y >= 0 and x < n and y < n and src.get_pixel(x, y).a > 0.0
		for y in n:
			for x in n:
				if solid.call(x, y):
					var c: Color = src.get_pixel(x, y)
					if not solid.call(x - 1, y) or not solid.call(x, y - 1):
						img.set_pixel(x, y, c.lightened(0.22))
					elif not solid.call(x + 1, y) or not solid.call(x, y + 1):
						img.set_pixel(x, y, c.darkened(0.25))
				elif solid.call(x - 1, y) or solid.call(x + 1, y) or solid.call(x, y - 1) or solid.call(x, y + 1):
					img.set_pixel(x, y, OUTLINE_PX)
