class_name ConveyorView
extends Node3D
## Runs the belts and factory machines every frame (only while the game is open, however far away you
## are) and draws everything riding on the belts as itself: bars, lumps of ore, gears, plates, coils, logs and sacks.
## One draw for each kind of shape in use.

## Which model each picture shape uses (see ItemIcons.SHAPES). Anything else rides in a crate.
const LIKE := {"ingot": "bar", "brick": "bar", "ore": "lump", "rock": "lump", "lumps": "lump", "flint": "lump", "clay": "lump", "crystal": "lump", "gear": "gear", "coin": "gear",
	"plate": "plate", "circuit": "plate", "chip": "plate", "wafer": "plate", "glass": "plate", "wire": "coil", "magnet": "coil", "piston": "coil", "canister": "coil", "cartridge": "coil", "balls": "lump",
	"log": "log", "stick": "log", "sack": "sack", "seeds": "sack", "wheat": "sack", "fiber": "sack"}
const SHAPES := ["crate", "bar", "lump", "gear", "plate", "coil", "log", "sack"]

var state: WorldState
var _views := {}
var _grid := {}
var _structures_seen := -1
var _regrid := 0.0
static var _meshes := {}


func _ready() -> void:
	for s in SHAPES:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = mesh_for(s)
		mm.instance_count = 0
		var v := MultiMeshInstance3D.new()
		v.multimesh = mm
		v.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		v.visible = false
		add_child(v)
		_views[s] = v


static func shape_for(item: String) -> String:
	return LIKE.get(ItemIcons.shape_of(item), "crate")


## Each shape is one small mesh, coloured by whatever it's carrying. Darker parts are painted into its vertices.
static func mesh_for(shape: String) -> Mesh:
	if _meshes.has(shape):
		return _meshes[shape]
	var st := SurfaceTool.new()
	var parts := []       # [mesh, transform, how light]
	match shape:
		"bar":
			for q in [[Vector3(-0.09, 0.0, 0.0), 1.0], [Vector3(0.09, 0.0, 0.0), 0.92], [Vector3(0.0, 0.11, 0.0), 1.08]]:
				var b := BoxMesh.new()
				b.size = Vector3(0.15, 0.1, 0.42)
				parts.append([b, Transform3D(Basis(), q[0]), q[1]])
				var top := BoxMesh.new()
				top.size = Vector3(0.11, 0.012, 0.36)
				parts.append([top, Transform3D(Basis(), q[0] + Vector3(0, 0.052, 0)), q[1] * 1.25])
		"lump":
			for q in [[Vector3(-0.08, 0.02, 0.05), 0.17, 1.0], [Vector3(0.1, 0.0, -0.04), 0.15, 0.82], [Vector3(-0.01, 0.13, -0.05), 0.13, 1.15]]:
				var s := SphereMesh.new()
				s.radius = q[1]
				s.height = q[1] * 1.7
				s.radial_segments = 6
				s.rings = 3
				parts.append([s, Transform3D(Basis.from_euler(Vector3(q[1] * 9.0, q[1] * 31.0, 0.4)), q[0]), q[2]])
		"gear":
			var d := CylinderMesh.new()
			d.top_radius = 0.17
			d.bottom_radius = 0.17
			d.height = 0.08
			d.radial_segments = 16
			d.rings = 1
			parts.append([d, Transform3D(), 1.0])
			var hub := CylinderMesh.new()
			hub.top_radius = 0.06
			hub.bottom_radius = 0.06
			hub.height = 0.12
			hub.radial_segments = 10
			hub.rings = 1
			parts.append([hub, Transform3D(), 0.45])
			for k in 8:
				var t := BoxMesh.new()
				t.size = Vector3(0.075, 0.08, 0.08)
				parts.append([t, Transform3D(Basis(Vector3.UP, k * TAU / 8.0), Vector3(0.195, 0, 0).rotated(Vector3.UP, k * TAU / 8.0)), 0.88])
		"plate":
			for k in 3:
				var b := BoxMesh.new()
				b.size = Vector3(0.4, 0.035, 0.34)
				parts.append([b, Transform3D(Basis(Vector3.UP, (k - 1) * 0.12), Vector3(0, -0.04 + k * 0.045, 0)), 0.85 + k * 0.13])
		"coil":
			for q in [[0.15, 0.24, 1.0, 0.0], [0.19, 0.03, 0.55, 0.12], [0.19, 0.03, 0.55, -0.12]]:
				var c := CylinderMesh.new()
				c.top_radius = q[0]
				c.bottom_radius = q[0]
				c.height = q[1]
				c.radial_segments = 14
				c.rings = 1
				parts.append([c, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0.05, q[3])), q[2]])
		"log":
			for q in [[Vector3(-0.09, 0.0, 0.0), 1.0], [Vector3(0.09, 0.0, 0.0), 0.85], [Vector3(0.0, 0.14, 0.0), 1.1]]:
				var c := CylinderMesh.new()
				c.top_radius = 0.085
				c.bottom_radius = 0.085
				c.height = 0.52
				c.radial_segments = 9
				c.rings = 1
				parts.append([c, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), q[0]), q[1]])
		"sack":
			var s := SphereMesh.new()
			s.radius = 0.19
			s.height = 0.34
			s.radial_segments = 10
			s.rings = 5
			parts.append([s, Transform3D(), 1.0])
			var neck := CylinderMesh.new()
			neck.top_radius = 0.09
			neck.bottom_radius = 0.05
			neck.height = 0.1
			neck.radial_segments = 8
			neck.rings = 1
			parts.append([neck, Transform3D(Basis(), Vector3(0, 0.2, 0)), 0.75])
		_:
			var b := BoxMesh.new()
			b.size = Vector3.ONE * 0.32
			parts.append([b, Transform3D(), 1.0])
			for y in [-0.11, 0.11]:
				var r := BoxMesh.new()
				r.size = Vector3(0.34, 0.05, 0.34)
				parts.append([r, Transform3D(Basis(), Vector3(0, y, 0)), 0.62])
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q in parts:
		var a: Array = (q[0] as PrimitiveMesh).get_mesh_arrays()
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var nn: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var xf: Transform3D = q[1]
		for i: int in a[Mesh.ARRAY_INDEX]:
			st.set_color(Color(q[2], q[2], q[2]).srgb_to_linear() if q[2] < 1.0 else Color(q[2], q[2], q[2]))
			st.set_normal((xf.basis * nn[i]).normalized())
			st.add_vertex(xf * v[i])
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.45 if shape in ["bar", "gear", "plate", "coil"] else 0.85
	mat.metallic = 0.35 if shape in ["bar", "gear", "plate"] else 0.0
	st.set_material(mat)
	_meshes[shape] = st.commit()
	return _meshes[shape]


