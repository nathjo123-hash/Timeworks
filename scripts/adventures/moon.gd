class_name Moon
extends Cave
## The Moon while you are on it: grey dust, black sky, the Earth overhead, and your base as it grows. To the
## rest of the game it is one more place under the ground, like a cave.

const KEY := Vector2i(KEYS + 7001, KEYS + 7001)

var trip: SpaceTrip
var _sites := {}           # module id -> Node3D
var _dish: Node3D
var _drill: Node3D
var _t := 0.0


func setup(site: Dictionary, world_seed: int, state: WorldState) -> void:
	coord = KEY
	mouth = site["pos"]
	plan = MoonPlan.new(world_seed + 90210)
	position = Vector3(mouth.x, DEEP, mouth.z)
	for p in plan.props:
		var q: Dictionary = p.duplicate()
		q["pos"] = position + p["pos"]
		props.append(q)
	for id in props.size():
		if state.is_depleted(coord, id):
			hidden[id] = true


func _ready() -> void:
	_ground()
	for id in props.size():
		_build_prop(id)
	_earth()
	_lander()
	refresh()


func way_in() -> Vector3:
	return position + Vector3(0, plan.floor_at(0, 6) + 0.4, 6)


func _ground() -> void:
	var step := 1.6
	var n := int(MoonPlan.WIDE * 2.0 / step) + 1
	var hs := PackedFloat32Array()
	hs.resize(n * n)
	for j in n:
		for i in n:
			hs[j * n + i] = plan.floor_at(plan.low.x + i * step, plan.low.y + j * step)
	var v := PackedVector3Array()
	var nn := PackedVector3Array()
	var idx := PackedInt32Array()
	for j in n:
		for i in n:
			var k := j * n + i
			v.append(Vector3(plan.low.x + i * step, hs[k], plan.low.y + j * step))
			nn.append(Vector3(hs[k - 1 if i > 0 else k] - hs[k + 1 if i < n - 1 else k], 2.0 * step, hs[k - n if j > 0 else k] - hs[k + n if j < n - 1 else k]).normalized())
			if i < n - 1 and j < n - 1:
				idx.append_array([k, k + 1, k + n, k + 1, k + n + 1, k + n])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = nn
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _dust()
	add_child(mi)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var shape := HeightMapShape3D.new()
	shape.map_width = n
	shape.map_depth = n
	shape.map_data = hs
	cs.shape = shape
	cs.scale = Vector3(step, 1.0, step)
	cs.position = Vector3(plan.low.x + (n - 1) * step * 0.5, 0, plan.low.y + (n - 1) * step * 0.5)
	body.add_child(cs)
	add_child(body)


static var _grey: ShaderMaterial


static func _dust() -> ShaderMaterial:
	if _grey == null:
		var sh := Shader.new()
		sh.code = """shader_type spatial;
render_mode diffuse_burley, specular_disabled;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
varying vec3 at;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float big = texture(noise_tex, at.xz * 0.015).r;
	float mid = texture(noise_tex, at.xz * 0.09).g;
	float fine = texture(noise_tex, at.xz * 0.6).b;
	float pits = smoothstep(0.6, 0.72, texture(noise_tex, at.xz * 0.23).r);
	vec3 c = mix(vec3(0.33, 0.33, 0.35), vec3(0.58, 0.57, 0.56), big * 0.6 + mid * 0.4);
	c *= 0.84 + 0.3 * fine;
	c *= 1.0 - 0.22 * pits;
	ALBEDO = c * c * 1.15;
	ROUGHNESS = 1.0;
}"""
		_grey = ShaderMaterial.new()
		_grey.shader = sh
		_grey.set_shader_parameter("noise_tex", Shaders.noise())
	return _grey


