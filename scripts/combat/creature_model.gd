class_name CreatureModel
extends Node3D
## Low-poly bodies for every creature: four-legged animals built from one shape table, and the
## two-legged rift raptor. Faces -z with feet at y = 0 (before the creature's size scale).
## Legs bend at the knee, heads bob, tails sway, and hostiles have glowing eyes.

const SMOOTH := 18.0

## len/h/w: body box; leg: hip to ground; neck: length and tilt forward from upright;
## head/snout: box sizes; ears: "point", "round" or "long"; tail: "short", "bushy", "long" or "thin".
const SHAPES := {
	"deer": {"len": 1.05, "h": 0.42, "w": 0.36, "leg": 0.85, "thick": 0.08, "neck": 0.48, "tilt": 0.55,
		"head": Vector3(0.2, 0.22, 0.28), "snout": Vector3(0.13, 0.12, 0.18), "ears": "long", "tail": "short",
		"belly": Color(0.9, 0.82, 0.7), "dark": Color(0.22, 0.16, 0.1)},
	"boar": {"len": 0.95, "h": 0.5, "w": 0.44, "leg": 0.38, "thick": 0.12, "neck": 0.14, "tilt": 1.35,
		"head": Vector3(0.32, 0.32, 0.32), "snout": Vector3(0.18, 0.16, 0.22), "ears": "point", "tail": "thin",
		"belly": Color(0.45, 0.35, 0.28), "dark": Color(0.18, 0.13, 0.1)},
	"dire_wolf": {"len": 1.0, "h": 0.4, "w": 0.32, "leg": 0.62, "thick": 0.1, "neck": 0.3, "tilt": 0.95,
		"head": Vector3(0.26, 0.25, 0.28), "snout": Vector3(0.13, 0.11, 0.22), "ears": "point", "tail": "bushy",
		"belly": Color(0.7, 0.7, 0.72), "dark": Color(0.15, 0.15, 0.17)},
	"sabre_tooth": {"len": 1.15, "h": 0.44, "w": 0.38, "leg": 0.58, "thick": 0.13, "neck": 0.24, "tilt": 1.1,
		"head": Vector3(0.32, 0.27, 0.28), "snout": Vector3(0.18, 0.13, 0.13), "ears": "round", "tail": "long",
		"belly": Color(0.95, 0.85, 0.65), "dark": Color(0.35, 0.22, 0.1)},
	"cave_bear": {"len": 1.15, "h": 0.6, "w": 0.6, "leg": 0.48, "thick": 0.19, "neck": 0.18, "tilt": 1.2,
		"head": Vector3(0.38, 0.34, 0.36), "snout": Vector3(0.2, 0.17, 0.2), "ears": "round", "tail": "short",
		"belly": Color(0.4, 0.28, 0.2), "dark": Color(0.12, 0.08, 0.06)},
}
const HOSTILE_EYES := Color(1.0, 0.35, 0.15)
const RIFT_GLOW := Color(0.75, 0.4, 1.0)

## Set while the creature rears up before an attack.
var windup := false

var type := ""
var _body: Node3D
var _head: Node3D
var _tail: Node3D
var _legs: Array = []         # [{hip, knee, pair}] pair 0/1 for the gait
var _biped := false
var _phase := 0.0
var _amp := 0.0
var _lunge := 0.0
var _body_y := 0.0
var _head_rest := 0.0
var _grazer := false


func _init(t: String, colour: Color) -> void:
	type = t
	name = "Model"
	if t == "rift_raptor":
		_build_raptor(colour)
	else:
		_build_quad(SHAPES.get(t, SHAPES["dire_wolf"]), colour)


## A quick snap forward when the bite lands.
func lunge() -> void:
	_lunge = 0.25


