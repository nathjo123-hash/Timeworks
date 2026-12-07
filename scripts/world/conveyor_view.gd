class_name ConveyorView
extends MultiMeshInstance3D
## Runs the belts and factory machines every frame (only while the game is open, however far away you
## are) and draws everything riding on the belts as small coloured crates.

const CRATE := 0.34

var state: WorldState
var _grid := {}
var _structures_seen := -1
var _regrid := 0.0


func _ready() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var box := BoxMesh.new()
	box.size = Vector3.ONE * CRATE
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.8
	box.material = mat
	mm.mesh = box
	mm.instance_count = 0
	multimesh = mm
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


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
	var crates := []
	for cell in _grid:
		var s: Dictionary = _grid[cell]
		if Conveyors.CARRIERS.has(s["type"]):
			crates.append_array(Conveyors.item_positions(state, s))
	var mm := multimesh
	if mm.instance_count < crates.size():
		mm.instance_count = crates.size() + 64
	mm.visible_instance_count = crates.size()
	for i in crates.size():
		mm.set_instance_transform(i, Transform3D(Basis(), crates[i][0]))
		mm.set_instance_color(i, ItemDB.get_item(crates[i][1]).get("colour", Color.WHITE))
