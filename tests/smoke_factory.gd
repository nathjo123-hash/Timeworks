extends SceneTree
## Stage 10c smoke run: place a miner on a rock with the build tools, power it with a steam engine, and
## watch stone ride a belt into a smelter making glass, which lands in a container.
## godot --headless --script res://tests/smoke_factory.gd

const SAVE := "user://smoke_factory.json"

var _main: Node
var _t := 0.0
var _step := 0
var _wait := 0.0
var _failures: Array[String] = []
var _miner := {}
var _smelter := {}
var _dst := {}


func _initialize() -> void:
	SaveGame.delete(SAVE)
	SaveGame.save(SAVE, {"seed": 5150, "time": 0.4, "look": {}, "age": 6})
	_main = load("res://scenes/main.tscn").instantiate()
	_main.save_path = SAVE
	root.add_child(_main)


func _check(ok: bool, msg: String) -> void:
	print(("ok   " if ok else "FAIL ") + msg)
	if not ok:
		_failures.append(msg)


func _put(type: String, cell: Vector2i, dir: Vector2i) -> Dictionary:
	var m = _main
	var p := Conveyors.cell_center(cell)
	p.y = m.chunks.ground_height(p.x, p.z)
	var s: Dictionary = m.state.add_structure(type, p, Conveyors.rot_for(dir))
	if BuildPieces.is_storage(type):
		s["items"] = []
	m.structures.add(s)
	return s


## A plain stone rock in the loaded chunks near the player, away from water.
func _find_rock() -> Vector3:
	var m = _main
	var best := Vector3.INF
	var best_d := INF
	for ch in m.chunks.loaded_chunks():
		for id in ch.props.size():
			var p: Dictionary = ch.props[id]
			if p["type"] != "rock" or ch.cleared.has(id):
				continue
			var pos: Vector3 = p["pos"]
			if m.chunks.ground_height(pos.x, pos.z) < WorldGen.SEA_LEVEL + 1.0:
				continue
			var d: float = pos.distance_to(m.player.global_position)
			if d < best_d:
				best_d = d
				best = pos
	return best


func _process(delta: float) -> bool:
	if Time.get_ticks_msec() > 200000:
		print("SMOKE FAILED: timed out")
		quit(1)
		return true
	_t += delta
	_wait -= delta
	if _t < 1.0 or _wait > 0.0:
		return false
	var m = _main
	match _step:
		0:
			var rock := _find_rock()
			_check(rock != Vector3.INF, "found a rock to mine")
			if rock == Vector3.INF:
				_step = 2
				return false
			# Stand so the build aim lands on the rock, then place a miner with the build tools.
			m.rig.yaw = 0.0
			m.player.global_position = rock + Vector3(0, 1.0, Build.AIM)
			m.inventory.from_data([])
			for id in BuildPieces.PIECES["miner"]["cost"]:
				m.inventory.add(id, BuildPieces.PIECES["miner"]["cost"][id])
			m._toggle_build()
			m.build.choose("miner")
			var before: int = m.state.structures.size()
			var placed: bool = m.build.confirm()
			_check(placed and m.state.structures.size() == before + 1, "placed a miner on the rock (%s)" % m.build._plan.get("reason", ""))
			if not placed:
				_step = 2
				return false
			_miner = m.state.structures.back()
			_check(_miner["type"] == "miner" and _miner.get("ore", "") == "stone", "it digs stone")
			m._toggle_build()
			var cell := Conveyors.cell_of(m.state.structure_position(_miner))
			var d := Conveyors.dir_of(float(_miner["rot"]))
			_put("belt", cell + d, d)
			_smelter = _put("smelter", cell + d * 2, d)
			_dst = _put("storage_container", cell + d * 3, d)
			m._use_structure(_smelter)
			_check(m.factory_panel.visible, "tapping the smelter opens its panel")
			m._pick_factory_recipe("m_glass")
			m.hud.close_panel()
			_check(_smelter.get("recipe", "") == "m_glass", "smelter makes glass")
			_wait = 3.0
			_step = 1
		1:
			_check(Factory.problem(_miner).begins_with("No power"), "no power yet: %s" % Factory.problem(_miner))
			var cell := Conveyors.cell_of(m.state.structure_position(_miner))
			_put("steam_engine", cell + Vector2i(3, 3), Vector2i(0, -1))
			Engine.time_scale = 6.0
			_wait = 60.0   # game seconds; at six times speed that is about ten real seconds
			_step = 3
		3:
			Engine.time_scale = 1.0
			_check(float(_miner.get("power", 0.0)) == Factory.STEAM, "the miner runs on steam")
			var glass := Village.chest_inventory(_dst).count("glass")
			_check(glass >= 2, "glass reached the container (%d)" % glass)
			var node: Node3D = m.structures._nodes.get(Structures._id(_miner))
			_check(node != null and node.get_node_or_null("Glow") != null, "the miner has a working light")
			# Saving keeps what each machine is doing.
			m.save_game()
			var data := SaveGame.load(SAVE)
			var kinds := {}
			for s in data["world"]["structures"]:
				if Factory.is_factory(s["type"]):
					kinds[s["type"]] = s
			_check(kinds.has("miner") and kinds["miner"].get("ore", "") == "stone", "the miner's ore is saved")
			_check(kinds.has("smelter") and kinds["smelter"].get("recipe", "") == "m_glass", "the smelter's recipe is saved")
			# Removing the smelter gives back its cost and anything inside it.
			m._toggle_build()
			m.build.toggle_remove()
			m.inventory.from_data([])
			m.player.global_position = m.state.structure_position(_smelter) + Vector3(0, 1.0, Build.AIM)
			m.rig.yaw = 0.0
			_check(m.build.confirm(), "removed the smelter")
			_check(m.inventory.count("brick") == 12, "got the smelter's bricks back (%d)" % m.inventory.count("brick"))
			m._toggle_build()
			_step = 2
		2:
			SaveGame.delete(SAVE)
			print("SMOKE OK" if _failures.is_empty() else "SMOKE FAILED: " + "; ".join(_failures))
			quit(0 if _failures.is_empty() else 1)
			_step = 99
	return false


class Build:
	const AIM := BuildMode.AIM_DISTANCE