func animate(delta: float, speed: float) -> void:
	var k := 1.0 - exp(-SMOOTH * delta)
	_amp = lerpf(_amp, clampf(speed / 5.0, 0.0, 1.2), clampf(delta * 8.0, 0.0, 1.0))
	_phase = fmod(_phase + delta * speed * (3.2 if _biped else 2.4), TAU)
	var t := Time.get_ticks_msec() * 0.001
	var a := 0.6 * _amp
	var s := sin(_phase)
	var c := cos(_phase)
	for leg in _legs:
		var side := 1.0 if leg["pair"] == 0 else -1.0
		_turn(leg["hip"], s * a * side, k)
		_turn(leg["knee"], -1.1 * a * maxf(0.0, c * side), k)
	var pitch := 0.0
	var head := _head_rest + sin(_phase * 2.0) * 0.05 * _amp
	if _grazer and speed < 0.2 and sin(t * 0.4 + float(get_instance_id() % 7)) > 0.3:
		head = _head_rest - 0.9          # head down to graze
	if windup:
		pitch = 0.3
		head += 0.35
	if _lunge > 0.0:
		_lunge -= delta
		pitch = -0.2
		head -= 0.25
		k = maxf(k, 0.6)
	_body.rotation.x = lerp_angle(_body.rotation.x, pitch, k)
	_body.position.y = _body_y + absf(s) * 0.04 * _amp
	_head.rotation.x = lerp_angle(_head.rotation.x, head, k)
	if _tail:
		_tail.rotation.y = sin(t * (6.0 if _amp > 0.3 else 2.0)) * (0.35 if _amp > 0.3 else 0.15)


func _turn(n: Node3D, x: float, k: float) -> void:
	n.rotation.x = lerp_angle(n.rotation.x, x, k)


