class_name BossModel
extends Node3D
## How the many-legged bosses move: the Weaver, the crawlers on the Moon, and Unit Zero (bodies in Crawlers).
## Every foot stays where it was put down while the body goes on over it, then steps to catch up, never at the same
## time as its neighbours. Same calls as CreatureModel.

const STEP := {"spider": 0.17, "machine": 0.26}       # seconds a foot is off the ground

var windup := false
var dead := 0.0
var look := 0.0
var type := ""

# The joints, filled in by Crawlers.
var _body: Node3D
var _head: Node3D
var _tail: Node3D
var _dish: Node3D
var _jaws: Array[Node3D] = []
var _palps: Array[Node3D] = []
var _guns: Array[Node3D] = []
var _barrels: Array[Node3D] = []
var _legs: Array = []
var _high := 1.3

var _pelt: Pelt
var _movers: Array[int] = []
var _machine := false
var _pace := 0.0
var _yaw := 0.0
var _lunge := 0.0
var _flinch := 0.0
var _wind := 0.0
var _spin := 0.0
var _spun := 0.0
var _t := 0.0
var _turn := 0             # whose turn it is to step: the even legs or the odd ones
var _mutter := 3.0
var _rng := RandomNumberGenerator.new()


static func handles(t: String) -> bool:
	return t in ["spider", "rogue_machine", "moon_crawler"]


func _init(t: String) -> void:
	type = t
	name = "Model"
	_machine = t == "rogue_machine"
	_pelt = Crawlers.build(self, t)
	scale = Vector3.ONE * float({"spider": 1.0, "moon_crawler": 0.5, "rogue_machine": 1.35}[t])
	_pelt.finish(AABB(Vector3(-3.6, -0.6, -3.8), Vector3(7.2, 4.6, 7.8)))
	_movers = [_pelt.number(_body)]
	for g in _guns:
		_movers.append(_pelt.number(g))
	add_child(MeshKit.shade(5.0))
	_t = _rng.randf() * 20.0


## How a leg must turn to put its foot at `to`: round (about up), the thigh's lift, and the bend at the knee.
static func reach(hip: Vector3, to: Vector3, coxa: float, a: float, b: float) -> Vector3:
	var d := to - hip
	var flat := maxf(Vector2(d.x, d.z).length() - coxa, 0.05)
	var far := clampf(sqrt(flat * flat + d.y * d.y), absf(a - b) + 0.02, (a + b) * 0.998)
	var up := acos(clampf((a * a + far * far - b * b) / (2.0 * a * far), -1.0, 1.0))
	var knee := acos(clampf((a * a + b * b - far * far) / (2.0 * a * b), -1.0, 1.0))
	return Vector3(atan2(-d.z, d.x), atan2(d.y, flat) + up, knee - PI)


func lunge() -> void:
	_lunge = 0.3
	_say("snap" if not _machine else "clank", 1.0, 0.7)


func flinch() -> void:
	_flinch = 0.3
	_say("hiss" if not _machine else "clank", 0.8)


func _say(word: String, loud := 1.0, high := 1.0) -> void:
	if CreatureModel.speak.is_valid() and is_inside_tree():
		CreatureModel.speak.call(word, global_position + Vector3(0, 1.5, 0), loud, high * (1.5 if type == "moon_crawler" else 1.0))


func animate(delta: float, speed: float) -> void:
	speed /= maxf(scale.y, 0.1)
	_t += delta
	var t := _t
	var k := 1.0 - exp(-16.0 * delta)
	_pace = lerpf(_pace, speed, clampf(delta * 10.0, 0.0, 1.0))
	var turned := angle_difference(_yaw, rotation.y)
	_yaw = rotation.y
	_lunge = maxf(0.0, _lunge - delta)
	_flinch = maxf(0.0, _flinch - delta)
	if windup and _wind == 0.0:
		_say("hiss" if not _machine else "alarm", 1.0)
	_wind = move_toward(_wind, 1.0 if windup else 0.0, delta * 4.5)
	var w := smoothstep(0.0, 1.0, _wind)
	var out := sin(_lunge / 0.3 * PI)
	var hurt := sin(_flinch / 0.3 * PI)
	var fall := smoothstep(0.0, 0.55, dead)
	fall *= fall * (3.0 - 2.0 * fall)
	var still := 1.0 - clampf(_pace * 1.5, 0.0, 1.0)
	_mutter -= delta
	if _mutter < 0.0 and dead == 0.0:
		_mutter = _rng.randf_range(3.5, 8.0)
		_say("chitter" if not _machine else "servo", 0.5)

	# The body rides on its legs: it leans into its stride, sways, crouches and springs.
	var high := _high
	var pitch := -0.03 * clampf(_pace, 0.0, 4.0) * 0.4
	var ahead := 0.0
	if _machine:
		high += sin(t * 1.6) * 0.02 - 0.22 * w * (1.0 - out)
		pitch += 0.07 * w - 0.1 * out
		ahead += 0.12 * w + 0.28 * out        # it kicks back as it fires
	else:
		high += sin(t * 2.1) * 0.035 + 0.28 * w - 0.25 * out
		pitch += 0.36 * w - 0.4 * out
		ahead += 0.4 * w - 0.95 * out
	pitch += 0.12 * hurt
	ahead += 0.3 * hurt
	high = lerpf(high, 0.62 if _machine else 0.5, fall)
	var roll := sin(t * 5.0) * 0.02 * (1.0 - still) + (0.16 if _machine else 0.1) * fall
	_body.position = _body.position.lerp(Vector3(sin(t * 1.1) * 0.03 * still, high, ahead * (1.0 - fall)), k)
	_body.rotation = Vector3(lerp_angle(_body.rotation.x, pitch * (1.0 - fall), k), 0.0, lerp_angle(_body.rotation.z, roll, k))

	_step_feet(delta, turned, w, fall, t)
	if _machine:
		_run_machine(delta, t, w, out, fall, k)
	else:
		_run_spider(t, w, out, still, fall, k)
	_pelt.follow(_movers)


