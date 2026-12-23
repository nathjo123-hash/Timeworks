class_name Stems
extends RefCounted
## Tall plants you can gather: a clump of fibre reeds and a stand of wild wheat, blade by blade.


static func build(kind: String) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	if kind == "fiber":
		var low := Color(0.17, 0.33, 0.12)
		for i in 26:
			var a := i * 2.4
			var r := 0.15 * sqrt((i + 0.5) / 26.0)
			var tall := rng.randf_range(0.6, 1.05) * (1.0 - r * 1.2)
			var out := Vector3(cos(a), 0, sin(a))
			var bend := rng.randf_range(0.1, 0.42)
			var top := Color(0.48, 0.66, 0.29).lerp(Color(0.74, 0.70, 0.36), rng.randf() * 0.5)
			_blade(st, out * r, out * (r + bend * 0.4) + Vector3(0, tall * 0.66, 0), out * (r + bend) + Vector3(0, tall * (0.98 - bend * 0.5), 0), 0.02, low, top, a + rng.randf_range(-0.6, 0.6))
		for i in 4:           # feathery heads, so it stands out from the grass round it
			var a := i * 1.7 + 0.5
			var out := Vector3(cos(a), 0, sin(a))
			var tip := out * 0.13 + Vector3(0, 1.05 + 0.07 * (i % 2), 0)
			_blade(st, out * 0.04, out * 0.08 + Vector3(0, 0.6, 0), tip + Vector3(0, 0.05, 0), 0.016, low, Color(0.44, 0.44, 0.22), a)
			for k in 3:
				_ear(st, tip - Vector3(0, 0.1, 0) + out * 0.01, tip + Vector3(cos(a + k * 2.1) * 0.03, 0.13, sin(a + k * 2.1) * 0.03), 0.024, Color(0.70, 0.58, 0.37), Color(0.80, 0.72, 0.55), a + k * 1.05)
	else:
		for i in 22:
			var a := i * 2.4
			var r := 0.24 * sqrt((i + 0.5) / 22.0)
			var out := Vector3(cos(a), 0, sin(a))
			var tall := rng.randf_range(0.72, 0.95)
			var tip := out * (r + 0.07) + Vector3(0, tall, 0)
			_blade(st, out * r, out * (r + 0.02) + Vector3(0, tall * 0.6, 0), tip, 0.007, Color(0.53, 0.55, 0.22), Color(0.78, 0.64, 0.29), a)
			if i % 2 == 0:
				_blade(st, out * r + Vector3(0, tall * 0.25, 0), out * (r + 0.08) + Vector3(0, tall * 0.5, 0), out * (r + 0.2) + Vector3(0, tall * 0.42, 0), 0.011, Color(0.40, 0.41, 0.14), Color(0.61, 0.51, 0.22), a + 1.2)
			var nod := (out * 0.35 + Vector3.UP).normalized()
			_ear(st, tip - nod * 0.03, tip + nod * 0.14, 0.03, Color(0.77, 0.56, 0.20), Color(0.80, 0.70, 0.36), a)
			_ear(st, tip - nod * 0.03, tip + nod * 0.14, 0.03, Color(0.72, 0.51, 0.17), Color(0.80, 0.67, 0.33), a + PI / 2.0)
			for k in 3:
				var w := a + k * 2.1
				_blade(st, tip + nod * 0.06, tip + nod * 0.13 + Vector3(cos(w), 0, sin(w)) * 0.015, tip + nod * 0.23 + Vector3(cos(w), 0, sin(w)) * 0.035, 0.002, Color(0.70, 0.55, 0.24), Color(0.76, 0.66, 0.36), w)
	return st.commit()


## A bent blade seen from both sides, lit from above like the grass round it.
static func _blade(st: SurfaceTool, foot: Vector3, bend: Vector3, tip: Vector3, wide: float, low: Color, high: Color, face: float) -> void:
	var s := Vector3(-sin(face), 0, cos(face)) * wide
	var mid := low.lerp(high, 0.6)
	for q in [[foot - s, low], [foot + s, low], [bend + s * 0.8, mid], [foot - s, low], [bend + s * 0.8, mid], [bend - s * 0.8, mid], [bend - s * 0.8, mid], [bend + s * 0.8, mid], [tip, high]]:
		_corner(st, q[0], q[1])
	for q in [[foot + s, low], [foot - s, low], [bend + s * 0.8, mid], [bend + s * 0.8, mid], [foot - s, low], [bend - s * 0.8, mid], [bend + s * 0.8, mid], [bend - s * 0.8, mid], [tip, high]]:
		_corner(st, q[0], q[1])


static func _ear(st: SurfaceTool, foot: Vector3, tip: Vector3, wide: float, low: Color, high: Color, face: float) -> void:
	_blade(st, foot, foot.lerp(tip, 0.45) , tip, wide, low, high, face)


static func _corner(st: SurfaceTool, at: Vector3, c: Color) -> void:
	st.set_color(c)
	st.set_uv2(Vector2.ZERO)
	st.set_normal((Vector3(at.x, 0, at.z) * 1.5 + Vector3.UP).normalized())
	st.add_vertex(at)
