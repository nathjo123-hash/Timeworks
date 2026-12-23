extends "res://tests/test_case.gd"


func test_goods_and_news_are_real() -> void:
	for id in Exchange.GOODS:
		assert_true(ItemDB.exists(id), id)
		assert_true(Exchange.SHELVES.has(Exchange.GOODS[id][2]), id)
	for n in Exchange.NEWS:
		for id in n[1]:
			assert_true(Exchange.GOODS.has(id), id)
	assert_true(not Exchange.traded(5).has("processor"))
	assert_true(Exchange.traded(9).has("processor"))


func test_going_round_in_a_circle_never_pays() -> void:
	var x := Exchange.new(7)
	for id in Exchange.GOODS:
		for n in [1, 7, 40]:
			x.level[id] = 1.0
			var inv := Inventory.new()
			inv.add("coin", 90000)
			var before := inv.count("coin")
			if x.buy(id, n, inv) == "":
				x.sell(id, n, inv)
			assert_true(inv.count("coin") <= before, "%s x%d: %d to %d" % [id, n, before, inv.count("coin")])
			# And the other way about: sell first, then buy back.
			x.level[id] = 1.0
			var goods := Inventory.new()
			goods.add(id, n)
			if x.sell(id, n, goods) == "":
				assert_true(goods.count("coin") <= x.buy_cost(id, n), "%s x%d sold then bought back" % [id, n])


func test_prices_move_but_stay_sensible() -> void:
	var x := Exchange.new(3)
	var lo := {}
	var hi := {}
	for i in 3000:
		x.tick(i * 60.0, i / 20, 9)
		for id in ["iron_bar", "wheat", "processor"]:
			lo[id] = minf(float(lo.get(id, 9.0)), x.level[id])
			hi[id] = maxf(float(hi.get(id, 0.0)), x.level[id])
	for id in lo:
		assert_true(hi[id] - lo[id] > 0.3, "%s moves: %.2f to %.2f" % [id, lo[id], hi[id]])
		assert_true(lo[id] >= Exchange.LOW and hi[id] <= Exchange.HIGH)
	assert_true(x.past["wheat"].size() == Exchange.KEEP)
	assert_true(x.feed.size() > 5 and x.feed.size() < 20)


func test_buying_pushes_the_price_up() -> void:
	var x := Exchange.new(5)
	var inv := Inventory.new()
	inv.add("coin", 5000)
	var was := x.price("iron_bar")
	assert_eq(x.buy("iron_bar", 25, inv), "")
	assert_true(x.price("iron_bar") > was * 1.1)
	assert_eq(inv.count("iron_bar"), 25)
	assert_true(x.buy("processor", 100, inv) != "", "can't spend what you haven't got")


func test_offers_fill_and_nothing_is_lost() -> void:
	var x := Exchange.new(11)
	var inv := Inventory.new()
	inv.add("coin", 900)
	inv.add("bread", 40)
	assert_eq(x.place("iron_ore", true, 20, x.price("iron_ore") * 1.3, inv), "")
	assert_eq(x.place("bread", false, 40, x.price("bread") * 0.8, inv), "")
	assert_eq(x.place("steel_bar", true, 10, 1.0, inv), "", "a silly low offer just sits there")
	assert_eq(inv.count("bread"), 0)
	var held := inv.count("coin")
	x.tick(0.0, 1, 6)
	for i in 60:
		x.tick(i * 60.0, 1, 6)
	assert_true(Exchange.closed(x.offers[0]) and Exchange.closed(x.offers[1]), "good offers are taken")
	assert_eq(int(x.offers[2]["done"]), 0)
	# Saved and loaded part way.
	var y := Exchange.new(1)
	y.from_data(JSON.parse_string(JSON.stringify(x.to_data())))
	assert_eq(y.offers.size(), 3)
	y.call_off(y.offers[2])
	while not y.offers.is_empty():
		if not y.collect(y.offers[0], inv):
			break
	assert_eq(y.offers.size(), 0)
	assert_eq(inv.count("iron_ore"), 20)
	assert_true(inv.count("coin") > held + 10 + 40, "the bread was paid for and the steel coins came back")
	assert_near(y.level["wheat"], x.level["wheat"], 0.002)


func test_a_full_bag_keeps_it_waiting() -> void:
	var x := Exchange.new(2)
	var inv := Inventory.new()
	inv.add("coin", 400)
	x.place("log", true, 100, 2.0, inv)
	x.offers[0]["done"] = 100
	x.offers[0]["money"] = 120.0
	inv.from_data([])
	for i in Inventory.SIZE:
		inv.slots[i] = {"id": "stone", "count": ItemDB.stack("stone")}
	assert_true(not x.collect(x.offers[0], inv))
	inv.slots[0] = null
	assert_true(x.collect(x.offers[0], inv))
	assert_eq(x.offers.size(), 1, "the rest is still there")
	assert_eq(Exchange.waiting(x.offers[0])["goods"], 50)


func test_only_four_offers() -> void:
	var x := Exchange.new(2)
	var inv := Inventory.new()
	inv.add("coin", 900)
	for i in 4:
		assert_eq(x.place("log", true, 5, 0.5, inv), "")
	assert_true(x.place("log", true, 5, 0.5, inv) != "")
