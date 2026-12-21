class_name Structures
extends Node3D
## Draws placed structures (campfires, farm plots with growing crops) from WorldState.

const DIRT := Color(0.42, 0.29, 0.18)
const STONE := Color(0.55, 0.55, 0.57)
const LOG := Color(0.45, 0.3, 0.17)
const SPROUT := Color(0.35, 0.65, 0.25)
const RIPE := Color(0.9, 0.77, 0.35)
const FLOOR := Color(0.55, 0.38, 0.22)
const WATTLE := Color(0.63, 0.49, 0.31)
const THATCH := Color(0.82, 0.68, 0.36)
const STICK := Color(0.5, 0.33, 0.18)
const CHEST := Color(0.48, 0.3, 0.16)
const FUR := Color(0.78, 0.7, 0.58)
const PAINT_RED := Color(0.7, 0.2, 0.15)
const PAINT_WHITE := Color(0.92, 0.9, 0.85)
const STONE_DARK := Color(0.45, 0.45, 0.48)
const METAL := Color(0.52, 0.56, 0.62)
const METAL_DARK := Color(0.25, 0.27, 0.3)
const SCORCH := Color(0.16, 0.14, 0.12)
const BEAM_BLUE := Color(0.35, 0.75, 1.0)
const EMBER := Color(1.0, 0.5, 0.12)
const BRICK := Color(0.66, 0.36, 0.26)
const BRONZE := Color(0.8, 0.58, 0.25)
const COIN := Color(0.95, 0.8, 0.25)
const CONCRETE := Color(0.7, 0.7, 0.68)
const TARMAC := Color(0.17, 0.17, 0.19)
const LINE_WHITE := Color(0.93, 0.93, 0.9)
const WINDOW_LIT := Color(1.0, 0.86, 0.55)
const HIDE := Color(0.6, 0.47, 0.33)
const MUD := Color(0.56, 0.42, 0.28)
const SLATE := Color(0.3, 0.32, 0.36)
const BEAM := Color(0.24, 0.16, 0.1)
const DOOR := Color(0.2, 0.13, 0.08)
const COBBLE := Color(0.5, 0.49, 0.47)
const PATH_DIRT := Color(0.5, 0.38, 0.24)
const BELT := Color(0.13, 0.13, 0.14)

var state: WorldState
## How long until a new rocket stands on the pad after a launch.
const REBUILD_SECONDS := 45.0
var _nodes := {}        # structure dict (by instance id) -> Node3D
var _refresh := 0.0
var _wheels: Array = []   # spinning waterwheel nodes
var _wires: Node3D        # cables between linked power poles and generators
var _blinkers: Array = []   # warning lights on radio masts
var age := 1   # the town centre's look follows the age (set by main)
var _ghost_nodes := {}   # ghost key -> Node3D
var _zones: Node3D       # zone squares, only shown in build mode
var _zones_shown := false
const GHOST_TINT := Color(0.45, 0.75, 1.0, 0.35)
const ZONE_COLOURS := {"town": Color(0.35, 0.9, 0.4, 0.3), "factory": Color(1.0, 0.6, 0.2, 0.3)}
static var _ghost_mat: StandardMaterial3D

## Structures that carry power, and where their cables attach (height above the base).
const WIRE_TOPS := {"generator": 2.6, "power_pole": 4.7}
const WIRE := Color(0.12, 0.12, 0.13)


func rebuild() -> void:
	for n in _nodes.values():
		n.queue_free()
	_nodes.clear()
	for s in state.structures:
		_add(s)
	for n in _ghost_nodes.values():
		n.queue_free()
	_ghost_nodes.clear()
	for g in state.ghosts:
		add_ghost(g)
	update_power()
	refresh_zones()


## A planned building: the real model, see-through blue, with what it still needs floating above it.
func add_ghost(g: Dictionary) -> void:
	var k := Ghosts.key(g)
	if _ghost_nodes.has(k):
		_ghost_nodes[k].queue_free()
	var root := _make(g)
	_ghostify(root)
	var size: Vector3 = BuildPieces.get_piece(g["type"]).get("size", Vector3.ONE)
	var label := Label3D.new()
	label.text = "Needs " + Ghosts.missing_text(g)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 40
	label.outline_size = 10
	label.pixel_size = 0.006
	label.no_depth_test = true
	label.modulate = Color(0.75, 0.9, 1.0)
	label.position.y = maxf(size.y, 0.5) + 0.8
	root.add_child(label)
	add_child(root)
	_ghost_nodes[k] = root


func remove_ghost(g: Dictionary) -> void:
	var k := Ghosts.key(g)
	if _ghost_nodes.has(k):
		_ghost_nodes[k].queue_free()
		_ghost_nodes.erase(k)


func refresh_ghost(g: Dictionary) -> void:
	add_ghost(g)


## Strips a model down to a see-through shell: no collision, lights or effects.
func _ghostify(n: Node) -> void:
	if _ghost_mat == null:
		_ghost_mat = StandardMaterial3D.new()
		_ghost_mat.albedo_color = GHOST_TINT
		_ghost_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_ghost_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for c in n.get_children():
		if c is CollisionObject3D or c is Light3D or c is CPUParticles3D or c is GPUParticles3D:
			n.remove_child(c)
			c.free()
			continue
		if c is MeshInstance3D:
			c.material_override = _ghost_mat
			c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_ghostify(c)


func show_zones(on: bool) -> void:
	_zones_shown = on
	if _zones:
		_zones.visible = on


## Redraws the marked zones as coloured squares on the ground.
func refresh_zones() -> void:
	if state == null:
		return
	if _zones != null:
		remove_child(_zones)
		_zones.queue_free()
	_zones = Node3D.new()
	_zones.name = "Zones"
	_zones.visible = _zones_shown
	add_child(_zones)
	for k in state.zones:
		var sq := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(WorldState.ZONE_SIZE - 0.2, WorldState.ZONE_SIZE - 0.2)
		sq.mesh = pm
		var m := StandardMaterial3D.new()
		m.albedo_color = ZONE_COLOURS.get(state.zones[k]["kind"], Color(1, 1, 1, 0.3))
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		sq.material_override = m
		sq.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sq.position = state.zone_center(k) + Vector3(0, 0.12, 0)
		_zones.add_child(sq)


func add(s: Dictionary) -> void:
	_add(s)
	if WIRE_TOPS.has(s["type"]) or s["type"] == "street_lamp":
		update_power()


func remove(s: Dictionary) -> void:
	var id := _id(s)
	if _nodes.has(id):
		_nodes[id].queue_free()
		_nodes.erase(id)
	if WIRE_TOPS.has(s["type"]):
		update_power()


## Redraws the cables of the power grid and switches street lamps on or off.
func update_power() -> void:
	if state == null:
		return
	if _wires != null:
		remove_child(_wires)
		_wires.queue_free()
	_wires = Node3D.new()
	_wires.name = "Wires"
	add_child(_wires)
	var points := Machine.power_points(state)
	var carriers: Array = []
	for s in state.structures:
		if WIRE_TOPS.has(s["type"]):
			carriers.append(state.structure_position(s) + Vector3(0, WIRE_TOPS[s["type"]], 0))
	# One cable per pair in reach; a cable is only drawn if at least one end is a pole.
	for i in carriers.size():
		for j in range(i + 1, carriers.size()):
			var a: Vector3 = carriers[i]
			var b: Vector3 = carriers[j]
			if Gatherer._flat_dist(a, b) > Machine.POLE_REACH or Gatherer._flat_dist(a, b) < 0.5:
				continue
			if _is_generator_top(a) and _is_generator_top(b):
				continue
			_cable(a, b)
	for s in state.structures:
		if s["type"] == "street_lamp":
			var n: Node3D = _nodes.get(_id(s))
			if n:
				var lamp: Node3D = n.get_node_or_null("Lamp")
				if lamp:
					lamp.visible = Machine.powered(state.structure_position(s), state, points)


func _is_generator_top(p: Vector3) -> bool:
	for s in state.structures:
		if s["type"] == "generator" and state.structure_position(s).distance_to(p - Vector3(0, WIRE_TOPS["generator"], 0)) < 0.01:
			return true
	return false


## A sagging cable from a to b, drawn as two straight runs meeting a little below the middle.
func _cable(a: Vector3, b: Vector3) -> void:
	var mid := (a + b) * 0.5 - Vector3(0, 0.35, 0)
	for seg in [[a, mid], [mid, b]]:
		var from: Vector3 = seg[0]
		var to: Vector3 = seg[1]
		var d := to - from
		if d.length() < 0.01:
			continue
		var mi := MeshInstance3D.new()
		mi.mesh = _box(Vector3(0.05, 0.05, d.length()))
		mi.material_override = Player._flat(WIRE)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var up := Vector3.UP if absf(d.normalized().y) < 0.99 else Vector3.RIGHT
		mi.transform = Transform3D(Basis.looking_at(d, up), (from + to) * 0.5)
		_wires.add_child(mi)


## Redraws one structure after its data changed (wreck parts, totem tier).
func refresh(s: Dictionary) -> void:
	remove(s)
	_add(s)


func update_crop(s: Dictionary) -> void:
	var n: Node3D = _nodes.get(_id(s))
	if n == null:
		return
	var crop: Node3D = n.get_node_or_null("Crop")
	if crop:
		crop.queue_free()
	var p := state.crop_progress(s)
	if p < 0.0:
		return
	crop = Node3D.new()
	crop.name = "Crop"
	var colour := SPROUT.lerp(RIPE, smoothstep(0.6, 1.0, p))
	var h := lerpf(0.15, 1.0, p)
	for i in 3:
		for j in 3:
			var stalk := MeshInstance3D.new()
			stalk.mesh = _cone(0.08, h)
			stalk.material_override = Player._flat(colour)
			stalk.position = Vector3(-0.6 + i * 0.6, 0.12 + h * 0.5, -0.6 + j * 0.6)
			crop.add_child(stalk)
	n.add_child(crop)


