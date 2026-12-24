class_name Research
extends RefCounted
## The research tree: what each topic costs, needs and unlocks, and the topic being studied now.
## Research only moves while there is a research building, and each scholar adds SCHOLAR_BONUS speed.

const SCHOLAR_BONUS := 0.5

const NODES := {
	"storytelling": {"name": "Storytelling", "age": 1, "tier": 1, "needs": [], "cost": {"berries": 10, "stick": 5}, "time": 60.0,
		"jobs": ["scholar"], "text": "Elders pass on what they know. Unlocks the Scholar job: scholars speed up research."},
	"stone_tools": {"name": "Stone tools", "age": 1, "tier": 1, "needs": [], "cost": {"stone": 10, "flint": 8}, "time": 120.0,
		"recipes": ["stone_axe", "stone_pick", "stone_club"], "text": "Ground stone heads. Unlocks the stone axe, stone pick and stone club."},
	"weaving": {"name": "Weaving", "age": 1, "tier": 1, "needs": [], "cost": {"fiber": 20}, "time": 90.0,
		"recipes": ["fishing_net", "bow", "arrow"], "pieces": ["reed_basket"], "text": "Twisting fibre into cord. Unlocks the fishing net, the reed basket, and the bow and arrows."},
	"stone_building": {"name": "Stone building", "age": 1, "tier": 2, "needs": ["stone_tools"], "cost": {"stone": 25, "log": 10}, "time": 150.0,
		"pieces": ["stone_floor", "stone_wall"], "text": "Stacking stone. Unlocks stone floors and stone walls."},
	"ember_lore": {"name": "Ember lore", "age": 1, "tier": 2, "needs": ["storytelling"], "cost": {"flint": 10, "cooked_fish": 5}, "time": 120.0,
		"mining": ["ember_rock"], "text": "Old tales of rocks that burn without fire. Lets you mine glowing ember rocks."},
	"ember_core": {"name": "The Ember Core", "age": 1, "tier": 3, "needs": ["ember_lore", "stone_building", "weaving"],
		"cost": {"ember_shard": 3, "stone": 20}, "time": 240.0,
		"parts": ["ember_core"], "text": "How to wake an ember heart. Lets you build the Ember Core at the time machine."},
	# ---- Bronze Age. "building" means it can only be studied while that building stands.
	"writing": {"name": "Writing", "age": 2, "tier": 1, "needs": [], "cost": {"clay": 10, "stick": 10}, "time": 90.0,
		"pieces": ["library"], "text": "Marks pressed in clay. Unlocks the library, where the tribe studies Bronze Age ideas."},
	"pottery": {"name": "Pottery", "age": 2, "tier": 2, "needs": ["writing"], "building": "library", "cost": {"clay": 20, "stone": 10}, "time": 90.0,
		"pieces": ["kiln"], "text": "Clay fired hard. Unlocks the kiln: charcoal and bricks."},
	"prospecting": {"name": "Prospecting", "age": 2, "tier": 2, "needs": ["writing"], "building": "library", "cost": {"stone": 10, "flint": 10}, "time": 100.0,
		"mining": ["copper_rock", "tin_rock"], "text": "Reading the colours in the rock. Lets you mine copper and tin."},
	"wheel_and_cart": {"name": "Wheel and cart", "age": 2, "tier": 2, "needs": ["writing"], "building": "library", "cost": {"log": 10, "fiber": 10}, "time": 120.0,
		"pieces": ["hand_cart"], "text": "A round thing that rolls. Unlocks the hand cart: villagers carry three times as much."},
	"smelting": {"name": "Smelting", "age": 2, "tier": 3, "needs": ["pottery", "prospecting"], "building": "library", "cost": {"brick": 10, "copper_ore": 6}, "time": 150.0,
		"pieces": ["furnace"], "text": "Fire hot enough to free the metal. Unlocks the bellows furnace."},
	"bronze_working": {"name": "Bronze working", "age": 2, "tier": 4, "needs": ["smelting"], "building": "library", "cost": {"copper_bar": 4, "tin_bar": 2}, "time": 180.0,
		"pieces": ["anvil"], "text": "Copper and tin made stronger together. Unlocks the anvil: bronze tools, swords and armour."},
	"bronze_casing": {"name": "The Bronze Casing", "age": 2, "tier": 5, "needs": ["bronze_working", "wheel_and_cart"], "building": "library",
		"cost": {"bronze_bar": 6, "brick": 10}, "time": 300.0,
		"parts": ["bronze_casing"], "text": "How to cast the shell of a time machine. Lets you build the Bronze Casing."},
	"iron_prospecting": {"name": "Iron prospecting", "age": 3, "tier": 1, "needs": ["bronze_working"], "building": "library", "cost": {"bronze_bar": 4, "stone": 10}, "time": 240.0,
		"mining": ["iron_rock"], "text": "Rust-red rock hides iron. Lets you mine iron ore."},
	"blast_furnace": {"name": "Blast furnace", "age": 3, "tier": 2, "needs": ["iron_prospecting", "smelting"], "building": "library", "cost": {"bronze_bar": 6, "brick": 15}, "time": 300.0,
		"pieces": ["blast_furnace"], "text": "A tall stack with a hot blast. Smelts iron ore into iron bars."},
	"waterwheel": {"name": "Waterwheel", "age": 3, "tier": 2, "needs": ["wheel_and_cart"], "building": "library", "cost": {"bronze_bar": 4, "log": 10}, "time": 240.0,
		"pieces": ["waterwheel"], "text": "A wheel turned by the sea. Beside water, it doubles the speed of machines nearby."},
	"arcana_lore": {"name": "Arcana lore", "age": 3, "tier": 2, "needs": ["bronze_working"], "building": "library", "cost": {"bronze_bar": 2, "ember_shard": 2}, "time": 300.0,
		"mining": ["ruin"], "text": "Old ruins hum with rune-magic. Lets you study ruins for rune shards. Beware the golems."},
	"iron_frame": {"name": "The Iron Frame", "age": 3, "tier": 3, "needs": ["blast_furnace", "waterwheel", "arcana_lore"], "building": "library",
		"cost": {"iron_bar": 8, "rune_shard": 4}, "time": 360.0,
		"parts": ["iron_frame"], "text": "How to raise the frame of a time machine. Lets you build the Iron Frame."},
	"masonry": {"name": "Masonry", "age": 4, "tier": 1, "needs": ["iron_prospecting"], "building": "library", "cost": {"stone": 40, "brick": 10}, "time": 300.0,
		"pieces": ["castle_wall", "castle_gate", "castle_tower", "cobble_path"], "text": "Cut stone and mortar. Unlocks castle walls, gates, towers and cobbled paths."},
	"milling": {"name": "Milling", "age": 4, "tier": 1, "needs": ["wheel_and_cart"], "building": "library", "cost": {"log": 10, "fiber": 15}, "time": 240.0,
		"pieces": ["windmill"], "text": "Sails that grind grain. Unlocks the windmill: flour and bread."},
	"trade_guilds": {"name": "Trade guilds", "age": 4, "tier": 2, "needs": ["masonry", "milling"], "building": "library", "cost": {"iron_bar": 4, "bread": 5}, "time": 360.0,
		"pieces": ["market"], "recipes": ["sail_boat"], "text": "Honest weights and a common coin. Unlocks the market, where goods are bought and sold for coins. Unlocks the sailing boat too."},
	"rune_lens": {"name": "The Rune Lens", "age": 4, "tier": 3, "needs": ["masonry", "milling", "trade_guilds"], "building": "library",
		"cost": {"iron_bar": 10, "rune_shard": 6}, "time": 420.0,
		"parts": ["rune_lens"], "text": "How to grind the lens of a time machine. Lets you build the Rune Lens."},
	# ---- Renaissance.
	"clockwork": {"name": "Clockwork", "age": 5, "tier": 1, "needs": ["trade_guilds"], "building": "library", "cost": {"steel_bar": 6, "bread": 5}, "time": 360.0,
		"text": "Springs, escapements and toothed wheels. Smiths can now turn steel and bronze into clockwork gears at the anvil, and with gears a smith can build a musket. Gunpowder comes from the kiln."},
	"railways": {"name": "Railways", "age": 5, "tier": 2, "needs": ["clockwork"], "building": "library", "cost": {"steel_bar": 8, "log": 20}, "time": 400.0,
		"pieces": ["track", "ore_cart"], "text": "Iron rails and a cart that runs on them. With track and an ore cart, villagers carry five times as much."},
	"banking": {"name": "Banking", "age": 5, "tier": 2, "needs": ["trade_guilds"], "building": "library", "cost": {"coin": 50, "steel_bar": 4}, "time": 420.0,
		"pieces": ["grand_exchange"], "text": "Ledgers, credit and a great hall for trade. Unlocks the Grand Exchange."},
	"clockwork_regulator": {"name": "The Clockwork Regulator", "age": 5, "tier": 3, "needs": ["clockwork", "railways", "banking"], "building": "library",
		"cost": {"steel_bar": 10, "rune_shard": 8}, "time": 480.0,
		"parts": ["clockwork_regulator"], "text": "How to build the timekeeper of a time machine. Lets you build the Clockwork Regulator."},
	# ---- Industrial Age.
	"coal_mining": {"name": "Coal mining", "age": 6, "tier": 1, "needs": ["clockwork"], "building": "library", "cost": {"steel_bar": 4, "bread": 5}, "time": 420.0,
		"mining": ["coal_rock"], "text": "Black rock that burns hotter than wood. Lets you mine coal."},
	"steam_power": {"name": "Steam power", "age": 6, "tier": 2, "needs": ["coal_mining"], "building": "library", "cost": {"steel_bar": 8, "clockwork_gear": 4}, "time": 480.0,
		"pieces": ["steam_engine"], "text": "Boiling water drives a piston. Unlocks the steam engine: it speeds up machines nearby, no water needed."},
	"steelworks": {"name": "Steelworks", "age": 6, "tier": 2, "needs": ["coal_mining"], "building": "library", "cost": {"brick": 20, "steel_bar": 4}, "time": 480.0,
		"pieces": ["foundry"], "text": "Coal-fired casting on a grand scale. Unlocks the foundry: more steel from iron, steel plate, and rifles."},
	"conveyors": {"name": "Conveyors", "age": 6, "tier": 2, "needs": ["coal_mining"], "building": "library", "cost": {"steel_bar": 6, "clockwork_gear": 4}, "time": 420.0,
		"pieces": ["belt", "splitter", "merger", "storage_container"], "text": "Things that carry themselves. Unlocks conveyor belts, splitters, mergers and storage containers that fill and empty onto belts."},
	"automation": {"name": "Automation", "age": 6, "tier": 3, "needs": ["conveyors", "steam_power"], "building": "library", "cost": {"steel_bar": 10, "clockwork_gear": 6}, "time": 480.0,
		"pieces": ["miner", "smelter", "constructor", "assembler"], "text": "Machines that never stop. Unlocks miners for ore rocks, and smelters, constructors and assemblers that work belts nonstop while they have steam or electric power."},
	"mass_production": {"name": "Mass production", "age": 6, "tier": 3, "needs": ["steam_power", "steelworks"], "building": "library", "cost": {"steel_bar": 10, "clockwork_gear": 6}, "time": 540.0,
		"pieces": ["factory"], "text": "Parts made by the hundred. Unlocks the factory: gear presses, pistons and rifle cartridges."},
	"pressure_drive": {"name": "The Pressure Drive", "age": 6, "tier": 4, "needs": ["steam_power", "steelworks", "mass_production"], "building": "library",
		"cost": {"steel_plate": 6, "rune_shard": 8}, "time": 600.0,
		"parts": ["pressure_drive"], "text": "How to build the engine of a time machine. Lets you build the Pressure Drive."},
	# ---- Electric Age.
	"electricity": {"name": "Electricity", "age": 7, "tier": 1, "needs": ["mass_production"], "building": "library", "cost": {"steel_plate": 4, "copper_bar": 6}, "time": 480.0,
		"text": "A spark you can keep. The factory's copper wire and magnets open the way to generators and power lines, and to the repeating rifle."},
	"generators": {"name": "Generators", "age": 7, "tier": 2, "needs": ["electricity"], "building": "library", "cost": {"copper_wire": 12, "steel_plate": 4}, "time": 540.0,
		"pieces": ["generator"], "recipes": ["motor_boat", "motorcar"], "text": "Magnets spun inside coils of wire. Unlocks the generator: machines near it work three times as fast. Unlocks the motorcar and the motorboat too."},
	"power_lines": {"name": "Power lines", "age": 7, "tier": 2, "needs": ["electricity"], "building": "library", "cost": {"copper_wire": 16, "log": 20}, "time": 540.0,
		"pieces": ["power_pole"], "text": "Wire strung from pole to pole. Each pole within 14 m of a powered one carries the power on."},
	"street_lighting": {"name": "Street lighting", "age": 7, "tier": 3, "needs": ["generators", "power_lines"], "building": "library", "cost": {"copper_wire": 10, "steel_bar": 6}, "time": 480.0,
		"pieces": ["street_lamp"], "text": "Light without fire. Unlocks street lamps, which shine when they are on the grid."},
	"dynamo_coil": {"name": "The Dynamo Coil", "age": 7, "tier": 4, "needs": ["generators", "power_lines", "street_lighting"], "building": "library",
		"cost": {"magnet": 4, "rune_shard": 10}, "time": 660.0,
		"parts": ["dynamo_coil"], "text": "How to build the heart of a time machine's power. Lets you build the Dynamo Coil."},
	# ---- Modern Age.
	"concrete": {"name": "Concrete", "age": 8, "tier": 1, "needs": ["street_lighting"], "building": "library", "cost": {"steel_plate": 6, "coal": 20}, "time": 540.0,
		"pieces": ["concrete_floor", "concrete_wall"], "text": "Stone you can pour. The kiln can now burn cement; unlocks concrete floors and walls."},
	"roads": {"name": "Roads", "age": 8, "tier": 2, "needs": ["concrete"], "building": "library", "cost": {"cement": 10, "coal": 20}, "time": 600.0,
		"pieces": ["road"], "text": "Tarmac laid smooth and marked in white. The foundry makes asphalt; unlocks roads."},
	"glassworks": {"name": "Glassworks", "age": 8, "tier": 2, "needs": ["concrete"], "building": "library", "cost": {"cement": 10, "steel_bar": 8}, "time": 600.0,
		"pieces": ["glass_wall", "apartment_block"], "text": "Clear glass by the sheet. Unlocks glass walls and apartment blocks."},
	"electronics": {"name": "Electronics", "age": 8, "tier": 3, "needs": ["roads", "glassworks"], "building": "library", "cost": {"copper_wire": 30, "glass": 10}, "time": 660.0,
		"pieces": ["radio_mast"], "text": "Thinking in copper and silicon. The factory makes circuit boards, and from them the assault rifle; unlocks the radio mast."},
	"navigation_computer": {"name": "The Navigation Computer", "age": 8, "tier": 4, "needs": ["roads", "glassworks", "electronics"], "building": "library",
		"cost": {"circuit_board": 4, "rune_shard": 12}, "time": 720.0,
		"parts": ["navigation_computer"], "text": "How to build the brain of a time machine. Lets you build the Navigation Computer."},
	# ---- Space Age.
	"computing": {"name": "Computing", "age": 9, "tier": 1, "needs": ["electronics"], "building": "library", "cost": {"circuit_board": 6, "glass": 10}, "time": 600.0,
		"text": "Machines that think in billions of steps. The foundry can now melt sand and coal into silicon, and the factory turns it into processors."},
	"aerospace": {"name": "Aerospace", "age": 9, "tier": 2, "needs": ["computing"], "building": "library", "cost": {"processor": 4, "steel_plate": 10}, "time": 660.0,
		"text": "Strong things that weigh almost nothing. The foundry makes light alloy, and the factory brews rocket fuel."},
	"rocketry": {"name": "Rocketry", "age": 9, "tier": 3, "needs": ["aerospace"], "building": "library", "cost": {"light_alloy": 6, "rocket_fuel": 10}, "time": 720.0,
		"pieces": ["rocket"], "text": "Fire, pointed at the sky. Unlocks the rocket on its launch pad: the biggest build of all."},
	"quantum_drive": {"name": "The Quantum Drive", "age": 9, "tier": 4, "needs": ["computing", "aerospace", "rocketry"], "building": "library",
		"cost": {"processor": 6, "rune_shard": 14}, "time": 780.0,
		"parts": ["quantum_drive"], "text": "How to build the last part of the time machine. With it, the machine can carry you home."},
}
const ORDER := ["storytelling", "stone_tools", "weaving", "stone_building", "ember_lore", "ember_core",
	"writing", "pottery", "prospecting", "wheel_and_cart", "smelting", "bronze_working", "bronze_casing",
	"iron_prospecting", "blast_furnace", "waterwheel", "arcana_lore", "iron_frame",
	"masonry", "milling", "trade_guilds", "rune_lens",
	"clockwork", "railways", "banking", "clockwork_regulator",
	"coal_mining", "steam_power", "steelworks", "conveyors", "automation", "mass_production", "pressure_drive",
	"electricity", "generators", "power_lines", "street_lighting", "dynamo_coil",
	"concrete", "roads", "glassworks", "electronics", "navigation_computer",
	"computing", "aerospace", "rocketry", "quantum_drive"]

