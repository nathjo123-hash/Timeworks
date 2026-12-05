class_name DayNight
extends Node
## 20-minute days. time 0.0 = midnight, 0.5 = noon.

const DAY_LENGTH := 1200.0
const DAY_SKY := Color(0.33, 0.55, 0.86)
const DAY_HORIZON := Color(0.72, 0.8, 0.88)
const DUSK_HORIZON := Color(0.95, 0.6, 0.38)
const NIGHT_SKY := Color(0.03, 0.05, 0.12)
const NIGHT_HORIZON := Color(0.08, 0.1, 0.18)

var time := 0.3
var sun: DirectionalLight3D
var moon: DirectionalLight3D
var environment: Environment
var sky_material: ProceduralSkyMaterial


static func sun_elevation(t: float) -> float:
	return PI / 2.0 * sin(TAU * (t - 0.25))


static func daylight(t: float) -> float:
	return smoothstep(-0.08, 0.3, sin(TAU * (t - 0.25)))


func _process(delta: float) -> void:
	time = fposmod(time + delta / DAY_LENGTH, 1.0)
	apply()


func apply() -> void:
	var e := sun_elevation(time)
	var light := daylight(time)
	if sun:
		sun.rotation = Vector3(-absf(e), TAU * time, 0.0)
		sun.light_energy = 1.3 * light
		sun.shadow_enabled = light > 0.05
	if moon:
		moon.rotation = Vector3(-0.9, TAU * time + PI, 0.0)
		moon.light_energy = 0.35 * (1.0 - light)
	var dusk := clampf(1.0 - absf(sin(TAU * (time - 0.25))) * 4.0, 0.0, 1.0) * light
	if sky_material:
		sky_material.sky_top_color = NIGHT_SKY.lerp(DAY_SKY, light)
		var horizon := NIGHT_HORIZON.lerp(DAY_HORIZON, light).lerp(DUSK_HORIZON, dusk * 0.7)
		sky_material.sky_horizon_color = horizon
		sky_material.ground_horizon_color = horizon
		sky_material.ground_bottom_color = horizon
	if environment:
		environment.ambient_light_color = Color(0.32, 0.38, 0.6).lerp(Color(0.85, 0.85, 0.82), light)
		environment.ambient_light_energy = 0.45 + 0.15 * light
		environment.fog_light_color = NIGHT_HORIZON.lerp(DAY_HORIZON, light).lerp(DUSK_HORIZON, dusk * 0.5)
