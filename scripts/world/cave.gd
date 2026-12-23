class_name Cave
extends Node3D
## One cave while you are inside it: the rock, what's in it, and its lights. It sits far below the ground
## under its own way in, so the world above stays loaded and nothing up there can be seen or heard.
## Gatherer and the creatures treat it like a chunk (props, hidden, set_hidden).

const DEEP := -300.0
## Added to a cave's place in the world so its saved ids never mix with a chunk's.
const KEYS := 50000

var coord := Vector2i.ZERO      # the key its used-up ore and slain guards are saved under
var plan: CavePlan
var mouth := Vector3.ZERO       # the way in, on the surface
var props: Array = []
var hidden := {}
var cleared := {}
var _nodes := {}                # prop id -> Node3D

static var _rock: ShaderMaterial


## site is from WorldGen.cave_in_region.
func setup(site: Dictionary, world_seed: int, state: WorldState) -> void:
	coord = site["key"]
	mouth = site["pos"]
	plan = CavePlan.new(WorldGen.hash_chunk(world_seed + 7177, coord.x, coord.y), int(site["ring"]))
	position = Vector3(mouth.x, DEEP, mouth.z)
	for p in plan.props:
		var q: Dictionary = p.duplicate()
		q["pos"] = position + p["pos"]
		props.append(q)
	for id in props.size():
		if state.is_depleted(coord, id):
			hidden[id] = true


func _ready() -> void:
	_build_rock()
	for id in props.size():
		_build_prop(id)
	for l in plan.lights:
		var o := OmniLight3D.new()
		o.light_color = l["colour"]
		o.light_energy = 2.2
		o.omni_range = 11.0
		o.omni_attenuation = 1.3
		o.distance_fade_enabled = true
		o.distance_fade_begin = 32.0
		o.distance_fade_length = 10.0
		o.position = l["at"] + Vector3(0, plan.floor_at(l["at"].x, l["at"].z), 0)
		add_child(o)
	_drips()
	_shafts()


## Drops falling from the roof here and there, with a little ring where they land.
func _drips() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(coord) + 5
	for m in plan.rooms:
		if m == plan.rooms[0]:
			continue
		var p := CPUParticles3D.new()
		p.amount = 3
		p.lifetime = 0.95
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		p.emission_box_extents = Vector3(float(m["r"]) * 0.5, 0.1, float(m["r"]) * 0.5)
		p.direction = Vector3.DOWN
		p.spread = 0.0
		p.gravity = Vector3(0, -9.8, 0)
		p.randomness = 1.0
		var drop := BoxMesh.new()
		drop.size = Vector3(0.025, 0.16, 0.025)
		drop.material = Structures._glow(Color(0.6, 0.8, 0.95), 0.5)
		p.mesh = drop
		p.position = Vector3(m["at"].x, plan.roof_at(m["at"].x, m["at"].y) - 0.6, m["at"].y)
		p.visibility_range_end = 30.0
		add_child(p)


## Daylight falling through cracks in the roof of the bigger rooms.
func _shafts() -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.75, 0.85, 1.0, 0.045)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(coord) + 9
	for m in plan.rooms:
		if m == plan.rooms[0] or float(m["r"]) < 6.0:
			continue
		var spot := Vector3(m["at"].x + rng.randf_range(-2.0, 2.0), 0.0, m["at"].y + rng.randf_range(-2.0, 2.0))
		for k in 3:
			var c := CylinderMesh.new()
			c.top_radius = 0.12 + 0.08 * k
			c.bottom_radius = 0.55 + 0.35 * k
			c.height = 8.0
			c.radial_segments = 10
			c.cap_top = false
			c.cap_bottom = false
			var mi := MeshInstance3D.new()
			mi.mesh = c
			mi.material_override = mat
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.position = spot + Vector3(rng.randf_range(-0.5, 0.5), 3.4, rng.randf_range(-0.5, 0.5))
			mi.rotation = Vector3(0.22 + rng.randf_range(-0.05, 0.05), rng.randf() * 0.4, 0.12)
			add_child(mi)
		var l := OmniLight3D.new()
		l.light_color = Color(0.75, 0.85, 1.0)
		l.light_energy = 1.3
		l.omni_range = 6.5
		l.position = spot + Vector3(0.6, 1.4, 0.4)
		l.distance_fade_enabled = true
		l.distance_fade_begin = 26.0
		l.distance_fade_length = 8.0
		add_child(l)


## Where you arrive.
func way_in() -> Vector3:
	return position + Vector3(0, plan.floor_at(0, 0) + 0.3, 0)


func floor_height(x: float, z: float) -> float:
	return position.y + plan.floor_at(x - position.x, z - position.z)


func can_stand(p: Vector3) -> bool:
	return plan.can_stand(p.x - position.x, p.z - position.z)