var done: Array = []
var current := ""
var progress := 0.0


static func node(id: String) -> Dictionary:
	return NODES.get(id, {})


## "" when the topic can start now, otherwise the reason it can't.
func can_start(id: String) -> String:
	if not NODES.has(id):
		return "Unknown topic"
	if done.has(id):
		return "Already known"
	if current != "":
		return "Already studying %s" % NODES[current]["name"]
	for n in NODES[id]["needs"]:
		if not done.has(n):
			return "Needs %s first" % NODES[n]["name"]
	return ""


## The building a topic must be studied in ("" when any research building will do).
static func building_for(id: String) -> String:
	return NODES.get(id, {}).get("building", "")


func start(id: String, inv: Inventory, state: WorldState) -> bool:
	if can_start(id) != "":
		return false
	if not Cost.pay(NODES[id]["cost"], inv, state):
		return false
	current = id
	progress = 0.0
	return true


static func speed(scholars: int) -> float:
	return 1.0 + SCHOLAR_BONUS * maxi(scholars, 0)


## Moves the current topic on. Returns its id when it finishes, else "".
func tick(delta: float, scholars: int, has_building: bool) -> String:
	if current == "" or not has_building:
		return ""
	progress += delta * speed(scholars)
	if progress < float(NODES[current]["time"]):
		return ""
	var finished := current
	done.append(finished)
	current = ""
	progress = 0.0
	return finished


