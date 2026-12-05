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

var state: WorldState
var _nodes := {}        # structure dict (by instance id) -> Node3D
var _refresh := 0.0


func rebuild() -> void:
	for n in _nodes.values():
		n.queue_free()
	_nodes.clear()
	for s in state.structures:
		_add(s)


func add(s: Dictionary) -> void:
	_add(s)


func remove(s: Dictionary) -> void:
	var id := _id(s)
	if _nodes.has(id):
		_nodes[id].queue_free()
		_nodes.erase(id)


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
	_refresh += delta
	if _refresh < 2.0 or state == null:
		return
	_refresh = 0.0
	for s in state.structures:
		if s["type"] == "farm_plot" and s.get("crop", "") != "":
			update_crop(s)


func _add(s: Dictionary) -> void:
	var root := Node3D.new()
	root.position = state.structure_position(s)
	root.rotation.y = s.get("rot", 0.0)
	match s["type"]:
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
		"totem":
			var pole := MeshInstance3D.new()
			pole.mesh = _cylinder(0.3, 3.2)
			pole.material_override = Player._flat(FLOOR)
			pole.position.y = 1.6
			root.add_child(pole)
			_block(root, Vector3(0.66, 0.5, 0.2), Vector3(0, 2.6, -0.22), PAINT_RED, false)
			_block(root, Vector3(0.5, 0.4, 0.2), Vector3(0, 1.8, -0.22), PAINT_WHITE, false)
			_block(root, Vector3(1.6, 0.18, 0.18), Vector3(0, 2.95, 0), PAINT_RED, false)
			_collider(root, Vector3(0.7, 3.2, 0.7), Vector3(0, 1.6, 0))
		"farm_plot":
			var soil := MeshInstance3D.new()
			soil.mesh = _box(Vector3(2.0, 0.2, 2.0))
			soil.material_override = Player._flat(DIRT)
			soil.position.y = 0.02
			root.add_child(soil)
	add_child(root)
	_nodes[_id(s)] = root
	if s["type"] == "farm_plot":
		update_crop(s)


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