func _process(delta: float) -> void:
	for w in _wheels:
		if is_instance_valid(w):
			w.rotation.z += delta * 1.2
	_wheels = _wheels.filter(func(w): return is_instance_valid(w))
	_blinkers = _blinkers.filter(func(b): return is_instance_valid(b))
	var blink_on := fmod(Time.get_ticks_msec() / 1000.0, 1.4) < 0.5
	for b in _blinkers:
		b.visible = blink_on
	_refresh += delta
	if _refresh < 2.0 or state == null:
		return
	_refresh = 0.0
	for s in state.structures:
		if s["type"] == "farm_plot" and s.get("crop", "") != "":
			update_crop(s)
		elif Machine.is_machine(s["type"]):
			update_machine(s)
		elif Factory.is_factory(s["type"]):
			update_factory(s)


## An ember glow and light on a machine, shown only while it works.
func _machine_glow(root: Node3D, at: Vector3) -> void:
	var g := Node3D.new()
	g.name = "Glow"
	g.position = at
	g.visible = false
	var flame := MeshInstance3D.new()
	flame.mesh = _cone(0.2, 0.45)
	flame.material_override = _glow(Color(1.0, 0.55, 0.1), 2.2)
	g.add_child(flame)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.55, 0.25)
	light.light_energy = 1.6
	light.omni_range = 6.0
	light.position.y = 0.4
	g.add_child(light)
	root.add_child(g)


## A small glowing light for factory machines: no real light, since a factory may have dozens.
func _factory_glow(root: Node3D, at: Vector3) -> void:
	var g := MeshInstance3D.new()
	g.name = "Glow"
	g.mesh = _box(Vector3(0.3, 0.3, 0.3))
	g.material_override = _glow(Color(1.0, 0.6, 0.15), 2.5)
	g.position = at
	g.visible = false
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(g)


## Shows or hides a machine's glow to match whether it is working.
func update_machine(s: Dictionary) -> void:
	var n: Node3D = _nodes.get(_id(s))
	if n == null:
		return
	var working := Machine.busy(s)
	var g: Node3D = n.get_node_or_null("Glow")
	if g:
		g.visible = working
	var fx: Node3D = n.get_node_or_null("Fx")
	if fx:
		for p in fx.get_children():
			if p is CPUParticles3D and p.emitting != working:
				p.emitting = working


## Factory machines glow and smoke only while they are actually working.
func update_factory(s: Dictionary) -> void:
	var n: Node3D = _nodes.get(_id(s))
	if n == null:
		return
	var working := Factory.running(s)
	var g: Node3D = n.get_node_or_null("Glow")
	if g:
		g.visible = working
	var fx: Node3D = n.get_node_or_null("Fx")
	if fx:
		for p in fx.get_children():
			if p is CPUParticles3D and p.emitting != working:
				p.emitting = working


## Puts a particle effect on a structure. `only_working` ties it to a machine's job; otherwise it always runs.
func _fx(root: Node3D, kind: String, at: Vector3, only_working := false, scale := 1.0) -> void:
	var p := Effects.make(kind)
	p.position = at
	p.scale = Vector3.ONE * scale
	if only_working:
		var fx: Node3D = root.get_node_or_null("Fx")
		if fx == null:
			fx = Node3D.new()
			fx.name = "Fx"
			root.add_child(fx)
		fx.add_child(p)
	else:
		p.emitting = true
		root.add_child(p)


func _add(s: Dictionary) -> void:
	var root := _make(s)
	add_child(root)
	_nodes[_id(s)] = root
	if Machine.is_machine(s["type"]):
		update_machine(s)
	if Factory.is_factory(s["type"]):
		update_factory(s)
	if s["type"] == "farm_plot":
		update_crop(s)