## How many things are on the belts right now.
func riding_count() -> int:
	var n := 0
	for v in _views.values():
		n += v.multimesh.visible_instance_count if v.visible else 0
	return n


## Call after belts are built or removed so the grid is rebuilt.
func dirty() -> void:
	_structures_seen = -1


func _process(delta: float) -> void:
	if state == null:
		return
	_regrid += delta
	if _structures_seen != state.structures.size() or _regrid > 1.0:
		_regrid = 0.0
		_grid = Conveyors.index(state)
		_structures_seen = state.structures.size()
		Factory.refresh_power(state, _grid)
	Conveyors.tick(state, delta, _grid)
	var riding := {}
	for cell in _grid:
		var s: Dictionary = _grid[cell]
		if not Conveyors.CARRIERS.has(s["type"]):
			continue
		var turn := Basis(Vector3.UP, float(s.get("rot", 0.0)))
		for it in Conveyors.item_positions(state, s):
			var shape := shape_for(it[1])
			if not riding.has(shape):
				riding[shape] = []
			riding[shape].append([Transform3D(turn, it[0]), it[1]])
	for shape in SHAPES:
		var v: MultiMeshInstance3D = _views[shape]
		var list: Array = riding.get(shape, [])
		v.visible = not list.is_empty()
		var mm := v.multimesh
		if mm.instance_count < list.size():
			mm.instance_count = list.size() + 32
		mm.visible_instance_count = list.size()
		for i in list.size():
			mm.set_instance_transform(i, list[i][0])
			mm.set_instance_color(i, ItemDB.get_item(list[i][1]).get("colour", Color.WHITE))
