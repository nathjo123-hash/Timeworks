class_name Exchange
extends RefCounted
## The Grand Exchange: a market that moves. Every good has a price that drifts about its fair value, jumps
## when there is news, and shifts as people buy and sell, you included. Other traders are made up, but their
## trades are real to the market. You can deal at once at the going price, or leave an offer at your own
## price and wait for someone to take it.

signal offer_done(offer: Dictionary)

## Fair value in coins, the age it starts to be traded, and what shelf it is on.
const GOODS := {
	"log": [0.6, 1, "Raw"], "stone": [0.5, 1, "Raw"], "flint": [0.5, 1, "Raw"], "fiber": [0.3, 1, "Raw"], "clay": [0.8, 1, "Raw"], "hide": [1.2, 1, "Raw"],
	"copper_ore": [1.6, 1, "Raw"], "tin_ore": [1.9, 1, "Raw"], "iron_ore": [3.0, 1, "Raw"], "coal": [2.2, 6, "Raw"], "ember_shard": [7.5, 1, "Raw"], "rune_shard": [9.5, 1, "Raw"],
	"berries": [0.4, 1, "Food"], "wheat": [0.5, 1, "Food"], "raw_fish": [0.8, 1, "Food"], "silver_trout": [4.0, 1, "Food"], "river_salmon": [7.0, 1, "Food"], "golden_carp": [40.0, 1, "Food"], "coelacanth": [150.0, 1, "Food"], "pearl": [22.0, 1, "Raw"], "cooked_fish": [1.5, 1, "Food"], "cooked_meat": [2.0, 1, "Food"], "flour": [0.9, 1, "Food"], "bread": [2.4, 1, "Food"],
	"carrot": [0.6, 1, "Food"], "potato": [0.6, 1, "Food"], "corn": [0.8, 1, "Food"], "pumpkin": [1.8, 1, "Food"], "egg": [0.9, 1, "Food"], "milk": [1.1, 1, "Food"],
	"cheese": [2.8, 1, "Food"], "meat_stew": [6.0, 1, "Food"], "pumpkin_pie": [6.5, 1, "Food"], "cake": [8.0, 1, "Food"], "wool": [1.8, 1, "Raw"], "moonstone": [26.0, 9, "Raw"], "helium": [18.0, 9, "Raw"],
	"charcoal": [1.0, 1, "Made"], "brick": [1.6, 1, "Made"], "copper_bar": [4.4, 1, "Made"], "tin_bar": [5.0, 1, "Made"], "bronze_bar": [5.5, 1, "Made"], "iron_bar": [8.0, 1, "Made"],
	"steel_bar": [16.0, 1, "Made"], "clockwork_gear": [20.0, 5, "Made"], "gunpowder": [2.0, 5, "Made"], "steel_plate": [14.0, 6, "Made"], "cement": [2.6, 8, "Made"], "asphalt": [2.4, 8, "Made"], "glass": [2.6, 8, "Made"],
	"arrow": [0.4, 1, "Parts"], "musket_ball": [1.5, 5, "Parts"], "cartridge": [1.0, 6, "Parts"], "piston": [70.0, 6, "Parts"], "copper_wire": [1.6, 7, "Parts"], "magnet": [52.0, 7, "Parts"],
	"circuit_board": [24.0, 8, "Parts"], "silicon": [6.0, 9, "Parts"], "light_alloy": [22.0, 9, "Parts"], "processor": [75.0, 9, "Parts"], "rocket_fuel": [8.0, 9, "Parts"],
}
const SHELVES := ["Raw", "Food", "Made", "Parts"]
## News: what happened, which goods it moves, and where their price heads (1 = fair value).
const NEWS := [
	["Mice got into the grain store", ["wheat", "flour", "bread"], 1.7],
	["A bumper harvest came in", ["wheat", "flour", "bread"], 0.62],
	["Storms kept the boats in", ["raw_fish", "cooked_fish"], 1.75],
	["The shoals are running thick", ["raw_fish", "cooked_fish"], 0.6],
	["A new iron seam was found up north", ["iron_ore", "iron_bar"], 0.62],
	["Trolls have taken an iron mine", ["iron_ore", "iron_bar", "steel_bar"], 1.6],
	["A castle is going up and wants bricks", ["brick", "clay", "stone"], 1.7],
	["The kilns are overflowing", ["brick", "charcoal"], 0.65],
	["Scholars are buying every shard they see", ["rune_shard", "ember_shard"], 1.55],
	["A rift opened and rained shards", ["ember_shard", "rune_shard"], 0.65],
	["A caravan brought in copper and tin", ["copper_ore", "tin_ore", "copper_bar", "tin_bar"], 0.6],
	["Bell makers need bronze", ["bronze_bar", "copper_bar", "tin_bar"], 1.6],
	["The hunters had a poor winter", ["hide", "cooked_meat"], 1.65],
	["Every forge in the land wants coal", ["coal", "charcoal"], 1.6],
	["Clockmakers are at a trade fair", ["clockwork_gear", "steel_bar"], 1.5],
	["A factory shut and sold its stock", ["steel_plate", "piston", "copper_wire"], 0.6],
	["The city is laying new roads", ["asphalt", "cement", "stone"], 1.6],
	["Everyone is building computers", ["circuit_board", "silicon", "processor", "copper_wire"], 1.5],
	["Timber floated down the river", ["log"], 0.6],
	["Shipbuilders are buying timber", ["log", "fiber"], 1.7],
]
const FOLK := ["MammothMam", "StoneAgeSteve", "FlintyFfion", "BronzeBeca", "GrokTheBold", "SirClanksalot", "DaiTheDig", "CogsworthJnr", "PennyFarthing", "OreAndMore", "WheatStreet",
	"IronIfan", "TinPotTom", "RuneyTunes", "MossyMair", "BarterBart", "CaveDwynwen", "OldGears", "HagglingHari", "SmeltMyBeard", "TwoSticks", "LadyLedger", "FishWifeFi", "CoalPorter",
	"GwenGold", "TheRealUgg", "SparkyMarge", "PickaxePete", "BrickLayla", "MagnaCarter"]
const STEP := 20.0            # seconds between moves of the market
const CATCH_UP := 90          # the most moves made up for at once
const KEEP := 40              # points on a price chart
const POINT_EVERY := 3
const SPREAD := 0.04          # buying costs this much over the going price, selling pays this much under
const LOW := 0.45
const HIGH := 2.3
const MOST_OFFERS := 4

var level := {}               # id -> price as a share of fair value
var past := {}                # id -> the last KEEP levels
var news: Array = []          # {text, ids, to, until (day)}
var feed: Array = []          # lines about recent trades, newest first
var offers: Array = []        # {id, buy, count, price, done, money, paid, got, off}
var _clock := -1.0
var _day := -1
var _n := 0
var rng := RandomNumberGenerator.new()


func _init(s := 0) -> void:
	if s != 0:
		rng.seed = s
	for id in GOODS:
		level[id] = rng.randf_range(0.85, 1.15)
		past[id] = []
	for i in KEEP * POINT_EVERY:
		_move(9)
	feed.clear()


static func traded(age: int) -> Array:
	return GOODS.keys().filter(func(id: String) -> bool: return age >= int(GOODS[id][1]))


## How much one unit bought or sold moves the price: dear things move more.
static func push(id: String) -> float:
	return 0.5 / clampf(400.0 / float(GOODS[id][0]), 14.0, 500.0)


func price(id: String) -> float:
	return float(GOODS[id][0]) * float(level[id])


## Coins to buy n right now (it gets dearer as you go).
func buy_cost(id: String, n: int) -> int:
	var l: float = level[id]
	var total := 0.0
	for i in n:
		total += float(GOODS[id][0]) * l * (1.0 + SPREAD)
		l = minf(HIGH, l + push(id))
	return ceili(total)


## Coins you get for selling n right now (it gets cheaper as you go).
func sell_value(id: String, n: int) -> int:
	var l: float = level[id]
	var total := 0.0
	for i in n:
		l = maxf(LOW, l - push(id))
		total += float(GOODS[id][0]) * l * (1.0 - SPREAD)
	return floori(total)


## The change over about the last ten minutes, as a share.
func change(id: String) -> float:
	var h: Array = past[id]
	return float(level[id]) / float(h[maxi(0, h.size() - 10)]) - 1.0 if not h.is_empty() else 0.0