## Builds the model for a structure (not yet added to the scene).
func _make(s: Dictionary) -> Node3D:
	var root := Node3D.new()
	root.position = state.structure_position(s)
	root.rotation.y = s.get("rot", 0.0)
	match s["type"]:
		"fire_circle":
			for k in 12:
				var a := k * TAU / 12.0
				var st := MeshInstance3D.new()
				st.mesh = _sphere(0.22)
				st.material_override = Player._flat(STONE)
				st.position = Vector3(cos(a) * 0.75, 0.1, sin(a) * 0.75)
				root.add_child(st)
			for k in 4:
				var a := k * TAU / 4.0 + PI / 4.0
				var seat := MeshInstance3D.new()
				seat.mesh = _box(Vector3(1.1, 0.3, 0.32))
				seat.material_override = Player._flat(LOG)
				seat.position = Vector3(cos(a) * 1.4, 0.15, sin(a) * 1.4)
				seat.rotation.y = -a + PI / 2.0
				root.add_child(seat)
			_fire(root, 1.4)
			var marker := MeshInstance3D.new()
			marker.mesh = _cylinder(0.08, 2.4)
			marker.material_override = Player._flat(FLOOR)
			marker.position = Vector3(1.2, 1.2, -1.2)
			root.add_child(marker)
			_block(root, Vector3(0.5, 0.35, 0.1), Vector3(1.2, 2.2, -1.12), PAINT_RED, false)
		"library":
			_block(root, Vector3(3.6, 2.2, 3.4), Vector3(0, 1.1, 0), BRICK, true)
			for k in 3:
				_block(root, Vector3(3.62, 0.06, 3.42), Vector3(0, 0.55 + k * 0.55, 0), BRICK.darkened(0.15), false)
			_block(root, Vector3(1.0, 1.6, 0.1), Vector3(0, 0.8, 1.72), Color(0.2, 0.13, 0.08), false)
			_block(root, Vector3(0.7, 0.5, 0.1), Vector3(1.1, 1.5, 1.72), Color(1.0, 0.8, 0.4), false)
			_block(root, Vector3(4.0, 0.3, 3.8), Vector3(0, 2.35, 0), THATCH, false)
			_block(root, Vector3(3.4, 0.3, 3.2), Vector3(0, 2.65, 0), THATCH.darkened(0.08), false)
			_block(root, Vector3(0.5, 0.8, 0.06), Vector3(-1.2, 1.8, 1.74), PAINT_RED, false)
		"kiln":
			var dome := MeshInstance3D.new()
			dome.mesh = _sphere(0.9)
			dome.material_override = Player._flat(BRICK)
			dome.position.y = 0.7
			dome.scale = Vector3(1.0, 0.95, 1.0)
			root.add_child(dome)
			_block(root, Vector3(0.5, 1.0, 0.5), Vector3(0.0, 1.7, 0.0), BRICK.darkened(0.1), false)
			_block(root, Vector3(0.5, 0.5, 0.2), Vector3(0, 0.4, 0.85), Color(0.12, 0.08, 0.07), false)
			_collider(root, Vector3(1.8, 1.4, 1.8), Vector3(0, 0.7, 0))
			_machine_glow(root, Vector3(0, 0.42, 0.9))
			_fx(root, "smoke", Vector3(0, 2.3, 0), true)
			_fx(root, "embers", Vector3(0, 0.5, 0.95), true)
		"furnace":
			_block(root, Vector3(1.6, 1.3, 1.6), Vector3(0, 0.65, 0), STONE, true)
			_block(root, Vector3(1.2, 0.9, 1.2), Vector3(0, 1.75, 0), STONE_DARK, false)
			_block(root, Vector3(0.7, 0.45, 0.2), Vector3(0, 0.5, 0.85), Color(0.1, 0.07, 0.06), false)
			_block(root, Vector3(0.9, 0.5, 0.5), Vector3(1.1, 0.5, 0.0), LOG, false)   # bellows
			_block(root, Vector3(0.4, 1.0, 0.4), Vector3(0, 2.7, 0), STONE_DARK, false)
			_machine_glow(root, Vector3(0, 0.5, 0.95))
			_fx(root, "smoke", Vector3(0, 3.3, 0), true)
			_fx(root, "embers", Vector3(0, 0.5, 1.0), true)
		"blast_furnace":
			_block(root, Vector3(2.0, 1.2, 2.0), Vector3(0, 0.6, 0), BRICK.darkened(0.1), true)
			_block(root, Vector3(1.5, 1.2, 1.5), Vector3(0, 1.8, 0), STONE_DARK, false)
			_block(root, Vector3(1.0, 1.0, 1.0), Vector3(0, 2.9, 0), BRICK.darkened(0.2), false)
			_block(root, Vector3(0.7, 0.8, 0.7), Vector3(0, 3.7, 0), STONE_DARK, false)
			_block(root, Vector3(0.9, 0.5, 0.2), Vector3(0, 0.5, 1.02), Color(0.1, 0.07, 0.06), false)
			_block(root, Vector3(0.8, 0.5, 0.6), Vector3(1.25, 0.5, 0.0), LOG, false)   # bellows
			_machine_glow(root, Vector3(0, 0.5, 1.05))
			_fx(root, "smoke", Vector3(0, 4.2, 0), true, 1.4)
			_fx(root, "embers", Vector3(0, 0.5, 1.1), true)
			_fx(root, "sparks", Vector3(0, 0.6, 1.1), true)
		"waterwheel":
			_block(root, Vector3(0.3, 2.6, 0.3), Vector3(-1.6, 1.3, 0.0), LOG, true)
			_block(root, Vector3(0.3, 2.6, 0.3), Vector3(1.6, 1.3, 0.0), LOG, false)
			_block(root, Vector3(3.5, 0.2, 0.3), Vector3(0, 2.6, 0.0), LOG, false)
			var pivot := Node3D.new()
			pivot.position = Vector3(0, 1.7, 0)
			var rim := MeshInstance3D.new()
			rim.mesh = _cylinder(1.5, 0.3)
			rim.material_override = Player._flat(STICK)
			rim.rotation.x = PI / 2.0
			pivot.add_child(rim)
			for k in 4:
				var spoke := MeshInstance3D.new()
				spoke.mesh = _box(Vector3(3.2, 0.14, 0.5))
				spoke.material_override = Player._flat(LOG)
				spoke.rotation.z = k * PI / 4.0
				pivot.add_child(spoke)
			for k in 8:
				var a := k * TAU / 8.0
				var paddle := MeshInstance3D.new()
				paddle.mesh = _box(Vector3(0.5, 0.12, 0.7))
				paddle.material_override = Player._flat(WATTLE)
				paddle.position = Vector3(cos(a) * 1.5, sin(a) * 1.5, 0.0)
				paddle.rotation.z = a
				pivot.add_child(paddle)
			root.add_child(pivot)
			_wheels.append(pivot)
			_collider(root, Vector3(3.2, 3.2, 0.8), Vector3(0, 1.7, 0))
			_fx(root, "splash", Vector3(0, 0.25, 0.1))
		"windmill":
			_block(root, Vector3(2.6, 0.6, 2.6), Vector3(0, 0.3, 0), STONE_DARK, true)
			_block(root, Vector3(2.2, 2.0, 2.2), Vector3(0, 1.6, 0), STONE, true)
			_block(root, Vector3(1.8, 1.6, 1.8), Vector3(0, 3.4, 0), WATTLE, false)
			_block(root, Vector3(2.2, 0.4, 2.2), Vector3(0, 4.4, 0), THATCH.darkened(0.1), false)
			_block(root, Vector3(1.5, 0.8, 1.5), Vector3(0, 4.9, 0), THATCH, false)
			_block(root, Vector3(0.6, 1.0, 0.1), Vector3(0, 1.1, 1.12), Color(0.2, 0.13, 0.08), false)
			var sails := Node3D.new()
			sails.position = Vector3(0, 4.3, 1.35)
			_block(sails, Vector3(0.3, 5.2, 0.1), Vector3.ZERO, LOG, false)
			_block(sails, Vector3(5.2, 0.3, 0.1), Vector3.ZERO, LOG, false)
			for k in 4:
				var a := k * PI / 2.0
				_block(sails, Vector3(0.9, 1.9, 0.05), Vector3(-sin(a) * 1.9 + cos(a) * 0.55, cos(a) * 1.9 + sin(a) * 0.55, 0.08), PAINT_WHITE, false)
			root.add_child(sails)
			_wheels.append(sails)
			_machine_glow(root, Vector3(0, 0.75, 1.15))
			_fx(root, "dust", Vector3(0, 1.1, 1.2), true)
		"steam_engine":
			var iron_dark := Color(0.2, 0.21, 0.24)
			_block(root, Vector3(2.4, 0.5, 2.4), Vector3(0, 0.25, 0), STONE_DARK, true)
			_block(root, Vector3(1.4, 1.6, 1.4), Vector3(-0.3, 1.3, 0), iron_dark, false)    # boiler
			_block(root, Vector3(0.5, 1.2, 0.5), Vector3(-0.3, 2.7, 0), iron_dark, false)    # chimney
			_block(root, Vector3(0.5, 1.4, 0.5), Vector3(0.8, 1.2, 0.3), Color(0.55, 0.42, 0.25), false)   # piston
			_block(root, Vector3(0.9, 0.12, 0.12), Vector3(0.7, 2.0, 0.3), Color(0.7, 0.7, 0.74), false)  # rod
			_block(root, Vector3(0.7, 0.5, 0.2), Vector3(-0.3, 0.6, 0.75), Color(0.1, 0.07, 0.06), false)  # firebox
			# The engine never runs a job of its own: it is always fired, so its glow and smoke stay on.
			_machine_glow(root, Vector3(-0.3, 0.55, 0.85))
			root.get_node("Glow").visible = true
			_fx(root, "smoke", Vector3(-0.3, 3.4, 0), false, 1.2)
			_fx(root, "dust", Vector3(0.8, 0.3, 0.6), false, 0.8)
		"foundry":
			_block(root, Vector3(3.0, 0.5, 2.6), Vector3(0, 0.25, 0), STONE_DARK, true)
			_block(root, Vector3(2.4, 2.0, 2.0), Vector3(0, 1.5, 0), BRICK.darkened(0.15), true)
			_block(root, Vector3(1.4, 1.0, 1.4), Vector3(0, 3.0, 0), STONE_DARK, false)
			_block(root, Vector3(0.8, 0.6, 0.8), Vector3(0, 3.8, 0), BRICK.darkened(0.3), false)
			_block(root, Vector3(1.0, 0.7, 0.2), Vector3(0, 0.9, 1.02), Color(0.1, 0.07, 0.06), false)    # tap hole
			_block(root, Vector3(0.7, 0.3, 0.9), Vector3(0, 0.55, 1.5), Color(0.35, 0.36, 0.4), false)    # mould trough
			_machine_glow(root, Vector3(0, 0.9, 1.1))
			_fx(root, "smoke", Vector3(0, 4.3, 0), true, 1.5)
			_fx(root, "sparks", Vector3(0, 0.9, 1.3), true)
			_fx(root, "embers", Vector3(0, 0.9, 1.1), true)
		"factory":
			var wall := Color(0.55, 0.3, 0.24)
			_block(root, Vector3(4.4, 0.4, 3.4), Vector3(0, 0.2, 0), STONE_DARK, true)
			_block(root, Vector3(4.0, 2.6, 3.0), Vector3(0, 1.7, 0), wall, true)
			for k in 3:   # sawtooth roof
				_block(root, Vector3(1.3, 0.9, 3.0), Vector3(-1.4 + k * 1.4, 3.45, 0), Color(0.3, 0.3, 0.34), false)
			_block(root, Vector3(0.7, 3.0, 0.7), Vector3(1.6, 4.4, -0.8), wall.darkened(0.2), false)      # chimney
			_block(root, Vector3(1.2, 1.4, 0.15), Vector3(0, 1.1, 1.52), Color(0.15, 0.1, 0.08), false)   # doors
			for k in 3:
				_block(root, Vector3(0.5, 0.5, 0.1), Vector3(-1.4 + k * 1.4, 2.3, 1.52), Color(0.95, 0.85, 0.5), false)
			_machine_glow(root, Vector3(0, 1.1, 1.6))
			_fx(root, "smoke", Vector3(1.6, 6.0, -0.8), true, 1.6)
			_fx(root, "sparks", Vector3(0, 1.2, 1.7), true)
		"generator":
			_block(root, Vector3(2.6, 0.4, 2.2), Vector3(0, 0.2, 0), STONE_DARK, true)
			var drum := MeshInstance3D.new()
			drum.mesh = _cylinder(0.75, 1.8)
			drum.material_override = Player._flat(METAL)
			drum.rotation.z = PI / 2.0
			drum.position = Vector3(-0.2, 1.2, 0)
			root.add_child(drum)
			for k in 4:   # copper windings
				var coil := MeshInstance3D.new()
				coil.mesh = _cylinder(0.8, 0.14)
				coil.material_override = Player._flat(Color(0.85, 0.5, 0.25))
				coil.rotation.z = PI / 2.0
				coil.position = Vector3(-0.85 + k * 0.42, 1.2, 0)
				root.add_child(coil)
			_block(root, Vector3(0.6, 1.4, 0.9), Vector3(1.0, 1.1, 0), METAL_DARK, false)    # switch box
			_block(root, Vector3(0.3, 0.3, 0.05), Vector3(1.0, 1.4, 0.48), Color(0.3, 0.9, 0.4), false)
			_block(root, Vector3(0.12, 0.5, 0.12), Vector3(1.0, 2.35, 0), METAL, false)   # terminal for the cables
			_collider(root, Vector3(2.4, 2.0, 2.0), Vector3(0, 1.0, 0))
			var hum := _glow(Color(0.5, 0.8, 1.0), 2.0)
			var spark := MeshInstance3D.new()
			spark.mesh = _sphere(0.12)
			spark.material_override = hum
			spark.position = Vector3(1.0, 2.65, 0)
			root.add_child(spark)
			_fx(root, "sparks", Vector3(1.0, 2.6, 0), false, 0.6)
		"power_pole":
			var pole := MeshInstance3D.new()
			pole.mesh = _cylinder(0.14, 5.0)
			pole.material_override = Player._flat(LOG.darkened(0.15))
			pole.position.y = 2.5
			root.add_child(pole)
			_block(root, Vector3(1.4, 0.12, 0.12), Vector3(0, 4.6, 0), LOG.darkened(0.2), false)
			for x in [-0.6, 0.0, 0.6]:
				_block(root, Vector3(0.1, 0.16, 0.1), Vector3(x, 4.74, 0), PAINT_WHITE, false)   # insulators
			_collider(root, Vector3(0.3, 5.0, 0.3), Vector3(0, 2.5, 0))
		"street_lamp":
			var post := MeshInstance3D.new()
			post.mesh = _cylinder(0.08, 3.4)
			post.material_override = Player._flat(METAL_DARK)
			post.position.y = 1.7
			root.add_child(post)
			_block(root, Vector3(0.7, 0.08, 0.08), Vector3(0.3, 3.35, 0), METAL_DARK, false)
			_block(root, Vector3(0.36, 0.18, 0.36), Vector3(0.6, 3.3, 0), METAL_DARK, false)
			var lamp := Node3D.new()
			lamp.name = "Lamp"
			lamp.position = Vector3(0.6, 3.15, 0)
			lamp.visible = false
			var bulb := MeshInstance3D.new()
			bulb.mesh = _sphere(0.14)
			bulb.material_override = _glow(Color(1.0, 0.92, 0.65), 3.0)
			lamp.add_child(bulb)
			var light := OmniLight3D.new()
			light.light_color = Color(1.0, 0.9, 0.65)
			light.light_energy = 1.4
			light.omni_range = 9.0
			light.position.y = -0.2
			lamp.add_child(light)
			root.add_child(lamp)
			_collider(root, Vector3(0.2, 3.4, 0.2), Vector3(0, 1.7, 0))
		"concrete_floor":
			_block(root, Vector3(4, 2, 4), Vector3(0, -1.0, 0), CONCRETE, true)
			for k in 2:   # expansion joints
				_block(root, Vector3(4.02, 0.02, 0.04), Vector3(0, 0.005, -1.0 + k * 2.0), CONCRETE.darkened(0.2), false)
				_block(root, Vector3(0.04, 0.02, 4.02), Vector3(-1.0 + k * 2.0, 0.005, 0), CONCRETE.darkened(0.2), false)
		"road":
			_block(root, Vector3(4, 2, 4), Vector3(0, -1.0, 0), TARMAC, true)
			for k in 2:   # a dashed white centre line, along the road
				_block(root, Vector3(1.2, 0.02, 0.14), Vector3(-1.0 + k * 2.0, 0.01, 0), LINE_WHITE, false)
			for side in [-1.8, 1.8]:   # kerbs
				_block(root, Vector3(4.0, 0.12, 0.2), Vector3(0, 0.06, side), CONCRETE, false)
		"concrete_wall":
			_block(root, Vector3(4, 3, 0.3), Vector3(0, 1.5, 0), CONCRETE, true)
			for k in 2:
				_block(root, Vector3(0.04, 3.0, 0.32), Vector3(-1.33 + k * 2.66, 1.5, 0), CONCRETE.darkened(0.18), false)
		"glass_wall":
			_block(root, Vector3(4, 0.15, 0.22), Vector3(0, 0.075, 0), METAL_DARK, false)
			_block(root, Vector3(4, 0.15, 0.22), Vector3(0, 2.925, 0), METAL_DARK, false)
			for x in [-1.95, -0.65, 0.65, 1.95]:
				_block(root, Vector3(0.1, 3.0, 0.22), Vector3(x, 1.5, 0), METAL_DARK, false)
			var pane := MeshInstance3D.new()
			pane.mesh = _box(Vector3(3.9, 2.7, 0.06))
			pane.material_override = _glass()
			pane.position.y = 1.5
			pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(pane)
			_collider(root, Vector3(4, 3, 0.2), Vector3(0, 1.5, 0))
		"apartment_block":
			_block(root, Vector3(3.8, 8.4, 3.8), Vector3(0, 4.2, 0), CONCRETE, true)
			_block(root, Vector3(4.0, 0.4, 4.0), Vector3(0, 8.6, 0), CONCRETE.darkened(0.25), false)
			_block(root, Vector3(0.9, 0.7, 0.9), Vector3(1.0, 9.15, -1.0), METAL_DARK, false)   # roof plant
			_block(root, Vector3(1.0, 1.8, 0.1), Vector3(0, 0.9, 1.92), Color(0.15, 0.12, 0.1), false)   # front door
			var lit := _glow(WINDOW_LIT, 1.2)
			var dark := _glass()
			for floor_i in 4:
				for side in 4:
					var a := side * PI / 2.0
					var face := Basis(Vector3.UP, a)
					for k in 3:
						if floor_i == 0 and side == 0 and k == 1:
							continue   # the door goes there
						var w := MeshInstance3D.new()
						w.mesh = _box(Vector3(0.7, 0.9, 0.06))
						w.material_override = lit if (floor_i * 7 + side * 3 + k) % 3 != 0 else dark
						w.position = face * Vector3(-1.2 + k * 1.2, 1.4 + floor_i * 1.9, 1.91)
						w.rotation.y = a
						w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
						root.add_child(w)
		"rocket":
			_rocket(root)
		"radio_mast":
			_block(root, Vector3(1.0, 0.3, 1.0), Vector3(0, 0.15, 0), CONCRETE, true)
			for k in 4:   # a tapering lattice, in four sections
				var w := 0.5 - k * 0.1
				_block(root, Vector3(w, 2.8, w), Vector3(0, 1.7 + k * 2.8, 0), PAINT_RED if k % 2 == 0 else PAINT_WHITE, false)
			_block(root, Vector3(0.9, 0.08, 0.08), Vector3(0, 9.0, 0), METAL_DARK, false)   # dish arm
			var dish := MeshInstance3D.new()
			dish.mesh = _cylinder(0.4, 0.1)
			dish.material_override = Player._flat(PAINT_WHITE)
			dish.rotation.x = PI / 2.0
			dish.position = Vector3(0.45, 9.0, 0.1)
			root.add_child(dish)
			var beacon := Node3D.new()
			beacon.position.y = 12.4
			var bulb := MeshInstance3D.new()
			bulb.mesh = _sphere(0.18)
			bulb.material_override = _glow(Color(1.0, 0.15, 0.1), 3.0)
			beacon.add_child(bulb)
			var red := OmniLight3D.new()
			red.light_color = Color(1.0, 0.2, 0.15)
			red.light_energy = 1.2
			red.omni_range = 6.0
			beacon.add_child(red)
			root.add_child(beacon)
			_blinkers.append(beacon)
			_collider(root, Vector3(0.6, 12.0, 0.6), Vector3(0, 6.0, 0))
		"castle_wall":
			_block(root, Vector3(4, 5, 0.8), Vector3(0, 2.5, 0), STONE, true)
			for k in 4:
				_block(root, Vector3(0.7, 0.6, 0.8), Vector3(-1.5 + k * 1.0, 5.3, 0), STONE, false)
			for k in 4:
				_block(root, Vector3(4.02, 0.06, 0.82), Vector3(0, 1.0 + k * 1.2, 0), STONE_DARK, false)
		"castle_gate":
			_block(root, Vector3(1.3, 5, 0.8), Vector3(-1.35, 2.5, 0), STONE, true)
			_block(root, Vector3(1.3, 5, 0.8), Vector3(1.35, 2.5, 0), STONE, true)
			_block(root, Vector3(1.4, 1.6, 0.8), Vector3(0, 4.2, 0), STONE, true)
			for k in 4:
				_block(root, Vector3(0.08, 0.9, 0.08), Vector3(-0.5 + k * 0.33, 3.15, 0), METAL_DARK, false)
			for k in 4:
				_block(root, Vector3(0.7, 0.6, 0.8), Vector3(-1.5 + k * 1.0, 5.3, 0), STONE, false)
		"castle_tower":
			_block(root, Vector3(3.6, 8, 3.6), Vector3(0, 4.0, 0), STONE, true)
			_block(root, Vector3(4.0, 0.5, 4.0), Vector3(0, 8.25, 0), STONE_DARK, false)
			for k in 8:
				var a := k * TAU / 8.0
				_block(root, Vector3(0.7, 0.7, 0.7), Vector3(cos(a) * 1.7, 8.85, sin(a) * 1.7), STONE, false)
			for k in 3:
				_block(root, Vector3(0.2, 0.8, 0.1), Vector3(0, 2.2 + k * 2.0, 1.82), METAL_DARK, false)
			_block(root, Vector3(0.1, 1.2, 0.8), Vector3(0, 9.4, 0), PAINT_RED, false)
		"market":
			_block(root, Vector3(3.2, 0.9, 0.8), Vector3(0, 0.45, 0), LOG, true)
			for k in 6:
				_block(root, Vector3(0.6, 0.06, 2.0), Vector3(-1.5 + k * 0.6, 2.6, 0.2), PAINT_RED if k % 2 == 0 else PAINT_WHITE, false)
			for x in [-1.6, 1.6]:
				_block(root, Vector3(0.1, 2.6, 0.1), Vector3(x, 1.3, 1.0), STICK, false)
				_block(root, Vector3(0.1, 2.6, 0.1), Vector3(x, 1.3, -0.5), STICK, false)
			for k in 3:
				_block(root, Vector3(0.5, 0.12 + k * 0.12, 0.5), Vector3(-0.8 + k * 0.1, 1.0 + (0.12 + k * 0.12) * 0.5, 0.0), COIN, false)
			_block(root, Vector3(0.7, 0.6, 0.7), Vector3(1.0, 1.2, 0.0), CHEST, false)
			_block(root, Vector3(0.8, 0.7, 0.7), Vector3(2.0, 0.35, 0.4), CHEST, true)
		"track":
			for k in 8:
				_block(root, Vector3(0.18, 0.12, 3.4), Vector3(-1.75 + k * 0.5, 0.06, 0), STICK, false)
			for side in [-0.7, 0.7]:
				_block(root, Vector3(4.0, 0.12, 0.1), Vector3(0, 0.2, side), METAL, false)
		"ore_cart":
			_block(root, Vector3(1.6, 0.6, 1.0), Vector3(0, 0.7, 0), LOG, true)
			_block(root, Vector3(1.3, 0.25, 0.7), Vector3(0, 1.1, 0), STONE_DARK, false)
			for k in 4:
				var wheel := MeshInstance3D.new()
				wheel.mesh = _cylinder(0.22, 0.08)
				wheel.material_override = Player._flat(METAL_DARK)
				wheel.rotation.x = PI / 2.0
				wheel.position = Vector3(-0.55 + (k % 2) * 1.1, 0.25, -0.55 + (k / 2) * 1.1)
				root.add_child(wheel)
		"grand_exchange":
			_block(root, Vector3(7.4, 0.5, 4.2), Vector3(0, 0.25, 0), STONE_DARK, true)
			_block(root, Vector3(6.6, 3.2, 3.4), Vector3(0, 2.1, 0), STONE, true)
			for k in 6:
				_block(root, Vector3(0.5, 3.4, 0.5), Vector3(-3.0 + k * 1.2, 2.2, 1.9), PAINT_WHITE, false)
			_block(root, Vector3(7.4, 0.5, 4.2), Vector3(0, 4.05, 0), STONE_DARK, false)
			_block(root, Vector3(5.2, 0.7, 3.4), Vector3(0, 4.65, 0), STONE, false)
			_block(root, Vector3(3.2, 0.6, 3.0), Vector3(0, 5.3, 0), COIN, false)
			_block(root, Vector3(1.4, 2.0, 0.1), Vector3(0, 1.4, 1.72), Color(0.2, 0.13, 0.08), false)
			_block(root, Vector3(2.6, 0.8, 0.1), Vector3(0, 3.5, 1.74), METAL_DARK, false)
			_block(root, Vector3(2.0, 0.12, 0.06), Vector3(0, 3.5, 1.8), COIN, false)
		"anvil":
			_block(root, Vector3(0.6, 0.45, 0.6), Vector3(0, 0.22, 0), LOG, true)
			_block(root, Vector3(0.5, 0.18, 0.9), Vector3(0, 0.55, 0), METAL_DARK, false)
			_block(root, Vector3(0.28, 0.14, 0.3), Vector3(0, 0.67, -0.55), METAL_DARK, false)
			_block(root, Vector3(0.45, 0.08, 0.8), Vector3(0, 0.68, 0.0), METAL, false)
			_machine_glow(root, Vector3(0, 0.75, 0.0))
			_fx(root, "sparks", Vector3(0, 0.8, 0.0), true)
		"trader":
			_block(root, Vector3(2.2, 0.9, 0.8), Vector3(0, 0.45, 0), LOG, true)
			for k in 4:
				_block(root, Vector3(0.55, 0.05, 1.3), Vector3(-0.83 + k * 0.55, 2.0, 0.0), PAINT_RED if k % 2 == 0 else PAINT_WHITE, false)
			for x in [-1.0, 1.0]:
				_block(root, Vector3(0.08, 2.0, 0.08), Vector3(x, 1.0, 0.55), STICK, false)
			_block(root, Vector3(0.6, 0.5, 0.5), Vector3(-0.6, 1.15, 0.0), STICK.lightened(0.15), false)
			_block(root, Vector3(0.4, 0.35, 0.4), Vector3(0.4, 1.07, 0.0), BRONZE, false)
			_block(root, Vector3(0.7, 0.6, 0.7), Vector3(1.6, 0.3, 0.3), CHEST, true)
		"hand_cart":
			_block(root, Vector3(1.4, 0.12, 0.9), Vector3(0, 0.55, 0), LOG, false)
			for side in [-1, 1]:
				_block(root, Vector3(1.4, 0.35, 0.08), Vector3(0, 0.75, 0.45 * side), LOG, false)
				var wheel := MeshInstance3D.new()
				wheel.mesh = _cylinder(0.32, 0.08)
				wheel.material_override = Player._flat(STICK)
				wheel.rotation.x = PI / 2.0
				wheel.position = Vector3(0.1, 0.32, 0.52 * side)
				root.add_child(wheel)
			_block(root, Vector3(0.6, 0.08, 0.08), Vector3(1.0, 0.45, 0.2), STICK, false)
			_block(root, Vector3(0.6, 0.08, 0.08), Vector3(1.0, 0.45, -0.2), STICK, false)
			_block(root, Vector3(1.1, 0.4, 0.6), Vector3(-0.05, 0.9, 0), STICK.lightened(0.1), false)
			_collider(root, Vector3(1.4, 0.9, 0.9), Vector3(0, 0.45, 0))
		"stone_floor":
			_block(root, Vector3(4, 2, 4), Vector3(0, -1.0, 0), STONE, true)
			for k in 3:
				_block(root, Vector3(4.02, 0.03, 0.06), Vector3(0, 0.005, -1.0 + k * 1.0), STONE_DARK, false)
		"stone_wall":
			_block(root, Vector3(4, 3, 0.4), Vector3(0, 1.5, 0), STONE, true)
			for k in 3:
				_block(root, Vector3(4.02, 0.06, 0.42), Vector3(0, 0.75 + k * 0.75, 0), STONE_DARK, false)
		"reed_basket":
			var basket := MeshInstance3D.new()
			var bm := CylinderMesh.new()
			bm.top_radius = 0.45
			bm.bottom_radius = 0.36
			bm.height = 0.8
			bm.radial_segments = 8
			bm.rings = 1
			basket.mesh = bm
			basket.material_override = Player._flat(THATCH)
			basket.position.y = 0.4
			root.add_child(basket)
			var rim := MeshInstance3D.new()
			rim.mesh = _cylinder(0.48, 0.08)
			rim.material_override = Player._flat(THATCH.darkened(0.3))
			rim.position.y = 0.8
			root.add_child(rim)
			_collider(root, Vector3(0.9, 0.9, 0.9), Vector3(0, 0.45, 0))
		"time_machine":
			_wreck(root, s)
		"grave":
			_block(root, Vector3(1.0, 0.35, 1.8), Vector3(0, 0.15, 0), DIRT, false)
			_block(root, Vector3(0.12, 1.1, 0.12), Vector3(0, 0.75, -0.7), STICK, false)
			_block(root, Vector3(0.6, 0.12, 0.12), Vector3(0, 1.0, -0.7), STICK, false)
			var gbeam := MeshInstance3D.new()
			gbeam.mesh = _cylinder(0.12, 30.0)
			var gm := StandardMaterial3D.new()
			gm.albedo_color = Color(1, 1, 1, 0.3)
			gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			gm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			gbeam.material_override = gm
			gbeam.position.y = 15.0
			gbeam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(gbeam)
			var glight := OmniLight3D.new()
			glight.light_energy = 0.8
			glight.omni_range = 5.0
			glight.position.y = 1.5
			root.add_child(glight)
		"campfire":
			for k in 7:
				var a := k * TAU / 7.0
				var st := MeshInstance3D.new()
				st.mesh = _sphere(0.16)
				st.material_override = Player._flat(STONE)
				st.position = Vector3(cos(a) * 0.5, 0.08, sin(a) * 0.5)
				root.add_child(st)
			for k in 3:
				var lg := MeshInstance3D.new()
				lg.mesh = _box(Vector3(0.12, 0.12, 0.8))
				lg.material_override = Player._flat(LOG)
				lg.rotation = Vector3(0.0, k * TAU / 3.0, 0.0)
				lg.position.y = 0.1
				root.add_child(lg)
			var flame := MeshInstance3D.new()
			flame.mesh = _cone(0.22, 0.6)
			var fm := StandardMaterial3D.new()
			fm.albedo_color = Color(1.0, 0.55, 0.1)
			fm.emission_enabled = true
			fm.emission = Color(1.0, 0.45, 0.05)
			fm.emission_energy_multiplier = 2.0
			fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			flame.material_override = fm
			flame.position.y = 0.4
			root.add_child(flame)
			var light := OmniLight3D.new()
			light.light_color = Color(1.0, 0.6, 0.3)
			light.light_energy = 1.6
			light.omni_range = 7.0
			light.position.y = 0.8
			root.add_child(light)
			_fx(root, "smoke", Vector3(0, 0.8, 0))
			_fx(root, "embers", Vector3(0, 0.5, 0))
		"foundation":
			_block(root, Vector3(4, 2, 4), Vector3(0, -1.0, 0), FLOOR, true)
		"wall":
			_block(root, Vector3(4, 3, 0.3), Vector3(0, 1.5, 0), WATTLE, true)
		"doorway":
			_block(root, Vector3(1.3, 3, 0.3), Vector3(-1.35, 1.5, 0), WATTLE, true)
			_block(root, Vector3(1.3, 3, 0.3), Vector3(1.35, 1.5, 0), WATTLE, true)
			_block(root, Vector3(1.4, 0.6, 0.3), Vector3(0, 2.7, 0), WATTLE, true)
		"roof":
			var roof := MeshInstance3D.new()
			var prism := PrismMesh.new()
			prism.size = Vector3(4.5, 1.6, 4.5)
			roof.mesh = prism
			roof.material_override = Player._flat(THATCH)
			roof.position.y = 3.0 + 0.8
			root.add_child(roof)
		"fence":
			_block(root, Vector3(0.12, 1.1, 0.12), Vector3(-0.95, 0.55, 0), STICK, false)
			_block(root, Vector3(0.12, 1.1, 0.12), Vector3(0.95, 0.55, 0), STICK, false)
			_block(root, Vector3(2.0, 0.1, 0.08), Vector3(0, 0.45, 0), STICK, false)
			_block(root, Vector3(2.0, 0.1, 0.08), Vector3(0, 0.85, 0), STICK, false)
			_collider(root, Vector3(2, 1, 0.15), Vector3(0, 0.5, 0))
		"chest":
			_block(root, Vector3(1.0, 0.6, 0.7), Vector3(0, 0.3, 0), CHEST, true)
			_block(root, Vector3(1.04, 0.16, 0.74), Vector3(0, 0.68, 0), CHEST.darkened(0.3), false)
		"bed":
			_block(root, Vector3(1.2, 0.25, 2.0), Vector3(0, 0.12, 0), CHEST, false)
			_block(root, Vector3(1.1, 0.12, 1.5), Vector3(0, 0.3, 0.2), FUR, false)
			_block(root, Vector3(0.8, 0.14, 0.35), Vector3(0, 0.32, -0.75), PAINT_WHITE, false)
		"belt":
			for x in [-0.82, 0.82]:   # side rails, and legs down to the ground
				_block(root, Vector3(0.14, 0.3, 2.0), Vector3(x, 0.25, 0), METAL_DARK, false)
				_block(root, Vector3(0.12, 0.9, 0.12), Vector3(x, -0.25, 0), METAL_DARK, false)
			_block(root, Vector3(1.5, 0.08, 2.0), Vector3(0, 0.3, 0), BELT, false)
			for z in [-0.5, 0.5]:   # chevrons pointing the way it runs (local -z)
				for side in [-1, 1]:
					var arrow := MeshInstance3D.new()
					arrow.mesh = _box(Vector3(0.45, 0.02, 0.08))
					arrow.material_override = Player._flat(LINE_WHITE.darkened(0.3))
					arrow.position = Vector3(side * 0.17, 0.35, z)
					arrow.rotation.y = side * deg_to_rad(35.0)
					root.add_child(arrow)
		"splitter", "merger":
			var tint := Color(0.95, 0.65, 0.15) if s["type"] == "splitter" else Color(0.3, 0.6, 0.95)
			_block(root, Vector3(1.8, 0.5, 1.8), Vector3(0, 0.25, 0), METAL_DARK, true)
			_block(root, Vector3(1.6, 0.4, 1.6), Vector3(0, 0.7, 0), tint, false)
			_block(root, Vector3(1.5, 0.08, 1.5), Vector3(0, 0.3, 0), BELT, false)
			# Arrows on top: a splitter sends three ways, a merger takes in three ways.
			var ways := [Vector3(0, 0, -1), Vector3(-1, 0, 0), Vector3(1, 0, 0)]
			for w in ways:
				_block(root, Vector3(0.25, 0.06, 0.25), Vector3(0, 0.93, 0) + w * 0.55, LINE_WHITE, false)
			_block(root, Vector3(0.3, 0.08, 0.6), Vector3(0, 0.94, -0.2 if s["type"] == "merger" else 0.2), LINE_WHITE, false)
		"storage_container":
			_block(root, Vector3(1.8, 1.5, 1.8), Vector3(0, 0.75, 0), METAL, true)
			for y in [0.25, 0.75, 1.25]:
				_block(root, Vector3(1.84, 0.08, 1.84), Vector3(0, y, 0), METAL_DARK, false)
			_block(root, Vector3(0.9, 1.0, 0.06), Vector3(0, 0.7, 0.92), METAL_DARK, false)
			_block(root, Vector3(0.12, 0.12, 0.06), Vector3(0.3, 0.75, 0.96), COIN, false)
		"miner":
			_block(root, Vector3(1.9, 0.3, 1.9), Vector3(0, 0.15, 0), METAL_DARK, false)
			for c in [Vector2(-0.8, -0.8), Vector2(0.8, -0.8), Vector2(-0.8, 0.8), Vector2(0.8, 0.8)]:
				_block(root, Vector3(0.18, 2.4, 0.18), Vector3(c.x, 1.3, c.y), METAL_DARK, false)
			_block(root, Vector3(1.9, 0.2, 1.9), Vector3(0, 2.4, 0), METAL, false)
			_block(root, Vector3(1.1, 0.6, 1.1), Vector3(0, 2.8, 0), PAINT_RED, false)   # motor
			_block(root, Vector3(0.35, 2.0, 0.35), Vector3(0, 1.4, 0), METAL, false)    # drill shaft
			var bit := MeshInstance3D.new()
			bit.mesh = _cone(0.35, 0.7)
			bit.material_override = Player._flat(METAL_DARK)
			bit.rotation.x = PI
			bit.position.y = 0.45
			root.add_child(bit)
			_block(root, Vector3(0.7, 0.4, 0.6), Vector3(0, 0.55, -0.85), METAL, false)   # chute out the front
			_block(root, Vector3(0.3, 0.06, 0.5), Vector3(0, 3.12, -0.2), LINE_WHITE, false)
			_collider(root, Vector3(1.9, 3.0, 1.9), Vector3(0, 1.5, 0))
			_factory_glow(root, Vector3(0, 2.8, -0.6))
			_fx(root, "dust", Vector3(0, 0.3, 0), true)
		"smelter":
			_block(root, Vector3(1.8, 1.6, 1.8), Vector3(0, 0.8, 0), BRICK, true)
			_block(root, Vector3(1.9, 0.25, 1.9), Vector3(0, 1.7, 0), STONE_DARK, false)
			_block(root, Vector3(0.5, 1.0, 0.5), Vector3(0.4, 2.3, 0.4), BRICK.darkened(0.2), false)   # chimney
			_block(root, Vector3(0.8, 0.5, 0.1), Vector3(0, 0.6, -0.92), Color(0.1, 0.07, 0.06), false)   # mouth, front
			_block(root, Vector3(0.6, 0.3, 0.1), Vector3(0, 1.1, 0.92), METAL_DARK, false)   # hopper, back
			_block(root, Vector3(0.3, 0.06, 0.5), Vector3(-0.4, 1.86, -0.2), LINE_WHITE, false)
			_factory_glow(root, Vector3(0, 0.55, -0.95))
			_fx(root, "smoke", Vector3(0.4, 3.0, 0.4), true)
			_fx(root, "embers", Vector3(0, 0.6, -1.0), true)
		"constructor":
			_block(root, Vector3(1.8, 1.0, 1.8), Vector3(0, 0.5, 0), METAL, true)
			_block(root, Vector3(1.6, 0.2, 1.6), Vector3(0, 1.1, 0), METAL_DARK, false)
			for x in [-0.7, 0.7]:   # press frame
				_block(root, Vector3(0.2, 0.9, 0.2), Vector3(x, 1.6, 0), Color(0.95, 0.75, 0.2), false)
			_block(root, Vector3(1.6, 0.25, 0.4), Vector3(0, 2.0, 0), Color(0.95, 0.75, 0.2), false)
			_block(root, Vector3(0.6, 0.35, 0.6), Vector3(0, 1.4, 0), METAL_DARK, false)   # press head
			_block(root, Vector3(0.8, 0.3, 0.1), Vector3(0, 0.45, -0.92), METAL_DARK, false)   # out slot
			_block(root, Vector3(0.3, 0.06, 0.5), Vector3(0, 2.15, -0.3), LINE_WHITE, false)
			_factory_glow(root, Vector3(0, 0.5, -0.95))
			_fx(root, "sparks", Vector3(0, 1.25, 0), true, 0.7)
		"assembler":
			_block(root, Vector3(1.8, 0.5, 1.8), Vector3(0, 0.25, 0), METAL_DARK, true)
			_block(root, Vector3(1.7, 1.3, 1.7), Vector3(0, 1.15, 0), Color(0.3, 0.45, 0.6), true)
			_block(root, Vector3(1.8, 0.2, 1.8), Vector3(0, 1.9, 0), METAL_DARK, false)
			for x in [-0.5, 0.5]:   # robot arms on top
				_block(root, Vector3(0.18, 0.6, 0.18), Vector3(x, 2.3, 0.2), Color(0.95, 0.75, 0.2), false)
				_block(root, Vector3(0.18, 0.18, 0.6), Vector3(x, 2.6, -0.05), Color(0.95, 0.75, 0.2), false)
			_block(root, Vector3(1.0, 0.5, 0.06), Vector3(0, 1.2, -0.88), _glass().albedo_color, false)   # window
			_block(root, Vector3(0.8, 0.3, 0.1), Vector3(0, 0.45, -0.92), METAL, false)   # out slot
			_block(root, Vector3(0.3, 0.06, 0.5), Vector3(0, 2.05, -0.5), LINE_WHITE, false)
			_factory_glow(root, Vector3(0, 1.2, -0.95))
			_fx(root, "sparks", Vector3(0, 2.4, -0.2), true, 0.6)
		"home":
			_home(root, str(s.get("style", "tent")))
		"dirt_path":
			_block(root, Vector3(2, 0.6, 2), Vector3(0, -0.28, 0), PATH_DIRT, false)
			for k in 3:   # a few pebbles
				var pb := MeshInstance3D.new()
				pb.mesh = _sphere(0.08)
				pb.material_override = Player._flat(STONE)
				pb.position = Vector3(-0.6 + k * 0.55, 0.03, 0.4 - k * 0.35)
				root.add_child(pb)
		"cobble_path":
			_block(root, Vector3(2, 0.6, 2), Vector3(0, -0.28, 0), COBBLE.darkened(0.3), false)
			for i in 4:
				for j in 4:
					var c := COBBLE.darkened(0.12 * float((i * 3 + j * 5) % 3))
					_block(root, Vector3(0.44, 0.06, 0.44), Vector3(-0.75 + i * 0.5, 0.03, -0.75 + j * 0.5), c, false)
		"totem" when age >= 3:
			_town_centre(root)
		"totem":
			var pole := MeshInstance3D.new()
			pole.mesh = _cylinder(0.3, 3.2)
			pole.material_override = Player._flat(FLOOR)
			pole.position.y = 1.6
			root.add_child(pole)
			_block(root, Vector3(0.66, 0.5, 0.2), Vector3(0, 2.6, -0.22), PAINT_RED, false)
			_block(root, Vector3(0.5, 0.4, 0.2), Vector3(0, 1.8, -0.22), PAINT_WHITE, false)
			_block(root, Vector3(1.6, 0.18, 0.18), Vector3(0, 2.95, 0), PAINT_RED, false)
			if int(s.get("tier", 0)) >= 1:
				# Village tier: a taller pole with banners.
				var top := MeshInstance3D.new()
				top.mesh = _cylinder(0.18, 1.4)
				top.material_override = Player._flat(FLOOR)
				top.position.y = 3.9
				root.add_child(top)
				_block(root, Vector3(0.05, 0.9, 0.7), Vector3(0.0, 4.1, 0.4), PAINT_RED, false)
				_block(root, Vector3(0.05, 0.9, 0.7), Vector3(0.0, 4.1, -0.4), PAINT_WHITE, false)
			if int(s.get("tier", 0)) >= 5:
				# Metropolis: a golden crown on the pole.
				var orb := MeshInstance3D.new()
				orb.mesh = _sphere(0.4)
				orb.material_override = _glow(COIN, 1.2)
				orb.position.y = 4.8
				root.add_child(orb)
			_collider(root, Vector3(0.7, 3.2, 0.7), Vector3(0, 1.6, 0))
		"farm_plot":
			var soil := MeshInstance3D.new()
			soil.mesh = _box(Vector3(2.0, 0.2, 2.0))
			soil.material_override = Player._flat(DIRT)
			soil.position.y = 0.02
			root.add_child(soil)
	return root


