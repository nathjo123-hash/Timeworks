extends "res://tests/test_case.gd"
## Blueprints, perks, trophies, potions, the fishing game, specialists, caravans and wrecks.


func _hut() -> WorldState:
	var w := WorldState.new()
	w.add_structure("foundation", Vector3(2, 5, 2), 0.0)
	w.add_structure("foundation", Vector3(6, 5, 2), 0.0)
	w.add_structure("wall", Vector3(2, 5, 0), 0.0)
	w.add_structure("wall", Vector3(0, 5, 2), PI / 2.0)
	w.add_structure("chair", Vector3(1.5, 5, 1.5), PI)
	w.add_structure("totem", Vector3(3, 5, 3), 0.0)
	return w


func test_a_layout_is_copied_and_comes_back_the_same() -> void:
	var w := _hut()
	var p := Blueprint.capture(w, Blueprint.area(Vector3(1, 0, 1), Vector3(7, 0, 3)))
	assert_eq(p["items"].size(), 5, "everything but the totem")
	assert_eq(p["items"][0]["type"], "foundation", "floors first")
	var back := Blueprint.lay(p, Vector2(0, 0), 0)
	assert_eq(back[0]["pos"].x, 2.0)
	assert_true(Blueprint.valid(p))
	assert_eq(int(Blueprint.cost(p)["log"]) > 0, true)


func test_a_turned_layout_stays_on_the_grid() -> void:
	var p := Blueprint.capture(_hut(), Blueprint.area(Vector3(1, 0, 1), Vector3(7, 0, 3)))
	for t in 4:
		var size := Blueprint.size_of(p, t)
		for c in Blueprint.lay(p, Vector2(40, 80), t):
			assert_true(c["pos"].x >= 40.0 - 0.01 and c["pos"].x <= 40.0 + size.x + 0.01 and c["pos"].z >= 80.0 - 0.01 and c["pos"].z <= 80.0 + size.y + 0.01, "%s stays inside at turn %d" % [c["type"], t])
			if c["type"] == "foundation":
				assert_near(fposmod(c["pos"].x, 4.0), 2.0, 0.01)
				assert_near(fposmod(c["pos"].z, 4.0), 2.0, 0.01)
			if c["type"] == "wall":     # still along the edge of its square
				var flat: bool = absf(sin(c["rot"])) < 0.1
				assert_near(fposmod(c["pos"].z if flat else c["pos"].x, 4.0), 0.0, 0.01)
	var once := Blueprint.lay(p, Vector2.ZERO, 0)
	var round := Blueprint.lay(p, Vector2.ZERO, 4)
	for i in once.size():
		assert_true(once[i]["pos"].distance_to(round[i]["pos"]) < 0.01)


func test_perks_come_every_ten_levels() -> void:
	var s := Skills.new()
	assert_eq(Perks.waiting(s, "mining"), 0)
	assert_true(not Perks.choose(s, "mining", "a"))
	s.add_xp("mining", Skills.xp_for_level(20))
	assert_eq(Perks.waiting(s, "mining"), 2)
	assert_true(Perks.choose(s, "mining", "a") and Perks.choose(s, "mining", "a"))
	assert_true(not Perks.choose(s, "mining", "b"), "none left")
	assert_eq(Perks.rank(s, "mining", "a"), 2)
	assert_eq(Perks.clean(s.perks), s.perks)
	assert_eq(Perks.clean({"mining": ["a", "z", 4], "flying": ["a"]}), {"mining": ["a"]})
	for n in Skills.NAMES:
		assert_true(Perks.ALL.has(n), n)


func test_trophies_are_won_once() -> void:
	var won := []
	var got := Trophies.fresh(won, {"log": 30, "age": 2})
	assert_eq(got.map(func(t): return t["id"]), ["axe", "bronze"])
	assert_eq(Trophies.fresh(["axe", "bronze"], {"log": 30, "age": 2}), [])
	assert_eq(Trophies.shelf(["axe", "space", "nonsense"]), [0, 2])
	var seen := {}
	for t in Trophies.ALL:
		assert_true(not seen.has(t["id"]))
		seen[t["id"]] = true


func test_potions_are_brewed_from_real_things() -> void:
	for id in Potions.ALL:
		assert_true(ItemDB.exists(id) and ItemDB.get_item(id).has("potion"), id)
		for n in Potions.ALL[id]["needs"]:
			assert_true(ItemDB.exists(n), n)
	for h in Potions.HERBS:
		assert_true(Harvest.RULES.values().any(func(r): return r.get("extra", {}).has(h)), h + " grows somewhere")
	var inv := Inventory.new()
	assert_true(not Potions.brew("potion_might", inv))
	inv.add("firebloom", 3)
	assert_true(Potions.brew("potion_might", inv))
	assert_eq([inv.count("firebloom"), inv.count("potion_might")], [0, 1])


