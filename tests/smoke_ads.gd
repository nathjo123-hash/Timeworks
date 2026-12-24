extends SceneTree
## Every ad reward, in the real game, with a stand-in for the ads.
## godot --headless --script res://tests/smoke_ads.gd

const SAVE := "user://smoke_ads.json"
const COUNT := "user://smoke_ads.cfg"


class Fake:
	var pay: Callable
	var fail: Callable
	func show(rewarded: Callable, failed: Callable) -> void:
		pay = rewarded
		fail = failed


var _main: Node
var _t := 0.0
var _fake := Fake.new()
var _failures: Array[String] = []


func _initialize() -> void:
	SaveGame.delete(SAVE)
	SaveGame.save(SAVE, {"seed": 515, "time": 0.4, "look": {}})
	Ads.path = COUNT
	DirAccess.remove_absolute(ProjectSettings.globalize_path(COUNT))
	_main = load("res://scenes/main.tscn").instantiate()
	_main.save_path = SAVE
	root.add_child(_main)


func _check(ok: bool, msg: String) -> void:
	print(("ok   " if ok else "FAIL ") + msg)
	if not ok:
		_failures.append(msg)


func _buttons(n: Node) -> Array:
	return n.find_children("*", "Button", true, false).filter(func(b: Button) -> bool:
		return not b.is_queued_for_deletion() and not _dying(b)).map(func(b: Button) -> String: return b.text)


func _dying(n: Node) -> bool:
	while n != null:
		if n.is_queued_for_deletion():
			return true
		n = n.get_parent()
	return false


func _watch() -> void:
	Ads._next = 0.0
	_fake.pay.call()
	Ads._next = 0.0


func _process(delta: float) -> bool:
	if Time.get_ticks_msec() > 200000:
		print("SMOKE FAILED: timed out")
		quit(1)
		return true
	_t += delta
	if _t < 1.5:
		return false
	var m = _main
	_check(Ads.provider == null and m.ads == null, "no ads where there is no ad library")
	_check(not m.hud.bag._tab_buttons.has("supplies"), "and no supplies tab")
	Ads.provider = _fake
	# Research
	var s: Dictionary = m.state.add_structure("fire_circle", Vector3(20, m.chunks.ground_height(20, 20), 20), 0.0)
	m.structures.add(s)
	m.research.current = "stone_tools"
	m.research_panel.visible = true
	m.research_panel.refresh()
	_check(_buttons(m.research_panel).any(func(t: String) -> bool: return t.contains("Halve") and t.contains("Watch an ad")), "research offers to halve the time and says it's an ad")
	m._hurry_ad()
	_check(m.research.progress < 1.0, "nothing before it's watched")
	_watch()
	_check(absf(m.research.progress - 60.0) < 1.0, "half gone after (%d of 120 s)" % int(m.research.progress))
	_check(not _buttons(m.research_panel).any(func(t: String) -> bool: return t.contains("Halve")) or m.research.seconds_left(0) >= 60.0, "not offered under a minute")
	# A crate
	var before: int = m.inventory.count("log")
	m._supply_ad("building")
	_watch()
	_check(m.inventory.count("log") == before + 15, "a building crate brings its 15 logs")
	# Closing early
	m._supply_ad("food")
	_fake.fail.call("No ad")
	_check(m.inventory.count("cooked_meat") == 0, "no ad, no crate")
	# Workshops
	m._supply_ad("rush")
	_watch()
	var kiln: Dictionary = m.state.add_structure("kiln", Vector3(24, m.chunks.ground_height(24, 20), 20), 0.0)
	m.structures.add(kiln)
	kiln["job"] = "charcoal"
	kiln["left"] = 40.0
	m._tick_progress(5.0)
	_check(absf(float(kiln["left"]) - 30.0) < 0.01, "a kiln works twice as fast (%.1f left)" % float(kiln["left"]))
	_check(m.rush < AdRewards.RUSH and m.rush > AdRewards.RUSH - 20.0, "and the ten minutes run down")
	# A planned building
	var at := Vector3(28, m.chunks.ground_height(28, 28), 28)
	var g := {"type": "kiln", "pos": [at.x, at.y, at.z], "rot": 0.0, "need": (BuildPieces.PIECES["kiln"]["cost"] as Dictionary).duplicate()}
	m.state.ghosts.append(g)
	m.structures.add_ghost(g)
	var want := 0
	for id in g["need"]:
		want += int(g["need"][id])
	m._supply_ad("plan")
	_watch()
	var still := 0
	for id in Ghosts.need(g):
		still += int(Ghosts.need(g)[id])
	_check(still <= want / 2 and still > 0, "half the kiln's materials arrive (%d of %d left)" % [still, want])
	var kilns: int = m._count_structures("kiln")
	for i in 8:
		if m.state.ghosts.has(g):
			Ads._seen = 0
			m._supply_ad("plan")
			_watch()
	_check(m._count_structures("kiln") == kilns + 1, "and enough of them finish it")
	# The supplies tab, drawn for real
	var bag := BagPanel.new()
	bag.inventory = m.inventory
	bag.skills = m.skills
	bag.research = m.research
	bag.near_campfire = m.near_campfire
	m.hud.add_child(bag)
	bag.show_tab("supplies")
	_check(_buttons(bag).filter(func(t: String) -> bool: return t.contains("Watch an ad")).size() == 4, "three crates and the workshops on offer")
	Ads._seen = Ads.PER_DAY
	bag.refresh()
	_check(_buttons(bag).filter(func(t: String) -> bool: return t.contains("Watch an ad")).is_empty(), "none once the day's ads are used")
	m.save_game()
	_check(float(SaveGame.read(SAVE).get("rush", 0.0)) > 0.0, "double speed is saved")
	Ads.provider = null
	Ads.path = Ads.PATH
	Ads._seen = -1
	print("SMOKE OK" if _failures.is_empty() else "SMOKE FAILED: %s" % ", ".join(_failures))
	quit(0 if _failures.is_empty() else 1)
	return true