## A villager home, door on local +z, drawn in its age's style.
func _home(root: Node3D, style: String) -> void:
	_block(root, Vector3(4.2, 1.6, 4.2), Vector3(0, -0.72, 0), STONE_DARK if style != "tent" else DIRT, false)   # plinth, hides slopes
	match style:
		"tent":
			var c := MeshInstance3D.new()
			c.mesh = _cone(1.7, 2.6)
			c.material_override = Player._flat(HIDE)
			c.position.y = 1.3
			root.add_child(c)
			for k in 3:   # poles poking out of the top
				_block(root, Vector3(0.07, 0.7, 0.07), Vector3(-0.1 + k * 0.1, 2.75, 0), STICK, false)
			_block(root, Vector3(0.7, 1.1, 0.1), Vector3(0, 0.55, 1.2), DOOR, false)
			_collider(root, Vector3(2.2, 2.0, 2.2), Vector3(0, 1.0, 0))
		"hut":
			var w := MeshInstance3D.new()
			w.mesh = _cylinder(1.8, 1.8)
			w.material_override = Player._flat(MUD)
			w.position.y = 0.9
			root.add_child(w)
			var r := MeshInstance3D.new()
			r.mesh = _cone(2.3, 1.9)
			r.material_override = Player._flat(THATCH)
			r.position.y = 2.75
			root.add_child(r)
			_block(root, Vector3(0.8, 1.4, 0.2), Vector3(0, 0.7, 1.75), DOOR, false)
			_collider(root, Vector3(3.2, 1.8, 3.2), Vector3(0, 0.9, 0))
		"cottage":
			_block(root, Vector3(3.6, 2.4, 3.0), Vector3(0, 1.2, 0), PAINT_WHITE, true)
			for x in [-1.75, 1.75]:   # corner and middle beams
				_block(root, Vector3(0.14, 2.4, 3.04), Vector3(x, 1.2, 0), BEAM, false)
			_block(root, Vector3(3.64, 0.14, 3.04), Vector3(0, 2.35, 0), BEAM, false)
			for side in [-1, 1]:   # a steep roof, two slopes
				var slope := MeshInstance3D.new()
				slope.mesh = _box(Vector3(3.9, 0.16, 2.3))
				slope.material_override = Player._flat(THATCH.darkened(0.15))
				slope.position = Vector3(0, 3.2, side * 0.8)
				slope.rotation.x = side * deg_to_rad(48.0)
				root.add_child(slope)
			_block(root, Vector3(3.5, 1.2, 0.1), Vector3(0, 2.95, 0), PAINT_WHITE, false)   # gable fill
			_block(root, Vector3(0.9, 1.7, 0.1), Vector3(0, 0.85, 1.52), DOOR, false)
			for x in [-1.1, 1.1]:
				_block(root, Vector3(0.6, 0.6, 0.08), Vector3(x, 1.4, 1.52), WINDOW_LIT.darkened(0.3), false)
		"terrace":
			_block(root, Vector3(4.0, 4.4, 3.4), Vector3(0, 2.2, 0), BRICK, true)
			_block(root, Vector3(4.2, 0.3, 3.6), Vector3(0, 4.55, 0), SLATE, false)
			for side in [-1, 1]:
				var slope := MeshInstance3D.new()
				slope.mesh = _box(Vector3(4.2, 0.14, 2.0))
				slope.material_override = Player._flat(SLATE)
				slope.position = Vector3(0, 5.15, side * 0.8)
				slope.rotation.x = side * deg_to_rad(35.0)
				root.add_child(slope)
			_block(root, Vector3(0.5, 1.4, 0.5), Vector3(1.4, 5.6, -0.6), BRICK.darkened(0.2), false)   # chimney
			_block(root, Vector3(0.9, 1.9, 0.1), Vector3(-1.1, 0.95, 1.72), DOOR, false)
			var lit := _glow(WINDOW_LIT, 1.0)
			for p in [Vector3(0.9, 1.3, 1.72), Vector3(-1.1, 3.3, 1.72), Vector3(0.9, 3.3, 1.72)]:
				var wi := MeshInstance3D.new()
				wi.mesh = _box(Vector3(0.9, 1.0, 0.06))
				wi.material_override = lit
				wi.position = p
				wi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				root.add_child(wi)
		"flat":
			_block(root, Vector3(4.0, 6.0, 3.6), Vector3(0, 3.0, 0), CONCRETE, true)
			_block(root, Vector3(4.2, 0.3, 3.8), Vector3(0, 6.15, 0), CONCRETE.darkened(0.25), false)
			_block(root, Vector3(1.0, 2.1, 0.1), Vector3(0, 1.05, 1.82), METAL_DARK, false)
			var glass := _glass()
			var lit := _glow(WINDOW_LIT, 1.1)
			for floor_i in 2:
				for k in 2:
					if floor_i == 0 and k == 0:
						continue
					var wi := MeshInstance3D.new()
					wi.mesh = _box(Vector3(1.4, 1.4, 0.06))
					wi.material_override = lit if (floor_i + k) % 2 == 0 else glass
					wi.position = Vector3(-1.0 + k * 2.0, 1.6 + floor_i * 2.9, 1.82)
					wi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					root.add_child(wi)
			_block(root, Vector3(2.4, 0.15, 0.7), Vector3(0, 3.1, 2.15), CONCRETE.darkened(0.1), false)   # balcony
			_block(root, Vector3(2.4, 0.6, 0.06), Vector3(0, 3.45, 2.48), METAL, false)