## Home, hanging in the sky.
func _earth() -> void:
	var s := SphereMesh.new()
	s.radius = 26.0
	s.height = 52.0
	s.radial_segments = 40
	s.rings = 20
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
void fragment() {
	vec2 u = UV * vec2(2.0, 1.0) + vec2(TIME * 0.002, 0.0);
	float land = texture(noise_tex, u * 0.55).r * 0.6 + texture(noise_tex, u * 1.5).g * 0.4;
	float ice = smoothstep(0.38, 0.45, abs(UV.y - 0.5));
	vec3 c = mix(vec3(0.05, 0.2, 0.5), mix(vec3(0.15, 0.4, 0.14), vec3(0.6, 0.5, 0.28), texture(noise_tex, u * 0.9).b), smoothstep(0.5, 0.56, land));
	c = mix(c, vec3(0.95), max(ice, smoothstep(0.55, 0.75, texture(noise_tex, u * 1.1 + vec2(TIME * 0.003, 0.3)).g) * 0.8));
	vec3 n = normalize(NORMAL);
	float lit = clamp(dot(n, normalize(vec3(-0.6, 0.5, 0.65))) * 1.2 + 0.25, 0.02, 1.0);
	float rim = pow(1.0 - clamp(dot(n, VIEW), 0.0, 1.0), 2.5);
	ALBEDO = c * lit + vec3(0.25, 0.5, 1.0) * rim * 0.8 * lit;
}"""
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("noise_tex", Shaders.noise())
	var mi := MeshInstance3D.new()
	mi.mesh = s
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3(-60, 95, -190)
	mi.rotation = Vector3(0.3, 0, 0.35)
	add_child(mi)


## The rocket you came in, standing on its legs, and a flag.
func _lander() -> void:
	var root := Node3D.new()
	root.position = Vector3(0, plan.floor_at(0, 0), 0)
	add_child(root)
	var up := Node3D.new()
	up.position.y = 0.6
	root.add_child(up)
	up.add_child(MeshPack.painted("rocket", ModelsRocket.MODELS["rocket"]))
	var n := Node3D.new()
	root.add_child(n)
	Parts.loft(n, [[0.0, 4.2, 4.2], [0.12, 4.0, 4.0], [0.16, 3.6, 3.6]], Color(0.3, 0.31, 0.33))
	Parts.tube(n, 0.04, 2.6, Vector3(4.6, 1.3, 3.0), Color(0.8, 0.82, 0.85))
	Parts.box(n, Vector3(1.2, 0.7, 0.03), Vector3(5.2, 2.2, 3.0), Color(0.18, 0.5, 0.32), false, MeshKit.CLOTH)
	Parts.box(n, Vector3(1.2, 0.24, 0.035), Vector3(5.2, 2.43, 3.0), Color(0.93, 0.93, 0.9), false, MeshKit.CLOTH)
	Parts.loft(n, [[0.0, 0.14, 0.02], [0.14, 0.2, 0.02], [0.28, 0.06, 0.02]], Color(0.85, 0.2, 0.16)).position = Vector3(5.2, 2.03, 3.03)
	MeshKit.bake(n, 0.3, 0.08, false)
	_solid(root, Vector3(2.4, 12, 2.4), Vector3(0, 6, 0))


func _solid(root: Node3D, size: Vector3, at: Vector3) -> void:
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	cs.shape = b
	cs.position = at
	body.add_child(cs)
	root.add_child(body)


## Where a module stands, on the surface.
func site(id: String) -> Vector3:
	var i := SpaceTrip.ORDER.find(id)
	var a := i * TAU / SpaceTrip.ORDER.size() + 0.35
	var p := Vector3(cos(a) * 19.0, 0, sin(a) * 19.0)
	p.y = plan.floor_at(p.x, p.z)
	return position + p


## Puts up what has been built, and marks out what hasn't.
func refresh() -> void:
	for n in _sites.values():
		n.queue_free()
	_sites.clear()
	_dish = null
	_drill = null
	for id in SpaceTrip.ORDER:
		var root := Node3D.new()
		root.position = site(id) - position
		root.rotation.y = atan2(-root.position.x, -root.position.z) + PI
		add_child(root)
		_sites[id] = root
		if trip.has(id):
			_module(root, id)
		else:
			for k in 8:
				var a := k * TAU / 8.0
				Parts.box(root, Vector3(0.12, 0.5, 0.12), Vector3(cos(a) * 3.0, 0.25, sin(a) * 3.0), Color(0.9, 0.55, 0.15))
				Parts.box(root, Vector3(0.14, 0.1, 0.14), Vector3(cos(a) * 3.0, 0.5, sin(a) * 3.0), Color(0.4, 0.9, 1.0), true)
		MeshKit.bake(root, 0.3, 0.08, false)


func _module(root: Node3D, id: String) -> void:
	var white := Color(0.88, 0.89, 0.92)
	var grey := Color(0.42, 0.44, 0.48)
	var gold := Color(0.85, 0.66, 0.3)
	var blue := Color(0.35, 0.85, 1.0)
	match id:
		"habitat":
			Parts.loft(root, [[0.0, 3.2, 3.2], [0.5, 3.25, 3.25], [1.6, 2.9, 2.9], [2.6, 1.9, 1.9], [3.1, 0.6, 0.6], [3.15, 0.1, 0.1]], white, false, 26, MeshKit.METAL)
			for k in 8:
				var a := k * TAU / 8.0 + 0.2
				Parts.box(root, Vector3(0.9, 0.5, 0.12), Vector3(cos(a) * 3.05, 1.2, sin(a) * 3.05), Color(1.0, 0.85, 0.5), true).rotation = Vector3(0, -a + PI / 2.0, 0)
			Parts.box(root, Vector3(1.6, 2.0, 1.6), Vector3(0, 1.0, 3.3), grey, false, MeshKit.METAL)
			Parts.box(root, Vector3(1.0, 1.5, 0.1), Vector3(0, 0.8, 4.12), Color(0.2, 0.24, 0.3))
			Parts.box(root, Vector3(1.1, 0.1, 0.12), Vector3(0, 1.65, 4.14), blue, true)
			_solid(root, Vector3(5.6, 3.0, 5.6), Vector3(0, 1.5, 0))
		"solar":
			for x in [-2.0, 0.0, 2.0]:
				for z in [-1.2, 1.4]:
					Parts.tube(root, 0.06, 1.3, Vector3(x, 0.65, z), grey)
					Parts.box(root, Vector3(1.8, 0.06, 1.5), Vector3(x, 1.35, z), Color(0.1, 0.16, 0.4), false, MeshKit.METAL).rotation.x = 0.45
					for k in 3:
						Parts.box(root, Vector3(0.03, 0.075, 1.5), Vector3(x - 0.6 + k * 0.6, 1.355, z), Color(0.7, 0.75, 0.85)).rotation.x = 0.45
			_solid(root, Vector3(5.8, 1.2, 4.0), Vector3(0, 0.6, 0))
		"greenhouse":
			for k in 7:
				var a := PI * k / 6.0
				for z in [-2.6, 0.0, 2.6]:
					Parts.box(root, Vector3(0.12, 1.25, 0.12), Vector3(cos(a) * 2.3, sin(a) * 2.3 + 0.2, z), white).rotation.z = a
			var glass := MeshInstance3D.new()
			var t := CylinderMesh.new()
			t.top_radius = 2.3
			t.bottom_radius = 2.3
			t.height = 5.2
			glass.mesh = t
			glass.rotation.x = PI / 2.0
			glass.position.y = 0.2
			var gm := StandardMaterial3D.new()
			gm.albedo_color = Color(0.6, 0.9, 1.0, 0.18)
			gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			gm.roughness = 0.1
			glass.material_override = gm
			root.add_child(glass)
			for x in [-1.3, 0.0, 1.3]:
				Parts.box(root, Vector3(0.8, 0.35, 4.6), Vector3(x, 0.3, 0), Color(0.3, 0.2, 0.14))
				for i in 8:
					Parts.loft(root, [[0.0, 0.05, 0.05], [0.25, 0.26, 0.26], [0.5, 0.05, 0.05]], Color(0.25, 0.6, 0.2).lightened(0.1 * (i % 3)), false, 8).position = Vector3(x, 0.45, -2.0 + i * 0.57)
			Parts.box(root, Vector3(0.1, 0.06, 4.8), Vector3(0, 2.3, 0), Color(1.0, 0.6, 0.9), true)
			_solid(root, Vector3(4.6, 2.4, 5.2), Vector3(0, 1.2, 0))
		"drill":
			for k in 4:
				var a := k * TAU / 4.0 + PI / 4.0
				Parts.box(root, Vector3(0.16, 4.6, 0.16), Vector3(cos(a) * 0.95, 2.2, sin(a) * 0.95), gold, false, MeshKit.METAL).rotation = Vector3(sin(a) * 0.26, 0, -cos(a) * 0.26) * -1.0
			Parts.box(root, Vector3(1.1, 0.8, 1.1), Vector3(0, 4.3, 0), grey, false, MeshKit.METAL)
			Parts.box(root, Vector3(1.8, 0.9, 1.2), Vector3(2.2, 0.45, 0), white, false, MeshKit.METAL)
			_drill = Node3D.new()
			_drill.position.y = 2.0
			root.add_child(_drill)
			for k in 9:
				Parts.box(_drill, Vector3(0.5 - k * 0.03, 0.09, 0.16), Vector3(0, 1.4 - k * 0.36, 0), Color(0.75, 0.78, 0.82), false, MeshKit.METAL).rotation.y = k * 0.7
			_solid(root, Vector3(2.2, 4.0, 2.2), Vector3(0, 2, 0))
		"rover_bay":
			for x in [-1.7, 1.7]:
				Parts.box(root, Vector3(0.2, 2.6, 3.6), Vector3(x, 1.3, 0), white, false, MeshKit.METAL)
			Parts.box(root, Vector3(3.8, 0.2, 3.8), Vector3(0, 2.65, 0), grey, false, MeshKit.METAL)
			Parts.box(root, Vector3(3.4, 2.5, 0.15), Vector3(0, 1.25, -1.7), grey, false, MeshKit.METAL)
			Parts.box(root, Vector3(3.2, 0.1, 0.1), Vector3(0, 2.5, 1.85), Color(1.0, 0.8, 0.3), true)
			Parts.tube(root, 0.3, 0.2, Vector3(1.2, 0.3, -1.2), Color(0.1, 0.1, 0.11), "x")
			_solid(root, Vector3(0.3, 2.6, 3.6), Vector3(-1.7, 1.3, 0))
			_solid(root, Vector3(0.3, 2.6, 3.6), Vector3(1.7, 1.3, 0))
			_solid(root, Vector3(3.6, 2.6, 0.3), Vector3(0, 1.3, -1.7))
		"dish":
			Parts.box(root, Vector3(1.6, 0.5, 1.6), Vector3(0, 0.25, 0), grey, false, MeshKit.METAL)
			Parts.tube(root, 0.16, 2.4, Vector3(0, 1.6, 0), white)
			_dish = Node3D.new()
			_dish.position.y = 2.9
			root.add_child(_dish)
			var bowl := Parts.joint(_dish, Vector3.ZERO)
			bowl.rotation.x = 0.9
			Parts.loft(bowl, [[0.0, 0.2, 0.2], [0.12, 0.9, 0.9], [0.4, 1.6, 1.6], [0.75, 2.05, 2.05], [0.78, 2.0, 2.0], [0.45, 1.5, 1.5], [0.2, 0.7, 0.7], [0.16, 0.1, 0.1]], white, false, 26, MeshKit.METAL)
			Parts.tube(bowl, 0.04, 1.3, Vector3(0, 0.8, 0), grey)
			Parts.box(bowl, Vector3(0.2, 0.2, 0.2), Vector3(0, 1.5, 0), Color(1.0, 0.3, 0.2), true)
			_solid(root, Vector3(1.6, 3.0, 1.6), Vector3(0, 1.5, 0))
		"beacon":
			Parts.loft(root, [[0.0, 1.5, 1.5], [0.4, 1.3, 1.3], [0.7, 0.8, 0.8], [5.0, 0.35, 0.35], [6.5, 0.2, 0.2]], white, false, 16, MeshKit.METAL)
			for k in 5:
				Parts.tube(root, 0.75 - k * 0.09, 0.12, Vector3(0, 1.3 + k * 0.9, 0), blue, "y", -1.0, MeshKit.PLAIN, true)
			Parts.loft(root, [[6.4, 0.1, 0.1], [6.9, 0.55, 0.55], [7.5, 0.55, 0.55], [8.0, 0.05, 0.05]], Color(0.75, 0.85, 1.0), false, 6).material_override = Humanoid._material(Color(0.7, 0.85, 1.0), true)
			var l := OmniLight3D.new()
			l.light_color = blue
			l.light_energy = 3.0
			l.omni_range = 22.0
			l.position.y = 7.0
			root.add_child(l)
			_solid(root, Vector3(2.4, 6.0, 2.4), Vector3(0, 3, 0))


func _process(delta: float) -> void:
	_t += delta
	if is_instance_valid(_dish):
		_dish.rotation.y = sin(_t * 0.15) * 1.4
	if is_instance_valid(_drill):
		_drill.rotation.y += delta * 5.0
		_drill.position.y = 1.6 + sin(_t * 0.8) * 0.4
