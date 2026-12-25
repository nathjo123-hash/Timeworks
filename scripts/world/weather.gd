class_name Weather
extends Node3D
## Clouds that build up and clear, rain (snow where it's cold), and small life: birds circling by day and
## butterflies over the grass. Rain, snow, birds and butterflies are each one draw call moved by a shader,
## so they cost the phone almost nothing. The weather follows the game clock, so it is the same after a reload.

const DROPS := {"low": 220, "medium": 500, "high": 800}
const BIRDS := 14
const BUTTERFLIES := 12
const COLD_HEIGHT := 42.0

var gen: WorldGen
var chunks: ChunkManager
var player: Node3D
var state: WorldState
var day_night: DayNight
var sheltered := false       # under a roof (set by main)
var cloud := 0.0             # 0 clear, 1 overcast
var rain := 0.0              # 0 dry, 1 pouring
var cold := false
var forced = null            # for tests and pictures: [cloud, rain]

var forced_season = null     # for tests and pictures: Vector3

var _drops: MultiMeshInstance3D
var _birds: MultiMeshInstance3D
var _flutter: MultiMeshInstance3D
var _rng := RandomNumberGenerator.new()
var soak := 0.0
var _look := 0.0
var _leaves: MultiMeshInstance3D
var _season := ""

## The year turns every 24 days: six of each season, easing from one into the next.
const SEASON_DAYS := 6.0
const SEASONS := ["Spring", "Summer", "Autumn", "Winter"]


## How much of spring, autumn and winter there is on the game clock. A new world starts in early summer.
static func season_at(clock: float) -> Vector3:
	var year := fposmod(clock / DayNight.DAY_LENGTH / SEASON_DAYS + 1.1, 4.0)
	var w := func(mid: float) -> float:
		var d := absf(fposmod(year - mid + 2.0, 4.0) - 2.0)
		return 1.0 - smoothstep(0.42, 0.62, d)
	return Vector3(w.call(0.5), w.call(2.5), w.call(3.5))


static func season_name(clock: float) -> String:
	return SEASONS[int(fposmod(clock / DayNight.DAY_LENGTH / SEASON_DAYS + 1.1, 4.0))]


## How the sky is at a moment on the game clock: x is cloud, y is rain. Three slow waves, so it never
## quite repeats; about a day in eight is wet, and a new world starts fine.
static func at(clock: float) -> Vector2:
	var v := 0.5 * sin(clock * TAU / 1730.0 - 1.9) + 0.35 * sin(clock * TAU / 613.0 - 0.8) + 0.3 * sin(clock * TAU / 2900.0 - 0.5)
	return Vector2(smoothstep(0.05, 0.62, v), smoothstep(0.56, 0.8, v))


func _ready() -> void:
	_drops = _swarm(_quad(), DROPS["medium"], Shaders.material("rain"))
	_birds = _swarm(_wings(0.9, 0.34), BIRDS, Shaders.material("birds"))
	_flutter = _swarm(_wings(0.13, 0.13), BUTTERFLIES, Shaders.material("butterflies"))
	_leaves = _swarm(_quad(), 90, Shaders.material("leaves"))
	set_quality(Settings.view_quality())
	if player:
		_send_birds(player.global_position)


func set_quality(q: String) -> void:
	_drops.multimesh.visible_instance_count = DROPS[q]


func _process(delta: float) -> void:
	var want: Vector2 = at(state.clock) if forced == null else Vector2(forced[0], forced[1])
	cloud = move_toward(cloud, want.x, delta * 0.05) if forced == null else want.x
	rain = move_toward(rain, want.y, delta * 0.08) if forced == null else want.y
	day_night.cloud = cloud
	day_night.rain = rain
	var p := player.global_position
	_look -= delta
	if _look <= 0.0:
		_look = 1.0
		var h := gen.height(p.x, p.z)
		var s := season_at(state.clock) if forced_season == null else forced_season as Vector3
		Shaders.season(s.x, s.y, s.z)
		_leaves.visible = s.y > 0.4 and h > WorldGen.SEA_LEVEL
		cold = s.z > 0.5 or h > COLD_HEIGHT or gen._biome_at(p.x, p.z, h) == WorldGen.Biome.TUNDRA
		_settle_butterflies(p)
		if _birds.position.distance_to(p) > 170.0:
			_send_birds(p)
	var falling := 0.0 if sheltered else rain
	_drops.visible = falling > 0.02
	var m := Shaders.material("rain")
	m.set_shader_parameter("amount", falling)
	m.set_shader_parameter("snow", 1.0 if cold else 0.0)
	var light := DayNight.daylight(day_night.time)
	m.set_shader_parameter("light", 0.25 + 0.75 * light)
	_birds.visible = light > 0.3 and rain < 0.4
	_flutter.visible = light > 0.5 and rain < 0.1 and not cold
	# Puddles fill in a minute or so of rain and take a few minutes to dry, quicker in the sun.
	var falls := rain * (0.0 if cold else 1.0)
	soak = clampf(soak + (falls * 0.02 if falls > 0.15 else -0.0035 * (0.5 + light)) * delta, 0.0, 1.0) if forced == null else rain
	Shaders.weather(light, cloud, falls, p, soak)