## The town centre that replaces the totem from the Iron Age on.
func _town_centre(root: Node3D) -> void:
	if age <= 4:
		# A stone column with a brazier on top.
		_block(root, Vector3(1.4, 0.4, 1.4), Vector3(0, 0.2, 0), STONE_DARK, false)
		var col := MeshInstance3D.new()
		col.mesh = _cylinder(0.35, 3.0)
		col.material_override = Player._flat(STONE)
		col.position.y = 1.9
		root.add_child(col)
		_block(root, Vector3(0.9, 0.3, 0.9), Vector3(0, 3.55, 0), BRONZE if age == 3 else STONE_DARK, false)
		var bowl := Node3D.new()
		bowl.position.y = 3.7
		root.add_child(bowl)
		_fire(bowl, 0.6)
		_collider(root, Vector3(1.4, 3.7, 1.4), Vector3(0, 1.85, 0))
		return
	if age <= 7:
		# A brick clock tower; the faces light up once there's electricity.
		_block(root, Vector3(1.6, 6.0, 1.6), Vector3(0, 3.0, 0), BRICK, true)
		_block(root, Vector3(1.8, 0.3, 1.8), Vector3(0, 6.15, 0), STONE, false)
		var cap := MeshInstance3D.new()
		cap.mesh = _cone(1.3, 1.6)
		cap.material_override = Player._flat(SLATE)
		cap.position.y = 7.1
		cap.rotation.y = PI / 4.0
		root.add_child(cap)
		var face_mat := _glow(PAINT_WHITE, 1.3) if age >= 7 else Player._flat(PAINT_WHITE)
		for side in 4:
			var a := side * PI / 2.0
			var face := MeshInstance3D.new()
			face.mesh = _cylinder(0.5, 0.06)
			face.material_override = face_mat
			face.rotation = Vector3(PI / 2.0, a, 0)
			face.position = Basis(Vector3.UP, a) * Vector3(0, 5.2, 0.82)
			root.add_child(face)
			var hand := MeshInstance3D.new()
			hand.mesh = _box(Vector3(0.06, 0.4, 0.04))
			hand.material_override = Player._flat(METAL_DARK)
			hand.rotation.y = a
			hand.position = Basis(Vector3.UP, a) * Vector3(0, 5.32, 0.86)
			root.add_child(hand)
		_block(root, Vector3(0.7, 1.6, 0.1), Vector3(0, 0.8, 0.82), DOOR, false)
		return
	# Space-age city hall: a glass spire on a concrete plinth.
	_block(root, Vector3(1.8, 0.5, 1.8), Vector3(0, 0.25, 0), CONCRETE, false)
	_block(root, Vector3(1.2, 7.0, 1.2), Vector3(0, 4.0, 0), METAL_DARK, true)
	var spire := MeshInstance3D.new()
	spire.mesh = _box(Vector3(1.3, 7.0, 1.3))
	spire.material_override = _glass()
	spire.position.y = 4.0
	root.add_child(spire)
	var tip := MeshInstance3D.new()
	tip.mesh = _cone(0.8, 2.4)
	tip.material_override = _glass()
	tip.position.y = 8.7
	root.add_child(tip)
	var beacon := MeshInstance3D.new()
	beacon.mesh = _sphere(0.25)
	beacon.material_override = _glow(BEAM_BLUE, 2.0)
	beacon.position.y = 10.0
	root.add_child(beacon)


