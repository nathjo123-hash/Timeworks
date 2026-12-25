class_name BuildPieces
extends RefCounted
## Everything you can build in build mode.
## snap: "cell4" (4 m squares), "edge4" (edges of 4 m squares), "cell2" (2 m squares), "edge2".
## layer: pieces only clash with others on the same layer (and objects clash with walls).
## size: footprint x (along the piece) by z (depth), and height, in metres.

const PIECES := {
	"foundation": {"name": "Log floor", "snap": "cell4", "layer": "floor", "size": Vector3(4, 0.4, 4), "cost": {"log": 4}},
	"wall": {"name": "Wall", "snap": "edge4", "layer": "wall", "size": Vector3(4, 3, 0.3), "cost": {"log": 3, "stick": 2}},
	"doorway": {"name": "Doorway", "snap": "edge4", "layer": "wall", "size": Vector3(4, 3, 0.3), "cost": {"log": 2, "stick": 2}},
	"roof": {"name": "Roof", "snap": "cell4", "layer": "roof", "size": Vector3(4, 1.6, 4), "cost": {"stick": 4, "fiber": 6}, "needs_floor": true},
	"fence": {"name": "Fence", "snap": "edge2", "layer": "wall", "size": Vector3(2, 1, 0.15), "cost": {"stick": 2}},
	"chest": {"name": "Chest", "snap": "cell2", "layer": "object", "size": Vector3(1.0, 0.8, 0.7), "cost": {"log": 4}},
	"bed": {"name": "Bed", "snap": "cell2", "layer": "object", "size": Vector3(1.2, 0.4, 2.0), "cost": {"log": 2, "fiber": 6}},
	"totem": {"name": "Totem", "snap": "cell2", "layer": "object", "size": Vector3(0.7, 3.2, 0.7), "cost": {"log": 2, "stone": 2}},
	"fire_circle": {"name": "Fire circle", "snap": "cell4", "layer": "object", "size": Vector3(3.2, 0.8, 3.2), "cost": {"stone": 8, "log": 4}},
	"reed_basket": {"name": "Basket", "snap": "cell2", "layer": "object", "size": Vector3(0.9, 0.9, 0.9), "cost": {"fiber": 12, "stick": 4}},
	"stone_floor": {"name": "Stone floor", "snap": "cell4", "layer": "floor", "size": Vector3(4, 0.4, 4), "cost": {"stone": 8}},
	"stone_wall": {"name": "Stone wall", "snap": "edge4", "layer": "wall", "size": Vector3(4, 3, 0.4), "cost": {"stone": 10}},
	"library": {"name": "Library", "snap": "cell4", "layer": "object", "size": Vector3(3.6, 3.2, 3.6), "cost": {"brick": 12, "log": 10, "clay": 10}},
	"kiln": {"name": "Kiln", "snap": "cell2", "layer": "object", "size": Vector3(1.8, 2.0, 1.8), "cost": {"stone": 25, "clay": 10}},
	"furnace": {"name": "Bellows furnace", "snap": "cell2", "layer": "object", "size": Vector3(1.8, 2.2, 1.8), "cost": {"brick": 10, "stone": 15}},
	"anvil": {"name": "Anvil", "snap": "cell2", "layer": "object", "size": Vector3(1.2, 1.0, 0.8), "cost": {"bronze_bar": 4, "log": 2}},
	"blast_furnace": {"name": "Blast furnace", "snap": "cell2", "layer": "object", "size": Vector3(2.0, 3.2, 2.0), "cost": {"brick": 25, "stone": 20, "bronze_bar": 4}},
	"waterwheel": {"name": "Waterwheel", "snap": "cell4", "layer": "object", "size": Vector3(3.2, 3.4, 1.2), "cost": {"log": 20, "bronze_bar": 6, "fiber": 10}},
	"windmill": {"name": "Windmill", "snap": "cell4", "layer": "object", "size": Vector3(3.4, 6.0, 3.4), "cost": {"log": 25, "stone": 20, "fiber": 20, "brick": 10}},
	"castle_wall": {"name": "Castle wall", "snap": "edge4", "layer": "wall", "size": Vector3(4, 5, 0.8), "cost": {"stone": 14, "brick": 4}},
	"castle_gate": {"name": "Castle gate", "snap": "edge4", "layer": "wall", "size": Vector3(4, 5, 0.8), "cost": {"stone": 12, "brick": 6, "iron_bar": 2}},
	"castle_tower": {"name": "Castle tower", "snap": "cell4", "layer": "object", "size": Vector3(3.6, 8.0, 3.6), "cost": {"stone": 40, "brick": 12}},
	"market": {"name": "Market", "snap": "cell4", "layer": "object", "size": Vector3(3.6, 3.0, 2.4), "cost": {"log": 20, "stone": 10, "fiber": 12}},
	"track": {"name": "Track", "snap": "cell4", "layer": "track", "size": Vector3(4, 0.3, 4), "cost": {"iron_bar": 2, "log": 4}},
	"ore_cart": {"name": "Ore cart", "snap": "cell2", "layer": "object", "size": Vector3(1.8, 1.1, 1.2), "cost": {"steel_bar": 4, "clockwork_gear": 2, "log": 10}},
	"grand_exchange": {"name": "Grand Exchange", "snap": "cell4", "layer": "object", "size": Vector3(7.6, 5.0, 4.4), "cost": {"stone": 60, "brick": 30, "steel_bar": 4, "coin": 60}},
	"steam_engine": {"name": "Steam engine", "snap": "cell4", "layer": "object", "size": Vector3(2.4, 3.6, 2.4), "cost": {"steel_bar": 8, "brick": 15, "clockwork_gear": 4}},
	"foundry": {"name": "Foundry", "snap": "cell4", "layer": "object", "size": Vector3(3.0, 3.6, 2.6), "cost": {"brick": 30, "stone": 20, "steel_bar": 6}},
	"factory": {"name": "Factory", "snap": "cell4", "layer": "object", "size": Vector3(4.4, 4.0, 3.4), "cost": {"brick": 30, "steel_bar": 10, "clockwork_gear": 6}},
	"generator": {"name": "Generator", "snap": "cell4", "layer": "object", "size": Vector3(2.6, 2.8, 2.2), "cost": {"steel_plate": 6, "copper_wire": 20, "magnet": 2}},
	"power_pole": {"name": "Power pole", "snap": "cell2", "layer": "object", "size": Vector3(0.5, 5.0, 0.5), "cost": {"log": 4, "copper_wire": 4}},
	"street_lamp": {"name": "Street lamp", "snap": "cell2", "layer": "object", "size": Vector3(0.5, 3.6, 0.5), "cost": {"steel_bar": 1, "copper_wire": 2}},
	"concrete_floor": {"name": "Concrete floor", "snap": "cell4", "layer": "floor", "size": Vector3(4, 0.4, 4), "cost": {"cement": 4}},
	"concrete_wall": {"name": "Concrete wall", "snap": "edge4", "layer": "wall", "size": Vector3(4, 3, 0.3), "cost": {"cement": 5}},
	"road": {"name": "Road", "snap": "cell4", "layer": "floor", "size": Vector3(4, 0.4, 4), "cost": {"asphalt": 4}},
	"glass_wall": {"name": "Glass wall", "snap": "edge4", "layer": "wall", "size": Vector3(4, 3, 0.2), "cost": {"glass": 4, "steel_bar": 1}},
	"apartment_block": {"name": "Apartment block", "snap": "cell4", "layer": "object", "size": Vector3(3.8, 9.0, 3.8), "cost": {"cement": 30, "glass": 12, "steel_bar": 10}},
	"radio_mast": {"name": "Radio mast", "snap": "cell2", "layer": "object", "size": Vector3(1.0, 12.0, 1.0), "cost": {"steel_bar": 12, "circuit_board": 2}},
	"dirt_path": {"name": "Dirt path", "snap": "cell2", "layer": "path", "size": Vector3(2, 0.1, 2), "cost": {"stone": 1}},
	"cobble_path": {"name": "Cobbled path", "snap": "cell2", "layer": "path", "size": Vector3(2, 0.1, 2), "cost": {"stone": 3}},
	"town_zone": {"name": "Town zone", "snap": "cell4", "layer": "zone", "size": Vector3(4, 0.1, 4), "cost": {}},
	"factory_zone": {"name": "Factory zone", "snap": "cell4", "layer": "zone", "size": Vector3(4, 0.1, 4), "cost": {}},
	"belt": {"name": "Conveyor belt", "snap": "cell2", "layer": "object", "size": Vector3(2, 0.6, 2), "cost": {"steel_bar": 1, "fiber": 2}},
	"splitter": {"name": "Splitter", "snap": "cell2", "layer": "object", "size": Vector3(2, 1.0, 2), "cost": {"steel_bar": 3, "clockwork_gear": 1}},
	"merger": {"name": "Merger", "snap": "cell2", "layer": "object", "size": Vector3(2, 1.0, 2), "cost": {"steel_bar": 3, "clockwork_gear": 1}},
	"storage_container": {"name": "Storage container", "snap": "cell2", "layer": "object", "size": Vector3(1.8, 1.6, 1.8), "cost": {"steel_bar": 4, "log": 6}},
	"miner": {"name": "Miner", "snap": "cell2", "layer": "object", "size": Vector3(1.9, 3.0, 1.9), "cost": {"steel_bar": 6, "clockwork_gear": 4, "brick": 4}},
	"smelter": {"name": "Smelter", "snap": "cell2", "layer": "object", "size": Vector3(1.9, 2.4, 1.9), "cost": {"brick": 12, "steel_bar": 4}},
	"constructor": {"name": "Constructor", "snap": "cell2", "layer": "object", "size": Vector3(1.9, 2.0, 1.9), "cost": {"steel_bar": 6, "clockwork_gear": 4}},
	"assembler": {"name": "Assembler", "snap": "cell2", "layer": "object", "size": Vector3(1.9, 2.6, 1.9), "cost": {"steel_bar": 10, "clockwork_gear": 6}},
	"rocket": {"name": "Rocket", "snap": "cell4", "layer": "object", "size": Vector3(7.6, 16.0, 7.6), "cost": {"light_alloy": 30, "rocket_fuel": 20, "processor": 6, "cement": 20}},
	"hand_cart": {"name": "Hand cart", "snap": "cell2", "layer": "object", "size": Vector3(1.6, 0.9, 1.0), "cost": {"log": 8, "fiber": 6}},
	"animal_pen": {"name": "Animal pen", "snap": "cell4", "layer": "object", "size": Vector3(7.6, 1.2, 7.6), "cost": {"log": 14, "stick": 16, "fiber": 8}},
	"watchtower": {"name": "Watchtower", "snap": "cell4", "layer": "object", "size": Vector3(3.0, 6.2, 3.0), "cost": {"log": 18, "stone": 8, "fiber": 6}, "age": 2},
	# Furniture. "age" is when it opens (no research needed), "comfort" is what it adds to a home (see
	# Comfort), "turns" lets it face all four ways. Layer "hang" goes on a wall; "rug" lies under things.
	"fur_rug": {"name": "Fur rug", "snap": "cell2", "layer": "rug", "size": Vector3(1.8, 0.1, 1.8), "cost": {"hide": 4}, "age": 1, "comfort": 3, "turns": 4},
	"log_stool": {"name": "Log stool", "snap": "cell1", "layer": "object", "size": Vector3(0.6, 0.5, 0.6), "cost": {"log": 1}, "age": 1, "comfort": 1, "turns": 4},
	"low_table": {"name": "Low table", "snap": "cell1", "layer": "object", "size": Vector3(1.2, 0.5, 0.8), "cost": {"log": 3}, "age": 1, "comfort": 2, "turns": 4},
	"wall_torch": {"name": "Wall torch", "snap": "edge2", "layer": "hang", "size": Vector3(0.3, 0.7, 0.2), "cost": {"stick": 2, "fiber": 2}, "age": 1, "comfort": 2, "turns": 4},
	"curtains": {"name": "Curtains", "snap": "edge2", "layer": "hang", "size": Vector3(1.9, 1.7, 0.2), "cost": {"fiber": 12, "stick": 1}, "age": 2, "comfort": 3, "turns": 4},
	"window_wall": {"name": "Window wall", "snap": "edge4", "layer": "wall", "size": Vector3(4, 3, 0.3), "cost": {"log": 3, "stick": 4}, "age": 2, "turns": 4},
	"stone_window": {"name": "Stone window", "snap": "edge4", "layer": "wall", "size": Vector3(4, 3, 0.4), "cost": {"stone": 10, "log": 1}, "age": 3},
	"modern_window": {"name": "Big window", "snap": "edge4", "layer": "wall", "size": Vector3(4, 3, 0.3), "cost": {"cement": 3, "glass": 3}, "age": 8},
	"tile_roof": {"name": "Tiled roof", "snap": "cell4", "layer": "roof", "size": Vector3(4, 1.6, 4), "cost": {"log": 3, "brick": 6}, "needs_floor": true, "age": 3},
	"flat_roof": {"name": "Flat roof", "snap": "cell4", "layer": "roof", "size": Vector3(4, 0.6, 4), "cost": {"cement": 4, "steel_bar": 1}, "needs_floor": true, "age": 8},
	"bridge": {"name": "Bridge", "snap": "cell4", "layer": "floor", "size": Vector3(4, 0.4, 4), "cost": {"log": 6}},
	"cave_painting": {"name": "Rock painting", "snap": "edge2", "layer": "hang", "size": Vector3(1.2, 0.9, 0.1), "cost": {"stone": 2, "berries": 4}, "age": 1, "comfort": 2, "turns": 4},
	"house_plant": {"name": "House plant", "snap": "cell1", "layer": "object", "size": Vector3(0.6, 1.1, 0.6), "cost": {"clay": 2, "fiber": 4}, "age": 2, "comfort": 2, "turns": 4},
	"clay_pots": {"name": "Clay pots", "snap": "cell1", "layer": "object", "size": Vector3(0.8, 0.8, 0.7), "cost": {"clay": 6}, "age": 2, "comfort": 2, "turns": 4},
	"dining_table": {"name": "Table", "snap": "cell1", "layer": "object", "size": Vector3(1.6, 0.8, 0.8), "cost": {"log": 5}, "age": 2, "comfort": 3, "turns": 4},
	"chair": {"name": "Chair", "snap": "cell1", "layer": "object", "size": Vector3(0.6, 1.0, 0.6), "cost": {"log": 2, "hide": 1}, "age": 2, "comfort": 2, "turns": 4},
	"oil_lamp": {"name": "Oil lamp", "snap": "cell1", "layer": "object", "size": Vector3(0.4, 1.0, 0.4), "cost": {"clay": 3, "fiber": 2}, "age": 2, "comfort": 2, "turns": 4},
	"candle_stand": {"name": "Candle stand", "snap": "cell1", "layer": "object", "size": Vector3(0.5, 1.5, 0.5), "cost": {"iron_bar": 1, "fiber": 2}, "age": 3, "comfort": 3, "turns": 4},
	"shelf": {"name": "Wall shelf", "snap": "edge2", "layer": "hang", "size": Vector3(1.2, 0.6, 0.3), "cost": {"log": 3, "iron_bar": 1}, "age": 3, "comfort": 3, "turns": 4},
	"tapestry": {"name": "Tapestry", "snap": "edge2", "layer": "hang", "size": Vector3(1.4, 1.9, 0.1), "cost": {"fiber": 20, "berries": 6}, "age": 4, "comfort": 4, "turns": 4},
	"fireplace": {"name": "Fireplace", "snap": "cell1", "layer": "object", "size": Vector3(1.8, 2.4, 0.8), "cost": {"stone": 20, "brick": 8}, "age": 4, "comfort": 6, "turns": 4},
	"wardrobe": {"name": "Wardrobe", "snap": "cell1", "layer": "object", "size": Vector3(1.4, 2.1, 0.7), "cost": {"log": 10, "iron_bar": 1}, "age": 4, "comfort": 4, "turns": 4},
	"bookcase": {"name": "Bookcase", "snap": "cell1", "layer": "object", "size": Vector3(1.6, 2.2, 0.5), "cost": {"log": 12, "hide": 3}, "age": 5, "comfort": 5, "turns": 4},
	"grand_clock": {"name": "Grandfather clock", "snap": "cell1", "layer": "object", "size": Vector3(0.6, 2.2, 0.5), "cost": {"log": 8, "clockwork_gear": 2}, "age": 5, "comfort": 5, "turns": 4},
	"framed_picture": {"name": "Framed picture", "snap": "edge2", "layer": "hang", "size": Vector3(1.2, 0.9, 0.1), "cost": {"log": 2, "coin": 10}, "age": 5, "comfort": 4, "turns": 4},
	"armchair": {"name": "Armchair", "snap": "cell1", "layer": "object", "size": Vector3(1.1, 1.1, 0.8), "cost": {"hide": 6, "steel_bar": 1, "log": 3}, "age": 6, "comfort": 6, "turns": 4},
	"gas_lamp": {"name": "Gas lamp", "snap": "edge2", "layer": "hang", "size": Vector3(0.4, 0.6, 0.3), "cost": {"steel_bar": 1, "copper_bar": 1}, "age": 6, "comfort": 4, "turns": 4},
	"floor_lamp": {"name": "Electric lamp", "snap": "cell1", "layer": "object", "size": Vector3(0.6, 1.8, 0.6), "cost": {"steel_bar": 1, "copper_wire": 4}, "age": 7, "comfort": 5, "turns": 4},
	"radio": {"name": "Radio", "snap": "cell1", "layer": "object", "size": Vector3(0.9, 1.1, 0.5), "cost": {"log": 4, "copper_wire": 6, "magnet": 1}, "age": 7, "comfort": 5, "turns": 4},
	"sofa": {"name": "Sofa", "snap": "cell1", "layer": "object", "size": Vector3(1.8, 0.9, 0.8), "cost": {"hide": 8, "steel_bar": 2, "fiber": 10}, "age": 8, "comfort": 8, "turns": 4},
	"tv": {"name": "TV", "snap": "cell1", "layer": "object", "size": Vector3(1.6, 1.5, 0.5), "cost": {"glass": 4, "circuit_board": 2, "steel_plate": 1}, "age": 8, "comfort": 9, "turns": 4},
	"fridge": {"name": "Fridge", "snap": "cell1", "layer": "object", "size": Vector3(0.8, 1.9, 0.8), "cost": {"steel_plate": 4, "copper_wire": 6}, "age": 8, "comfort": 5, "turns": 4},
	"neon_sign": {"name": "Neon sign", "snap": "edge2", "layer": "hang", "size": Vector3(1.4, 0.8, 0.1), "cost": {"glass": 3, "copper_wire": 4}, "age": 8, "comfort": 6, "turns": 4},
	"arcade": {"name": "Arcade machine", "snap": "cell1", "layer": "object", "size": Vector3(0.8, 1.9, 0.8), "cost": {"circuit_board": 3, "glass": 3, "steel_plate": 2}, "age": 8, "comfort": 8, "turns": 4},
	"hologram": {"name": "Hologram globe", "snap": "cell1", "layer": "object", "size": Vector3(0.9, 1.8, 0.9), "cost": {"processor": 1, "glass": 4}, "age": 9, "comfort": 10, "turns": 4},
	"waystone": {"name": "Waystone", "snap": "cell2", "layer": "object", "size": Vector3(1.4, 2.6, 1.4), "cost": {"stone": 20, "ember_shard": 2}, "age": 2},
	"cauldron": {"name": "Cauldron", "snap": "cell2", "layer": "object", "size": Vector3(1.3, 1.3, 1.3), "cost": {"stone": 12, "clay": 8, "log": 4}, "age": 1},
	"caravan_post": {"name": "Caravan post", "snap": "cell4", "layer": "object", "size": Vector3(3.6, 2.8, 2.6), "cost": {"log": 24, "fiber": 16, "iron_bar": 2}, "age": 3},
	"trophy_wall": {"name": "Trophy shelf", "snap": "cell2", "layer": "object", "size": Vector3(1.9, 2.0, 0.5), "cost": {"log": 8, "stick": 4}, "age": 1, "turns": 4},
	# Tools rather than things: they shape the ground or colour what is already there.
	"flatten": {"name": "Flatten", "snap": "cell4", "layer": "tool", "size": Vector3(4, 0.1, 4), "cost": {}},
	"raise": {"name": "Raise ground", "snap": "cell4", "layer": "tool", "size": Vector3(4, 0.1, 4), "cost": {"stone": 2}},
	"paint": {"name": "Paint", "snap": "cell2", "layer": "tool", "size": Vector3(1, 0.1, 1), "cost": {}},
}

