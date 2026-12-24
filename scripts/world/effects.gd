class_name Effects
extends RefCounted
## Small particle effects for fires, machines and water. They use CPUParticles3D so they run on any phone.
## Each builder returns an emitter that is not yet placed; Structures puts it where it belongs.

const KINDS := ["smoke", "embers", "sparks", "splash", "dust"]


static func make(kind: String) -> CPUParticles3D:
	match kind:
		"smoke":
			var p := _base(12, 3.2, 1.0, [Color(0.45, 0.45, 0.47, 0.0), Color(0.62, 0.62, 0.64, 0.5), Color(0.8, 0.8, 0.82, 0.0)], false)
			p.direction = Vector3.UP
			p.spread = 12.0
			p.initial_velocity_min = 0.5
			p.initial_velocity_max = 0.9
			p.gravity = Vector3(0.25, 0.1, 0.0)
			p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
			p.emission_sphere_radius = 0.12
			p.scale_amount_curve = _curve(0.4, 1.0)
			return p
		"embers":
			var p := _base(10, 1.8, 0.12, [Color(1.0, 0.7, 0.2, 0.0), Color(1.0, 0.55, 0.12, 1.0), Color(0.8, 0.2, 0.05, 0.0)], true)
			p.direction = Vector3.UP
			p.spread = 25.0
			p.initial_velocity_min = 0.6
			p.initial_velocity_max = 1.4
			p.gravity = Vector3(0.3, 0.3, 0.0)
			p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
			p.emission_sphere_radius = 0.15
			return p
		"sparks":
			var p := _base(14, 0.55, 0.1, [Color(1.0, 0.95, 0.6, 1.0), Color(1.0, 0.6, 0.15, 1.0), Color(1.0, 0.3, 0.05, 0.0)], true)
			p.direction = Vector3.UP
			p.spread = 70.0
			p.initial_velocity_min = 2.0
			p.initial_velocity_max = 4.0
			p.gravity = Vector3(0.0, -9.0, 0.0)
			p.explosiveness = 0.8
			return p
		"chips", "grit":
			var wood := kind == "chips"
			var p := _base(9, 0.7, 0.075 if wood else 0.06, [Color(0.93, 0.76, 0.5), Color(0.72, 0.5, 0.3), Color(0.6, 0.42, 0.25, 0.0)] if wood else [Color(1.0, 0.9, 0.6), Color(0.62, 0.62, 0.65), Color(0.5, 0.5, 0.53, 0.0)], false)
			p.spread = 38.0
			p.initial_velocity_min = 1.4
			p.initial_velocity_max = 3.0
			p.gravity = Vector3(0.0, -9.0, 0.0)
			p.explosiveness = 1.0
			p.one_shot = true
			return p
		"splash":
			var p := _base(18, 0.9, 0.16, [Color(0.8, 0.92, 1.0, 0.9), Color(0.7, 0.85, 1.0, 0.8), Color(0.8, 0.92, 1.0, 0.0)], false)
			p.direction = Vector3(0.0, 1.0, 0.3)
			p.spread = 35.0
			p.initial_velocity_min = 1.2
			p.initial_velocity_max = 2.4
			p.gravity = Vector3(0.0, -7.0, 0.0)
			p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
			p.emission_box_extents = Vector3(0.9, 0.05, 0.3)
			return p
		_:   # dust
			var p := _base(8, 1.6, 0.6, [Color(0.95, 0.92, 0.85, 0.0), Color(0.95, 0.92, 0.85, 0.5), Color(0.95, 0.92, 0.85, 0.0)], false)
			p.direction = Vector3(0.0, 0.3, 1.0)
			p.spread = 30.0
			p.initial_velocity_min = 0.4
			p.initial_velocity_max = 0.8
			p.gravity = Vector3.ZERO
			p.scale_amount_curve = _curve(0.5, 1.0)
			return p


static var _puffs := {}


## A soft round picture for one particle: a bright dot for sparks, a lumpy lit-from-above puff for smoke.
## A one-off spray at a spot, which clears itself away.
static func burst(parent: Node, kind: String, at: Vector3, out: Vector3) -> void:
	var p := make(kind)
	p.direction = (out + Vector3(0, 0.45, 0)).normalized()
	parent.add_child(p)
	p.global_position = at
	p.finished.connect(p.queue_free)
	p.emitting = true


static func _puff(spark: bool) -> ImageTexture:
	if not _puffs.has(spark):
		var n := 32
		var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
		for y in n:
			for x in n:
				var p := Vector2(x + 0.5, y + 0.5) / n * 2.0 - Vector2.ONE
				var r := p.length()
				if spark:
					img.set_pixel(x, y, Color(1, 1, 1, clampf(1.3 - r * 1.3, 0.0, 1.0)))
				else:
					var edge := 0.82 + 0.1 * sin(p.angle() * 5.0) + 0.05 * sin(p.angle() * 9.0 + 1.0)
					var lit := 0.72 + 0.28 * clampf(-p.y * 0.8 + 0.4, 0.0, 1.0)
					img.set_pixel(x, y, Color(lit, lit, lit, clampf((edge - r) * 3.5, 0.0, 1.0)))
		_puffs[spark] = ImageTexture.create_from_image(img)
	return _puffs[spark]


static func _base(amount: int, life: float, size: float, colours: Array, additive: bool) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.local_coords = false
	p.fixed_fps = 30
	p.emitting = false
	var mesh := QuadMesh.new()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.billboard_keep_scale = true
	mat.albedo_texture = _puff(additive)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	if additive:
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mesh.material = mat
	p.mesh = mesh
	p.scale_amount_min = size * 0.7
	p.scale_amount_max = size
	var offsets := PackedFloat32Array()
	var cols := PackedColorArray()
	for i in colours.size():
		offsets.append(float(i) / float(colours.size() - 1))
		cols.append(colours[i])
	var g := Gradient.new()
	g.offsets = offsets
	g.colors = cols
	p.color_ramp = g
	return p


## A curve that scales a particle from `from` to `to` (as a share of its base size) over its life.
static func _curve(from: float, to: float) -> Curve:
	var c := Curve.new()
	c.min_value = 0.0
	c.max_value = 1.0
	c.add_point(Vector2(0.0, from))
	c.add_point(Vector2(1.0, to))
	return c