func buy(id: String, n: int, inv: Inventory) -> String:
	var cost := buy_cost(id, n)
	if inv.count("coin") < cost:
		return "You need %d coins" % cost
	if not inv.fits({id: n}):
		return "There's no room in your bag"
	inv.remove("coin", cost)
	inv.add(id, n)
	level[id] = minf(HIGH, float(level[id]) + push(id) * n)
	return ""


func sell(id: String, n: int, inv: Inventory) -> String:
	if inv.count(id) < n:
		return "You don't have that many"
	var value := sell_value(id, n)
	if value <= 0:
		return "Sell a few more at once: that's worth less than a coin"
	inv.remove(id, n)
	if inv.add("coin", value) > 0:   # taking the goods out nearly always makes the room
		inv.remove("coin", inv.count("coin"))
		return "There's no room for the coins"
	level[id] = maxf(LOW, float(level[id]) - push(id) * n)
	return ""


## Leaves an offer. The coins or goods are held by the hall until it's done or called off.
func place(id: String, buying: bool, n: int, each: float, inv: Inventory) -> String:
	if offers.size() >= MOST_OFFERS:
		return "You can have %d offers at once" % MOST_OFFERS
	var hold := ceili(each * n)
	if buying:
		if inv.count("coin") < hold:
			return "You need %d coins" % hold
		inv.remove("coin", hold)
	elif not inv.remove(id, n):
		return "You don't have that many"
	offers.append({"id": id, "buy": buying, "count": n, "price": each, "done": 0, "money": 0.0, "paid": 0, "got": 0, "off": false})
	return ""


static func closed(o: Dictionary) -> bool:
	return o["off"] or int(o["done"]) >= int(o["count"])


## What an offer has waiting for you: {goods, coins}.
static func waiting(o: Dictionary) -> Dictionary:
	if o["buy"]:
		var back := ceili(float(o["price"]) * int(o["count"])) - ceili(float(o["money"])) if closed(o) else 0
		return {"goods": int(o["done"]) - int(o["got"]), "coins": maxi(0, back - int(o["paid"]))}
	var home := int(o["count"]) - int(o["done"]) if o["off"] else 0
	return {"goods": home - int(o["got"]), "coins": floori(float(o["money"])) - int(o["paid"])}


## Takes what's waiting. A finished offer with nothing left in it goes away. Returns false when nothing fitted.
func collect(o: Dictionary, inv: Inventory) -> bool:
	var w := waiting(o)
	var goods: int = w["goods"] - inv.add(o["id"], w["goods"]) if w["goods"] > 0 else 0
	var coins: int = w["coins"] - inv.add("coin", w["coins"]) if w["coins"] > 0 else 0
	o["got"] = int(o["got"]) + goods
	o["paid"] = int(o["paid"]) + coins
	var left := waiting(o)
	if closed(o) and left["goods"] <= 0 and left["coins"] <= 0:
		offers.erase(o)
		return true
	return goods + coins > 0


func call_off(o: Dictionary) -> void:
	o["off"] = true


## Moves the market up to the world's clock. day picks the news.
func tick(clock: float, day: int, age: int) -> void:
	if day != _day:
		_day = day
		news = news.filter(func(n: Dictionary) -> bool: return int(n["until"]) >= day)
		if news.size() < 2:
			_hear(day, age)
	if _clock < 0.0 or clock < _clock:
		_clock = clock
		return
	var steps := int((clock - _clock) / STEP)
	if steps <= 0:
		return
	_clock += steps * STEP
	for i in mini(steps, CATCH_UP):
		_move(age)


func _hear(day: int, age: int) -> void:
	var fit := NEWS.filter(func(n: Array) -> bool:
		for id in n[1]:
			if age < int(GOODS[id][1]):
				return false
			for other in news:
				if other["ids"].has(id):
					return false
		return true)
	if fit.is_empty():
		return
	var n: Array = fit[rng.randi_range(0, fit.size() - 1)]
	news.push_front({"text": n[0], "ids": n[1].duplicate(), "to": n[2], "until": day + rng.randi_range(0, 1)})


func _aim(id: String) -> float:
	for n in news:
		if n["ids"].has(id):
			return float(n["to"])
	return 1.0


