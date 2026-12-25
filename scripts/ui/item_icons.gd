class_name ItemIcons
extends RefCounted
## A pixel art picture of every item, painted in code (no image files) in the item's own colours: see ItemPixels.
## Call draw() from any _draw(), or use an ItemIcon control.

## Background for filled bag and chest slots: light enough that dark items (coal, flint) still show.
const SLOT_BG := Color(0.3, 0.28, 0.25)

## Metal colours for tools, weapons and armour, by the first word of the id.
const MATERIALS := {
	"flint": Color(0.34, 0.36, 0.4), "stone": Color(0.6, 0.6, 0.62), "bronze": Color(0.82, 0.58, 0.26),
	"iron": Color(0.55, 0.56, 0.6), "steel": Color(0.78, 0.82, 0.88), "hide": Color(0.62, 0.45, 0.3),
	"wooden": Color(0.55, 0.36, 0.2),
}

## Which picture each item uses (items not listed get a plain crystal in their colour).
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
	"tusker_cloak": "chest", "knight_shield": "chest", "weaver_boots": "legs", "warden_crown": "crown", "bull_hammer": "hammer", "steam_fist": "fist",
	"dragon_blade": "sword", "storm_spear": "spear", "plasma_rifle": "gun",
	"carrot_seeds": "seeds", "pumpkin_seeds": "seeds", "corn_seeds": "seeds", "carrot": "carrot", "potato": "potato", "pumpkin": "pumpkin", "corn": "corn",
	"egg": "egg", "milk": "jug", "wool": "wool", "wool_coat": "chest", "roast_potato": "potato", "carrot_soup": "bowl", "meat_stew": "bowl", "omelette": "omelette", "cheese": "cheese",
	"corn_bread": "loaf", "pumpkin_pie": "pie", "cake": "cake", "feast": "feast", "raft": "raft", "sail_boat": "sail_boat", "motor_boat": "motor_boat", "motorcar": "motorcar",
	"moonstone": "crystal", "helium": "canister", "lunar_blade": "sword", "lunar_suit": "chest",
	"silver_trout": "fish", "river_salmon": "fish", "golden_carp": "fish", "coelacanth": "fish", "grilled_trout": "fish_plate", "salmon_supper": "fish_plate", "pearl": "pearl",
	"sage": "herb", "firebloom": "bloom", "moonbell": "bell", "glow_cap": "mushroom",
	"potion_healing": "potion", "potion_swift": "potion", "potion_might": "potion", "potion_stone": "potion", "potion_breath": "potion", "potion_luck": "potion", "potion_sight": "potion",
	"silicon": "wafer", "processor": "chip", "light_alloy": "plate", "rocket_fuel": "canister",
}

## Flecks shown in ore rocks.
const ORE_FLECK := {"copper_ore": Color(0.85, 0.5, 0.25), "tin_ore": Color(0.85, 0.88, 0.92), "iron_ore": Color(0.7, 0.32, 0.22)}


static func shape_of(id: String) -> String:
	return SHAPES.get(id, "gem")


static func material_colour(id: String) -> Color:
	var first := id.split("_")[0]
	return MATERIALS.get(first, ItemDB.colour(id))


## Each picture is painted once (see ItemPixels), then blown up with hard edges so it stays crisp in any slot.
const SCALE := 4
static var _images := {}
static var _cache := {}
static var _lock := Mutex.new()


## Paints every picture ahead of time, so opening the bag never has to wait. Safe on a worker thread.
static func prepare() -> void:
	for id in ItemDB.ITEMS:
		pixel_image(id)


## Draws item id as pixel art into the square that fits inside r.
static func draw(ci: CanvasItem, id: String, r: Rect2) -> void:
	var side := minf(r.size.x, r.size.y)
	var box := Rect2(r.position + (r.size - Vector2(side, side)) * 0.5, Vector2(side, side))
	ci.draw_texture_rect(texture(id), box, false)


## The pixel picture of an item (made once, then kept).
static func texture(id: String) -> ImageTexture:
	if not _cache.has(id):
		var img: Image = pixel_image(id).duplicate()
		img.resize(PixelArt.N * SCALE, PixelArt.N * SCALE, Image.INTERPOLATE_NEAREST)
		_cache[id] = ImageTexture.create_from_image(img)
	return _cache[id]


## The picture at its true size.
static func pixel_image(id: String) -> Image:
	_lock.lock()
	var img: Image = _images.get(id)
	_lock.unlock()
	if img == null:
		img = ItemPixels.paint(id, shape_of(id), ItemDB.colour(id), material_colour(id))
		_lock.lock()
		_images[id] = img
		_lock.unlock()
	return img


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