## A small fire with a flame, glow and light, scaled up for the fire circle.
func _fire(root: Node3D, k: float) -> void:
	for i in 3:
		var lg := MeshInstance3D.new()
		lg.mesh = _box(Vector3(0.12, 0.12, 0.8) * k)
		lg.material_override = Player._flat(LOG)
		lg.rotation = Vector3(0.0, i * TAU / 3.0, 0.0)
		lg.position.y = 0.1
		root.add_child(lg)
	var flame := MeshInstance3D.new()
	flame.mesh = _cone(0.22 * k, 0.6 * k)
	flame.material_override = _glow(Color(1.0, 0.55, 0.1), 2.0)
	flame.position.y = 0.4 * k
	root.add_child(flame)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.6, 0.3)
	light.light_energy = 1.6
	light.omni_range = 7.0 * k
	light.position.y = 0.8 * k
	root.add_child(light)
	_fx(root, "smoke", Vector3(0, 0.9 * k, 0), false, k)
	_fx(root, "embers", Vector3(0, 0.5 * k, 0), false, k)


## The crashed time machine: a tilted pod on scorched ground, a beam of light so you can find it,
## and the parts you've built so far.
func _wreck(root: Node3D, s: Dictionary) -> void:
	_fx(root, "smoke", Vector3(0.4, 1.9, 0.0))
	_fx(root, "sparks", Vector3(-0.3, 1.6, 0.4))
	var scorch := MeshInstance3D.new()
	scorch.mesh = _cylinder(2.8, 0.06)
	scorch.material_override = Player._flat(SCORCH)
	scorch.position.y = 0.03
	root.add_child(scorch)
	var pod := Node3D.new()
	pod.rotation = Vector3(0.0, 0.0, 0.28)
	pod.position = Vector3(0.0, 0.2, 0.0)
	root.add_child(pod)
	var hull := MeshInstance3D.new()
	var hm := CylinderMesh.new()
	hm.top_radius = 1.2
	hm.bottom_radius = 1.45
	hm.height = 1.7
	hm.radial_segments = 10
	hm.rings = 1
	hull.mesh = hm
	hull.material_override = Player._flat(METAL)
	hull.position.y = 0.85
	pod.add_child(hull)
	var dome := MeshInstance3D.new()
	var dm := SphereMesh.new()
	dm.radius = 1.2
	dm.height = 1.4
	dm.radial_segments = 10
	dm.rings = 4
	dome.mesh = dm
	dome.material_override = Player._flat(METAL_DARK)
	dome.position.y = 1.75
	pod.add_child(dome)
	for k in 3:
		var fin := MeshInstance3D.new()
		fin.mesh = _box(Vector3(0.12, 1.1, 0.9))
		fin.material_override = Player._flat(METAL_DARK)
		var a := k * TAU / 3.0 + 0.4
		fin.position = Vector3(cos(a) * 1.45, 0.5, sin(a) * 1.45)
		fin.rotation = Vector3(0.3, -a, 0.0)
		pod.add_child(fin)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.38
	tm.outer_radius = 0.55
	tm.rings = 10
	tm.ring_segments = 4
	ring.mesh = tm
	ring.material_override = Player._flat(METAL_DARK)
	ring.rotation.x = PI / 2.0
	ring.position = Vector3(0.0, 1.0, 1.42)
	pod.add_child(ring)
	var built := Ages.part_step(s, "ember_core")
	if built > 0:
		var core := MeshInstance3D.new()
		var cm := SphereMesh.new()
		cm.radius = 0.15 + 0.1 * built
		cm.height = cm.radius * 2.0
		cm.radial_segments = 8
		cm.rings = 4
		core.mesh = cm
		core.material_override = _glow(EMBER, 1.0 + built)
		core.position = Vector3(0.0, 1.0, 1.5)
		pod.add_child(core)
	var done := Ages.part_complete(s, "ember_core")
	var beam := MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 0.05
	bm.bottom_radius = 0.35
	bm.height = 80.0
	bm.radial_segments = 6
	bm.rings = 1
	beam.mesh = bm
	var beam_mat := StandardMaterial3D.new()
	beam_mat.albedo_color = Color(Color(1.0, 0.62, 0.15) if done else BEAM_BLUE, 0.35)
	beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	beam_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	beam_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	beam.mesh.material = beam_mat
	beam.position.y = 41.0
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(beam)
	var light := OmniLight3D.new()
	light.light_color = EMBER if done else BEAM_BLUE
	light.light_energy = 1.2
	light.omni_range = 8.0
	light.position.y = 2.5
	root.add_child(light)
	_collider(root, Vector3(2.8, 2.6, 2.8), Vector3(0, 1.3, 0))


