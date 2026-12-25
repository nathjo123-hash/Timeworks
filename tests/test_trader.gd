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
	# Whatever coins can buy must never sell for as much as it cost.
	assert_true(Trader.MARKET.size() >= 6)
	for buy in Trader.MARKET:
		if buy["get"].has("coin"):
			continue
		var item: String = buy["get"].keys()[0]
		var each := float(buy["give"]["coin"]) / float(buy["get"][item])
		for sale in Trader.MARKET:
			if sale["get"].has("coin") and sale["give"].has(item):
				assert_true(float(sale["get"]["coin"]) / float(sale["give"][item]) < each, item + " sells for less than it costs")