func test_potions_wear_off() -> void:
	var v := Vitals.new()
	assert_near(v.helped("strong", 1.25), 1.0, 0.001)
	v.drink("might")
	assert_near(v.helped("strong", 1.25), 1.33, 0.001)
	var w := Vitals.new()
	w.from_data(v.to_data())
	assert_true(w.potion("might"))
	v.tick(Potions.TIME + 1.0)
	assert_true(not v.potion("might"))


func test_fishing_strike_and_reel() -> void:
	var g := FishingGame.new()
	var got := []
	g.landed.connect(func(f, _s): got.append(f))
	g.lost.connect(func(_w): got.append("lost"))
	g.cast(1, 1.0)
	assert_eq(g.fish, "raw_fish", "no rare fish at level 1")
	assert_true(g.tap())
	assert_eq(got, ["lost"], "too soon")
	g.cast(1, 1.0)
	g.step(4.0, false)
	assert_eq(g.stage, "bite")
	g.tap()
	assert_eq(g.stage, "reel")
	for i in 3000:    # someone who watches the fish lands it
		if g.stage != "reel":
			break
		g.step(1.0 / 60.0, g.mark + g._speed * 0.35 < g.spot)
	assert_eq(got[-1], "raw_fish")
	g.cast(1, 1.0)
	g.step(4.0, false)
	g.tap()
	for i in 3000:
		if g.stage != "reel":
			break
		g.step(1.0 / 60.0, true)
	assert_eq(got[-1], "lost", "just holding on loses it")
	g.free()


func test_rare_fish_can_be_landed_too() -> void:
	for id in ["silver_trout", "river_salmon", "golden_carp", "coelacanth"]:
		var wins := 0
		for t in 20:
			var g := FishingGame.new()
			var got := []
			g.landed.connect(func(f, _s): got.append(f))
			g.cast(50, 1.0)
			g.fish = id
			g.step(4.0, false)
			g.tap()
			for i in 3000:
				if g.stage != "reel":
					break
				g.step(1.0 / 60.0, g.mark + g._speed * 0.35 < g.spot)
			wins += got.size()
			g.free()
		assert_true(wins >= 12, "%s: %d of 20" % [id, wins])


func test_specialists_remember_and_teach() -> void:
	var v := Village.new()
	var a := v.add_villager("Bryn", Vector3.ZERO)
	var b := v.add_villager("Nia", Vector3.ZERO)
	Village.retrain(a, "woodcutter")
	Village.retrain(b, "woodcutter")
	assert_eq(v.update_ranks(), [])
	a["job_xp"] = 420
	assert_eq(v.update_ranks(), [["Bryn", "woodcutter", 1]])
	a["job_xp"] = 950
	assert_eq(v.update_ranks(), [["Bryn", "woodcutter", 2]])
	v.learn(b, 2)
	assert_eq(int(b["job_xp"]), 4, "taught by a Master")
	Village.retrain(a, "farmer")
	Village.retrain(a, "woodcutter")
	assert_eq(int(a["job_xp"]), 950, "picks it up again")
	var w := Village.new()
	w.from_data(v.to_data())
	assert_eq(int(w.villagers[0]["known"]["woodcutter"]), 950)


func test_caravans_pay_and_bandits_take_a_share() -> void:
	for r in Travel.ROUTES:
		for id in Travel.takes(r).keys() + r["brings"].keys():
			assert_true(ItemDB.exists(id), id)
		assert_true(not Travel.takes(r).is_empty())
	var r := Travel.route("hills")
	assert_true(int(Travel.returns(r, true, 0)["coin"]) < int(Travel.returns(r, false, 0)["coin"]))
	assert_true(int(Travel.returns(r, false, 10)["coin"]) > int(Travel.returns(r, false, 0)["coin"]))
	assert_eq(Travel.routes(3).size(), 2)


func test_wrecks_lie_where_you_can_dive() -> void:
	for sd in [515, 7, 4242]:
		var gen := WorldGen.new(sd, true)
		var n := 0
		for k in 25:
			for p in Depths.in_ring(gen, 90.0 + k * 40.0):
				n += 1
				assert_true(p.y < -4.0 and p.y > -14.5)
		assert_true(n >= 3, "%d wrecks in world %d" % [n, sd])


func test_new_pieces_have_models() -> void:
	for id in Extras.TYPES:
		assert_true(BuildPieces.ORDER.has(id), id)
		var root := Node3D.new()
		Extras.build(root, {"type": id, "won": [0, 1, 2, 2]})
		assert_true(root.get_child_count() > 4, id)
		root.free()