func set_hidden(id: int, v: bool) -> void:
	if v:
		hidden[id] = true
	else:
		hidden.erase(id)
	_build_prop(id)


func _build_prop(id: int) -> void:
	if _nodes.has(id):
		_nodes[id].queue_free()
		_nodes.erase(id)
	var p: Dictionary = props[id]
	var type: String = p["type"]
	if hidden.has(id):
		type = Harvest.rule(type).get("left", "")
		if type == "":
			return
	var n := Node3D.new()
	n.position = p["pos"] - position
	n.rotation.y = p["rot"]
	n.scale = Vector3.ONE * float(p["scale"])
	var mi := MeshInstance3D.new()
	mi.mesh = PropMeshes.get_mesh(type)
	if p.has("colour"):
		var m := StandardMaterial3D.new()
		m.albedo_color = p["colour"]
		m.emission_enabled = true
		m.emission = p["colour"]
		m.emission_energy_multiplier = 1.5
		mi.material_override = m
	n.add_child(mi)
	if PropMeshes.COLLIDERS.has(type):
		var dims: Array = PropMeshes.COLLIDERS[type]
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = dims[0]
		cyl.height = dims[1]
		cs.shape = cyl
		cs.position.y = dims[1] * 0.5
		body.add_child(cs)
		n.add_child(body)
	add_child(n)
	_nodes[id] = n


func _build_rock() -> void:
	var step := CavePlan.CELL
	var w := ceili((plan.high.x - plan.low.x) / step) + 1
	var h := ceili((plan.high.y - plan.low.y) / step) + 1
	var ground := PackedFloat32Array()
	var roof := PackedFloat32Array()
	var open := PackedByteArray()
	for j in h:
		for i in w:
			var x := plan.low.x + i * step
			var z := plan.low.y + j * step
			ground.append(plan.floor_at(x, z))
			roof.append(plan.roof_at(x, z))
			open.append(1 if plan.depth(x, z) < 2.6 else 0)
	_sheet(ground, open, w, h, false)
	_sheet(roof, open, w, h, true)
	_spikes()
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var shape := HeightMapShape3D.new()
	shape.map_width = w
	shape.map_depth = h
	shape.map_data = ground
	cs.shape = shape
	cs.scale = Vector3(step, 1.0, step)
	cs.position = Vector3(plan.low.x + (w - 1) * step * 0.5, 0, plan.low.y + (h - 1) * step * 0.5)
	body.add_child(cs)
	add_child(body)


## Stone teeth: some hang from the roof, some stand along the foot of the walls. One draw call.
func _spikes() -> void:
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 0.28
	cone.height = 1.0
	cone.radial_segments = 5
	cone.rings = 1
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(coord)
	var at: Array[Transform3D] = []
	for t in 420:
		var x := rng.randf_range(plan.low.x, plan.high.x)
		var z := rng.randf_range(plan.low.y, plan.high.y)
		var d := plan.depth(x, z)
		if d > -0.3 or d < -6.0:
			continue
		var fat := rng.randf_range(0.7, 1.7)
		var lean := Basis.from_euler(Vector3(rng.randf_range(-0.12, 0.12), rng.randf() * TAU, rng.randf_range(-0.12, 0.12)))
		if d < -0.9:
			var long := rng.randf_range(0.5, 1.7)
			var up := plan.roof_at(x, z)
			at.append(Transform3D(lean * Basis.from_euler(Vector3(PI, 0, 0)) * Basis.from_scale(Vector3(fat, long, fat)), Vector3(x, up - long * 0.42, z)))
		else:
			var tall := rng.randf_range(0.7, 2.0)
			at.append(Transform3D(lean * Basis.from_scale(Vector3(fat * 1.3, tall, fat * 1.3)), Vector3(x, plan.floor_at(x, z) + tall * 0.4, z)))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = cone
	mm.instance_count = at.size()
	for i in at.size():
		mm.set_instance_transform(i, at[i])
		mm.set_instance_color(i, Color(0.36, 0.34, 0.38))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = rock_material()
	add_child(mi)