func _build_quad(sh: Dictionary, main: Color) -> void:
	var length: float = sh["len"]
	var h: float = sh["h"]
	var w: float = sh["w"]
	var leg: float = sh["leg"]
	var thick: float = sh["thick"]
	var belly: Color = sh["belly"]
	var dark: Color = sh["dark"]
	var hostile := Creatures.is_hostile(type)
	_grazer = type == "deer" or type == "boar"
	_body_y = leg + h * 0.5
	_body = _node(self, Vector3(0, _body_y, 0))
	_box(_body, Vector3(w, h, length), Vector3.ZERO, main)
	_box(_body, Vector3(w * 0.85, h * 0.3, length * 0.8), Vector3(0, -h * 0.4, 0), belly)
	match type:
		"dire_wolf", "sabre_tooth":
			_box(_body, Vector3(w * 1.12, h * 1.12, length * 0.38), Vector3(0, 0.02, -length * 0.3), main)
			_box(_body, Vector3(w * 0.9, h * 0.6, length * 0.2), Vector3(0, -h * 0.2, -length * 0.42), belly)
		"cave_bear":
			_box(_body, Vector3(w * 0.8, h * 0.35, length * 0.4), Vector3(0, h * 0.55, -length * 0.15), main)
		"boar":
			for i in 5:
				_box(_body, Vector3(0.06, 0.1, 0.12), Vector3(0, h * 0.55, -length * 0.4 + i * 0.16), dark)
	if type == "sabre_tooth":
		for i in 4:
			_box(_body, Vector3(w * 1.02, h * 0.7, 0.06), Vector3(0, 0.06, -length * 0.15 + i * 0.18), dark)
	# Legs: front pair at -z. Diagonal legs move together.
	var span := (leg + 0.015)
	var upper := span * 0.48
	var lower := span - upper
	var corners := [[-1, -1, 0], [1, -1, 1], [-1, 1, 1], [1, 1, 0]]
	for cn in corners:
		var hip := _node(_body, Vector3(cn[0] * (w * 0.5 - thick * 0.5), -h * 0.5 + 0.05, cn[1] * (length * 0.5 - thick)))
		_box(hip, Vector3(thick * 1.15, upper, thick * 1.25), Vector3(0, -upper * 0.5, 0), main)
		var knee := _node(hip, Vector3(0, -upper, 0))
		_box(knee, Vector3(thick * 0.85, lower, thick * 0.9), Vector3(0, -lower * 0.5, 0), main.darkened(0.08))
		_box(knee, Vector3(thick * 1.1, 0.07, thick * 1.4), Vector3(0, -lower, -0.02), dark)
		_legs.append({"hip": hip, "knee": knee, "pair": cn[2]})
	# Neck and head.
	var tilt: float = sh["tilt"]
	var neck := _node(_body, Vector3(0, h * 0.2, -length * 0.5 + 0.06))
	neck.rotation.x = -tilt
	var neck_len: float = sh["neck"]
	_box(neck, Vector3(w * 0.5, neck_len + 0.1, w * 0.55), Vector3(0, neck_len * 0.5, 0), main)
	_head = _node(neck, Vector3(0, neck_len, 0))
	_head_rest = tilt
	_head.rotation.x = tilt
	var hd: Vector3 = sh["head"]
	var sn: Vector3 = sh["snout"]
	_box(_head, hd, Vector3(0, 0, -hd.z * 0.25), main)
	var front := -hd.z * 0.75
	_box(_head, sn, Vector3(0, -hd.y * 0.18, front - sn.z * 0.5 + 0.02), main.lightened(0.05) if type != "boar" else main)
	_box(_head, Vector3(sn.x * 0.7, sn.y * 0.45, 0.04), Vector3(0, -hd.y * 0.1, front - sn.z + 0.01), dark if type != "boar" else Color(0.75, 0.5, 0.48))
	var eye_c: Color = HOSTILE_EYES if hostile else Color(0.05, 0.04, 0.03)
	for x in [-1, 1]:
		_box(_head, Vector3(0.045, 0.045, 0.03), Vector3(x * hd.x * 0.33, hd.y * 0.15, front + 0.005), eye_c, hostile)
		match sh["ears"]:
			"point":
				_box(_head, Vector3(0.07, 0.12, 0.04), Vector3(x * hd.x * 0.3, hd.y * 0.55, -hd.z * 0.1), main.darkened(0.15))
			"round":
				_box(_head, Vector3(0.09, 0.08, 0.04), Vector3(x * hd.x * 0.36, hd.y * 0.52, -hd.z * 0.05), main.darkened(0.15))
			"long":
				var ear := _box(_head, Vector3(0.06, 0.16, 0.035), Vector3(x * hd.x * 0.55, hd.y * 0.45, -hd.z * 0.05), main)
				ear.rotation.z = -x * 0.8
	match type:
		"deer":
			for x in [-1, 1]:
				var ant := _node(_head, Vector3(x * 0.06, hd.y * 0.5, -hd.z * 0.2))
				ant.rotation.z = -x * 0.35
				_box(ant, Vector3(0.035, 0.36, 0.035), Vector3(0, 0.18, 0), Color(0.85, 0.78, 0.62))
				_box(ant, Vector3(0.03, 0.16, 0.03), Vector3(0, 0.2, -0.07), Color(0.85, 0.78, 0.62)).rotation.x = -0.7
				_box(ant, Vector3(0.03, 0.14, 0.03), Vector3(x * 0.05, 0.34, 0.03), Color(0.85, 0.78, 0.62)).rotation.z = -x * 0.6
		"boar":
			for x in [-1, 1]:
				_box(_head, Vector3(0.035, 0.12, 0.035), Vector3(x * sn.x * 0.45, -hd.y * 0.05, front - sn.z * 0.6), Color(0.95, 0.92, 0.82)).rotation.x = -0.4
		"sabre_tooth":
			for x in [-1, 1]:
				_box(_head, Vector3(0.035, 0.22, 0.035), Vector3(x * 0.05, -hd.y * 0.45, front - sn.z + 0.04), Color(0.97, 0.95, 0.88))
		"dire_wolf":
			for x in [-1, 1]:
				_box(_head, Vector3(0.025, 0.06, 0.025), Vector3(x * 0.04, -hd.y * 0.35, front - sn.z + 0.04), Color(0.97, 0.95, 0.88))
	# Tail.
	_tail = _node(_body, Vector3(0, h * 0.3, length * 0.5))
	match sh["tail"]:
		"short":
			_box(_tail, Vector3(0.1, 0.12, 0.1), Vector3(0, 0, 0.04), belly)
		"thin":
			var tt := _box(_tail, Vector3(0.03, 0.03, 0.25), Vector3(0, -0.08, 0.1), main)
			tt.rotation.x = 0.6
		"bushy":
			var bt := _box(_tail, Vector3(0.12, 0.12, 0.45), Vector3(0, -0.12, 0.2), main)
			bt.rotation.x = 0.55
			var tip := _box(_tail, Vector3(0.1, 0.1, 0.12), Vector3(0, -0.28, 0.4), belly)
			tip.rotation.x = 0.55
		"long":
			var lt := _box(_tail, Vector3(0.07, 0.07, 0.7), Vector3(0, -0.15, 0.32), main)
			lt.rotation.x = 0.45
			var lt2 := _box(_tail, Vector3(0.08, 0.08, 0.1), Vector3(0, -0.3, 0.64), dark)
			lt2.rotation.x = 0.45


