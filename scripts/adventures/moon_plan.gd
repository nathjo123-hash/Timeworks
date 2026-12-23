class_name MoonPlan
extends CavePlan
## The lie of the land round the landing site: craters, a ring of hills, rocks to mine and what lives there.

const WIDE := 82.0

var craters: Array = []     # {at: Vector2, r, deep}


func _init(s: int) -> void:
	super(s, 0)
	rooms = []
	tunnels = []
	props = []
	creatures = []
	lights = []
	low = Vector2(-WIDE, -WIDE)
	high = Vector2(WIDE, WIDE)
	var rng := RandomNumberGenerator.new()
	rng.seed = s + 41
	for i in 26:
		var a := rng.randf() * TAU
		var d := rng.randf_range(30.0, 74.0)
		var c := {"at": Vector2(cos(a), sin(a)) * d, "r": rng.randf_range(4.0, 11.0), "deep": rng.randf_range(0.9, 2.6)}
		if craters.all(func(q) -> bool: return q["at"].distance_to(c["at"]) > (q["r"] + c["r"]) * 0.9):
			craters.append(c)
	for i in 44:
		var a := rng.randf() * TAU
		var d := rng.randf_range(27.0, 70.0)
		var p := Vector2(cos(a), sin(a)) * d
		if props.all(func(q) -> bool: return Vector2(q["pos"].x, q["pos"].z).distance_to(p) > 5.0):
			_put("moon_rock" if i % 3 != 0 else "ice_vent", p, rng, rng.randf_range(0.8, 1.35))
	for i in 7:
		var a := i * TAU / 7.0 + 0.4
		var d := rng.randf_range(42.0, 62.0)
		creatures.append({"type": "moon_crawler", "home": Vector3(cos(a) * d, 0, sin(a) * d), "id": creatures.size()})


func depth(x: float, z: float) -> float:
	return Vector2(x, z).length() - (WIDE - 8.0)


func floor_at(x: float, z: float) -> float:
	var p := Vector2(x, z)
	var flat := smoothstep(17.0, 34.0, p.length())
	var h := _rough.get_noise_2d(x * 0.22, z * 0.22) * 3.2 * flat + _rough.get_noise_2d(x * 1.3, z * 1.3) * 0.22
	for c in craters:
		var k: float = p.distance_to(c["at"]) / float(c["r"])
		if k < 1.5:
			h += (-float(c["deep"]) * (1.0 - k * k) if k < 1.0 else 0.0) + float(c["deep"]) * 0.35 * exp(-pow((k - 1.05) * 5.0, 2.0))
	return h + smoothstep(WIDE - 16.0, WIDE - 2.0, p.length()) * 13.0


func roof_at(_x: float, _z: float) -> float:
	return 80.0
