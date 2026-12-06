extends "res://tests/test_case.gd"


func _kiln() -> Dictionary:
	return {"type": "kiln", "pos": [0, 0, 0]}


func _bag(items: Dictionary) -> Inventory:
	var inv := Inventory.new()
	for id in items:
		inv.add(id, items[id])
	return inv


func test_machine_runs_a_batch_and_keeps_the_output() -> void:
	var k := _kiln()
	var inv := _bag({"log": 3})
	var skills := Skills.new()
	assert_true(Machine.start(k, "charcoal", inv, skills))
	assert_eq(inv.count("log"), 0)
	assert_true(Machine.busy(k))
	assert_true(not Machine.tick(k, 10.0))
	assert_true(Machine.tick(k, 31.0))
	assert_eq(Machine.waiting(k), {"charcoal": 2})
	assert_true(not Machine.busy(k))


func test_wrong_machine_or_busy_or_uncollected_is_refused() -> void:
	var k := _kiln()
	var inv := _bag({"log": 6, "copper_ore": 2, "charcoal": 1})
	var skills := Skills.new()
	assert_true(not Machine.start(k, "copper_bar", inv, skills), "furnace recipe in a kiln")
	assert_true(Machine.start(k, "charcoal", inv, skills))
	assert_eq(Machine.why_not(k, "charcoal", inv, skills), "Already working")
	Machine.tick(k, 100.0)
	assert_eq(Machine.why_not(k, "charcoal", inv, skills), "Collect the finished batch first")


func test_full_bag_leaves_the_rest_in_the_machine() -> void:
	var k := {"type": "kiln", "out": {"charcoal": 2}, "xp_skill": "crafting", "xp": 15}
	var inv := Inventory.new()
	for i in Inventory.SIZE:
		inv.add("log_%d" % i, 1)   # not real items: nothing fills the bag
	for i in Inventory.SIZE:
		inv.slots[i] = {"id": "stone", "count": ItemDB.stack("stone")}
	var r := Machine.collect(k, inv)
	assert_eq(r["taken"], {})
	assert_eq(r["xp"], 0, "no reward until it is all out")
	assert_eq(Machine.waiting(k), {"charcoal": 2})
	inv.slots[0] = null
	r = Machine.collect(k, inv)
	assert_eq(r["taken"], {"charcoal": 2})
	assert_eq(r["xp"], 15)
	assert_eq(r["xp_skill"], "crafting")
	assert_true(Machine.waiting(k).is_empty())
	assert_eq(Machine.collect(k, inv)["xp"], 0, "xp is only paid once")


func test_machine_state_survives_json() -> void:
	var k := _kiln()
	var inv := _bag({"log": 3})
	Machine.start(k, "charcoal", inv, Skills.new())
	Machine.tick(k, 5.0)
	var back = JSON.parse_string(JSON.stringify(k))
	assert_true(Machine.busy(back))
	assert_true(Machine.fraction(back) > 0.05)
	Machine.tick(back, 100.0)
	assert_eq(Machine.waiting(back), {"charcoal": 2}, "counts come back as whole numbers")


func test_bronze_research_chain_is_consistent() -> void:
	for id in Research.NODES:
		var n := Research.node(id)
		for need in n["needs"]:
			assert_true(Research.NODES.has(need), id + " needs " + need)
		for piece in n.get("pieces", []):
			assert_true(BuildPieces.PIECES.has(piece), id + " piece " + piece)
		for item in n["cost"]:
			assert_true(ItemDB.exists(item), id + " cost " + item)
		if n.has("building"):
			assert_true(BuildPieces.RESEARCH_BUILDINGS.has(n["building"]))
	assert_true(Research.ORDER.size() == Research.NODES.size())
	for part in [Ages.part_for(2)]:
		assert_true(Ages.steps(part).size() == 3)
		assert_eq(Research.unlocked_by("parts", part), "bronze_casing")