func _move(age: int) -> void:
	for id in GOODS:
		var l: float = level[id]
		l += (_aim(id) - l) * 0.035 + rng.randfn(0.0, 0.012)
		level[id] = clampf(l, LOW, HIGH)
	var open := traded(age)
	for i in 2:   # somebody else buys or sells
		var id: String = open[rng.randi_range(0, open.size() - 1)]
		var n := maxi(1, int(rng.randf_range(0.02, 0.12) / push(id)))
		var buying := rng.randf() < clampf(0.5 + (_aim(id) - float(level[id])) * 0.8, 0.15, 0.85)
		level[id] = clampf(float(level[id]) + push(id) * n * (1.0 if buying else -1.0), LOW, HIGH)
		_say("%s %s %d %s at %s" % [_who(), "bought" if buying else "sold", n, ItemDB.item_name(id).to_lower(), coins(price(id))])
	for o in offers:
		_fill(o)
	_n += 1
	if _n % POINT_EVERY == 0:
		for id in GOODS:
			past[id].append(snappedf(level[id], 0.001))
			if past[id].size() > KEEP:
				past[id].pop_front()


## Someone may take some of an offer: always when it beats the going price, now and then when it's close.
func _fill(o: Dictionary) -> void:
	if closed(o):
		return
	var id: String = o["id"]
	var going := price(id) * (1.0 + SPREAD if o["buy"] else 1.0 - SPREAD)
	var good := float(o["price"]) / going if o["buy"] else going / float(o["price"])
	if rng.randf() > clampf((good - 0.88) / 0.12, 0.0, 1.0):
		return
	var n := mini(int(o["count"]) - int(o["done"]), maxi(1, ceili(int(o["count"]) * rng.randf_range(0.08, 0.35))))
	var each := minf(going, o["price"]) if o["buy"] else maxf(going, o["price"])
	o["done"] = int(o["done"]) + n
	o["money"] = float(o["money"]) + each * n
	level[id] = clampf(float(level[id]) + push(id) * n * (0.5 if o["buy"] else -0.5), LOW, HIGH)
	_say("%s %s you %d %s at %s" % [_who(), "sold" if o["buy"] else "bought from", n, ItemDB.item_name(id).to_lower(), coins(each)])
	if closed(o):
		offer_done.emit(o)


func _who() -> String:
	return FOLK[rng.randi_range(0, FOLK.size() - 1)]


func _say(line: String) -> void:
	feed.push_front(line)
	if feed.size() > 14:
		feed.pop_back()


## A price as people say it: 0.6, 4.2, 38.
static func coins(v: float) -> String:
	return "%d" % roundi(v) if v >= 20.0 else "%.1f" % v


func to_data() -> Dictionary:
	var l := {}
	for id in level:
		l[id] = snappedf(level[id], 0.001)
	return {"level": l, "past": past.duplicate(true), "news": news.duplicate(true), "offers": offers.duplicate(true), "feed": feed.duplicate(), "clock": _clock, "day": _day}


func from_data(d: Dictionary) -> void:
	if d.is_empty():
		return
	for id in GOODS:
		if d.get("level", {}).has(id):
			level[id] = clampf(float(d["level"][id]), LOW, HIGH)
		var h = d.get("past", {}).get(id)
		if h is Array and not h.is_empty():
			past[id] = h.map(func(v) -> float: return float(v))
	news = []
	for n in d.get("news", []):
		if n is Dictionary and n.get("ids") is Array:
			news.append({"text": str(n.get("text", "")), "ids": n["ids"].map(func(v) -> String: return str(v)), "to": float(n.get("to", 1.0)), "until": int(n.get("until", 0))})
	offers = []
	for o in d.get("offers", []):
		if o is Dictionary and GOODS.has(str(o.get("id", ""))) and int(o.get("count", 0)) > 0:
			offers.append({"id": str(o["id"]), "buy": bool(o.get("buy", true)), "count": int(o["count"]), "price": float(o.get("price", 1.0)), "done": int(o.get("done", 0)),
				"money": float(o.get("money", 0.0)), "paid": int(o.get("paid", 0)), "got": int(o.get("got", 0)), "off": bool(o.get("off", false))})
	feed = d.get("feed", []).map(func(v) -> String: return str(v))
	_clock = float(d.get("clock", -1.0))
	_day = int(d.get("day", -1))
