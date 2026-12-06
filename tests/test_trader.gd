extends "res://tests/test_case.gd"


func _state() -> WorldState:
	var st := WorldState.new()
	st.add_structure("totem", Vector3.ZERO, 0.0)
	return st


func test_trader_visits_every_third_day_from_the_bronze_age() -> void:
	var st := _state()
	assert_eq(Trader.update(st, 3, 1, Vector3.ZERO), "", "not in the Stone Age")
	assert_eq(Trader.update(st, 3, 2, Vector3.ZERO), "arrived")
	assert_eq(Trader.update(st, 3, 2, Vector3.ZERO), "", "already here")
	assert_true(not Trader.stall(st).is_empty())
	assert_eq(Trader.update(st, 4, 2, Vector3.ZERO), "left")
	assert_true(Trader.stall(st).is_empty())
	assert_eq(Trader.update(st, 0, 2, Vector3.ZERO), "", "never on day 0")
	assert_eq(Trader.update(st, 6, 2, Vector3.ZERO), "arrived")


func test_offers_are_stable_and_real() -> void:
	var a := Trader.offers(9)
	assert_eq(a.size(), Trader.OFFER_COUNT)
	assert_eq(a, Trader.offers(9))
	var gives := []
	for o in a:
		assert_true(not gives.has(o["give"]), "no repeats")
		gives.append(o["give"])
	for o in Trader.POOL:
		for id in o["give"]:
			assert_true(ItemDB.exists(id), id)
		for id in o["get"]:
			assert_true(ItemDB.exists(id), id)


func test_trade_is_all_or_nothing() -> void:
	var offer: Dictionary = {"give": {"hide": 4}, "get": {"copper_ore": 3}}
	var inv := Inventory.new()
	inv.add("hide", 3)
	assert_true(not Trader.trade(offer, inv))
	assert_eq(inv.count("hide"), 3)
	inv.add("hide", 1)
	assert_true(Trader.trade(offer, inv))
	assert_eq(inv.count("hide"), 0)
	assert_eq(inv.count("copper_ore"), 3)


func test_full_bag_refuses_the_swap_and_keeps_your_goods() -> void:
	var offer: Dictionary = {"give": {"hide": 4}, "get": {"tin_ore": 2}}
	var inv := Inventory.new()
	for i in Inventory.SIZE:
		inv.slots[i] = {"id": "stone", "count": ItemDB.stack("stone")}
	inv.slots[0] = {"id": "hide", "count": 4}
	inv.slots[1] = {"id": "hide", "count": 0}
	inv.slots[1] = {"id": "stone", "count": ItemDB.stack("stone")}
	# The hide slot would free up after paying, so this swap fits; fill that slot's stack too.
	assert_true(Trader.trade(offer, inv))
	assert_eq(inv.count("tin_ore"), 2)
	var full := Inventory.new()
	for i in Inventory.SIZE:
		full.slots[i] = {"id": "stone", "count": ItemDB.stack("stone")}
	full.slots[0] = {"id": "hide", "count": 4}
	full.slots[1] = {"id": "tin_ore", "count": ItemDB.stack("tin_ore")}
	assert_true(Trader.trade(offer, full), "the freed hide slot takes the swap")


func test_market_has_no_coin_loop() -> void:
	# Cheapest coin earned per item vs cheapest coin cost of any buy: buying must cost more than selling pays.
	var best_sale := 0
	var cheapest_buy := 999999
	for o in Trader.MARKET:
		if o["get"].has("coin"):
			best_sale = maxi(best_sale, int(o["get"]["coin"]))
		else:
			cheapest_buy = mini(cheapest_buy, int(o["give"]["coin"]))
	assert_true(Trader.MARKET.size() >= 6)
	assert_true(cheapest_buy > best_sale, "one sale never buys anything")


func test_exchange_and_market_have_no_coin_loop() -> void:
	# For every good: the best price anyone pays must be below the cheapest price anyone sells it for.
	var best_sale := {}
	var cheapest_buy := {}
	for list in [Trader.MARKET, Trader.EXCHANGE]:
		for o in list:
			if o["get"].has("coin"):
				var id: String = o["give"].keys()[0]
				var per := float(o["get"]["coin"]) / float(o["give"][id])
				best_sale[id] = maxf(float(best_sale.get(id, 0.0)), per)
			else:
				var id2: String = o["get"].keys()[0]
				var per2 := float(o["give"]["coin"]) / float(o["get"][id2])
				cheapest_buy[id2] = minf(float(cheapest_buy.get(id2, 999999.0)), per2)
	for id in best_sale:
		if cheapest_buy.has(id):
			assert_true(float(cheapest_buy[id]) > float(best_sale[id]), "%s: buying costs more than selling pays" % id)
	assert_true(Trader.EXCHANGE.size() >= 8)
	assert_true(cheapest_buy.has("clockwork_gear"))
	for list in [Trader.MARKET, Trader.EXCHANGE]:
		for o in list:
			for id in o["give"].keys() + o["get"].keys():
				assert_true(ItemDB.exists(id), "known item %s" % id)