## The floor (and walls) or the roof as one mesh. The roof only shows from below, so a camera above it
## looks down into the cave.
func _sheet(hs: PackedFloat32Array, open: PackedByteArray, w: int, h: int, roof: bool) -> void:
	var step := CavePlan.CELL
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var col := PackedColorArray()
	var idx := PackedInt32Array()
	for j in h:
		for i in w:
			var k := j * w + i
			v.append(Vector3(plan.low.x + i * step, hs[k], plan.low.y + j * step))
			var l := hs[k - 1] if i > 0 else hs[k]
			var r := hs[k + 1] if i < w - 1 else hs[k]
			var u := hs[k - w] if j > 0 else hs[k]
			var d := hs[k + w] if j < h - 1 else hs[k]
			var up := Vector3(l - r, 2.0 * step, u - d).normalized()
			n.append(-up if roof else up)
			var rise := clampf(hs[k] / 5.0, 0.0, 1.0)
			col.append(Color(0.2, 0.19, 0.23) if roof else Color(0.34, 0.29, 0.25).lerp(Color(0.33, 0.33, 0.4), rise))
	for j in h - 1:
		for i in w - 1:
			var a := j * w + i
			if open[a] + open[a + 1] + open[a + w] + open[a + w + 1] == 0:
				continue
			idx.append_array([a, a + w, a + 1, a + 1, a + w, a + w + 1] if roof else [a, a + 1, a + w, a + 1, a + w + 1, a + w])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_COLOR] = col
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = rock_material()
	add_child(mi)


## Layered rock with glints in it.
static func rock_material() -> ShaderMaterial:
	if _rock == null:
		var sh := Shader.new()
		sh.code = """shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
varying vec3 at;
varying vec3 way;
varying float still;

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

// Distance to the nearest crack between irregular blocks, and a number for the block.
vec2 blocks(vec2 p) {
	vec2 cell = floor(p);
	float d1 = 9.0;
	float d2 = 9.0;
	float id = 0.0;
	for (int i = -1; i <= 1; i++) {
		for (int j = -1; j <= 1; j++) {
			vec2 o = cell + vec2(float(i), float(j));
			float d = distance(p, o + 0.15 + 0.7 * vec2(hash(o), hash(o + 17.0)));
			if (d < d1) { d2 = d1; d1 = d; id = hash(o + 5.0); } else if (d < d2) { d2 = d; }
		}
	}
	return vec2(d2 - d1, id);
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	way = NORMAL;
}

void fragment() {
	vec3 b = abs(normalize(way));
	bool ground = b.y > 0.72;
	vec2 p = ground ? at.xz : (b.x > b.z ? at.zy : at.xy);
	vec3 big = texture(noise_tex, p * 0.07).rgb;
	vec3 mid = texture(noise_tex, p * 0.31).rgb;
	vec3 fine = texture(noise_tex, p * 1.7).rgb;
	float w = max(fwidth(p.x), fwidth(p.y));
	float near = 1.0 - smoothstep(0.02, 0.09, w);
	// Walls split into tilted slabs; the floor is packed earth with stones set in it.
	vec2 slab = blocks(ground ? p * 1.5 + mid.rg * 0.5 : vec2(p.x * 0.75, p.y * 1.25) + mid.rg * 0.7);
	float crack = 1.0 - smoothstep(0.015, 0.09 + w * 1.5, slab.x);
	vec3 c = COLOR.rgb * (0.72 + 0.3 * big.r + 0.34 * (slab.y - 0.5));
	if (ground) {
		float stone = step(0.62, slab.y);
		c = mix(COLOR.rgb * vec3(0.95, 0.85, 0.72) * (0.6 + 0.6 * big.g), c * 1.05, stone);
		crack *= stone;
	} else {
		float strata = 0.5 + 0.5 * sin(at.y * 5.5 + big.r * 8.0 + slab.y * 3.0);
		c *= 0.86 + 0.24 * strata;
		c = mix(c, c * vec3(1.35, 1.0, 0.72), smoothstep(0.55, 0.75, big.b) * 0.7);   // iron stains
	}
	c *= 1.0 + (fine.b - 0.5) * 0.75 * near;
	c *= 1.0 - 0.52 * crack;
	// Each slab faces its own way, and its edges are worn.
	vec3 tilt = vec3(slab.y - 0.5, hash(vec2(slab.y, 3.0)) - 0.5, hash(vec2(slab.y, 8.0)) - 0.5);
	vec3 n = normalize(way + tilt * (ground ? 0.22 : 0.55) + (fine - 0.5) * 0.5 * near);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	// Water seeps down the walls and lies in the hollows.
	float seep = ground ? smoothstep(0.56, 0.66, big.r * 0.7 + mid.g * 0.3) : smoothstep(0.52, 0.72, texture(noise_tex, vec2(p.x * 0.35, p.y * 0.04 + TIME * 0.006)).g);
	c *= 1.0 - 0.38 * seep;
	if (ground) { NORMAL = normalize(mix(NORMAL, normalize((VIEW_MATRIX * vec4(way, 0.0)).xyz), seep * 0.9)); }
	float glint = step(0.986, hash(floor(p * 26.0))) * near;
	ALBEDO = c + glint * vec3(0.22, 0.26, 0.34);
	ROUGHNESS = mix(0.92, 0.16, seep);
	SPECULAR = mix(0.35, 0.7, seep);
}"""
		_rock = ShaderMaterial.new()
		_rock.shader = sh
		_rock.set_shader_parameter("noise_tex", Shaders.noise())
	return _rock