## Seconds of study left at this pace (0 when nothing is being studied).
func seconds_left(scholars: int) -> float:
	return 0.0 if current == "" else maxf(0.0, float(NODES[current]["time"]) - progress) / speed(scholars)


## Skips half of what is left of the topic in hand.
func halve() -> void:
	if current != "":
		progress += maxf(0.0, float(NODES[current]["time"]) - progress) * 0.5


func fraction() -> float:
	if current == "":
		return 0.0
	return clampf(progress / float(NODES[current]["time"]), 0.0, 1.0)


func is_done(id: String) -> bool:
	return done.has(id)


## Things no topic lists are always open.
func _unlocked(key: String, thing: String) -> bool:
	for id in NODES:
		if (NODES[id].get(key, []) as Array).has(thing):
			return done.has(id)
	return true


func recipe_unlocked(recipe_id: String) -> bool:
	return _unlocked("recipes", recipe_id)


func piece_unlocked(piece_id: String) -> bool:
	return _unlocked("pieces", piece_id)


func job_unlocked(job: String) -> bool:
	return _unlocked("jobs", job)


func prop_unlocked(prop: String) -> bool:
	return _unlocked("mining", prop)


func part_unlocked(part: String) -> bool:
	return _unlocked("parts", part)


## Topic that unlocks something, for hints ("" when nothing does).
static func unlocked_by(key: String, thing: String) -> String:
	for id in NODES:
		if (NODES[id].get(key, []) as Array).has(thing):
			return id
	return ""


func age_complete(age: int) -> bool:
	for id in NODES:
		if int(NODES[id]["age"]) == age and not done.has(id):
			return false
	return true


func to_data() -> Dictionary:
	return {"done": done.duplicate(), "current": current, "progress": progress}


func from_data(d: Dictionary) -> void:
	done.clear()
	for id in d.get("done", []):
		if NODES.has(str(id)) and not done.has(str(id)):
			done.append(str(id))
	current = str(d.get("current", ""))
	if not NODES.has(current) or done.has(current):
		current = ""
	progress = float(d.get("progress", 0.0)) if current != "" else 0.0