## Machines run recipes (see Smelting): you start them from the structure.
const MACHINES := ["kiln", "furnace", "blast_furnace", "anvil", "windmill", "foundry", "factory"]
## Pieces that must be built beside water, and how close the water has to be.
const NEEDS_WATER := ["waterwheel"]
const WATER_REACH := 7.0
## Where research happens. The fire circle serves the Stone Age; the library the Bronze Age.
const RESEARCH_BUILDINGS := ["fire_circle", "library"]

## Floors: roofs sit on them, pieces stand on them, they clear props underneath.
const ROOFS := ["roof", "tile_roof", "flat_roof"]
const FLOORS := ["bridge", "foundation", "stone_floor", "concrete_floor", "road"]
## Paths: flat tiles laid on the ground. Walking on a path or road is faster, by this much.
const PATHS := ["dirt_path", "cobble_path"]
const PATH_SPEED := {"dirt_path": 1.15, "cobble_path": 1.25, "road": 1.35}
## Zone markers: not buildings. Tapping Place marks the 4 m square (again to clear it). Homes stay out of
## factory zones, and once any town zone exists they only go up in town zones.
const ZONES := {"town_zone": "town", "factory_zone": "factory"}
## Pieces that clear trees and rocks from under themselves for good.
const CLEARS_PROPS := ["waystone", "cauldron", "caravan_post", "animal_pen", "watchtower", "fire_circle", "library", "kiln", "furnace", "blast_furnace", "anvil", "waterwheel", "hand_cart", "windmill", "castle_tower", "market", "track", "ore_cart", "grand_exchange", "steam_engine", "foundry", "factory", "generator", "apartment_block", "smelter", "constructor", "assembler", "rocket"]
## Tools in the build bar that aren't buildings.
const TOOLS := ["flatten", "raise", "paint"]
const LAND_TOOLS := ["flatten", "raise"]
## Walls you can hang things on.
const HANG_WALLS := ["wall", "window_wall", "stone_window", "modern_window", "stone_wall", "concrete_wall", "glass_wall", "castle_wall"]
## What the paint brush works on, besides furniture.
const PAINTABLE := ["foundation", "stone_floor", "concrete_floor", "wall", "stone_wall", "concrete_wall", "doorway", "roof", "fence", "bed", "chest", "window_wall", "stone_window", "modern_window", "tile_roof", "flat_roof",
	"castle_wall", "castle_gate"]