func _step_feet(delta: float, turned: float, w: float, fall: float, t: float) -> void:
	var back := Basis(Vector3.UP, -turned)
	var drift := Vector3(0, 0, _pace * delta)
	var span: float = STEP["machine" if _machine else "spider"]
	var lead := _pace * span * 1.6
	var stepping := false
	for l in _legs:
		stepping = stepping or float(l["step"]) < 1.0
	if not stepping:       # the next lot may go
		var need := [0.0, 0.0]
		for l in _legs:
			need[l["set"]] = maxf(need[l["set"]], (l["foot"] as Vector3).distance_to(l["home"]))
		var slack := 0.16 if _pace < 0.3 else 0.3
		var who := 1 - _turn if need[1 - _turn] > slack else _turn
		if need[who] > slack and dead == 0.0:
			_turn = who
			for l in _legs:
				if l["set"] == who:
					l["step"] = 0.0
					l["from"] = l["foot"]
	var landed := false
	for i in _legs.size():
		var l: Dictionary = _legs[i]
		var home: Vector3 = l["home"]
		var foot: Vector3 = back * (l["foot"] as Vector3) + drift
		var lifted := 0.0
		if float(l["step"]) < 1.0:
			var was: float = l["step"]
			l["step"] = minf(1.0, was + delta / (span / (1.0 + _pace * 0.06)))
			var u: float = l["step"]
			l["from"] = back * (l["from"] as Vector3) + drift
			foot = (l["from"] as Vector3).lerp(home - Vector3(0, 0, lead), u * u * (3.0 - 2.0 * u))
			lifted = sin(u * PI) * (0.42 if not _machine else 0.34)
			landed = landed or u >= 1.0
		foot.y = 0.0
		l["foot"] = foot
		var to := foot + Vector3(0, lifted, 0)
		if l["front"] and not _machine and w > 0.0:       # its front legs go up, feeling the air
			to = to.lerp(home * Vector3(0.75, 0, 1.25) + Vector3(0, 2.5 + sin(t * 9.0 + i) * 0.14, 0.2), w * (1.0 - fall))
		if fall > 0.0:            # and all of them fold in under it when it dies
			to = to.lerp(home * (0.42 if not _machine else 0.92) + Vector3(0, 0.34 if not _machine else 0.0, 0), fall)
		var at := _body.transform * (l["at"] as Vector3)
		var tip := to + (Vector3(0, 0.1, 0) if _machine else Vector3.ZERO)
		var pose := reach(at, tip, l["coxa"], l["a"], l["b"])
		(l["hip"] as Node3D).rotation = Vector3(0, pose.x, 0)
		(l["thigh"] as Node3D).rotation = Vector3(0, 0, pose.y)
		(l["shin"] as Node3D).rotation = Vector3(0, 0, pose.z)
		if l["pad"] != null:
			(l["pad"] as Node3D).rotation = Vector3(0, 0, -pose.y - pose.z)
	if landed and _machine and _pace > 0.4:
		_say("clank", 0.55, 0.8)


func _run_spider(t: float, w: float, out: float, still: float, fall: float, k: float) -> void:
	_tail.rotation.x = lerp_angle(_tail.rotation.x, 0.12 + sin(t * 2.1 - 0.6) * 0.04 - 0.3 * w + 0.35 * out - 0.2 * fall, k)
	_tail.rotation.y = lerp_angle(_tail.rotation.y, sin(t * 0.9) * 0.06 + sin(t * 5.0 - 0.8) * 0.05 * (1.0 - still), k)
	_head.rotation = Vector3(0.12 * w, lerp_angle(_head.rotation.y, clampf(look, -0.4, 0.4), k * 0.5), 0.0)
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var rub := sin(t * 7.0 + i * PI) * 0.09 * smoothstep(0.1, 0.5, sin(t * 0.7)) * still
		_jaws[i].rotation = Vector3(lerp_angle(_jaws[i].rotation.x, 0.75 * w - 0.35 * out + rub, k), 0.0, lerp_angle(_jaws[i].rotation.z, side * (0.32 * w - 0.05), k))
		_palps[i].rotation = Vector3(sin(t * 3.1 + i * 2.0) * 0.16 * (1.0 - fall) + 0.5 * w, -side * 0.25, 0.0)


func _run_machine(delta: float, t: float, w: float, out: float, fall: float, k: float) -> void:
	# The turret hunts from side to side until it has you, then the barrels spin up.
	var hunt := look if look != 0.0 else sin(t * 0.55) * 0.5
	_head.rotation = Vector3(lerp_angle(_head.rotation.x, 0.28 * fall, k), lerp_angle(_head.rotation.y, clampf(hunt, -1.0, 1.0) * (1.0 - fall), k * 0.35), lerp_angle(_head.rotation.z, 0.2 * fall, k))
	_spin = move_toward(_spin, 26.0 * w * (1.0 - fall), delta * 34.0)
	_spun = fmod(_spun + _spin * delta, TAU)
	for i in 2:
		_guns[i].position.z = lerpf(_guns[i].position.z, -0.25 + 0.2 * out, 0.6)
		_guns[i].rotation.x = lerp_angle(_guns[i].rotation.x, sin(t * 0.8 + i) * 0.05 - 0.4 * fall, k)
		_barrels[i].rotation.z = _spun * (1.0 if i == 0 else -1.0)
	_dish.rotation.y = fmod(t * 1.1, TAU) * (1.0 - fall)
