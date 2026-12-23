extends SceneTree
## Uses every power once in the real game.

var m
var f := 0
var bad := 0


func _initialize() -> void:
	SaveGame.delete("user://smoke_powers.json")
	SaveGame.save("user://smoke_powers.json", {"seed": 515, "time": 0.4, "look": {}, "guide": [], "age": 4})
	m = load("res://scenes/main.tscn").instantiate()
	m.save_path = "user://smoke_powers.json"
	root.add_child(m)


func _check(ok: bool, what: String) -> void:
	if not ok:
		bad += 1
		print("FAIL ", what)


func _ready_again() -> void:
	m.powers.tick(500.0, m.skills.level("arcana"))


func _process(_d: float) -> bool:
	f += 1
	if f == 10:
		_check(not m.hud._buttons["power"].visible, "no power button at the start")
		m.research.done = Research.ORDER.duplicate()
		m.skills.add_xp("arcana", 60000)
		_ready_again()
		m._refresh_target()
		_check(m.hud._buttons["power"].visible, "the power button is there")
		var p: Vector3 = m.player.global_position
		for cr in m.creatures.all():
			cr.mode = "dead"
		m.use_power("bolt")
		_check(m.powers.power == Powers.most(m.skills.level("arcana")), "nothing spent with nothing to hit")
		var a = m.creatures.spawn("troll", p + Vector3(6, 0, 0))
		m.use_power("bolt")
		_check(a.hp < 130.0, "the bolt hits")
		var was := Gatherer._flat_dist(a.position, p)
		a.position = Vector3(p.x + 3.0, a.position.y, p.z)
		_ready_again()
		m.use_power("quake")
		_check(Gatherer._flat_dist(a.position, p) > 4.0, "the quake throws it back (%.1f from %.1f)" % [Gatherer._flat_dist(a.position, p), was])
		m.vitals.health = 40.0
		_ready_again()
		m.use_power("mend")
		_check(m.vitals.health > 80.0, "mended")
		_ready_again()
		m.use_power("ward")
		var before: float = m.vitals.health
		m._on_player_hit(30.0, a)
		_check(before - m.vitals.health < 11.0, "the ward holds")
		var plot: Dictionary = m.state.add_structure("farm_plot", p + Vector3(0, 0, 5), 0.0)
		m.structures.add(plot)
		m.state.plant(plot, "wheat")
		_ready_again()
		m.use_power("growth")
		_check(m.state.crop_progress(plot) > 0.45, "crops leap up")
		_ready_again()
		m.use_power("storm")
		_check(a.hp < 60.0 or not a.alive(), "the storm strikes")
		m.inventory.add("ember_shard", 2)
		for i in Inventory.SIZE:
			if m.inventory.slots[i] != null and m.inventory.slots[i]["id"] == "ember_shard":
				m.use_slot(i)
				break
		_check(m.inventory.count("ember_shard") == 1, "a shard fills you up")
		m.player.global_position = p + Vector3(200, 0, 0)
		_ready_again()
		m.use_power("recall")
		_check(m.player.global_position.distance_to(m.player.spawn_point) < 2.0, "home again")
		m.hud.open_bag()
		m.hud.bag.show_tab("powers")
		m.save_game()
		_check(SaveGame.load(m.save_path).has("powers"), "saved")
	if f == 60:
		SaveGame.delete("user://smoke_powers.json")
		print("SMOKE OK" if bad == 0 else "SMOKE FAILED")
		quit()
		return true
	return false
