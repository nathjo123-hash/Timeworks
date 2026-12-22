class_name Humanoid
extends Node3D
## A low-poly person with jointed arms and legs, used for the player and the villagers.
## Faces -z, feet at y = 0, about 1.8 m tall. Call animate() every frame; the flags below
## and swing() change the pose.

const HIP_HEIGHT := 0.9
const SWING_TIME := 0.34
const SMOOTH := 22.0          # how quickly joints follow their target pose

const PLAYER_STYLE := {
	"skin": Color(0.86, 0.65, 0.5),
	"hair": Color(0.28, 0.17, 0.09),
	"hair_style": "short",
	"top": Color(0.2, 0.34, 0.52),
	"sleeve": Color(0.2, 0.34, 0.52),
	"legs": Color(0.15, 0.25, 0.4),
	"boots": Color(0.2, 0.15, 0.12),
	"hands": Color(0.17, 0.19, 0.23),
	"belt": Color(0.12, 0.12, 0.14),
	"glow": Color(0.3, 0.9, 1.0),
	"trim": Color(0.6, 0.63, 0.68),
	"pack": true,
}

## Set these to change the pose.
var blocking := false
var working := false
var sitting := false
var lying := false
var lie_height := 0.15
var roll := 0.0               # 0..1 through a dodge roll; 0 when not rolling

var _body: Node3D
var _torso: Node3D
var _head: Node3D
var _shoulders: Array[Node3D] = []    # left, right
var _elbows: Array[Node3D] = []
var _hips: Array[Node3D] = []
var _knees: Array[Node3D] = []
var _grip: Node3D               # in the right hand
var _held_id := ""
var _phase := 0.0
var _amp := 0.0
var _swing_t := -1.0
var _work_t := 0.0

static var _mats := {}


func _init(style: Dictionary = PLAYER_STYLE) -> void:
	name = "Model"
	_build(style)
	MeshKit.bake(self, 0.36, 0.06, false)


## What villagers wear in each age (index 0 = Stone Age).
const OUTFITS := ["furs", "tunic", "tunic", "medieval", "medieval", "workwear", "workwear", "modern", "modern"]


static func outfit_for(age: int) -> String:
	return OUTFITS[clampi(age, 1, OUTFITS.size()) - 1]


## A tribe member's look: face and hair picked from their name so they never change, clothes from the age.
static func villager_style(key: String, tunic: Color, age := 2) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(key)
	var skins := [Color(0.9, 0.72, 0.57), Color(0.8, 0.58, 0.42), Color(0.66, 0.46, 0.32), Color(0.5, 0.34, 0.23), Color(0.38, 0.25, 0.17)]
	var hairs := [Color(0.1, 0.07, 0.05), Color(0.28, 0.17, 0.08), Color(0.5, 0.32, 0.14), Color(0.72, 0.56, 0.32), Color(0.55, 0.55, 0.55)]
	var skin: Color = skins[rng.randi_range(0, skins.size() - 1)]
	var styles := ["short", "short", "long", "long", "bald"]
	var st := {
		"skin": skin,
		"hair": hairs[rng.randi_range(0, hairs.size() - 1)],
		"hair_style": styles[rng.randi_range(0, styles.size() - 1)],
		"beard": rng.randf() < 0.35,
		"hands": skin,
	}
	var pick := rng.randf()   # drawn last, so faces stay the same as before outfits existed
	match outfit_for(age):
		"furs":
			var hide: Color = [Color(0.55, 0.4, 0.25), Color(0.45, 0.32, 0.2), Color(0.62, 0.5, 0.34)][int(pick * 3.0) % 3]
			st.merge({"top": hide, "skirt": hide.darkened(0.2), "legs": skin, "boots": skin.darkened(0.15), "belt": Color(0.5, 0.42, 0.25)})
		"tunic":
			st.merge({"top": tunic, "skirt": tunic.darkened(0.15), "legs": skin, "boots": Color(0.45, 0.33, 0.2), "belt": Color(0.36, 0.25, 0.14)})
		"medieval":
			var hose: Color = [Color(0.3, 0.22, 0.15), Color(0.2, 0.25, 0.18), Color(0.35, 0.18, 0.15)][int(pick * 3.0) % 3]
			st.merge({"top": tunic, "sleeve": tunic.darkened(0.12), "legs": hose, "boots": Color(0.3, 0.2, 0.12), "belt": Color(0.3, 0.2, 0.1)})
		"workwear":
			st.merge({"top": tunic.darkened(0.45), "sleeve": Color(0.88, 0.86, 0.8), "legs": Color(0.25, 0.24, 0.23), "boots": Color(0.1, 0.09, 0.08),
				"belt": Color(0.15, 0.12, 0.1), "hat": "cap", "hat_colour": Color(0.22, 0.2, 0.18)})
		_:
			st.merge({"top": tunic.lightened(0.15), "legs": Color(0.22, 0.32, 0.55), "boots": Color(0.92, 0.92, 0.9), "belt": Color(0.18, 0.26, 0.45)})
	return st


