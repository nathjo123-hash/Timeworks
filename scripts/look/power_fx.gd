class_name PowerFx
extends RefCounted
## What the powers look like: glowing rings, bolts, sparks and lightning, all plain meshes that fade away.


static func _glow(c: Color, energy := 2.5) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = energy
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


static func _mesh(parent: Node, mesh: Mesh, at: Vector3, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	mi.position = at
	return mi


static func _flash(parent: Node, at: Vector3, c: Color, time: float, reach := 8.0, energy := 4.0) -> void:
	var l := OmniLight3D.new()
	l.light_color = c
	l.light_energy = energy
	l.omni_range = reach
	parent.add_child(l)
	l.position = at
	var tw := l.create_tween()
	tw.tween_property(l, "light_energy", 0.0, time)
	tw.tween_callback(l.queue_free)


## A ring that spreads over the ground.
static func ring(parent: Node, at: Vector3, c: Color, reach: float, time := 0.6) -> void:
	var t := TorusMesh.new()
	t.inner_radius = 0.86
	t.outer_radius = 1.0
	t.rings = 40
	t.ring_segments = 6
	var m := _glow(c)
	var mi := _mesh(parent, t, at + Vector3(0, 0.15, 0), m)
	mi.scale = Vector3(0.2, 0.6, 0.2)
	var tw := mi.create_tween()
	tw.tween_property(mi, "scale", Vector3(reach, 1.6, reach), time).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.parallel().tween_property(m, "albedo_color:a", 0.0, time)
	tw.tween_callback(mi.queue_free)
	_flash(parent, at + Vector3(0, 1.2, 0), c, time, reach + 3.0)


static var _warn: Shader


static func _warn_mat(lane: bool) -> ShaderMaterial:
	if _warn == null:
		_warn = Shader.new()
		_warn.code = """shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, cull_disabled;
uniform float k = 0.0;
uniform float lane = 0.0;
void fragment() {
	float d = lane > 0.5 ? 1.0 - UV.y : length(UV - 0.5) * 2.0;
	float edge = lane > 0.5 ? smoothstep(0.42, 0.48, abs(UV.x - 0.5)) : smoothstep(0.9, 0.95, d) * step(d, 1.0);
	float full = step(d, k) * step(d, 1.0);
	ALBEDO = mix(vec3(0.95, 0.25, 0.08), vec3(1.0, 0.6, 0.15), k);
	ALPHA = clamp(edge * 0.85 + full * 0.3 + step(d, 1.0) * 0.1, 0.0, 1.0);
}"""
	var m := ShaderMaterial.new()
	m.shader = _warn
	m.render_priority = 2
	m.set_shader_parameter("lane", 1.0 if lane else 0.0)
	return m


## A circle on the ground that fills up as a blow comes. Move out before it is full.
static func warning(parent: Node, at: Vector3, reach: float) -> MeshInstance3D:
	var q := QuadMesh.new()
	q.orientation = PlaneMesh.FACE_Y
	q.size = Vector2(reach, reach) * 2.0
	return _mesh(parent, q, at + Vector3(0, 0.22, 0), _warn_mat(false))


## The same as a straight lane, from one point to another.
static func lane(parent: Node, from: Vector3, to: Vector3, wide: float) -> MeshInstance3D:
	var q := QuadMesh.new()
	q.orientation = PlaneMesh.FACE_Y
	q.size = Vector2(wide, from.distance_to(to))
	var m := _mesh(parent, q, (from + to) * 0.5 + Vector3(0, 0.3, 0), _warn_mat(true))
	m.rotation.y = atan2(from.x - to.x, from.z - to.z)
	return m


static func grow(mark: MeshInstance3D, k: float) -> void:
	if is_instance_valid(mark):
		(mark.material_override as ShaderMaterial).set_shader_parameter("k", k)


## Motes that rise round a point.
static func motes(parent: Node, at: Vector3, c: Color, n := 26, wide := 0.9, tall := 2.2) -> void:
	var p := CPUParticles3D.new()
	p.amount = n
	p.lifetime = 1.0
	p.one_shot = true
	p.explosiveness = 0.55
	var b := BoxMesh.new()
	b.size = Vector3(0.07, 0.07, 0.07)
	b.material = _glow(c)
	p.mesh = b
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	p.emission_ring_axis = Vector3.UP
	p.emission_ring_radius = wide
	p.emission_ring_inner_radius = wide * 0.5
	p.emission_ring_height = 0.3
	p.direction = Vector3.UP
	p.spread = 8.0
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = tall * 0.6
	p.initial_velocity_max = tall
	p.scale_amount_curve = Effects._curve(1.0, 0.0)
	parent.add_child(p)
	p.position = at
	p.emitting = true
	p.finished.connect(p.queue_free)
	_flash(parent, at + Vector3(0, 1.2, 0), c, 0.8, 5.0, 2.5)


## A ball of fire (or plasma) from one place to another, bursting where it lands. Returns the flight time.
static func bolt(parent: Node, from: Vector3, to: Vector3, c: Color) -> float:
	var time := maxf(0.08, from.distance_to(to) / 26.0)
	var s := SphereMesh.new()
	s.radius = 0.2
	s.height = 0.4
	s.radial_segments = 10
	s.rings = 6
	var mi := _mesh(parent, s, from, _glow(Color(1.0, 0.9, 0.7).lerp(c, 0.35), 3.5))
	var halo := _mesh(mi, s, Vector3.ZERO, _glow(Color(c.r, c.g, c.b, 0.5)))
	halo.scale = Vector3.ONE * 2.1
	var l := OmniLight3D.new()
	l.light_color = c
	l.light_energy = 2.5
	l.omni_range = 7.0
	mi.add_child(l)
	var trail := CPUParticles3D.new()
	trail.amount = 24
	trail.lifetime = 0.35
	trail.local_coords = false
	var b := BoxMesh.new()
	b.size = Vector3(0.13, 0.13, 0.13)
	b.material = _glow(c)
	trail.mesh = b
	trail.gravity = Vector3(0, 0.6, 0)
	trail.initial_velocity_max = 0.6
	trail.spread = 180.0
	trail.scale_amount_curve = Effects._curve(1.0, 0.0)
	mi.add_child(trail)
	var tw := mi.create_tween()
	tw.tween_property(mi, "position", to, time)
	tw.tween_callback(func() -> void:
		burst(parent, to, c)
		mi.queue_free())
	return time


static func burst(parent: Node, at: Vector3, c: Color, size := 1.0) -> void:
	var s := SphereMesh.new()
	s.radius = 0.5
	s.height = 1.0
	s.radial_segments = 12
	s.rings = 6
	var m := _glow(Color(c.r, c.g, c.b, 0.8))
	var mi := _mesh(parent, s, at, m)
	mi.scale = Vector3.ONE * 0.3
	var tw := mi.create_tween()
	tw.tween_property(mi, "scale", Vector3.ONE * 2.2 * size, 0.28).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(m, "albedo_color:a", 0.0, 0.28)
	tw.tween_callback(mi.queue_free)
	_flash(parent, at, c, 0.35, 7.0, 5.0)


## A crooked stroke of lightning down onto a point.
static func lightning(parent: Node, at: Vector3, tall := 14.0) -> void:
	var c := Color(0.7, 0.82, 1.0)
	var root := Node3D.new()
	parent.add_child(root)
	root.position = at
	var p := Vector3.ZERO
	var m := _glow(c, 5.0)
	while p.y < tall:
		var next := p + Vector3(randf_range(-0.8, 0.8), randf_range(0.8, 1.6), randf_range(-0.8, 0.8))
		var box := BoxMesh.new()
		box.size = Vector3(0.12, p.distance_to(next) + 0.05, 0.12)
		var mi := _mesh(root, box, (p + next) * 0.5, m)
		mi.basis = Basis(Quaternion(Vector3.UP, (next - p).normalized()))
		p = next
	_flash(parent, at + Vector3(0, 1.5, 0), c, 0.4, 12.0, 7.0)
	var tw := root.create_tween()
	tw.tween_property(m, "albedo_color:a", 0.25, 0.07)
	tw.tween_property(m, "albedo_color:a", 1.0, 0.05)
	tw.tween_property(m, "albedo_color:a", 0.0, 0.25)
	tw.tween_callback(root.queue_free)


## The shimmering shell of a ward, to hang on the player.
static func shell(c: Color) -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radius = 1.15
	s.height = 2.4
	s.radial_segments = 12
	s.rings = 8
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode unshaded, blend_add, cull_back, shadows_disabled;
uniform vec3 tint : source_color = vec3(0.4, 0.8, 1.0);
void fragment() {
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2);
	float cells = step(0.92, max(fract(UV.x * 12.0), fract(UV.y * 8.0 - TIME * 0.4)));
	ALBEDO = tint;
	ALPHA = clamp(edge * 0.75 + cells * 0.16 + 0.05, 0.0, 1.0);
}"""
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("tint", c)
	var mi := MeshInstance3D.new()
	mi.mesh = s
	mi.material_override = m
	mi.position.y = 1.0
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi
