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
	# Hips and the body.
	_box(_body, Vector3(0.38, 0.2, 0.23), Vector3(0, 0.0, 0), legs if not st.has("skirt") else st["skirt"])
	_torso = _node(_body, Vector3(0, 0.08, 0))
	_box(_torso, Vector3(0.42, 0.3, 0.25), Vector3(0, 0.34, 0), top)
	_box(_torso, Vector3(0.36, 0.2, 0.22), Vector3(0, 0.12, 0), top.darkened(0.05))
	_box(_torso, Vector3(0.39, 0.06, 0.26), Vector3(0, 0.02, 0), st["belt"])
	if st.has("skirt"):
		_box(_body, Vector3(0.42, 0.22, 0.27), Vector3(0, -0.1, 0), st["skirt"])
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
	_box(_torso, Vector3(0.12, 0.08, 0.12), Vector3(0, 0.52, 0), skin)
	_head = _node(_torso, Vector3(0, 0.54, 0))
	_box(_head, Vector3(0.27, 0.28, 0.27), Vector3(0, 0.15, 0), skin)
	for x in [-0.065, 0.065]:
		_box(_head, Vector3(0.05, 0.05, 0.02), Vector3(x, 0.17, -0.137), Color(0.08, 0.06, 0.05))
		_box(_head, Vector3(0.07, 0.02, 0.02), Vector3(x, 0.215, -0.137), st["hair"].darkened(0.2))
	_box(_head, Vector3(0.05, 0.07, 0.05), Vector3(0, 0.12, -0.15), skin.darkened(0.08))
	_box(_head, Vector3(0.08, 0.02, 0.02), Vector3(0, 0.065, -0.137), skin.darkened(0.35))
	var hair: Color = st["hair"]
	match st.get("hair_style", "short"):
		"short":
			_box(_head, Vector3(0.29, 0.08, 0.29), Vector3(0, 0.3, 0.0), hair)
			_box(_head, Vector3(0.29, 0.16, 0.07), Vector3(0, 0.22, 0.115), hair)
		"long":
			_box(_head, Vector3(0.29, 0.08, 0.29), Vector3(0, 0.3, 0.0), hair)
			_box(_head, Vector3(0.3, 0.34, 0.08), Vector3(0, 0.12, 0.12), hair)
			for x in [-0.14, 0.14]:
				_box(_head, Vector3(0.03, 0.2, 0.2), Vector3(x, 0.2, 0.03), hair)
		"ponytail":
			_box(_head, Vector3(0.29, 0.08, 0.29), Vector3(0, 0.3, 0.0), hair)
			_box(_head, Vector3(0.29, 0.16, 0.07), Vector3(0, 0.22, 0.115), hair)
			_box(_head, Vector3(0.08, 0.08, 0.06), Vector3(0, 0.22, 0.17), hair.darkened(0.2))
			var tail := _box(_head, Vector3(0.08, 0.26, 0.08), Vector3(0, 0.08, 0.2), hair)
			tail.rotation.x = 0.25
		"mohawk":
			_box(_head, Vector3(0.08, 0.14, 0.3), Vector3(0, 0.33, 0.0), hair)
			_box(_head, Vector3(0.08, 0.2, 0.07), Vector3(0, 0.2, 0.14), hair)
		"buzz":
			_box(_head, Vector3(0.28, 0.03, 0.28), Vector3(0, 0.295, 0.0), hair)
			_box(_head, Vector3(0.28, 0.12, 0.03), Vector3(0, 0.22, 0.137), hair)
	if st.get("hat", "") == "cap":
		var cap: Color = st.get("hat_colour", Color(0.2, 0.2, 0.2))
		_box(_head, Vector3(0.31, 0.07, 0.31), Vector3(0, 0.32, 0.0), cap)
		_box(_head, Vector3(0.29, 0.03, 0.12), Vector3(0, 0.3, -0.19), cap.darkened(0.15))
	if st.get("beard", false):
		match st.get("beard_style", "beard"):
			"stubble":
				_box(_head, Vector3(0.25, 0.09, 0.02), Vector3(0, 0.05, -0.137), hair.lerp(skin, 0.55))
			"long":
				_box(_head, Vector3(0.25, 0.11, 0.05), Vector3(0, 0.04, -0.13), hair)
				_box(_head, Vector3(0.17, 0.16, 0.05), Vector3(0, -0.09, -0.12), hair)
			_:
				_box(_head, Vector3(0.25, 0.11, 0.05), Vector3(0, 0.04, -0.13), hair)
	# Arms hang from the shoulders, bend at the elbows. Left is -x, right is +x.
	for side in 2:
		var x := -0.28 if side == 0 else 0.28
		var sh := _node(_torso, Vector3(x, 0.44, 0))
		_box(sh, Vector3(0.14, 0.12, 0.14), Vector3(0, -0.02, 0), st.get("trim", top))
		_box(sh, Vector3(0.11, 0.26, 0.11), Vector3(0, -0.15, 0), sleeve if sleeve != null else skin)
		var el := _node(sh, Vector3(0, -0.28, 0))
		_box(el, Vector3(0.1, 0.24, 0.1), Vector3(0, -0.12, 0), sleeve if sleeve != null else skin)
		_box(el, Vector3(0.11, 0.11, 0.12), Vector3(0, -0.29, 0), hands)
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
		_box(hp, Vector3(0.15, 0.4, 0.16), Vector3(0, -0.2, 0), legs)
		var kn := _node(hp, Vector3(0, -0.4, 0))
		_box(kn, Vector3(0.13, 0.33, 0.14), Vector3(0, -0.17, 0), legs)
		if st.has("trim"):
			_box(kn, Vector3(0.15, 0.12, 0.04), Vector3(0, -0.03, -0.075), st["trim"])
		_box(kn, Vector3(0.15, 0.12, 0.17), Vector3(0, -0.35, 0.0), st["boots"])
		_box(kn, Vector3(0.14, 0.08, 0.12), Vector3(0, -0.41, -0.1), st["boots"])
		_hips.append(hp)
		_knees.append(kn)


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