## Paint colours. The first one is the piece's own look.
const PAINTS := [
	["Original", Color(0.75, 0.68, 0.55)], ["White", Color(0.93, 0.91, 0.86)], ["Cream", Color(0.9, 0.79, 0.58)], ["Sand", Color(0.72, 0.58, 0.4)],
	["Walnut", Color(0.33, 0.2, 0.12)], ["Red", Color(0.68, 0.17, 0.13)], ["Orange", Color(0.88, 0.45, 0.13)], ["Yellow", Color(0.92, 0.74, 0.2)],
	["Green", Color(0.27, 0.48, 0.24)], ["Mint", Color(0.55, 0.78, 0.64)], ["Teal", Color(0.12, 0.45, 0.46)], ["Blue", Color(0.2, 0.36, 0.66)],
	["Sky", Color(0.52, 0.72, 0.88)], ["Purple", Color(0.42, 0.25, 0.55)], ["Pink", Color(0.89, 0.55, 0.66)], ["Charcoal", Color(0.17, 0.17, 0.2)],
]
## The build bar's tabs: [name, pieces]. "paint" swatches are added by the bar itself.
const GROUPS := [
	["Home", ["foundation", "stone_floor", "concrete_floor", "wall", "stone_wall", "concrete_wall", "glass_wall", "window_wall", "stone_window", "modern_window", "doorway", "roof", "tile_roof", "flat_roof", "bridge", "fence", "bed", "chest", "reed_basket", "trophy_wall"]],
	["Furniture", ["curtains", "fur_rug", "log_stool", "low_table", "wall_torch", "cave_painting", "house_plant", "clay_pots", "dining_table", "chair", "oil_lamp", "candle_stand", "shelf", "tapestry", "fireplace", "wardrobe", "bookcase", "grand_clock", "framed_picture", "armchair", "gas_lamp", "floor_lamp", "radio", "sofa", "tv", "fridge", "neon_sign", "arcade", "hologram"]],
	["Colours", ["paint"]],
	["Land", ["flatten", "raise"]],
	["Town", ["dirt_path", "cobble_path", "road", "town_zone", "factory_zone", "totem", "waystone", "fire_circle", "library", "hand_cart", "market", "caravan_post", "castle_wall", "castle_gate",
		"watchtower", "castle_tower", "track", "ore_cart", "grand_exchange", "street_lamp", "apartment_block", "radio_mast", "rocket"]],
	["Work", ["animal_pen", "cauldron", "kiln", "furnace", "anvil", "blast_furnace", "waterwheel", "windmill", "steam_engine", "foundry", "factory", "generator", "power_pole"]],
	["Factory", ["belt", "splitter", "merger", "storage_container", "miner", "smelter", "constructor", "assembler"]],
]
## Storage: chests and baskets hold items and count as village storage.
const STORAGE := ["chest", "reed_basket", "storage_container"]