func test_ore_is_locked_until_prospecting() -> void:
	var r := Research.new()
	assert_eq(Harvest.rule("copper_rock")["research"], "prospecting")
	assert_true(not r.is_done("prospecting"))
	assert_true(not r.prop_unlocked("copper_rock"))
	r.done.append("prospecting")
	assert_true(r.prop_unlocked("tin_rock"))


func _state_with_chest(items: Dictionary) -> WorldState:
	var st := WorldState.new()
	st.add_structure("totem", Vector3(0, 0, 0), 0.0)
	var c := st.add_structure("chest", Vector3(1, 0, 1), 0.0)
	var inv := Inventory.new()
	for id in items:
		inv.add(id, items[id])
	c["items"] = inv.to_data()
	return st


func test_smith_runs_machines_from_chests_without_xp() -> void:
	var st := _state_with_chest({"log": 3})
	var k := {"type": "kiln"}
	assert_eq(Machine.smith_pick("kiln", st), "charcoal")
	assert_true(Machine.start_from_stock(k, "charcoal", st))
	assert_eq(Cost.count("log", Inventory.new(), st), 0)
	Machine.tick(k, 100.0)
	var out := Machine.take_output(k)
	assert_eq(out, {"charcoal": 2})
	assert_eq(int(k.get("xp", 0)), 0, "no XP for machines run by villagers")
	assert_true(Machine.waiting(k).is_empty())


func test_smith_takes_nothing_when_short() -> void:
	var st := _state_with_chest({"copper_ore": 1, "charcoal": 1})
	var f := {"type": "furnace"}
	assert_eq(Machine.smith_pick("furnace", st), "")
	assert_true(not Machine.start_from_stock(f, "copper_bar", st))
	assert_eq(Cost.count("copper_ore", Inventory.new(), st), 1)


func test_smith_prefers_bronze() -> void:
	var st := _state_with_chest({"copper_bar": 2, "tin_bar": 3, "charcoal": 4, "tin_ore": 4})
	assert_eq(Machine.smith_pick("furnace", st), "bronze_bar")


func test_retraining_keeps_identity_and_half_the_level() -> void:
	var v := {"name": "Rhys", "job": "woodcutter", "job_xp": 500, "quest": "elder", "quest_step": 3}
	Village.retrain(v, "smith")
	assert_eq(v["job"], "smith")
	assert_eq(v["job_xp"], 250)
	assert_eq(v["name"], "Rhys")
	assert_eq(v["quest_step"], 3)
	Village.retrain(v, "smith")
	assert_eq(v["job_xp"], 250, "same job changes nothing")
	assert_true(Village.job_level(v) >= 1)
	var w := {"job": "", "job_xp": 1}
	Village.retrain(w, "cook")
	assert_eq(w["job_xp"], 0)


func test_smith_needs_smithing_level_5() -> void:
	var skills := Skills.new()
	var r := Research.new()
	assert_true(not Village.job_unlocked("smith", skills, r))
	skills.add_xp("smithing", Skills.xp_for_level(5))
	assert_true(Village.job_unlocked("smith", skills, r))


func test_waterwheel_speeds_nearby_machines_only() -> void:
	var state := WorldState.new()
	var k := {"type": "kiln", "pos": [0, 0, 0]}
	state.structures.append(k)
	assert_eq(Machine.boost(k, state), 1.0)
	state.structures.append({"type": "waterwheel", "pos": [30, 0, 0]})
	assert_eq(Machine.boost(k, state), 1.0, "too far")
	state.structures.append({"type": "waterwheel", "pos": [6, 0, 0]})
	assert_eq(Machine.boost(k, state), 2.0)
	var inv := _bag({"log": 3})
	assert_true(Machine.start(k, "charcoal", inv, Skills.new()))
	assert_true(Machine.tick(k, 21.0, 2.0), "42 s of work in 21 s")