## The rift raptor: runs on two legs, long tail for balance, small clawed arms, glowing rift marks.
func _build_raptor(main: Color) -> void:
	_biped = true
	var dark := main.darkened(0.35)
	var belly := main.lightened(0.35)
	_body_y = 0.95
	_body = _node(self, Vector3(0, _body_y, 0))
	_box(_body, Vector3(0.38, 0.42, 0.85), Vector3(0, 0, 0), main)
	_box(_body, Vector3(0.32, 0.16, 0.7), Vector3(0, -0.17, -0.02), belly)
	for i in 4:
		_box(_body, Vector3(0.4, 0.06, 0.08), Vector3(0, 0.12, -0.25 + i * 0.17), dark)
	_box(_body, Vector3(0.06, 0.04, 0.7), Vector3(0, 0.215, 0), RIFT_GLOW, true)
	# Neck and head.
	var neck := _node(_body, Vector3(0, 0.1, -0.38))
	neck.rotation.x = -0.6
	_box(neck, Vector3(0.2, 0.5, 0.22), Vector3(0, 0.22, 0), main)
	_head = _node(neck, Vector3(0, 0.47, 0))
	_head_rest = 0.6
	_head.rotation.x = 0.6
	_box(_head, Vector3(0.24, 0.22, 0.3), Vector3(0, 0, -0.06), main)
	_box(_head, Vector3(0.18, 0.1, 0.32), Vector3(0, 0.02, -0.34), main)
	_box(_head, Vector3(0.16, 0.06, 0.28), Vector3(0, -0.08, -0.3), belly)
	_box(_head, Vector3(0.17, 0.03, 0.26), Vector3(0, -0.035, -0.33), Color(0.95, 0.93, 0.85))
	for x in [-1, 1]:
		_box(_head, Vector3(0.03, 0.05, 0.06), Vector3(x * 0.115, 0.05, -0.12), RIFT_GLOW, true)
	# Small clawed arms.
	for x in [-1, 1]:
		var arm := _node(_body, Vector3(x * 0.17, -0.05, -0.35))
		arm.rotation.x = 0.9
		_box(arm, Vector3(0.06, 0.24, 0.06), Vector3(0, -0.12, 0), main)
		_box(arm, Vector3(0.07, 0.05, 0.1), Vector3(0, -0.25, -0.03), Color(0.9, 0.88, 0.8))
	# Tail in two parts.
	_tail = _node(_body, Vector3(0, 0.05, 0.4))
	_box(_tail, Vector3(0.22, 0.22, 0.55), Vector3(0, 0, 0.26), main)
	_box(_tail, Vector3(0.12, 0.12, 0.6), Vector3(0, 0.03, 0.8), dark)
	# Legs: thigh, shin, big clawed foot.
	for x in [-1, 1]:
		var hip := _node(_body, Vector3(x * 0.2, -0.12, 0.1))
		_box(hip, Vector3(0.16, 0.45, 0.2), Vector3(0, -0.2, 0), main)
		var knee := _node(hip, Vector3(0, -0.4, 0))
		_box(knee, Vector3(0.09, 0.42, 0.09), Vector3(0, -0.2, 0), dark)
		_box(knee, Vector3(0.14, 0.06, 0.26), Vector3(0, -0.41, -0.06), dark)
		_box(knee, Vector3(0.03, 0.08, 0.06), Vector3(0, -0.38, -0.19), Color(0.9, 0.88, 0.8))
		_legs.append({"hip": hip, "knee": knee, "pair": 0 if x < 0 else 1})


func _node(parent: Node3D, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	parent.add_child(n)
	return n


func _box(parent: Node3D, size: Vector3, pos: Vector3, c: Color, glow := false) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	m.mesh = b
	m.position = pos
	m.material_override = Humanoid._material(c, glow)
	parent.add_child(m)
	return m
