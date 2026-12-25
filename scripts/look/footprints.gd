class_name Footprints
extends MultiMeshInstance3D
## Prints left in sand and snow by you and the people round you. One draw for all of them; they fade by themselves,
## and the oldest is used again for the newest.

const MOST := 220
const STRIDE := 0.62
const LIFE := 55.0
const FOLK := 14             # how many villagers leave them

var main: Node3D
var _last := {}              # who -> {at, left}
var _next := 0
var _t := 0.0
static var _mat: ShaderMaterial

const CODE := """
shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled;
uniform float now = 0.0;
uniform float light = 1.0;
varying flat vec4 info;
void vertex() { info = INSTANCE_CUSTOM; }
float egg(vec2 p, vec2 c, vec2 r) { return smoothstep(1.0, 0.72, length((p - c) / r)); }
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float sole = max(egg(p, vec2(0.0, -0.36), vec2(0.72, 0.56)), egg(p, vec2(0.0, 0.62), vec2(0.52, 0.34)));
	float rim = max(egg(p, vec2(0.05, -0.36), vec2(0.9, 0.7)), egg(p, vec2(0.05, 0.62), vec2(0.7, 0.44))) - sole;
	float age = clamp((now - info.r) / info.g, 0.0, 1.0);
	float fade = 1.0 - smoothstep(0.55, 1.0, age);
	vec3 deep = info.b > 0.5 ? vec3(0.42, 0.52, 0.68) : vec3(0.36, 0.27, 0.16);
	vec3 lit = info.b > 0.5 ? vec3(0.95, 0.98, 1.0) : vec3(0.86, 0.76, 0.55);
	ALBEDO = mix(lit, deep, step(0.0, sole - rim)) * (0.15 + 0.85 * light);
	ALPHA = (sole * 0.5 + max(rim, 0.0) * 0.28) * fade;
}
"""


func _ready() -> void:
	if _mat == null:
		var sh := Shader.new()
		sh.code = CODE
		_mat = ShaderMaterial.new()
		_mat.shader = sh
	var q := QuadMesh.new()
	q.size = Vector2(0.15, 0.34)
	q.orientation = PlaneMesh.FACE_Y
	q.material = _mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = q
	mm.instance_count = MOST
	mm.visible_instance_count = 0
	multimesh = mm
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 16384.0


## "snow", "sand" or "" for ground that keeps no prints.
static func ground(gen: WorldGen, x: float, z: float, h: float, winter: float) -> String:
	if h < WorldGen.SEA_LEVEL + 0.06:
		return ""
	var b := gen._biome_at(x, z, gen.height(x, z))
	if b == WorldGen.Biome.TUNDRA or h > Weather.COLD_HEIGHT or (winter > 0.5 and h > 0.3):
		return "snow"
	return "sand" if b in [WorldGen.Biome.BEACH, WorldGen.Biome.DESERT] else ""


func _process(_delta: float) -> void:
	_t += _delta
	_mat.set_shader_parameter("now", _t)
	_mat.set_shader_parameter("light", DayNight.daylight(main.day_night.time))
	if main.cave != null:
		return
	var p: Player = main.player
	if p.is_on_floor() and p.riding == "":
		_walk("you", p.global_position)
	var n := 0
	for name in main.tribe._nodes:
		var v: Villager = main.tribe._nodes[name]
		if n >= FOLK:
			break
		if v.position.distance_squared_to(p.global_position) < 625.0:
			n += 1
			_walk(name, v.position)


func _walk(who: String, at: Vector3) -> void:
	if not _last.has(who):
		_last[who] = {"at": at, "left": false}
		return
	var l: Dictionary = _last[who]
	var gone := Vector2(at.x - l["at"].x, at.z - l["at"].z)
	if gone.length() < STRIDE:
		return
	l["at"] = at
	l["left"] = not l["left"]
	if gone.length() > 3.0:
		return
	var h: float = main.chunks.ground_height(at.x, at.z)
	if absf(at.y - h) > 0.2:       # on a floor or a path, not the ground
		return
	var kind := ground(main.gen, at.x, at.z, h, Weather.season_at(main.state.clock).z)
	if kind != "":
		stamp(at, gone.normalized(), l["left"], kind)


func stamp(at: Vector3, way: Vector2, left: bool, kind: String) -> void:
	var side := Vector3(-way.y, 0, way.x) * (0.1 if left else -0.1)
	var p := at + side
	var e := 0.25
	var hx: float = main.chunks.ground_height(p.x + e, p.z) - main.chunks.ground_height(p.x - e, p.z)
	var hz: float = main.chunks.ground_height(p.x, p.z + e) - main.chunks.ground_height(p.x, p.z - e)
	var up := Vector3(-hx, 2.0 * e, -hz).normalized()
	var fwd := Vector3(way.x, 0, way.y)
	fwd = (fwd - up * fwd.dot(up)).normalized()
	p.y = main.chunks.ground_height(p.x, p.z) + 0.025
	var mm := multimesh
	mm.set_instance_transform(_next, Transform3D(Basis(up.cross(-fwd).normalized(), up, -fwd), p))
	mm.set_instance_custom_data(_next, Color(_t, LIFE * (0.6 if kind == "sand" and p.y < 0.6 else 1.0), 1.0 if kind == "snow" else 0.0, 0.0))
	_next = (_next + 1) % MOST
	mm.visible_instance_count = mini(MOST, mm.visible_instance_count + 1) if _next != 0 else MOST