## Pieces placed from the hotbar before build mode existed; they use these footprints.
const OTHER_FOOTPRINTS := {
	"campfire": {"layer": "object", "size": Vector3(1.4, 0.6, 1.4)},
	"farm_plot": {"layer": "floor", "size": Vector3(2, 0.2, 2)},
	"time_machine": {"layer": "object", "size": Vector3(4.5, 3, 4.5)},
	"grave": {"layer": "object", "size": Vector3(1.0, 0.5, 1.8)},
	"trader": {"layer": "object", "size": Vector3(2.4, 2.4, 1.6)},
	"home": {"layer": "object", "size": Vector3(4.4, 4.0, 4.4)},
}

const ORDER := ["waystone", "cauldron", "caravan_post", "trophy_wall", "dirt_path", "cobble_path", "town_zone", "factory_zone", "foundation", "stone_floor", "wall", "stone_wall", "doorway", "roof", "fence", "chest", "reed_basket", "bed", "totem", "fire_circle", "library", "kiln", "furnace", "blast_furnace", "anvil", "waterwheel", "hand_cart", "windmill", "castle_wall", "castle_gate", "castle_tower", "market", "track", "ore_cart", "grand_exchange", "steam_engine", "foundry", "factory", "belt", "splitter", "merger", "storage_container", "miner", "smelter", "constructor", "assembler", "generator", "power_pole", "street_lamp", "concrete_floor", "road", "concrete_wall", "glass_wall", "apartment_block", "radio_mast", "rocket",
	"fur_rug", "log_stool", "low_table", "wall_torch", "cave_painting", "house_plant", "clay_pots", "dining_table", "chair", "oil_lamp", "candle_stand", "shelf", "tapestry", "fireplace", "wardrobe", "bookcase", "grand_clock", "framed_picture", "armchair", "gas_lamp", "floor_lamp", "radio", "sofa", "tv", "fridge", "neon_sign", "arcade", "hologram",
	"curtains", "window_wall", "stone_window", "modern_window", "tile_roof", "flat_roof", "bridge", "animal_pen", "watchtower", "flatten", "raise", "paint"]