## Moves the limbs. speed is how fast the body is going across the ground, in m/s.
func animate(delta: float, speed: float, airborne := false, swimming := false) -> void:
	var k := 1.0 - exp(-SMOOTH * delta)
	_amp = lerpf(_amp, clampf(speed / 6.0, 0.0, 1.2), clampf(delta * 10.0, 0.0, 1.0))
	_phase = fmod(_phase + delta * speed * 2.6, TAU)
	var a := 0.75 * _amp
	var s := sin(_phase)
	var c := cos(_phase)
	var t := Time.get_ticks_msec() * 0.001
	# Walking: legs swing opposite each other, knees lift the foot coming forward, arms swing against the legs.
	var leg := [s * a, -s * a]
	var knee := [-1.2 * a * maxf(0.0, c), -1.2 * a * maxf(0.0, -c)]
	var arm := [-s * a * 0.9, s * a * 0.9]
	var arm_z := [-0.06, 0.06]
	var elbow := [0.2 + 0.4 * a, 0.2 + 0.4 * a]
	var body_y := HIP_HEIGHT + (absf(s) - 0.5) * 0.06 * _amp + sin(t * 2.0) * 0.006
	var pitch := -0.12 * _amp
	var twist := 0.0
	if swimming:
		pitch = -1.3
		leg = [sin(t * 9.0) * 0.35, -sin(t * 9.0) * 0.35]
		knee = [-0.2, -0.2]
		arm = [PI - 0.6 + sin(t * 3.0) * 0.9, PI - 0.6 - sin(t * 3.0) * 0.9]
		arm_z = [-0.3, 0.3]
		elbow = [0.3, 0.3]
	elif airborne:
		leg = [0.6, -0.25]
		knee = [-0.9, -0.4]
		arm = [-0.3, -0.3]
		arm_z = [-0.45, 0.45]
	if sitting:
		body_y = 0.22
		pitch = 0.0
		leg = [1.45, 1.45]
		knee = [-0.95, -0.95]
		arm = [0.35, 0.35]
		elbow = [0.7, 0.7]
	if lying:
		body_y = lie_height
		pitch = PI / 2.0
		leg = [0.0, 0.0]
		knee = [0.0, 0.0]
		arm = [0.0, 0.0]
		arm_z = [-0.15, 0.15]
		elbow = [0.1, 0.1]
	if working:
		# A two-handed chop, over and over.
		_work_t += delta
		var w := sin(_work_t * 7.0)
		arm = [1.4 + w * 1.0, 1.6 + w * 1.1]
		elbow = [0.7 - w * 0.3, 0.6 - w * 0.3]
		arm_z = [0.25, -0.25]
		pitch += w * 0.12
	else:
		_work_t = 0.0
	if blocking:
		arm = [1.35, 1.35]
		elbow = [1.3, 1.3]
		arm_z = [0.35, -0.35]
		pitch = 0.05
	if _swing_t >= 0.0:
		# Attack: raise the right arm over the head, then strike down in front.
		_swing_t += delta
		var u := _swing_t / SWING_TIME
		if u < 0.35:
			var e := u / 0.35
			arm[1] = lerpf(0.4, 2.9, e)
			elbow[1] = lerpf(0.3, 1.1, e)
			twist = lerpf(0.0, -0.35, e)
		else:
			var e := clampf((u - 0.35) / 0.65, 0.0, 1.0)
			arm[1] = lerpf(2.9, 0.5, e)
			elbow[1] = lerpf(1.1, 0.15, e)
			twist = lerpf(-0.35, 0.3, e)
			pitch -= 0.15 * sin(e * PI)
		arm_z[1] = 0.1
		k = maxf(k, 0.6)
		if _swing_t >= SWING_TIME:
			_swing_t = -1.0
	if roll > 0.0:
		# Tucked forward roll around the middle of the body.
		body_y = 0.55
		leg = [1.6, 1.6]
		knee = [-2.2, -2.2]
		arm = [1.0, 1.0]
		elbow = [1.5, 1.5]
		_body.rotation.x = -TAU * roll
		k = maxf(k, 0.7)
	else:
		_body.rotation.x = lerp_angle(_body.rotation.x, pitch, k)
	_body.position.y = lerpf(_body.position.y, body_y, k)
	_torso.rotation.y = lerp_angle(_torso.rotation.y, twist, k)
	_head.rotation.x = lerp_angle(_head.rotation.x, -_body.rotation.x * 0.3 if not lying and roll == 0.0 else 0.0, k)
	for i in 2:
		_pose(_hips[i], leg[i], 0.0, k)
		_pose(_knees[i], knee[i], 0.0, k)
		_pose(_shoulders[i], arm[i], arm_z[i], k)
		_pose(_elbows[i], elbow[i], 0.0, k)


