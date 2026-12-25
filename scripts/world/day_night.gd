class_name DayNight
extends Node
## 20-minute days. time 0.0 = midnight, 0.5 = noon.

const DAY_LENGTH := 1200.0
const DAY_SKY := Color(0.16, 0.42, 0.82)
const DAY_HORIZON := Color(0.68, 0.82, 0.93)
const DUSK_SKY := Color(0.22, 0.27, 0.56)
const DUSK_HORIZON := Color(0.98, 0.6, 0.42)
const NIGHT_SKY := Color(0.03, 0.055, 0.15)
const NIGHT_HORIZON := Color(0.12, 0.19, 0.34)
const SUN_NOON := Color(1.0, 0.96, 0.87)
const SUN_LOW := Color(1.0, 0.62, 0.32)
const MOON := Color(0.55, 0.68, 1.0)
const FILL := Color(0.55, 0.72, 1.0)

var time := 0.3
var cloud := 0.0     # from Weather, 0 to 1
var rain := 0.0
var underground := false   # in a cave: no sun, no sky, a dim blue gloom
var on_moon := false       # hard white sun, black sky, stars at noon
var sun: DirectionalLight3D
var moon: DirectionalLight3D
var environment: Environment
var sky_material: ShaderMaterial


static func sun_elevation(t: float) -> float:
	return PI / 2.0 * sin(TAU * (t - 0.25))


static func daylight(t: float) -> float:
	return smoothstep(-0.08, 0.3, sin(TAU * (t - 0.25)))


func _apply_cave() -> void:
	for l in [sun, moon]:
		if l:
			l.visible = false
	var dark := Color(0.02, 0.02, 0.035)
	if sky_material:
		for k in ["top", "horizon"]:
			sky_material.set_shader_parameter(k, dark)
		sky_material.set_shader_parameter("day", 1.0)   # no stars
		sky_material.set_shader_parameter("cloudy", 1.0)
		sky_material.set_shader_parameter("glow", 0.0)
		sky_material.set_shader_parameter("sun_dir", Vector3.DOWN)
		sky_material.set_shader_parameter("moon_dir", Vector3.DOWN)
	if environment:
		environment.ambient_light_color = Color(0.4, 0.48, 0.8)
		environment.ambient_light_energy = 0.2
		environment.fog_light_color = dark


func _apply_moon() -> void:
	sun.visible = true
	moon.visible = false
	sun.rotation = Vector3(-0.62, 0.75, 0.0)
	sun.light_color = Color(1.0, 0.98, 0.95)
	sun.light_energy = 2.3
	sun.shadow_enabled = true
	sun.shadow_opacity = 1.0
	var black := Color(0.004, 0.004, 0.01)
	if sky_material:
		for k in ["top", "horizon"]:
			sky_material.set_shader_parameter(k, black)
		sky_material.set_shader_parameter("day", 0.0)
		sky_material.set_shader_parameter("space", 1.0)
		sky_material.set_shader_parameter("cloudy", 0.0)
		sky_material.set_shader_parameter("glow", 0.0)
		sky_material.set_shader_parameter("sun_dir", Vector3.DOWN)
		sky_material.set_shader_parameter("moon_dir", Vector3.DOWN)
	if environment:
		environment.ambient_light_color = Color(0.45, 0.55, 0.8)
		environment.ambient_light_energy = 0.22
		environment.fog_light_color = black


func _process(delta: float) -> void:
	time = fposmod(time + delta / DAY_LENGTH, 1.0)
	apply()


func apply() -> void:
	if on_moon:
		_apply_moon()
		return
	if underground:
		_apply_cave()
		return
	if sun and not (sun.visible and moon.visible):
		sun.visible = true
		moon.visible = true
	var e := sun_elevation(time)
	var light := daylight(time)
	# 1 while the sun is low in the sky, 0 by late morning and at night.
	var low := clampf(1.0 - absf(sin(TAU * (time - 0.25))) * 2.4, 0.0, 1.0)
	var dusk := low * smoothstep(0.0, 0.25, light)
	if sun:
		sun.rotation = Vector3(-maxf(absf(e) * 0.86, 0.1), TAU * time + 0.5, 0.0)
		sun.light_energy = lerpf(1.7, 2.1, low) * light * (1.0 - 0.62 * cloud)
		sun.shadow_opacity = 1.0 - 0.55 * cloud
		sun.light_color = SUN_NOON.lerp(SUN_LOW, low)
		sun.shadow_enabled = light > 0.05
	if moon:
		# By day the second light is a faint blue one from the other side, so shadows are never dead grey.
		moon.rotation = Vector3(-0.9, TAU * time + PI, 0.0) if light < 0.5 else Vector3(-0.6, sun.rotation.y + PI, 0.0)
		moon.light_color = MOON.lerp(FILL, light)
		moon.light_energy = lerpf(0.75, 0.0, clampf(light * 2.0, 0.0, 1.0)) * (1.0 - 0.5 * cloud) + 0.22 * clampf(light * 2.0 - 1.0, 0.0, 1.0)
	var top := NIGHT_SKY.lerp(DAY_SKY, light).lerp(DUSK_SKY, dusk * 0.75)
	var horizon := NIGHT_HORIZON.lerp(DAY_HORIZON, light).lerp(DUSK_HORIZON, dusk * 0.8)
	var grey := Color(0.5, 0.55, 0.62) * (0.12 + 0.88 * light)
	top = top.lerp(grey, cloud * 0.75)
	horizon = horizon.lerp(grey.lightened(0.18), cloud * 0.7)
	if sky_material:
		sky_material.set_shader_parameter("cloudy", cloud)
		sky_material.set_shader_parameter("space", 0.0)
		sky_material.set_shader_parameter("glow", low * smoothstep(0.0, 0.12, light) * (1.0 - cloud))
		sky_material.set_shader_parameter("top", top)
		sky_material.set_shader_parameter("horizon", horizon)
		sky_material.set_shader_parameter("day", light)
		sky_material.set_shader_parameter("sun_col", SUN_NOON.lerp(SUN_LOW, low))
		if sun:
			sky_material.set_shader_parameter("sun_dir", sun.basis.z if light > 0.02 else Vector3.DOWN)
			sky_material.set_shader_parameter("moon_dir", moon.basis.z if light < 0.5 else Vector3.DOWN)
	if environment:
		environment.ambient_light_color = Color(0.34, 0.44, 0.78).lerp(Color(0.62, 0.74, 0.92), light).lerp(Color(0.72, 0.6, 0.74), dusk * 0.7)
		environment.ambient_light_energy = lerpf(0.62, 0.55, light) + 0.18 * dusk + 0.12 * cloud * light
		environment.fog_light_color = horizon.lerp(top, 0.15)
		environment.fog_depth_curve = lerpf(2.2, 1.3, rain)
	Shaders.material("water").set_shader_parameter("light", 0.12 + 0.88 * light)
	if sun:
		Shaders.sky(top.srgb_to_linear(), horizon.srgb_to_linear(), sun.basis.z if light > 0.02 else Vector3.DOWN, SUN_NOON.lerp(SUN_LOW, low), low * smoothstep(0.0, 0.12, light) * (1.0 - cloud))