static func get_piece(id: String) -> Dictionary:
	if PIECES.has(id):
		return PIECES[id]
	return OTHER_FOOTPRINTS.get(id, {})


## True when ground this low (sea level or below) lies within WATER_REACH of pos.
## height_at takes (x, z) and returns the ground height there.
static func near_water(height_at: Callable, pos: Vector3, sea_level: float) -> bool:
	for r in [3.0, WATER_REACH]:
		for k in 8:
			var a := k * TAU / 8.0
			if float(height_at.call(pos.x + cos(a) * r, pos.z + sin(a) * r)) < sea_level + 0.1:
				return true
	return false


static func is_piece(id: String) -> bool:
	return PIECES.has(id)


static func is_floor(id: String) -> bool:
	return FLOORS.has(id)


static func is_zone(id: String) -> bool:
	return ZONES.has(id)


static func clears_props(id: String) -> bool:
	return is_floor(id) or is_path(id) or CLEARS_PROPS.has(id)


static func is_path(id: String) -> bool:
	return PATHS.has(id)


## How much faster you walk standing at p: the best path or road under you, else 1.
static func path_speed_at(structures: Array, p: Vector3) -> float:
	var best := 1.0
	for s in structures:
		var k: float = PATH_SPEED.get(s["type"], 0.0)
		if k <= best:
			continue
		var sp := Vector3(s["pos"][0], s["pos"][1], s["pos"][2])
		if absf(p.y - sp.y) < 1.5 and BuildGrid.footprint(s["type"], sp, float(s.get("rot", 0.0))).grow(0.1).has_point(Vector2(p.x, p.z)):
			best = k
	return best


static func is_storage(id: String) -> bool:
	return STORAGE.has(id)


## Pieces shown in the build bar: the ones research has opened (all of them when research is null).
static func available(research: Research, age := 99) -> Array:
	return ORDER.filter(func(id: String) -> bool:
		return (research == null or research.piece_unlocked(id)) and int(PIECES[id].get("age", 1)) <= age)


static func is_furniture(id: String) -> bool:
	return get_piece(id).has("comfort")


static func is_brush(id: String) -> bool:
	return TOOLS.has(id)


static func can_paint(id: String) -> bool:
	return PAINTABLE.has(id) or is_furniture(id)


static func can_afford(id: String, inv: Inventory) -> bool:
	var cost: Dictionary = PIECES[id]["cost"]
	for item in cost:
		if inv.count(item) < cost[item]:
			return false
	return true


static func cost_text(id: String) -> String:
	var parts := []
	var cost: Dictionary = PIECES[id]["cost"]
	for item in cost:
		parts.append("%d %s" % [cost[item], ItemDB.item_name(item)])
	return ", ".join(parts)