## A launch pad, a service tower, and the rocket itself (a child node, so it can fly off).
func _rocket(root: Node3D) -> void:
	_block(root, Vector3(7.6, 0.4, 7.6), Vector3(0, 0.2, 0), CONCRETE, true)
	_block(root, Vector3(3.0, 0.1, 3.0), Vector3(0, 0.45, 0), SCORCH, false)
	for k in 4:   # the service tower, red and white
		_block(root, Vector3(0.9, 3.5, 0.9), Vector3(2.9, 2.15 + k * 3.5, -2.9), PAINT_RED if k % 2 == 0 else PAINT_WHITE, false)
	_block(root, Vector3(2.4, 0.2, 0.3), Vector3(1.9, 11.0, -1.9), METAL_DARK, false)   # arm
	_collider(root, Vector3(1.0, 14.0, 1.0), Vector3(2.9, 7.0, -2.9))
	var rocket := Node3D.new()
	rocket.name = "Rocket"
	rocket.position.y = 0.4
	root.add_child(rocket)
	var body := MeshInstance3D.new()
	body.mesh = _cylinder(0.9, 10.0)
	(body.mesh as CylinderMesh).radial_segments = 14
	body.material_override = Player._flat(PAINT_WHITE)
	body.position.y = 6.0
	rocket.add_child(body)
	for y in [3.0, 9.0]:
		var band := MeshInstance3D.new()
		band.mesh = _cylinder(0.92, 0.5)
		(band.mesh as CylinderMesh).radial_segments = 14
		band.material_override = Player._flat(PAINT_RED)
		band.position.y = y
		rocket.add_child(band)
	var nose := MeshInstance3D.new()
	var nm := CylinderMesh.new()
	nm.top_radius = 0.0
	nm.bottom_radius = 0.9
	nm.height = 2.6
	nm.radial_segments = 14
	nose.mesh = nm
	nose.material_override = Player._flat(PAINT_RED)
	nose.position.y = 12.3
	rocket.add_child(nose)
	var window := MeshInstance3D.new()
	window.mesh = _sphere(0.3)
	window.material_override = _glow(BEAM_BLUE, 1.0)
	window.position = Vector3(0, 9.8, 0.82)
	rocket.add_child(window)
	for k in 4:
		var fin := MeshInstance3D.new()
		fin.mesh = _box(Vector3(0.12, 2.2, 1.1))
		fin.material_override = Player._flat(METAL_DARK)
		var a := k * TAU / 4.0 + PI / 4.0
		fin.position = Vector3(cos(a) * 1.25, 1.9, sin(a) * 1.25)
		fin.rotation.y = -a
		rocket.add_child(fin)
	var flame := MeshInstance3D.new()
	var fm := CylinderMesh.new()
	fm.top_radius = 0.7
	fm.bottom_radius = 0.05
	fm.height = 4.0
	flame.mesh = fm
	flame.material_override = _glow(Color(1.0, 0.6, 0.15), 4.0)
	flame.position.y = -1.6
	flame.visible = false
	flame.name = "Flame"
	rocket.add_child(flame)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.6, 0.2)
	light.light_energy = 4.0
	light.omni_range = 18.0
	light.position.y = -1.0
	light.visible = false
	light.name = "FlameLight"
	rocket.add_child(light)
	_collider(root, Vector3(1.8, 12.0, 1.8), Vector3(0, 6.4, 0))


