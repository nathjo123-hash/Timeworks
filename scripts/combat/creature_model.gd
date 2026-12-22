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
	MeshKit.bake(self, 0.4, 0.14, false)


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
	var hump := 0.24 if type == "cave_bear" else (0.14 if type == "boar" else (0.08 if hostile else 0.0))
	var chest := 1.12 if hostile else 1.0
	# The barrel of the body, rump to chest, with a paler belly.
	_loft(_body, [[length * 0.55, w * 0.16, h * 0.18, h * 0.12], [length * 0.5, w * 0.36, h * 0.36, h * 0.06], [length * 0.36, w * 0.49, h * 0.5, 0.0],
		[length * 0.1, w * 0.45, h * 0.46, h * 0.02], [-length * 0.12, w * 0.47 * chest, h * 0.5, h * hump * 0.5], [-length * 0.34, w * 0.5 * chest, h * 0.55 * chest, h * hump],
		[-length * 0.5, w * 0.38 * chest, h * 0.42, h * (0.06 + hump * 0.5)], [-length * 0.56, w * 0.18, h * 0.2, h * 0.1]], main, 12, belly)
	match type:
		"dire_wolf":   # a thick ruff
			_loft(_body, [[-length * 0.2, w * 0.5, h * 0.52, h * 0.08], [-length * 0.38, w * 0.62, h * 0.66, h * 0.06], [-length * 0.54, w * 0.46, h * 0.52, h * 0.08], [-length * 0.6, w * 0.2, h * 0.24, h * 0.1]], main.darkened(0.12), 10, belly)
		"boar":        # bristles down the back
			_loft(_body, [[length * 0.35, w * 0.03, h * 0.05, h * 0.5], [length * 0.05, w * 0.08, h * 0.12, h * 0.54], [-length * 0.35, w * 0.11, h * 0.16, h * 0.62], [-length * 0.55, w * 0.04, h * 0.06, h * 0.45]], dark, 8)
	if type == "sabre_tooth":
		for i in 5:
			var z := length * (0.36 - i * 0.14)
			_loft(_body, [[z + 0.028, w * 0.44, h * 0.46, h * 0.03], [z, w * 0.505 * (chest if i > 2 else 1.0), h * 0.525, h * 0.05], [z - 0.028, w * 0.44, h * 0.46, h * 0.03]], dark, 12, belly)
	# Legs: front pair at -z. Diagonal legs move together.
	var span := (leg + 0.015)
	var upper := span * 0.48
	var lower := span - upper
	var corners := [[-1, -1, 0], [1, -1, 1], [-1, 1, 1], [1, 1, 0]]
	for cn in corners:
		var back: bool = cn[1] > 0
		var hip := _node(_body, Vector3(cn[0] * (w * 0.5 - thick * 0.62), -h * 0.5 + 0.05, cn[1] * (length * 0.5 - thick * 1.3)))
		var big := thick * (1.25 if back else 1.05)
		_limb(hip, [[-upper - 0.03, thick * 0.4, thick * 0.44], [-upper, thick * 0.46, thick * 0.52], [-upper * 0.5, big * 0.62, big * 0.78, 0.01 if back else 0.0],
			[0.02, big * 0.72, big * 1.0, 0.02 if back else 0.0], [h * 0.22, big * 0.6, big * 0.9], [h * 0.36, big * 0.25, big * 0.4]], main)
		var knee := _node(hip, Vector3(0, -upper, 0))
		_limb(knee, [[-lower + 0.02, thick * 0.34, thick * 0.38], [-lower * 0.5, thick * 0.35, thick * 0.4], [-0.02, thick * 0.45, thick * 0.5], [0.04, thick * 0.3, thick * 0.34]], main.darkened(0.12))
		_limb(knee, [[-lower, thick * 0.5, thick * 0.62, -0.02], [-lower + 0.045, thick * 0.5, thick * 0.6, -0.018], [-lower + 0.085, thick * 0.36, thick * 0.4]], dark)
		_legs.append({"hip": hip, "knee": knee, "pair": cn[2]})
	# Neck and head.
	var tilt: float = sh["tilt"]
	var neck := _node(_body, Vector3(0, h * 0.2, -length * 0.5 + 0.06))
	neck.rotation.x = -tilt
	var neck_len: float = sh["neck"]
	_limb(neck, [[-0.16, w * 0.36, w * 0.44], [neck_len * 0.3, w * 0.3, w * 0.35], [neck_len * 0.8, w * 0.24, w * 0.27], [neck_len + 0.06, w * 0.18, w * 0.2]], main, 10)
	_head = _node(neck, Vector3(0, neck_len, 0))
	_head_rest = tilt
	_head.rotation.x = tilt
	var hd: Vector3 = sh["head"]
	var sn: Vector3 = sh["snout"]
	var front := -hd.z * 0.75
	var tip := front - sn.z
	# Skull and muzzle in one piece.
	_loft(_head, [[hd.z * 0.36, hd.x * 0.2, hd.y * 0.22, 0.0], [hd.z * 0.24, hd.x * 0.42, hd.y * 0.42, 0.0], [-hd.z * 0.15, hd.x * 0.52, hd.y * 0.52, 0.0],
		[-hd.z * 0.5, hd.x * 0.46, hd.y * 0.45, -hd.y * 0.03], [front - 0.01, sn.x * 0.6, sn.y * 0.68, -hd.y * 0.13], [lerpf(front, tip, 0.6), sn.x * 0.5, sn.y * 0.52, -hd.y * 0.18],
		[tip - 0.005, sn.x * 0.42, sn.y * 0.4, -hd.y * 0.18], [tip - 0.022, sn.x * 0.22, sn.y * 0.2, -hd.y * 0.17]], main, 12, belly)
	_box(_head, Vector3(sn.x * 0.62, sn.y * 0.42, 0.045), Vector3(0, -hd.y * 0.18 + sn.y * 0.2, tip), dark if type != "boar" else Color(0.75, 0.5, 0.48))
	var eye_c: Color = HOSTILE_EYES if hostile else Color(0.05, 0.04, 0.03)
	for x in [-1, 1]:
		_box(_head, Vector3(0.05, 0.05, 0.05), Vector3(x * hd.x * 0.36, hd.y * 0.17, -hd.z * 0.57), eye_c, hostile)
		match sh["ears"]:
			"point":
				_limb(_head, [[hd.y * 0.3, 0.05, 0.03], [hd.y * 0.5, 0.045, 0.022], [hd.y * 0.5 + 0.12, 0.008, 0.008]], main.darkened(0.2), 6).position = Vector3(x * hd.x * 0.33, 0, -hd.z * 0.06)
			"round":
				_limb(_head, [[hd.y * 0.32, 0.04, 0.02], [hd.y * 0.48, 0.052, 0.026], [hd.y * 0.62, 0.042, 0.022], [hd.y * 0.68, 0.015, 0.012]], main.darkened(0.2), 8).position = Vector3(x * hd.x * 0.38, 0, -hd.z * 0.02)
			"long":
				var ear := _limb(_head, [[-0.08, 0.015, 0.012], [-0.03, 0.036, 0.018], [0.03, 0.038, 0.018], [0.1, 0.008, 0.008]], main, 6)
				ear.position = Vector3(x * hd.x * 0.62, hd.y * 0.42, 0.0)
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
			_loft(_tail, [[-0.04, 0.03, 0.03, 0.0], [0.03, 0.05, 0.055, -0.01], [0.1, 0.035, 0.05, -0.05], [0.13, 0.01, 0.015, -0.08]], belly, 8)
		"thin":
			_loft(_tail, [[-0.04, 0.02, 0.02, 0.0], [0.08, 0.015, 0.015, -0.03], [0.2, 0.011, 0.011, -0.14], [0.24, 0.02, 0.025, -0.2]], main, 6)
		"bushy":
			_loft(_tail, [[-0.05, 0.03, 0.03, 0.02], [0.08, 0.055, 0.06, -0.03], [0.26, 0.08, 0.085, -0.14], [0.42, 0.06, 0.065, -0.25]], main, 8)
			_loft(_tail, [[0.38, 0.062, 0.066, -0.23], [0.45, 0.05, 0.052, -0.275], [0.54, 0.01, 0.01, -0.33]], belly, 8)
		"long":
			_loft(_tail, [[-0.05, 0.04, 0.04, 0.02], [0.12, 0.034, 0.034, -0.07], [0.35, 0.028, 0.028, -0.2], [0.55, 0.027, 0.027, -0.24], [0.66, 0.03, 0.03, -0.2]], main, 8)
			_loft(_tail, [[0.62, 0.034, 0.034, -0.21], [0.7, 0.036, 0.038, -0.17], [0.77, 0.012, 0.012, -0.12]], dark, 8)