func _send_birds(p: Vector3) -> void:
	_birds.position = p + Vector3(_rng.randf_range(-70, 70), _rng.randf_range(24, 38), _rng.randf_range(-70, 70))


## Keeps the butterflies over green ground near you, moving the ones you've walked away from.
func _settle_butterflies(p: Vector3) -> void:
	var mm := _flutter.multimesh
	for i in BUTTERFLIES:
		var at_ := mm.get_instance_transform(i).origin
		if at_ != Vector3.ZERO and Vector2(at_.x - p.x, at_.z - p.z).length() < 20.0:
			continue
		var a := _rng.randf() * TAU
		var d := _rng.randf_range(5.0, 18.0)
		var q := p + Vector3(cos(a) * d, 0, sin(a) * d)
		var h := chunks.ground_height(q.x, q.z)
		var green := h > WorldGen.SEA_LEVEL + 1.0 and gen._biome_at(q.x, q.z, h) in [WorldGen.Biome.GRASSLAND, WorldGen.Biome.FOREST, WorldGen.Biome.SWAMP]
		mm.set_instance_transform(i, Transform3D(Basis(), Vector3(q.x, h + 0.7 if green else -500.0, q.z)))


## Many copies of one small mesh, moved by a shader, never culled by where they started.
func _swarm(mesh: Mesh, n: int, mat: Material) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = n if mat != Shaders.material("rain") else int(DROPS["high"])
	for i in mm.instance_count:
		mm.set_instance_transform(i, Transform3D())
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-2000, -2000, -2000), Vector3(4000, 4000, 4000))
	add_child(mi)
	return mi


static func _quad() -> ArrayMesh:
	return _mesh([Vector3(-0.5, -0.5, 0), Vector3(-0.5, 0.5, 0), Vector3(0.5, 0.5, 0), Vector3(-0.5, -0.5, 0), Vector3(0.5, 0.5, 0), Vector3(0.5, -0.5, 0)],
		[Vector2(0, 0), Vector2(0, 1), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(1, 0)])


## Two wings and a sliver of body. UV.x is how far out along the wing a corner is.
static func _wings(span: float, chord: float) -> ArrayMesh:
	var v := []
	var uv := []
	for s in [-1.0, 1.0]:
		v.append_array([Vector3(0, 0, -chord * 0.5), Vector3(s * span * 0.55, 0, -chord * 0.35), Vector3(0, 0, chord * 0.5),
			Vector3(s * span * 0.55, 0, -chord * 0.35), Vector3(s * span, 0, chord * 0.3), Vector3(0, 0, chord * 0.5)])
		uv.append_array([Vector2(0, 0), Vector2(0.55, 0), Vector2(0, 0), Vector2(0.55, 0), Vector2(1, 0), Vector2(0, 0)])
	v.append_array([Vector3(-chord * 0.12, 0, 0), Vector3(0, 0, -chord), Vector3(chord * 0.12, 0, 0), Vector3(-chord * 0.12, 0, 0), Vector3(chord * 0.12, 0, 0), Vector3(0, 0, chord)])
	for i in 6:
		uv.append(Vector2.ZERO)
	return _mesh(v, uv)


static func _mesh(v: Array, uv: Array) -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = PackedVector3Array(v)
	a[Mesh.ARRAY_TEX_UV] = PackedVector2Array(uv)
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m