## Sends a rocket up into the sky. A new one stands on the pad a while later. False while one is flying.
func launch(s: Dictionary) -> bool:
	var root: Node3D = _nodes.get(_id(s))
	if root == null or not root.has_node("Rocket"):
		return false
	var rocket: Node3D = root.get_node("Rocket")
	if rocket.has_meta("flying"):
		return false
	rocket.set_meta("flying", true)
	rocket.get_node("Flame").visible = true
	rocket.get_node("FlameLight").visible = true
	var smoke := Effects.make("smoke")
	smoke.position.y = 0.6
	smoke.scale = Vector3.ONE * 2.5
	smoke.emitting = true
	root.add_child(smoke)
	get_tree().create_timer(10.0).timeout.connect(smoke.queue_free)
	var tw := create_tween()
	tw.tween_property(rocket, "position:y", 1.2, 1.5).set_trans(Tween.TRANS_SINE)   # shaking free of the pad
	tw.tween_property(rocket, "position:y", 260.0, 9.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		rocket.visible = false
		rocket.get_node("Flame").visible = false
		rocket.get_node("FlameLight").visible = false
		rocket.position.y = 0.4)
	tw.tween_interval(REBUILD_SECONDS)
	tw.tween_callback(func() -> void:
		rocket.visible = true
		rocket.remove_meta("flying"))
	return true


## See-through, slightly blue and shiny, for windows.
static func _glass() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.6, 0.8, 0.9, 0.35)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.05
	m.metallic = 0.3
	return m


static func _glow(c: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = energy
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m


func _block(root: Node3D, size: Vector3, offset: Vector3, colour: Color, solid: bool) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = _box(size)
	mi.material_override = Player._flat(colour)
	mi.position = offset
	root.add_child(mi)
	if solid:
		_collider(root, size, offset)


func _collider(root: Node3D, size: Vector3, offset: Vector3) -> void:
	var body := StaticBody3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.position = offset
	body.add_child(cs)
	root.add_child(body)


static func _cylinder(r: float, h: float) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = r
	m.bottom_radius = r
	m.height = h
	m.radial_segments = 8
	m.rings = 1
	return m


static func _id(s: Dictionary) -> String:
	var p: Array = s["pos"]
	return "%s:%.2f:%.2f:%.2f" % [s["type"], p[0], p[1], p[2]]


static func _sphere(r: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 1.6
	m.radial_segments = 5
	m.rings = 2
	return m


static func _box(size: Vector3) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = size
	return m


static func _cone(r: float, h: float) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = 0.0
	m.bottom_radius = r
	m.height = h
	m.radial_segments = 5
	m.rings = 1
	return m