## Starts an attack swing with the right arm.
func swing() -> void:
	_swing_t = 0.0


func is_swinging() -> bool:
	return _swing_t >= 0.0


## Shows a tool or weapon in the right hand ("" for an empty hand).
func set_held(id: String) -> void:
	if id == _held_id:
		return
	_held_id = id
	for c in _grip.get_children():
		c.queue_free()
	if HeldItems.has_model(id):
		_grip.add_child(HeldItems.build(id))


func held() -> String:
	return _held_id


## Joint nodes, for tests: "hip", "knee", "shoulder", "elbow"; side 0 = left, 1 = right.
func joint(kind: String, side: int) -> Node3D:
	match kind:
		"hip":
			return _hips[side]
		"knee":
			return _knees[side]
		"shoulder":
			return _shoulders[side]
		"elbow":
			return _elbows[side]
	return _body


func _pose(j: Node3D, x: float, z: float, k: float) -> void:
	j.rotation.x = lerp_angle(j.rotation.x, x, k)
	j.rotation.z = lerp_angle(j.rotation.z, z, k)


func _build(st: Dictionary) -> void:
	var skin: Color = st["skin"]
	var top: Color = st["top"]
	var legs: Color = st.get("legs", top)
	var hands: Color = st.get("hands", skin)
	var sleeve = st.get("sleeve", null)
	_body = _node(self, Vector3(0, HIP_HEIGHT, 0))
	# One smooth body from the hips to the neck, then belt and skirt over it.
	var hip_c: Color = legs if not st.has("skirt") else st["skirt"]
	_loft(_body, [[-0.1, 0.13, 0.09], [-0.05, 0.17, 0.115], [0.04, 0.175, 0.115], [0.1, 0.16, 0.105]], hip_c)
	_torso = _node(_body, Vector3(0, 0.08, 0))
	_loft(_torso, [[-0.02, 0.165, 0.108], [0.08, 0.155, 0.105], [0.2, 0.175, 0.118], [0.33, 0.21, 0.132, -0.004],
		[0.42, 0.222, 0.126], [0.48, 0.18, 0.105, 0.004], [0.51, 0.09, 0.08, 0.006]], top, 2.6, 12)
	_loft(_torso, [[-0.03, 0.176, 0.12], [-0.02, 0.182, 0.126], [0.035, 0.18, 0.124], [0.045, 0.172, 0.118]], st["belt"], 2.5)
	if st.has("skirt"):
		_loft(_body, [[-0.24, 0.215, 0.165], [-0.22, 0.215, 0.168], [-0.08, 0.195, 0.145], [0.08, 0.172, 0.118]], st["skirt"], 2.4)
	if st.has("glow"):
		_box(_torso, Vector3(0.07, 0.05, 0.03), Vector3(0, 0.02, -0.135), st["glow"], true)
		_box(_torso, Vector3(0.07, 0.07, 0.02), Vector3(0.11, 0.38, -0.13), st["glow"], true)
	if st.get("pack", false):
		_box(_torso, Vector3(0.32, 0.38, 0.15), Vector3(0, 0.27, 0.2), Color(0.55, 0.58, 0.62))
		_box(_torso, Vector3(0.24, 0.06, 0.17), Vector3(0, 0.44, 0.2), Color(0.3, 0.32, 0.36))
		_box(_torso, Vector3(0.04, 0.26, 0.02), Vector3(0, 0.25, 0.28), st.get("glow", Color.CYAN), true)
	if st.has("trim"):
		_box(_torso, Vector3(0.24, 0.05, 0.22), Vector3(0, 0.49, 0), st["trim"])
	# Neck and head, facing -z.
	_loft(_torso, [[0.45, 0.075, 0.07, 0.006], [0.52, 0.056, 0.058, 0.004], [0.6, 0.056, 0.06, 0.004]], skin)
	_head = _node(_torso, Vector3(0, 0.54, 0))
	_loft(_head, [[0.0, 0.05, 0.055, -0.045], [0.025, 0.088, 0.094, -0.03], [0.085, 0.12, 0.125, -0.012], [0.16, 0.131, 0.138],
		[0.23, 0.128, 0.136, 0.004], [0.285, 0.095, 0.104, 0.008], [0.312, 0.045, 0.05, 0.008]], skin, 2.5, 12)
	for x in [-1, 1]:
		_box(_head, Vector3(0.036, 0.046, 0.02), Vector3(x * 0.052, 0.165, -0.131), Color(0.07, 0.05, 0.05))
		_box(_head, Vector3(0.011, 0.013, 0.006), Vector3(x * 0.052 + 0.008, 0.177, -0.142), Color(1, 1, 1))
		_box(_head, Vector3(0.06, 0.016, 0.02), Vector3(x * 0.054, 0.208, -0.13), st["hair"].darkened(0.2)).rotation.z = -x * 0.12
		_loft(_head, [[0.11, 0.012, 0.02], [0.13, 0.02, 0.03], [0.17, 0.022, 0.034], [0.2, 0.012, 0.022]], skin.darkened(0.06),
			2.0, 6).position.x = x * 0.134   # ears
	_loft(_head, [[0.095, 0.02, 0.022, -0.142], [0.11, 0.024, 0.03, -0.148], [0.15, 0.014, 0.02, -0.135], [0.18, 0.008, 0.012, -0.128]],
		skin.darkened(0.05), 2.0, 6)
	_box(_head, Vector3(0.062, 0.013, 0.02), Vector3(0, 0.062, -0.124), skin.darkened(0.4))
	var hair: Color = st["hair"]
	# A cap of hair that sits back from the face.
	var cap_hair := [[0.1, 0.11, 0.06, 0.082], [0.17, 0.139, 0.105, 0.045], [0.235, 0.144, 0.148, 0.004], [0.29, 0.118, 0.128, 0.0],
		[0.332, 0.055, 0.065, 0.0]]
	match st.get("hair_style", "short"):
		"short":
			_loft(_head, cap_hair, hair, 2.5, 12)
			_loft(_head, [[0.215, 0.09, 0.03, -0.118], [0.25, 0.115, 0.04, -0.112], [0.285, 0.1, 0.05, -0.08]], hair.lightened(0.05), 2.4, 8)
		"long":
			_loft(_head, [[-0.13, 0.07, 0.025, 0.11], [-0.08, 0.12, 0.045, 0.1], [0.04, 0.145, 0.07, 0.085], [0.14, 0.15, 0.105, 0.05]] + cap_hair.slice(2),
				hair, 2.5, 12)
			_loft(_head, [[0.215, 0.1, 0.03, -0.116], [0.25, 0.12, 0.04, -0.11], [0.285, 0.1, 0.05, -0.08]], hair.lightened(0.05), 2.4, 8)
		"ponytail":
			_loft(_head, cap_hair, hair, 2.5, 12)
			_box(_head, Vector3(0.07, 0.05, 0.05), Vector3(0, 0.23, 0.155), hair.darkened(0.3))
			_loft(_head, [[-0.09, 0.012, 0.012, 0.235], [-0.02, 0.04, 0.036, 0.23], [0.1, 0.05, 0.045, 0.215], [0.2, 0.035, 0.035, 0.19], [0.24, 0.02, 0.02, 0.16]], hair, 2.0, 8)
		"mohawk":
			_loft(_head, [[-0.16, 0.022, 0.05, 0.31], [-0.08, 0.032, 0.09, 0.31], [0.04, 0.034, 0.1, 0.3], [0.12, 0.03, 0.09, 0.26], [0.17, 0.02, 0.05, 0.16]],
				hair, 2.4, 8, true)
		"buzz":
			_loft(_head, [[0.11, 0.108, 0.05, 0.086], [0.17, 0.134, 0.1, 0.044], [0.235, 0.134, 0.141, 0.004], [0.29, 0.1, 0.112, 0.006], [0.319, 0.045, 0.052, 0.006]],
				hair.lerp(skin, 0.25), 2.5, 12)
	if st.get("hat", "") == "cap":
		var cap: Color = st.get("hat_colour", Color(0.2, 0.2, 0.2))
		_loft(_head, [[0.235, 0.15, 0.158, 0.002], [0.265, 0.155, 0.164], [0.31, 0.142, 0.15], [0.35, 0.07, 0.08]], cap, 2.5, 12)
		_box(_head, Vector3(0.23, 0.02, 0.12), Vector3(0, 0.245, -0.18), cap.darkened(0.2))
	if st.get("beard", false):
		match st.get("beard_style", "beard"):
			"stubble":
				_loft(_head, [[-0.002, 0.052, 0.05, -0.052], [0.022, 0.091, 0.07, -0.056], [0.075, 0.12, 0.075, -0.054]], hair.lerp(skin, 0.55), 2.5)
			"long":
				_loft(_head, [[-0.17, 0.02, 0.018, -0.12], [-0.1, 0.06, 0.04, -0.105], [0.0, 0.098, 0.065, -0.08], [0.05, 0.118, 0.08, -0.066], [0.088, 0.12, 0.07, -0.06]], hair, 2.4)
			_:
				_loft(_head, [[-0.045, 0.045, 0.035, -0.1], [-0.01, 0.085, 0.06, -0.083], [0.045, 0.117, 0.082, -0.064], [0.088, 0.12, 0.07, -0.06]], hair, 2.4)
	# Arms hang from the shoulders, bend at the elbows. Left is -x, right is +x.
	for side in 2:
		var x := -0.28 if side == 0 else 0.28
		var sh := _node(_torso, Vector3(x, 0.44, 0))
		var arm_c: Color = sleeve if sleeve != null else skin
		_loft(sh, [[-0.32, 0.045, 0.045], [-0.27, 0.052, 0.052], [-0.15, 0.058, 0.06], [-0.05, 0.062, 0.066], [0.02, 0.05, 0.056], [0.045, 0.022, 0.03]], arm_c, 2.1, 8)
		_loft(sh, [[-0.13, 0.071, 0.073], [-0.12, 0.074, 0.077], [-0.04, 0.076, 0.082], [0.025, 0.062, 0.07], [0.055, 0.028, 0.035]], st.get("trim", top), 2.2, 10)
		var el := _node(sh, Vector3(0, -0.28, 0))
		_loft(el, [[-0.25, 0.038, 0.04], [-0.2, 0.04, 0.042], [-0.09, 0.05, 0.053], [0.0, 0.05, 0.052], [0.04, 0.034, 0.036]], arm_c, 2.1, 8)
		_loft(el, [[-0.365, 0.022, 0.03, -0.012], [-0.34, 0.036, 0.046, -0.01], [-0.28, 0.042, 0.05, -0.004], [-0.23, 0.036, 0.038], [-0.215, 0.03, 0.03]], hands, 2.4, 8)
		_loft(el, [[-0.32, 0.012, 0.016, -0.055], [-0.29, 0.017, 0.022, -0.052], [-0.25, 0.012, 0.016, -0.035]], hands, 2.0, 6)
		if st.has("glow"):
			_box(el, Vector3(0.115, 0.03, 0.115), Vector3(0, -0.215, 0), st["glow"], true)
		_shoulders.append(sh)
		_elbows.append(el)
		if side == 1:
			_grip = _node(el, Vector3(0, -0.3, -0.02))
			_grip.rotation.x = -0.6
	# Legs hang from the hips, bend at the knees.
	for side in 2:
		var x := -0.1 if side == 0 else 0.1
		var hp := _node(_body, Vector3(x, -0.05, 0))
		_loft(hp, [[-0.45, 0.05, 0.052], [-0.4, 0.062, 0.064], [-0.25, 0.076, 0.082], [-0.1, 0.086, 0.096], [0.0, 0.084, 0.098], [0.05, 0.06, 0.07]], legs, 2.2)
		var kn := _node(hp, Vector3(0, -0.4, 0))
		_loft(kn, [[-0.36, 0.044, 0.048], [-0.28, 0.048, 0.054, 0.004], [-0.13, 0.062, 0.07, 0.01], [-0.02, 0.061, 0.063], [0.04, 0.042, 0.045]], legs, 2.1)
		if st.has("trim"):
			_box(kn, Vector3(0.1, 0.12, 0.04), Vector3(0, -0.02, -0.062), st["trim"])
		_loft(kn, [[-0.42, 0.062, 0.075, 0.01], [-0.34, 0.063, 0.07, 0.006], [-0.24, 0.067, 0.074, 0.008], [-0.225, 0.06, 0.066, 0.008]], st["boots"], 2.4)
		_loft(kn, [[-0.17, 0.034, 0.02, -0.425], [-0.14, 0.056, 0.032, -0.418], [-0.06, 0.064, 0.046, -0.404], [0.04, 0.064, 0.055, -0.395], [0.085, 0.05, 0.045, -0.405]],
			st["boots"].darkened(0.08), 2.8, 10, true)
		_hips.append(hp)
		_knees.append(kn)


func _node(parent: Node3D, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	parent.add_child(n)
	return n


func _loft(parent: Node3D, rings: Array, c: Color, square := 2.3, sides := 10, lengthways := false) -> MeshInstance3D:
	return MeshKit.add_loft(parent, rings, c, Vector3.ZERO, lengthways, square, sides)


func _box(parent: Node3D, size: Vector3, pos: Vector3, c: Color, glow := false) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	m.mesh = b
	m.position = pos
	m.material_override = _material(c, glow)
	parent.add_child(m)
	return m


static func _material(c: Color, glow: bool) -> StandardMaterial3D:
	var key := "%s:%s" % [c.to_html(), glow]
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = 0.85
		if glow:
			m.emission_enabled = true
			m.emission = c
			m.emission_energy_multiplier = 2.0
		_mats[key] = m
	return _mats[key]