## The rift raptor: runs on two legs, long tail for balance, small clawed arms, glowing rift marks.
func _build_raptor(main: Color) -> void:
	_biped = true
	var dark := main.darkened(0.35)
	var belly := main.lightened(0.35)
	_body_y = 0.95
	_body = _node(self, Vector3(0, _body_y, 0))
	_loft(_body, [[0.46, 0.09, 0.09, 0.05], [0.36, 0.15, 0.16, 0.03], [0.12, 0.19, 0.215, 0.0], [-0.14, 0.185, 0.21, -0.01], [-0.34, 0.15, 0.18, 0.04], [-0.46, 0.08, 0.1, 0.1]], main, 12, belly)
	for i in 5:
		var z := 0.3 - i * 0.15
		_loft(_body, [[z + 0.03, 0.15, 0.17, 0.03], [z, 0.188 - absf(i - 2) * 0.016, 0.215 - absf(i - 2) * 0.012, 0.012], [z - 0.03, 0.15, 0.17, 0.03]], dark, 12, belly)
	for i in 6:   # glowing plates down the spine
		_box(_body, Vector3(0.035, 0.09 - absf(i - 2.5) * 0.015, 0.09), Vector3(0, 0.23 - absf(i - 2) * 0.012, 0.3 - i * 0.13), RIFT_GLOW, true).rotation.x = 0.5
	# Neck and head.
	var neck := _node(_body, Vector3(0, 0.1, -0.38))
	neck.rotation.x = -0.6
	_limb(neck, [[-0.1, 0.13, 0.14], [0.1, 0.105, 0.115], [0.35, 0.085, 0.095], [0.5, 0.07, 0.08]], main, 10)
	_head = _node(neck, Vector3(0, 0.47, 0))
	_head_rest = 0.6
	_head.rotation.x = 0.6
	_loft(_head, [[0.12, 0.05, 0.05, 0.0], [0.05, 0.11, 0.1, 0.01], [-0.1, 0.125, 0.115, 0.015], [-0.24, 0.09, 0.075, 0.025], [-0.42, 0.07, 0.05, 0.02], [-0.51, 0.035, 0.03, 0.015]], main, 12)
	_loft(_head, [[0.0, 0.06, 0.03, -0.09], [-0.16, 0.085, 0.035, -0.095], [-0.38, 0.06, 0.026, -0.085], [-0.46, 0.025, 0.015, -0.08]], belly, 8)
	for x in [-1, 1]:
		for t in 4:
			_box(_head, Vector3(0.016, 0.045, 0.02), Vector3(x * (0.068 - t * 0.008), -0.045, -0.24 - t * 0.06), Color(0.95, 0.93, 0.85))
		_box(_head, Vector3(0.03, 0.045, 0.06), Vector3(x * 0.108, 0.055, -0.15), RIFT_GLOW, true)
	# Small clawed arms.
	for x in [-1, 1]:
		var arm := _node(_body, Vector3(x * 0.15, -0.05, -0.35))
		arm.rotation.x = 0.9
		_limb(arm, [[-0.24, 0.022, 0.024], [-0.12, 0.03, 0.034], [0.0, 0.045, 0.05], [0.05, 0.03, 0.03]], main, 8)
		_box(arm, Vector3(0.06, 0.045, 0.1), Vector3(0, -0.25, -0.03), Color(0.9, 0.88, 0.8))
	# A long tail for balance.
	_tail = _node(_body, Vector3(0, 0.05, 0.4))
	_loft(_tail, [[-0.08, 0.12, 0.13, 0.0], [0.15, 0.1, 0.105, 0.01], [0.5, 0.06, 0.065, 0.02], [0.85, 0.035, 0.035, 0.05], [1.12, 0.008, 0.008, 0.1]], main, 10, belly)
	for i in 4:
		var z := 0.12 + i * 0.2
		var r := 0.112 - i * 0.02
		_loft(_tail, [[z - 0.03, r * 0.8, r * 0.8, 0.02], [z, r, r, 0.02], [z + 0.03, r * 0.8, r * 0.8, 0.02]], dark, 10)
	# Legs: thigh, shin, big clawed foot.
	for x in [-1, 1]:
		var hip := _node(_body, Vector3(x * 0.17, -0.12, 0.1))
		_limb(hip, [[-0.43, 0.045, 0.05], [-0.36, 0.055, 0.065], [-0.18, 0.085, 0.12], [0.0, 0.095, 0.15], [0.12, 0.06, 0.1]], main, 10)
		var knee := _node(hip, Vector3(0, -0.4, 0))
		_limb(knee, [[-0.4, 0.036, 0.04], [-0.2, 0.04, 0.046], [0.0, 0.05, 0.055], [0.05, 0.03, 0.035]], dark, 8)
		_loft(knee, [[0.07, 0.04, 0.03, -0.405], [0.0, 0.06, 0.036, -0.4], [-0.12, 0.068, 0.028, -0.408], [-0.18, 0.045, 0.018, -0.418]], dark, 8)
		for t in [-1, 0, 1]:
			_box(knee, Vector3(0.024, 0.035, 0.08), Vector3(t * 0.042, -0.415, -0.19), Color(0.9, 0.88, 0.8))
		_legs.append({"hip": hip, "knee": knee, "pair": 0 if x < 0 else 1})


## A part that runs nose to tail; rings are [z, half width, half height, lift].
func _loft(parent: Node3D, rings: Array, c: Color, sides := 10, under = null) -> MeshInstance3D:
	return MeshKit.add_loft(parent, rings, c, Vector3.ZERO, true, 2.2, sides, under)


## A part that runs up and down; rings are [y, half width, half depth, shift].
func _limb(parent: Node3D, rings: Array, c: Color, sides := 8) -> MeshInstance3D:
	return MeshKit.add_loft(parent, rings, c, Vector3.ZERO, false, 2.1, sides)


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
