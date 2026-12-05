class_name TestTerrain
extends StaticBody3D
## Stage 0 test ground: one low-poly heightmap tile. Stage 1 replaces it with endless chunks.

const STEP := 2.0

@export var size := 256
@export var height_scale := 12.0
@export var seed := 1234

var _noise: FastNoiseLite
var _noise_seed := -1


func height_at(x: float, z: float) -> float:
	if _noise == null or _noise_seed != seed:
		_noise = FastNoiseLite.new()
		_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
		_noise.frequency = 0.01
		_noise.seed = seed
		_noise_seed = seed
	return _noise.get_noise_2d(x, z) * height_scale


func build() -> void:
	var n := int(size / STEP) + 1
	var half := (n - 1) / 2
	var heights := PackedFloat32Array()
	heights.resize(n * n)
	for j in n:
		for i in n:
			heights[j * n + i] = height_at((i - half) * STEP, (j - half) * STEP)
	add_child(_build_mesh(n, half, heights))
	var shape := HeightMapShape3D.new()
	shape.map_width = n
	shape.map_depth = n
	shape.map_data = heights
	var col := CollisionShape3D.new()
	col.shape = shape
	col.scale = Vector3(STEP, 1.0, STEP)
	add_child(col)
	_scatter_props(half * STEP)


func _build_mesh(n: int, half: int, heights: PackedFloat32Array) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in n - 1:
		for i in n - 1:
			var a := _vert(i, j, n, half, heights)
			var b := _vert(i + 1, j, n, half, heights)
			var c := _vert(i, j + 1, n, half, heights)
			var d := _vert(i + 1, j + 1, n, half, heights)
			for v in [a, b, c, b, d, c]:
				st.set_color(_ground_colour(v.y))
				st.add_vertex(v)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 1.0
	mi.material_override = mat
	return mi


func _vert(i: int, j: int, n: int, half: int, heights: PackedFloat32Array) -> Vector3:
	return Vector3((i - half) * STEP, heights[j * n + i], (j - half) * STEP)


func _ground_colour(h: float) -> Color:
	var t := clampf((h + height_scale) / (2.0 * height_scale), 0.0, 1.0)
	if t > 0.78:
		return Color(0.55, 0.53, 0.5)
	return Color(0.32, 0.5, 0.25).lerp(Color(0.5, 0.62, 0.3), t)


func _scatter_props(extent: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var trunk_mat := Player._flat(Color(0.4, 0.27, 0.16))
	var leaf_mat := Player._flat(Color(0.2, 0.42, 0.2))
	var rock_mat := Player._flat(Color(0.5, 0.5, 0.52))
	for k in 120:
		var x := rng.randf_range(-extent + 8, extent - 8)
		var z := rng.randf_range(-extent + 8, extent - 8)
		if Vector2(x, z).length() < 10:
			continue
		var p := Node3D.new()
		p.position = Vector3(x, height_at(x, z), z)
		if rng.randf() < 0.65:
			p.add_child(_mesh(_cyl(0.25, 0.3, 2.0, 6), trunk_mat, 1.0))
			p.add_child(_mesh(_cyl(0.0, 1.4, 3.2, 7), leaf_mat, 3.4))
		else:
			var s := rng.randf_range(0.6, 1.6)
			var rock := _mesh(_cyl(0.5 * s, 0.8 * s, 0.9 * s, 5), rock_mat, 0.3 * s)
			rock.rotation.y = rng.randf() * TAU
			p.add_child(rock)
		add_child(p)


static func _cyl(top: float, bottom: float, height: float, segs: int) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = height
	c.radial_segments = segs
	c.rings = 1
	return c


static func _mesh(m: Mesh, mat: Material, y: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat
	mi.position.y = y
	return mi
