class_name Humanoid
extends Node3D
## A low-poly person with jointed arms and legs, used for the player and the villagers.
## Faces -z, feet at y = 0, about 1.8 m tall. Call animate() every frame; the flags below
## and swing() change the pose.

## An axe or pick has just landed, at this spot in the world.
signal struck(at: Vector3)

const HIP_HEIGHT := 0.9
const SWING_TIME := 0.46
const AIM_TIME := 0.5
const FLINCH_TIME := 0.32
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
var raising := false
var working := false
var mark := {}                # the spot to chop or mine, out in the world (see Toil.contact)
var work_kind := "hammer"     # chop, mine, dig, hoe, forage, fish, stir or hammer
var riding := ""              # "saddle" or "seat"
var sitting := false
var lying := false
var lie_height := 0.15
var rise := 0.0               # going up or down while off the ground, in metres a second
var jog := Vector2.ZERO       # what the horse under you is doing: up and down, and rocking
var turned := 0.0             # how far whatever carries this body has turned (see HumanoidFoe)
var dead := 0.0               # 0..1 through falling down
var roll := 0.0               # 0..1 through a dodge roll; 0 when not rolling
var heading := 0.0            # the way it is moving, as an angle from the way it faces
var mood := ""                # "cold", "hot", "hurt" or "night": changes what it does while standing

var _body: Node3D
var _torso: Node3D
var _head: Node3D
var _shoulders: Array[Node3D] = []    # left, right
var _elbows: Array[Node3D] = []
var _hips: Array[Node3D] = []
var _knees: Array[Node3D] = []
var _grip: Node3D               # in the right hand
var _held_id := ""
var _spot := [Vector3(0.3, 0.92, -0.94), Vector3(0.866, 0, 0.5)]    # what is being struck, seen from the body
var _took_up := 0.0          # easing into the first blow
var _simple := false            # fewer sides and no fine detail, for people further off
var _phase := 0.0
var _pace := 0.0             # smoothed speed
var _rush := 0.0             # leaning into speeding up, back when stopping
var _yaw := 0.0
var _lean := 0.0             # into a turn
var _air := 0.0              # how long off the ground
var _land := 0.0             # knees still giving after a landing
var _stroke := 0.0
var _swing_t := -1.0
var _swing_time := SWING_TIME
var _stop := 0.0             # a blow held for an instant as it lands
var _combo := -1
var _move := 0               # which swing this is
var _flinch := 0.0
var _flinch_side := 1.0
var _gesture := ""
var _last := []              # the last few idle things done
var _since := 0.0            # how long it has been standing about
var _guard := 0.0            # seconds left of being ready for a fight
var _slant := 0.0            # the hips turned towards the way it is moving
var _wake := 0.0             # getting up off the ground
var _crash := 0.0            # down on one hand after a long fall
var _blink := 2.0
var _shut := 0.0
var _open := 0.0
var _bob := Vector2.ZERO     # the pack: how far it has shifted, and how fast
var _was_y := HIP_HEIGHT
var _fell := 0.0             # how fast it was dropping
var _fist := false
var _gest_t := 0.0
var _bored := 0.0
var _both := 0.0
var _string := 0.06          # how far back the bow string is
var _ankles: Array[Node3D] = []
var _aim_t := 0.0
var _offset := randf() * 60.0 # so a crowd doesn't breathe as one
var _work_t := 0.0

## The time traveller's extras (see Traveller); empty for everyone else.
var _lids: Array[Node3D] = []
var _brows: Node3D
var _mouth: Node3D
var _palms: Array = []          # left, right: [open hand, fist]
var _wrists: Array[Node3D] = []
var _tails: Array[Dictionary] = []    # ends of the scarf
var _hair_tail: Node3D
var _pack: Node3D
var _hand_of_clock: Node3D
var _skirt: Node3D             # skirts swing and fold
var _skirt_long := false
var _cloak: Node3D
var _load: Node3D               # what is in the arms
var _load_kind := ""
var stoop := 0.0                # the old bend a little
var spirit := 0.0               # -1 miserable to 1 full of it: shows in the walk

static var _mats := {}


func _init(style: Dictionary = PLAYER_STYLE, simple := false) -> void:
	name = "Model"
	_simple = simple
	_build(style)
	MeshKit.bake(self, 0.36, 0.06, false)
	add_child(MeshKit.shade(0.95))


static func outfit_for(age: int) -> String:
	return Wardrobe.outfit_for(age)


static func villager_style(key: String, dye: Color, age := 2, job := "") -> Dictionary:
	return Wardrobe.style(key, dye, age, job)


const GESTURES := Gestures.TIMES
const LEG := 0.4              # thigh, and shin to the ankle
const ARM_A := 0.28
const ARM_B := 0.315
const GUNS := ["musket", "rifle", "repeater", "assault", "plasma"]
## Things held in both hands to use them: where the left hand goes along the handle.
const BOTH := {"axe": -0.12, "pick": -0.12, "spear": 0.22, "storm": 0.3, "stick": -0.12, "hoe": -0.2, "rod": -0.14, "net": -0.12, "club": -0.09, "stone_club": -0.1, "hammer": -0.14,
	"musket": -0.42, "rifle": -0.4, "repeater": -0.38, "assault": -0.34, "plasma": -0.36}


## The path of the hand and the blade through each kind of swing, seen from behind with the body facing -z:
## [share of the swing, where the hand is, which way the blade points].
const CUTS := {
	0: [[0.0, Vector3(0.27, 1.15, -0.2), Vector3(0.1, 0.5, -0.85)], [0.24, Vector3(0.2, 1.82, 0.02), Vector3(0.05, 0.75, 0.65)], [0.35, Vector3(0.16, 1.78, -0.32), Vector3(0.0, 0.85, -0.5)],
		[0.43, Vector3(0.12, 1.42, -0.55), Vector3(0.0, 0.1, -1.0)], [0.52, Vector3(0.08, 1.08, -0.5), Vector3(0.0, -0.5, -0.86)], [0.72, Vector3(0.08, 0.98, -0.42), Vector3(-0.05, -0.62, -0.78)], [1.0, Vector3(0.2, 1.0, -0.3), Vector3(0.0, -0.2, -1.0)]],
	1: [[0.0, Vector3(0.3, 1.2, -0.15), Vector3(0.4, 0.5, -0.75)], [0.23, Vector3(0.46, 1.52, 0.08), Vector3(0.45, 0.65, 0.6)], [0.34, Vector3(0.44, 1.38, -0.3), Vector3(0.85, 0.25, -0.45)],
		[0.42, Vector3(0.14, 1.24, -0.55), Vector3(0.1, 0.0, -1.0)], [0.52, Vector3(-0.2, 1.08, -0.42), Vector3(-0.85, -0.25, -0.45)], [0.7, Vector3(-0.24, 1.02, -0.3), Vector3(-0.9, -0.38, 0.1)], [1.0, Vector3(0.05, 1.0, -0.35), Vector3(-0.5, -0.2, -0.85)]],
	2: [[0.0, Vector3(0.28, 1.1, -0.15), Vector3(0.0, 0.05, -1.0)], [0.24, Vector3(0.3, 1.2, 0.08), Vector3(0.0, 0.03, -1.0)], [0.4, Vector3(0.12, 1.36, -0.6), Vector3(-0.02, 0.0, -1.0)],
		[0.55, Vector3(0.12, 1.36, -0.61), Vector3(-0.02, -0.02, -1.0)], [1.0, Vector3(0.25, 1.12, -0.25), Vector3(0.0, 0.0, -1.0)]],
	3: [[0.0, Vector3(0.0, 1.05, -0.35), Vector3(-0.5, 0.0, -0.85)], [0.2, Vector3(-0.24, 1.1, -0.26), Vector3(-0.85, -0.1, 0.35)], [0.32, Vector3(-0.18, 1.16, -0.45), Vector3(-0.85, -0.05, -0.5)],
		[0.41, Vector3(0.14, 1.28, -0.56), Vector3(0.0, 0.08, -1.0)], [0.52, Vector3(0.46, 1.4, -0.32), Vector3(0.88, 0.25, -0.4)], [0.7, Vector3(0.52, 1.42, -0.12), Vector3(0.88, 0.4, 0.2)], [1.0, Vector3(0.36, 1.2, -0.25), Vector3(0.5, 0.2, -0.85)]],
}


## speed is how fast the body is really travelling, in metres a second: the feet keep pace with it exactly.
func animate(delta: float, speed: float, airborne := false, swimming := false) -> void:
	var k := 1.0 - exp(-SMOOTH * delta)
	var leg_k := 1.0 - exp(-46.0 * delta)
	speed /= maxf(scale.y, 0.1)
	var was := _pace
	_pace = lerpf(_pace, speed, clampf(delta * 11.0, 0.0, 1.0))
	_rush = lerpf(_rush, clampf((_pace - was) / maxf(delta, 0.001) * 0.02, -0.2, 0.2), clampf(delta * 9.0, 0.0, 1.0))
	var yaw := rotation.y + turned
	var spin := clampf(angle_difference(_yaw, yaw) / maxf(delta, 0.001), -9.0, 9.0)
	_yaw = yaw
	_lean = lerpf(_lean, clampf(spin * _pace * 0.011, -0.26, 0.26), clampf(delta * 8.0, 0.0, 1.0))
	var t := Time.get_ticks_msec() * 0.001 + _offset
	var moving := clampf(_pace * 1.6, 0.0, 1.0)
	var run := smoothstep(1.9, 4.6, _pace)
	# Each foot stays where it lands while the body passes over it, then swings through to land in front.
	var pace := 1.1 + 0.142 * _pace
	var course_ := wrapf(heading, -PI, PI) if _pace > 0.3 and not swimming and riding == "" else 0.0
	var way := 1.0
	if absf(course_) > PI * 0.55:   # backing away: the same steps in reverse
		way = -1.0
		course_ = wrapf(course_ + PI, -PI, PI)
	_slant = lerpf(_slant, course_, clampf(delta * 14.0, 0.0, 1.0))
	_phase = fposmod(_phase + delta * pace * minf(1.0, _pace * 4.0) * way, 1.0)
	var down := lerpf(0.58, 0.3, run)
	var stride := _pace * down / (2.0 * pace)
	var high := lerpf(0.1, 0.34, run) * moving
	var feet := [Limbs.stride(_phase, down, lerpf(0.9, 0.72, run)), Limbs.stride(_phase + 0.5, down, lerpf(0.9, 0.72, run))]
	var fore := [feet[0].x * stride + 0.03 * run, feet[1].x * stride + 0.03 * run]
	var lift := [feet[0].y * high, feet[1].y * high]
	var s := cos(_phase * TAU) * moving
	var bob := cos((_phase - down * 0.5) * TAU * 2.0) * moving
	var drop := (lerpf(0.034, 0.085, run) - bob * lerpf(0.022, -0.046, run)) * moving
	var ik := true
	var leg := [0.0, 0.0]
	var knee := [0.0, 0.0]
	var toe := [0.0, 0.0]
	for i in 2:
		if lift[i] > 0.0:   # the heel leads up, the toes lead down
			var part := fposmod(_phase + 0.5 * i, 1.0)
			toe[i] = lerpf(-0.75, 0.32, smoothstep(down, down + (1.0 - down) * 0.75, part)) * moving
		elif feet[i].x < -0.35:   # rolling off the ball of the foot
			toe[i] = -(-feet[i].x - 0.35) * 1.0 * moving
	var crook := smoothstep(1.7, 3.4, _pace)      # elbows bend before you are really running
	# Arms go as far behind as in front, the elbow closing as the hand comes forward and opening as it goes back,
	# and the hands come in towards the middle at the front.
	var wide_swing := lerpf(0.46, 0.82, run)
	var mid := -0.02 - 0.16 * crook - 0.06 * run
	var arm := [-s * wide_swing + mid, s * wide_swing + mid]
	var arm_z := [-0.08 - 0.05 * run - s * 0.14 * crook, 0.08 + 0.05 * run - s * 0.14 * crook]
	var bend := 0.16 + 0.12 * moving + 1.2 * crook
	var elbow := [bend - s * lerpf(0.16, 0.3, run), bend + s * lerpf(0.16, 0.3, run)]
	var pitch := (lerpf(-0.045 * moving, -0.23, run) - _rush) * way
	var sway := sin(_phase * TAU + (0.5 - down) * PI) * lerpf(0.026, 0.016, run) * moving
	var hips := s * lerpf(0.13, 0.2, run)
	var twist := -hips * 2.1
	var tip := 0.0                                # the chest bowing over the hips
	var look := 0.0
	var nod := 0.0
	var wrist := -0.6
	var cutting := 0.0                            # how far the weapon is following its path
	var course := 0.0
	var toil := []                                # where the hand and tool are as they strike (see Toil)
	var limp := 0.0                              # how limp the legs are
	var wide := 0.012 + 0.045 * (1.0 - moving)    # feet apart
	var cant := -sin(_phase * TAU + (0.5 - down) * PI) * lerpf(0.045, 0.03, run) * moving      # the hip dipping over the leg in the air
	var hands_ := [null, null]                    # places for the hands to reach (see Gestures)
	var p := {}                                   # what a gesture adds (see Gestures)
	var both := 0.0                               # how firmly the left hand has the handle too
	var kind: String = HeldItems.KINDS.get(_held_id, "")
	var still := 1.0 - minf(_pace * 2.0, 1.0)
	var free := not (swimming or airborne or sitting or lying or working or blocking or riding != "" or _swing_t >= 0.0 or _aim_t > 0.0 or roll > 0.0 or dead > 0.0 or raising)
	if free and moving > 0.0:   # the whole body keeps time with the feet, with no lag
		k = maxf(k, (1.0 - exp(-46.0 * delta)) * moving)
	if still > 0.01:   # standing: breathing, weight moving from foot to foot, and eyes that wander
		var breath := sin(t * 1.9)
		tip += breath * 0.012 * still
		var over := clampf(sin(t * 0.37) * 2.6, -1.0, 1.0) * still * (1.0 - minf(_guard, 1.0))
		sway += over * 0.04
		cant = -over * 0.07
		drop += (0.008 + breath * 0.003) * still
		fore[0] += maxf(0.0, over) * 0.07
		fore[1] += maxf(0.0, -over) * 0.1
		arm_z = [arm_z[0] - 0.05 * still, arm_z[1] + 0.05 * still]
		fore[0] += 0.035 * still
		fore[1] -= 0.03 * still
		arm[0] += breath * 0.03 * still
		arm[1] += sin(t * 1.9 + 0.5) * 0.03 * still
		look = sin(t * 0.31) * smoothstep(0.35, 0.8, absf(sin(t * 0.17))) * 0.5 * still
		if free and _gesture == "" and still > 0.9:
			_bored += delta
			_since += delta
			if _bored > (3.0 if mood in ["cold", "hurt"] else 5.0) + fmod(_offset + _since, 4.0) and _guard <= 0.0:
				_last.append(Gestures.pick(_pack != null, kind, mood, _last))
				if _last.size() > 3:
					_last.pop_front()
				gesture("sit" if _since > 55.0 and _pack != null and mood == "" else _last[-1])
		elif _gesture == "":
			_bored = 0.0
		if _pace > 0.4 or not free:
			_since = 0.0
	if spirit != 0.0 or stoop > 0.0:   # a spring in the step, or a trudge with the head down
		var low := maxf(0.0, -spirit)
		var high_ := maxf(0.0, spirit)
		arm = [arm[0] * (1.0 + 0.35 * high_ - 0.45 * low), arm[1] * (1.0 + 0.35 * high_ - 0.45 * low)]
		drop += (0.022 * low - bob * 0.012 * high_ + 0.02 * stoop) * moving
		tip -= 0.11 * low + 0.15 * stoop
		nod += -0.24 * low + 0.04 * high_
		look *= 1.0 - 0.6 * low
	var spin_ := absf(spin)
	if still > 0.5 and spin_ > 1.0 and free:   # turning on the spot takes little steps
		_phase = fposmod(_phase + delta * 2.3, 1.0)
		lift = [maxf(0.0, sin(_phase * TAU)) * 0.07, maxf(0.0, -sin(_phase * TAU)) * 0.07]
		drop += 0.02
	_guard = maxf(0.0, _guard - delta)
	if kind != "" and free:
		var hold := _carry(kind, run, moving, t)
		arm[1] = lerpf(arm[1], hold[0], hold[4])
		elbow[1] = lerpf(elbow[1], hold[1], hold[4])
		arm_z[1] = lerpf(arm_z[1], hold[2], hold[4])
		wrist = lerpf(wrist, hold[3] - (pitch + tip + arm[1] + elbow[1]), hold[4])
		both = hold[5]
		twist += hold[6]
	var ready := smoothstep(0.0, 0.5, _guard) * float(free) * (1.0 - 0.6 * run) * float(not kind in GUNS and kind != "bow")
	if ready > 0.0:   # knees bent, light on the feet, weapon or fists up
		var bounce := sin(t * 7.0) * still
		drop += (0.075 + bounce * 0.01) * ready
		wide += 0.05 * ready
		fore = [fore[0] + 0.13 * ready * still, fore[1] - 0.16 * ready * still]
		toe[1] -= 0.22 * ready * still
		pitch -= 0.05 * ready
		twist = lerpf(twist, -0.32, ready * still)
		look *= 1.0 - ready
		if kind == "":
			arm = [lerpf(arm[0], 1.05 + bounce * 0.05, ready), lerpf(arm[1], 0.72 + bounce * 0.05, ready)]
			elbow = [lerpf(elbow[0], 1.55, ready), lerpf(elbow[1], 1.95, ready)]
			arm_z = [lerpf(arm_z[0], 0.1, ready), lerpf(arm_z[1], -0.12, ready)]
		else:
			arm = [lerpf(arm[0], 0.55, ready), lerpf(arm[1], 0.5 + bounce * 0.03, ready)]
			elbow = [lerpf(elbow[0], 1.25, ready), lerpf(elbow[1], 1.05, ready)]
			arm_z = [lerpf(arm_z[0], -0.12, ready), lerpf(arm_z[1], 0.16, ready)]
			wrist = lerpf(wrist, (0.05 if kind in ["spear", "storm"] else 0.8) - (pitch + tip + arm[1] + elbow[1]), ready)
			both = maxf(both * (1.0 - ready), ready * float(kind in ["spear", "storm", "hammer"]))
	if swimming:
		ik = false
		var go := smoothstep(0.3, 1.8, _pace)
		_stroke = fposmod(_stroke + delta * lerpf(2.6, 5.4, go), TAU)
		var pull := sin(_stroke)
		pitch = lerpf(-0.25, -1.35, go)
		_lean = lerpf(_lean, pull * 0.3 * go, clampf(delta * 14.0, 0.0, 1.0))
		# Moving: a front crawl. Still: treading water.
		leg = [lerpf(0.5 + sin(_stroke) * 0.35, sin(t * 11.0) * 0.32, go), lerpf(0.5 - sin(_stroke) * 0.35, -sin(t * 11.0) * 0.32, go)]
		knee = [lerpf(-0.9 - cos(_stroke) * 0.35, -0.18, go), lerpf(-0.9 + cos(_stroke) * 0.35, -0.18, go)]
		toe = [-0.7 * go, -0.7 * go]
		arm = [lerpf(0.75 + sin(_stroke * 2.0) * 0.18, PI * 0.5 + 0.35 + _wheel(_stroke), go), lerpf(0.75 - sin(_stroke * 2.0) * 0.18, PI * 0.5 + 0.35 + _wheel(_stroke + PI), go)]
		arm_z = [lerpf(-0.85 + cos(_stroke * 2.0) * 0.3, -0.12, go), lerpf(0.85 - cos(_stroke * 2.0) * 0.3, 0.12, go)]
		elbow = [lerpf(0.4, 0.35 + 0.8 * maxf(0.0, cos(_stroke)), go), lerpf(0.4, 0.35 + 0.8 * maxf(0.0, -cos(_stroke)), go)]
		twist = pull * 0.3 * go
		nod = 0.35 * go
		look = 0.0
		drop = 0.0
	elif airborne and roll <= 0.0:   # knees up on the way up, reaching for the ground on the way down
		_air += delta
		_fell = rise
		ik = false
		var up := smoothstep(-3.0, 3.0, rise)
		leg = [lerpf(0.35, 0.95, up), lerpf(0.1, -0.3, up)]
		knee = [lerpf(-0.45, -1.35, up), lerpf(-0.3, -0.75, up)]
		toe = [lerpf(0.05, -0.4, up), lerpf(-0.1, -0.6, up)]
		var flap := sin(t * 13.0) * 0.16 * (1.0 - up)
		arm = [lerpf(0.75, 0.9, up), lerpf(0.55, -0.35, up)]
		arm_z = [lerpf(-1.25, -0.45, up) + flap, lerpf(1.25, 0.45, up) - flap]
		elbow = [0.5, lerpf(0.4, 0.8, up)]
		pitch = lerpf(0.04, -0.16, up)
		drop = 0.0
		if _air < 0.16:   # pushing off: the back leg still straight, arms thrown up
			var off := 1.0 - _air / 0.16
			leg[1] = lerpf(leg[1], -0.45, off)
			knee[1] = lerpf(knee[1], -0.15, off)
			arm = [lerpf(arm[0], 1.6, off), lerpf(arm[1], 1.2, off)]
		var scare := smoothstep(-8.0, -13.0, rise)
		if scare > 0.0:   # a long way down: arms going round, legs cycling
			arm = [lerpf(arm[0], 2.2 + sin(t * 15.0) * 0.9, scare), lerpf(arm[1], 2.2 + sin(t * 15.0 + 2.0) * 0.9, scare)]
			leg = [lerpf(leg[0], 0.5 + sin(t * 12.0) * 0.5, scare), lerpf(leg[1], 0.5 - sin(t * 12.0) * 0.5, scare)]
			knee = [lerpf(knee[0], -0.9, scare), lerpf(knee[1], -0.9, scare)]
			p["mouth"] = scare
			p["brow"] = scare
	elif _air > 0.0:   # just touched down: the knees take it
		_land = clampf(_air * 0.55, 0.2, 0.8) if _air > 0.18 else 0.0
		if _air > 1.15 and _fell < -10.0:
			_crash = 0.75
			_land = 0.0
		_air = 0.0
	if _land > 0.0:
		_land = maxf(0.0, _land - delta * 2.6)
		var give := sin(clampf(_land / 0.8, 0.0, 1.0) * PI * 0.5)
		drop += 0.27 * give
		tip -= 0.35 * give
		arm_z = [arm_z[0] - 0.5 * give, arm_z[1] + 0.5 * give]
	if _crash > 0.0:   # one knee and one fist on the ground
		_crash = maxf(0.0, _crash - delta)
		var low := smoothstep(0.0, 0.4, _crash)
		drop = lerpf(drop, 0.47, low)
		tip = lerpf(tip, -0.6, low)
		pitch = lerpf(pitch, -0.25, low)
		fore = [lerpf(fore[0], 0.28, low), lerpf(fore[1], -0.2, low)]
		toe[1] = lerpf(toe[1], -0.9, low)
		arm = [lerpf(arm[0], -0.5, low), lerpf(arm[1], 0.95, low)]
		arm_z = [lerpf(arm_z[0], -0.8, low), lerpf(arm_z[1], 0.1, low)]
		elbow = [lerpf(elbow[0], 0.3, low), lerpf(elbow[1], 0.1, low)]
		nod = -0.2 * low + 0.4 * smoothstep(0.35, 0.1, _crash) * low
		k = maxf(k, 0.5)
	if sitting:
		ik = false
		drop = HIP_HEIGHT - 0.22
		pitch = 0.0
		leg = [1.45, 1.45]
		knee = [-0.95, -0.95]
		arm = [0.35 + sin(t * 0.8) * 0.05, 0.35]
		elbow = [0.7, 0.7 + maxf(0.0, sin(t * 0.37)) * 0.5]
		nod = -0.12 + sin(t * 0.7) * 0.06
		wide = 0.1
		if _load_kind == "book":   # held in the lap, a page turned now and then, a look up to think
			var turn := smoothstep(0.93, 1.0, sin(t * 0.9))
			var think := smoothstep(0.8, 0.95, sin(t * 0.23 + 1.0))
			hands_[0] = [Vector3(-0.12, 0.17, -0.33), Vector3(-1, -0.6, 0.2), 1.0]
			hands_[1] = [Vector3(0.12, 0.17, -0.33).lerp(Vector3(-0.02, 0.24, -0.3), turn).lerp(Vector3(0.035, 0.53, -0.19), think), Vector3(1, -0.6, 0.2), 1.0]
			tip = -0.12
			nod = -0.3 + 0.35 * think
			look = sin(t * 1.4) * 0.09 + 0.35 * think
	if riding != "":   # astride a horse, or behind a wheel
		ik = false
		sway = 0.0
		hips = 0.0
		twist = 0.0
		drop = 0.0 if riding == "saddle" else HIP_HEIGHT - 0.5
		leg = [0.95, 0.95] if riding == "saddle" else [1.35, 1.35]
		knee = [-1.0, -1.0] if riding == "saddle" else [-0.9, -0.9]
		arm = [0.5, 0.5] if riding == "saddle" else [1.05, 1.05]
		elbow = [0.7, 0.7] if riding == "saddle" else [0.45, 0.45]
		arm_z = [0.12, -0.12]
		pitch = -0.06
		if riding == "saddle":   # up out of the saddle and leaning in as the horse goes faster, reins giving
			drop -= jog.x * 1.1 + 0.05 * run
			pitch = -0.06 - 0.24 * run - jog.y * 0.6
			tip = jog.y * 0.5
			knee = [-1.0 + 0.25 * run - jog.x * 2.0, -1.0 + 0.25 * run - jog.x * 2.0]
			arm = [0.55 + jog.y * 1.4, 0.55 + jog.y * 1.4]
			if kind != "":        # one hand for the reins; whatever you carry stands up at your side
				arm[1] = 0.2 + jog.y * 0.6
				elbow = [0.7, 0.95]
				arm_z = [0.05, 0.3]
				wrist = 0.15
		else:   # hands over the wheel in a turn, body holding against it
			arm = [1.05 + _lean * 1.8, 1.05 - _lean * 1.8]
			_lean *= 0.7
	if lying:
		ik = false
		drop = HIP_HEIGHT - lie_height
		pitch = PI / 2.0
		sway = 0.0
		look = 0.0
		leg = [0.0, 0.0]
		knee = [0.0, 0.0]
		arm = [0.0, 0.0]
		arm_z = [-0.15, 0.15]
		elbow = [0.1, 0.1]
		tip = sin(t * 1.3) * 0.02
		p["shut"] = 1.0
		wide = 0.05
		var breath := sin(t * 1.3) * 0.012
		if fmod(_offset, 3.0) < 1.0:     # hands folded on the chest
			hands_[0] = [Vector3(0.04, 0.2, -0.17 - breath), Vector3(-1, -0.3, 0.3), 1.0]
			hands_[1] = [Vector3(-0.04, 0.23, -0.19 - breath), Vector3(1, -0.3, 0.3), 1.0]
		elif fmod(_offset, 3.0) < 2.0:   # one knee up, an arm behind the head
			leg[0] = 0.75
			knee[0] = -1.35
			hands_[1] = [Vector3(0.13, 0.72, 0.1), Vector3(1, 0.3, -0.2), 1.0]
		look = 0.35 * sin(floorf(t * 0.05) * 2.0)
	if working:
		_work_t += delta
		var w := _work_t * 5.2
		var beat := fposmod(w / TAU, 1.0)
		var blows := Toil.strikes(work_kind) and _held_id != ""
		if blows:
			if _work_t <= delta:
				_work_t = Toil.FIRST * Toil.PERIOD + delta
				_took_up = 0.0
			_took_up = minf(1.0, _took_up + delta * 5.0)
			var round_ := _work_t / Toil.PERIOD
			beat = fposmod(round_, 1.0)
			_spot = _aim_spot()
			if floorf(round_) > floorf((_work_t - delta) / Toil.PERIOD):
				struck.emit(mark.get("at", Vector3.ZERO))
		# Up slowly, down fast, and a moment stuck in the wood or stone.
		var hit := smoothstep(0.18, 0.74, beat) * (1.0 - smoothstep(0.84, 0.95, beat))
		var jar := exp(-fposmod(beat - (0.0 if blows else 0.93), 1.0) * 26.0)
		look = 0.0
		twist = 0.0
		both = 1.0
		match work_kind:
			"chop":     # round from the side, off the back foot, into the trunk
				var up := Toil.raised(beat)
				twist = lerpf(0.32, -1.05, up) + jar * 0.04
				hips = lerpf(0.18, -0.35, up)
				tip = lerpf(-0.3, -0.04, up) - jar * 0.03
				pitch = -0.08
				fore = [0.24, -0.2]
				drop = 0.1 - 0.06 * up + jar * 0.015
				sway = lerpf(-0.05, 0.05, up)
				nod = -0.06
				toil = Toil.stroke("chop", beat, _spot[0], _spot[1])
			"mine":     # over the head and down onto the rock
				var up := Toil.raised(beat)
				var low := clampf(1.05 - _spot[0].y, 0.0, 0.85)
				twist = lerpf(0.12, -0.2, up)
				tip = lerpf(-0.22 - low * 0.62, 0.1, up) - jar * 0.03
				pitch = lerpf(-0.1 - low * 0.12, 0.02, up)
				fore = [0.27, -0.18]
				drop = lerpf(0.1 + low * 0.24, 0.02, up) + jar * 0.015
				nod = lerpf(-0.1, 0.12, up)
				toil = Toil.stroke("mine", beat, _spot[0], _spot[1])
			"dig":      # bent low, pushing in and turning it over
				arm = [0.9, 0.95 + hit * 0.5]
				elbow = [0.4, 0.55 + hit * 0.35]
				arm_z = [0.3, -0.25]
				wrist = lerpf(-1.0, -0.35, hit) - (tip + arm[1] + elbow[1] - 0.72)
				tip = -0.6 + hit * 0.25
				pitch = -0.12
				twist = hit * 0.45 - 0.1
				fore = [0.27, -0.14]
				drop = 0.2 - hit * 0.08
			"hoe":      # up to the shoulder, down into the soil and a pull back
				var pull := smoothstep(0.0, 0.16, beat) * (1.0 - smoothstep(0.16, 0.3, beat))
				arm = [1.3, lerpf(0.95, 2.05, hit) - pull * 0.25]
				elbow = [0.5, lerpf(0.35, 1.0, hit) + pull * 0.5]
				arm_z = [0.3, -0.2]
				tip = lerpf(-0.42, 0.02, hit) + pull * 0.12
				pitch = -0.08
				wrist = lerpf(-0.75, 0.75, hit) - (pitch + tip + arm[1] + elbow[1])
				fore = [0.25, -0.17]
				drop = lerpf(0.12, 0.04, hit)
				nod = -0.15
			"forage":   # down among the plants, picking with one hand and then the other
				var pick := sin(w * 0.8)
				drop = 0.42
				tip = -0.62
				pitch = -0.15
				fore = [0.24, -0.2]
				toe[1] = -0.8
				arm = [0.95 + pick * 0.28, 0.95 - pick * 0.28]
				elbow = [0.35 + maxf(0.0, -pick) * 0.9, 0.35 + maxf(0.0, pick) * 0.9]
				arm_z = [-0.12, 0.12]
				twist = pick * 0.16
				nod = 0.05
				look = pick * 0.18
				both = 0.0
			"fish":     # holding the pole out, with a flick now and then
				var flick := smoothstep(0.9, 1.0, sin(_work_t * 1.3))
				arm = [1.05, 0.85 + flick * 0.95]
				elbow = [0.5, 0.75]
				arm_z = [0.3, -0.2]
				pitch = flick * 0.12
				wrist = -1.35 + sin(t * 1.7) * 0.05
				fore = [0.12, -0.1]
				drop = 0.02
				nod = -0.12
			"stir":     # over the pot
				arm = [0.45, 0.95 + sin(w) * 0.16]
				elbow = [1.1, 0.55 + cos(w) * 0.25]
				arm_z = [0.2, -0.15 + cos(w) * 0.22]
				tip = -0.24 + sin(w) * 0.02
				twist = cos(w) * 0.06
				nod = -0.25
				both = 0.0
				fore = [0.08, -0.06]
				drop = 0.03
				wrist = -1.0 - (pitch + tip + arm[1] + elbow[1])
				var taste := smoothstep(0.9, 0.98, sin(_work_t * 0.75))     # a sip to see how it is coming on
				if taste > 0.0:
					hands_[1] = [Vector3(0.1, 0.5, -0.33), Vector3(1, -0.5, 0.1), taste]
					p["point"] = [2.4, taste]
					nod = lerpf(nod, 0.02, taste)
					p["mouth"] = 0.6 * taste
			_:          # hammering
				arm = [0.85, lerpf(0.85, 2.2, hit)]
				elbow = [0.8, lerpf(0.35, 1.45, hit)]
				arm_z = [0.3, -0.12]
				tip = -0.24 + hit * 0.16 - jar * 0.04
				nod = -0.18
				both = 0.0
				fore = [0.18, -0.12]
				drop = 0.06 + jar * 0.012
		k = maxf(k, 0.4)
	else:
		_work_t = 0.0
	if _aim_t > 0.0:   # a bow drawn and loosed, or a gun at the shoulder with a kick
		_aim_t -= delta
		var since := AIM_TIME - _aim_t
		var bow := kind == "bow"
		look = 0.35 if bow else 0.12
		k = maxf(k, 0.5)
		if bow:
			var loose := smoothstep(0.06, 0.12, since)
			arm = [1.5, 1.52]
			elbow = [1.9, 0.08]
			arm_z = [-0.35, -0.1]
			twist = 0.55
			hips += 0.15
			_string = lerpf(0.42, 0.5, loose)
			both = 1.0
			look = -0.45
		else:
			var kick := exp(-since * 16.0)
			arm = [1.3, 1.18 + kick * 0.18]
			elbow = [0.6, 0.85 + kick * 0.25]
			arm_z = [0.2, -0.22]
			twist = -0.22 - kick * 0.12
			tip += kick * 0.14
			nod = -0.1
			both = 1.0
		wrist = -(pitch + tip + arm[1] + elbow[1]) + (exp(-since * 14.0) * 0.16 if not bow else 0.0)
		if still > 0.5:
			fore = [0.2, -0.17]
			drop = 0.05
	if blocking:   # braced, weapon across the body
		arm = [1.25, 1.3]
		elbow = [1.35, 1.2]
		arm_z = [0.35, -0.45]
		tip = -0.12
		wrist = 0.2
		both = 0.0
		wide += 0.05
		_guard = 2.0
		if _flinch > 0.0:   # taken on the guard: shoved back, arms giving
			var shove := sin(_flinch / FLINCH_TIME * PI)
			arm = [1.25 - shove * 0.3, 1.3 - shove * 0.3]
			elbow = [1.35 + shove * 0.4, 1.2 + shove * 0.4]
			tip += 0.1 * shove
			drop += 0.05 * shove
		if still > 0.5:
			fore = [0.2, -0.2]
			drop = 0.12
	if blocking and riding == "":
		if kind == "" or kind == "fist" or _lids.is_empty():
			if kind == "":   # forearms up in front of the face
				arm = [1.3, 1.25]
				elbow = [1.95, 2.0]
				arm_z = [0.12, -0.12]
		else:   # the weapon held slantwise across, the other hand behind it
			var give := sin(_flinch / FLINCH_TIME * PI) * 0.07 if _flinch > 0.0 else 0.0
			p["blade"] = Vector3(-0.86, 0.5, -0.12)
			hands_[1] = [Vector3(0.2, 0.3, -0.36 + give), Vector3(1, -0.7, 0.2), 0.55]
			hands_[0] = [Vector3(-0.18, 0.5, -0.33 + give), Vector3(-1, -0.6, 0.2), 0.55]
	if _load != null and _load_kind != "book":
		if working or lying or sitting or _gesture == "cheer":
			_load.visible = lying == false and not working and not sitting
		else:
			_load.visible = true
			match _load_kind:
				"log":      # on the left shoulder, a hand up to steady it, leaning out from under
					hands_[0] = [Vector3(-0.2, 0.52, -0.25), Vector3(-1, -0.5, -0.1), 1.0]
					sway += 0.02
					cant += 0.03
					tip -= 0.05
					look *= 0.4
				"fish":
					arm[0] = lerpf(arm[0], 0.12, 0.6)
					elbow[0] = 0.55
					arm_z[0] = -0.2
				_:          # a basket hugged to the front, leaning back against the weight
					hands_[0] = [Vector3(-0.17, 0.12, -0.27), Vector3(-1, -0.35, 0.5), 1.0]
					hands_[1] = [Vector3(0.17, 0.12, -0.27), Vector3(1, -0.35, 0.5), 1.0]
					twist *= 0.4
					tip += 0.07
					drop += 0.012 * moving
	if raising:    # a foe about to strike: weapon back over the shoulder, weight on the back foot
		arm = [1.0, 2.75]
		elbow = [0.9, 1.25]
		arm_z = [-0.1, 0.3]
		twist = -0.45
		tip = 0.12
		wrist = -0.5
		fore = [0.26, -0.24]
		drop = 0.09 + sin(t * 23.0) * 0.004
	if _swing_t >= 0.0:
		if _stop > 0.0:   # the blow has landed: it bites for an instant
			_stop -= delta
		else:
			_swing_t += delta
		var time := _swing_time
		var u := clampf(_swing_t / time, 0.0, 1.0)
		var wind := smoothstep(0.0, 0.24, u)
		var cut := clampf((u - 0.24) / 0.26, 0.0, 1.0)
		cut = 1.0 - pow(1.0 - cut, 3.0)
		var back := smoothstep(0.62, 1.0, u)      # and ease out of it
		var step := cut * (1.0 - back)
		arm[0] = lerpf(0.5, arm[0], back)
		elbow[0] = lerpf(1.1, elbow[0], back)
		var arm1 := 0.0
		var elbow1 := 0.0
		var z1 := 0.0
		match _move:
			0:   # over the head and down in front
				arm1 = lerpf(lerpf(0.5, 2.95, wind), 0.4, cut)
				elbow1 = lerpf(lerpf(0.3, 1.15, wind), 0.1, cut)
				z1 = lerpf(0.15, -0.2, cut)
				twist = lerpf(-0.45 * wind, 0.4, cut)
				tip += lerpf(0.12 * wind, -0.26, cut) * (1.0 - back)
				wrist = lerpf(-0.2, -0.75, cut)
			1:   # across from right to left
				arm1 = lerpf(1.35, 1.25, cut)
				elbow1 = lerpf(1.0 * wind, 0.08, cut)
				z1 = lerpf(1.25 * wind, -0.8, cut)
				twist = lerpf(-0.6 * wind, 0.5, cut)
				hips = lerpf(-0.2 * wind, 0.2, cut)
				wrist = lerpf(-0.9, -1.25, cut)
				tip -= 0.08 * step
			2:   # a lunge, straight out
				arm1 = lerpf(0.55 * wind, 1.5, cut)
				elbow1 = lerpf(1.75 * wind, 0.05, cut)
				twist = lerpf(-0.6 * wind, 0.6, cut)
				hips = lerpf(-0.15 * wind, 0.25, cut)
				tip -= 0.18 * step
				wrist = -(pitch + tip + arm1 + elbow1)
			3:   # back across from left to right, rising
				arm1 = lerpf(0.9, 1.95, cut)
				elbow1 = lerpf(1.2 * wind, 0.15, cut)
				z1 = lerpf(-0.95 * wind, 0.75, cut)
				twist = lerpf(0.5 * wind, -0.45, cut)
				hips = lerpf(0.18 * wind, -0.18, cut)
				wrist = -1.0
			4:   # a left jab
				arm1 = lerpf(0.5, 0.75, wind)
				elbow1 = 1.7
				z1 = -0.1
				arm[0] = lerpf(lerpf(0.6 * wind, 1.5, cut), arm[0], back)
				elbow[0] = lerpf(lerpf(1.8 * wind, 0.05, cut), elbow[0], back)
				arm_z[0] = 0.1
				twist = lerpf(0.4 * wind, -0.6, cut)
			5:   # an uppercut, up off the back foot
				arm1 = lerpf(-0.35 * wind, 1.95, cut)
				elbow1 = lerpf(1.5 * wind, 1.25, cut)
				z1 = lerpf(0.15, -0.3, cut)
				twist = lerpf(-0.65 * wind, 0.6, cut)
				hips = lerpf(-0.2 * wind, 0.3, cut)
				drop += lerpf(0.16 * wind, -0.08, cut) * (1.0 - back)
				tip += lerpf(-0.12 * wind, 0.14, cut) * (1.0 - back)
			6:   # a straight kick
				arm1 = 0.7
				elbow1 = 1.7
				arm[0] = lerpf(1.0, arm[0], back)
				elbow[0] = lerpf(1.6, elbow[0], back)
				var up := wind * (1.0 - smoothstep(0.6, 0.85, u))
				fore = [-0.02, lerpf(-0.2, 0.62, cut) * up]
				lift[1] = lerpf(0.3, 0.72, cut) * up
				toe[1] = 0.5 * up
				pitch += 0.28 * step
				sway -= 0.05 * up
				drop += 0.02
		p["mouth"] = 0.45 * step
		p["brow"] = 0.7 * (1.0 - back)
		_guard = 3.5
		arm[1] = lerpf(arm1, arm[1], back)
		elbow[1] = lerpf(elbow1, elbow[1], back)
		arm_z[1] = lerpf(z1, arm_z[1], back)
		twist *= 1.0 - back
		wrist = lerpf(wrist, -0.6, back)
		both = (1.0 - back) if kind in ["spear", "storm", "hammer", "club", "stone_club", "axe", "pick"] else 0.0
		if riding == "" and not swimming and not airborne and _move != 6:
			if still > 0.4:   # stepping into it
				fore = [lerpf(fore[0], 0.36, step), lerpf(fore[1], -0.3, step)]
				toe[1] = -0.35 * step
			drop += 0.1 * step
			pitch -= 0.1 * step
		k = maxf(k, 0.62)
		if kind != "" and kind != "fist":
			cutting = smoothstep(0.0, 0.14, u) * (1.0 - smoothstep(0.68, 1.0, u))
			course = u
		if _swing_t >= time:
			_swing_t = -1.0
	if _gesture != "":
		_gest_t += delta
		var q := _gest_t / float(GESTURES[_gesture])
		var idle := _gesture in Gestures.IDLE
		if q >= 1.0 or (idle and (_pace > 0.5 or _guard > 0.0)) or not (free or (_gesture in ["eat", "wave", "draw"] and _swing_t < 0.0 and not swimming and not working and not blocking and dead == 0.0)):
			_gesture = ""
		else:
			var g := smoothstep(0.0, 0.16, q) * (1.0 - smoothstep(0.82, 1.0, q))
			p.merge({"arm": arm, "elbow": elbow, "arm_z": arm_z, "tip": tip, "look": look, "nod": nod, "sway": sway, "drop": drop, "twist": twist, "pitch": pitch, "fore": fore, "lift": lift,
				"toe": toe, "wide": wide, "hands": hands_, "both": both, "free_right": kind == ""}, true)
			if _load_kind == "basket" and _load.visible:   # hands full: only the head joins in
				p["hands"] = [null, null]
			Gestures.apply(_gesture, q, _gest_t, g, p)
			tip = p["tip"]
			look = p["look"]
			nod = p["nod"]
			sway = p["sway"]
			drop = p["drop"]
			twist = p["twist"]
			pitch = p["pitch"]
			lift = p["lift"]
			toe = p["toe"]
			wide = p["wide"]
			both = p["both"]
			if p.has("quick"):
				k = maxf(k, 0.55)
			if p.has("point"):
				wrist = lerpf(wrist, p["point"][0] - (pitch + tip + arm[1] + elbow[1]), p["point"][1])
			var sat: float = p.get("sat", 0.0)
			if sat > 0.0:   # on the ground, legs folded
				ik = sat < 0.75
				drop = lerpf(drop, HIP_HEIGHT - 0.13, sat)
				leg = [lerpf(0.0, 1.32, sat), lerpf(0.0, 1.32, sat)]
				knee = [lerpf(0.0, -2.25, sat), lerpf(0.0, -2.25, sat)]
				toe = [0.3 * sat, 0.3 * sat]
				wide = lerpf(wide, 0.62, sat)
				cant = 0.0
				sway = 0.0
	if _flinch > 0.0 and blocking:
		_flinch = maxf(0.0, _flinch - delta)
	elif _flinch > 0.0:   # knocked back on the heels
		_flinch = maxf(0.0, _flinch - delta)
		var f := sin(_flinch / FLINCH_TIME * PI)
		tip += 0.34 * f
		twist += 0.4 * f * _flinch_side
		nod += 0.3 * f
		drop += 0.06 * f
		fore[1] -= 0.14 * f
		arm_z = [arm_z[0] - 0.4 * f, arm_z[1] + 0.4 * f]
		p["brow"] = f
		p["mouth"] = f * 0.6
		k = maxf(k, 0.5)
	if _wake > 0.0:   # up off the ground after a night out cold
		_wake = maxf(0.0, _wake - delta * (2.5 if _pace > 0.5 else 1.0))
		dead = smoothstep(0.1, 1.5, _wake)
		p["shut"] = float(_wake > 1.3)
	if dead > 0.0:   # the knees go, then over backwards
		var buckle := smoothstep(0.0, 0.42, dead)
		var over := smoothstep(0.3, 0.95, dead)
		over *= over
		limp = over
		drop = lerpf(0.42 * buckle, HIP_HEIGHT - (0.13 if _pack == null else 0.27), over)
		pitch = lerpf(-0.15 * buckle, PI / 2.0, over)
		tip = lerpf(-0.35 * buckle, 0.0, over)
		leg = [0.35, 0.05]
		knee = [-0.6, -0.1]
		fore = [0.1, -0.08]
		lift = [0.0, 0.0]
		arm = [lerpf(0.2, 0.5, over), lerpf(0.2, 0.2, over)]
		arm_z = [lerpf(-0.3, -1.25, over), lerpf(0.3, 1.0, over)]
		elbow = [0.35, 0.5]
		toe = [0.0, 0.0]
		twist = 0.25 * over
		look = 0.5 * over
		nod = 0.0
		sway = 0.0
		_lean = 0.0
		both = 0.0
		k = maxf(k, 0.4)
	var over_axis := Vector3.ZERO
	if roll > 0.0:   # diving into a tuck and coming up out of it, over whichever way it is going
		ik = false
		var tuck := clampf(sin(PI * roll) * 1.7, 0.0, 1.0)
		var top := 0.5 - 0.5 * cos(TAU * smoothstep(0.0, 1.0, roll))       # upside down it needs room for the head
		drop = lerpf(0.12, HIP_HEIGHT - 0.46, tuck) - 0.21 * top
		leg = [lerpf(0.5, 2.0, tuck), lerpf(-0.3, 1.8, tuck)]
		knee = [lerpf(-0.5, -2.3, tuck), lerpf(-0.4, -2.2, tuck)]
		arm = [lerpf(1.9, 1.15, tuck), lerpf(1.9, 1.15, tuck)]
		elbow = [lerpf(0.3, 1.5, tuck), lerpf(0.3, 1.5, tuck)]
		arm_z = [0.15, -0.15]
		tip = -0.65 * tuck
		nod = -0.5 * tuck
		both = 0.0
		wide = 0.0
		p["shut"] = tuck
		p["fist"] = true
		over_axis = Vector3.RIGHT.rotated(Vector3.UP, heading)
		_land = 0.35
		_slant = 0.0
		k = maxf(k, 0.85)
	else:
		_body.rotation.x = lerp_angle(_body.rotation.x, pitch, k)
	_body.position.y = lerpf(_body.position.y, HIP_HEIGHT - drop, leg_k if ik else k)
	_body.position.x = lerpf(_body.position.x, sway - _lean * 0.8, k)
	_body.rotation.y = lerp_angle(_body.rotation.y, hips + _slant, k)
	_body.rotation.z = lerp_angle(_body.rotation.z, _lean + cant, k)
	if over_axis != Vector3.ZERO:
		_body.basis = Basis(over_axis, -TAU * smoothstep(0.0, 1.0, roll))
	_torso.rotation.x = lerp_angle(_torso.rotation.x, tip, k)
	_torso.rotation.y = lerp_angle(_torso.rotation.y, twist - _slant * 0.85, k)
	_torso.rotation.z = lerp_angle(_torso.rotation.z, -sway * 0.9 - _lean * 0.35 - cant * 1.3 + float(p.get("bend", 0.0)), k)
	var level := -(_body.rotation.x + _torso.rotation.x) * (0.55 if not swimming else 0.8)
	_head.rotation.x = lerp_angle(_head.rotation.x, level + nod if not lying and roll == 0.0 and dead == 0.0 else 0.0, k)
	_head.rotation.y = lerp_angle(_head.rotation.y, clampf(look + _lean * 1.2 - twist * 0.75, -1.1, 1.1), k * 0.6)
	_head.rotation.z = lerp_angle(_head.rotation.z, -_lean * 0.45 + cant * 0.3 + float(p.get("roll", 0.0)), k)
	if ik:   # from the hip as it is now to where the foot has to be
		var tall := _body.position.y - 0.05 * cos(_body.rotation.x) - (HIP_HEIGHT - 0.05 - LEG * 2.0)
		for i in 2:
			var side := -1.0 if i == 0 else 1.0
			var set_back := sin(hips) * 0.092 * side         # the hips turning carries that side forward or back
			var a := Limbs.leg(LEG, LEG, fore[i] + set_back, tall - lift[i] - maxf(0.0, -toe[i]) * 0.11 * float(lift[i] == 0.0))
			leg[i] = lerpf(a.x - _body.rotation.x, leg[i], limp)
			knee[i] = lerpf(a.y, knee[i], limp)
	for i in 2:
		var kk := leg_k if ik else k
		var apart := wide * (-1.0 if i == 0 else 1.0)
		_pose(_hips[i], leg[i], (-(_body.position.x + _lean * 0.8) / 0.85 - _body.rotation.z * 0.9 if ik else 0.0) + apart, kk)
		_hips[i].rotation.y = lerp_angle(_hips[i].rotation.y, -apart * 2.0 if p.get("sat", 0.0) == 0.0 else -apart * 0.6, kk)
		_pose(_knees[i], knee[i], 0.0, kk)
		if not _ankles.is_empty():   # the sole lies flat unless the foot is rolling
			_pose(_ankles[i], clampf(-(leg[i] + knee[i] + (_body.rotation.x if ik else 0.0)) if ik else 0.0, -0.8, 0.8) + toe[i], (-_hips[i].rotation.z - _body.rotation.z) if ik else 0.0, kk)
		_pose(_shoulders[i], arm[i], arm_z[i], k)
		_shoulders[i].rotation.y = lerp_angle(_shoulders[i].rotation.y, 0.0, k)
		_pose(_elbows[i], elbow[i], 0.0, k)
	if p.get("sat", 0.0) > 0.0:   # legs folded in front, one shin over the other
		for i in 2:
			var x := -1.0 if i == 0 else 1.0
			Limbs.straddle(_hips[i], _knees[i], Vector3(x * 0.8, -0.03, -0.62), Vector3(-x * 0.92, -0.1 + 0.05 * i, -0.24 - 0.12 * i), smoothstep(0.58, 0.9, p["sat"]))
	if p.get("knees", 0.0) > 0.0:
		var in_chest := (_body.transform * _torso.transform).affine_inverse()
		for i in 2:
			hands_[i] = [in_chest * (_body.transform * _hips[i].transform * Vector3(0, -0.31, -0.1)), Vector3(-1.0 if i == 0 else 1.0, 0.3, 0.3), p["knees"]]
	for i in 2:
		if hands_[i] != null and not (i == 1 and _held_id != "" and _gesture in ["hips", "straps", "cross", "dust", "watch", "warm", "shiver"]):
			Limbs.reach(_shoulders[i], _elbows[i], ARM_A, ARM_B, hands_[i][0], hands_[i][1], hands_[i][2])
			if i == 1 and p.has("blade"):
				var from := (_body.transform * _torso.transform * _shoulders[1].transform * _elbows[1].transform).basis.orthonormalized()
				_grip.quaternion = _grip.quaternion.slerp(Quaternion(from.inverse() * Basis.looking_at(p["blade"], Vector3(0.4, 0.3, -1))), 0.5)
			elif i == 1 and p.has("point"):
				var arm_now := (_body.transform * _torso.transform * _shoulders[1].transform * _elbows[1].transform).basis.orthonormalized()
				_grip.quaternion = _grip.quaternion.slerp(Quaternion(arm_now.inverse() * Basis(Vector3.UP, float(p.get("spin", 0.0)) * 0.3) * Basis(Vector3.RIGHT, p["point"][0]) * Basis(Vector3.BACK, float(p.get("spin", 0.0)))), p["point"][1])
	if _grip != null:
		if not ((p.has("point") or p.has("blade")) and hands_[1] != null):
			_grip.rotation.x = lerp_angle(_grip.rotation.x, wrist, k)
		if p.has("wheel"):
			_grip.rotation.x = -0.6 + float(p["wheel"])
	if not toil.is_empty() and _grip != null and _held_id != "":
		_strike_with(toil, _took_up)
	elif cutting > 0.0:
		_follow(course, cutting)
	elif _grip != null and not p.has("point") and not p.has("blade") and (_grip.rotation.y != 0.0 or _grip.rotation.z != 0.0):
		_grip.rotation.y = lerp_angle(_grip.rotation.y, 0.0, k)
		_grip.rotation.z = lerp_angle(_grip.rotation.z, 0.0, k)
	if riding == "saddle":   # a leg down each side
		var up := Basis(Vector3.RIGHT, -_body.rotation.x)
		for i in 2:
			var x := -1.0 if i == 0 else 1.0
			Limbs.straddle(_hips[i], _knees[i], up * Vector3(x * 0.62, -0.52 - jog.x, -0.6), up * Vector3(x * 0.06, -1.0, 0.24 + jog.x), 1.0)
			if not _ankles.is_empty():
				_ankles[i].rotation = Vector3(0.2, x * 0.75, 0.0)
	_both = lerpf(_both, both if kind == "bow" or BOTH.has(kind) else 0.0, clampf(delta * 16.0, 0.0, 1.0))
	if _both > 0.02 and _grip != null:
		var on := Vector3(0, 0, _string) if kind == "bow" else Vector3(0, 0, BOTH.get(kind, -0.3))
		if not toil.is_empty() and work_kind == "chop":
			on.z = Toil.BUTT      # the left hand at the end of the handle
		var to := _shoulders[1].transform * (_elbows[1].transform * (_grip.transform * on))
		Limbs.reach(_shoulders[0], _elbows[0], ARM_A, ARM_B, to, Vector3(-0.7, -0.8, 0.35), _both)
	if kind == "rod" and _grip.get_child_count() > 0 and _grip.get_child(-1).has_node("Line"):
		var hung := _body.transform * _torso.transform * _shoulders[1].transform * _elbows[1].transform * _grip.transform
		var line_ := _grip.get_child(-1).get_node("Line") as Node3D
		line_.quaternion = Quaternion(hung.basis.orthonormalized()).inverse()
		line_.visible = working
	if kind == "bow" and _grip.get_child_count() > 0 and _grip.get_child(-1).has_node("String"):
		var bow_ := _grip.get_child(-1)
		var held_back := _aim_t > 0.0 and AIM_TIME - _aim_t < 0.08
		var string := bow_.get_node("String") as Node3D
		string.scale.z = maxf(0.001, _string - 0.055) if held_back else lerpf(string.scale.z, 0.001, clampf(delta * 40.0, 0.0, 1.0))
		(bow_.get_node("Arrow") as Node3D).visible = held_back
		(bow_.get_node("Arrow") as Node3D).position.z = _string
	if _skirt != null or _cloak != null:
		_drape(delta, t, leg, maxf(p.get("sat", 0.0), float(sitting)), run)
	if not _lids.is_empty():
		_fist = _held_id != "" or _load_kind == "log" or _load_kind == "fish" or run > 0.5 or working or _swing_t >= 0.0 or ready > 0.3 or p.has("fist")
		_alive(delta, t, p, run)


## Skirts follow the legs and spread over the knees when you sit; a cloak hangs straight and lifts behind you.
func _drape(delta: float, t: float, leg: Array, sat: float, run: float) -> void:
	var k := clampf(delta * 12.0, 0.0, 1.0)
	if _skirt != null:
		var on := (float(leg[0]) + float(leg[1])) * 0.5
		var half := absf(float(leg[0]) - float(leg[1])) * 0.5
		var step := minf(_pace, 1.4)
		var turn := clampf(on * 0.9, -0.5, 0.8) + sin(_phase * TAU) * 0.03 * step
		var size := Vector3(1.0, 1.0, clampf((0.4 * sin(half) + 0.085) / 0.2, 1.0, 1.7))   # wide enough for both knees
		size += Vector3(0.05, 0.0, 0.1) * minf(step, 1.0)
		if sitting:            # over the knees
			turn = 1.22
			size = Vector3(1.15, 0.72, 0.55)
		elif sat > 0.0:        # spread out on the ground round you
			turn *= 1.0 - sat
			size = size.lerp(Vector3(1.75, 0.16, 1.9) if _skirt_long else Vector3(1.2, 0.4, 1.35), sat)
		_skirt.rotation.x = lerpf(_skirt.rotation.x, turn, clampf(delta * 18.0, 0.0, 1.0))
		_skirt.rotation.z = lerpf(_skirt.rotation.z, -_body.rotation.z * 0.7 + sin(_phase * TAU) * 0.035 * step, k)
		_skirt.scale = _skirt.scale.lerp(size, clampf(delta * 18.0, 0.0, 1.0))
	if _cloak != null:
		var lift := clampf(_pace * 0.16, 0.0, 0.7)
		var want := -(_body.rotation.x + _torso.rotation.x) - lift - sin(t * (3.0 + run * 5.0)) * 0.05 * (0.3 + lift)
		_cloak.rotation.x = lerpf(_cloak.rotation.x, minf(want, 0.06) if sat < 0.5 else -0.3, clampf(delta * 7.0, 0.0, 1.0))
		_cloak.rotation.z = lerpf(_cloak.rotation.z, -_lean * 0.8 - _body.rotation.z + sin(_phase * TAU) * 0.05 * minf(_pace, 1.0), clampf(delta * 6.0, 0.0, 1.0))
		_cloak.scale.y = lerpf(_cloak.scale.y, 0.62 if sat > 0.5 else 1.0, k)


## Puts something in the arms: a "log", "fish" or "basket" with an item in it, or a "book". "" empties them.
var _lamp: Node3D
static var _lamp_mesh: Array = []


## A lantern in the left hand, for going about after dark.
func lantern(on: bool) -> void:
	if on == (_lamp != null) or _elbows.is_empty():
		return
	if not on:
		_lamp.queue_free()
		_lamp = null
		return
	_lamp = Node3D.new()
	_lamp.position = Vector3(0, -0.33, 0)
	_elbows[0].add_child(_lamp)
	var iron := Color(0.2, 0.18, 0.17)
	for q in [[Vector3(0.11, 0.02, 0.11), Vector3(0, -0.03, 0)], [Vector3(0.12, 0.025, 0.12), Vector3(0, -0.2, 0)], [Vector3(0.05, 0.05, 0.05), Vector3(0, 0.0, 0)]]:
		_box(_lamp, q[0], q[1], iron)
	_box(_lamp, Vector3(0.075, 0.14, 0.075), Vector3(0, -0.115, 0), Color(1.0, 0.75, 0.35), true)
	MeshKit.bake(_lamp, 0.2, 0.006, false)
	var halo := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(0.95, 0.95)
	halo.mesh = quad
	halo.material_override = _halo()
	halo.position.y = -0.115
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_lamp.add_child(halo)


static func _halo() -> StandardMaterial3D:
	if _lamp_mesh.is_empty():
		var g := Gradient.new()
		g.set_color(0, Color(1.0, 0.72, 0.35, 0.75))
		g.set_color(1, Color(1.0, 0.5, 0.15, 0.0))
		g.add_point(0.35, Color(1.0, 0.62, 0.25, 0.2))
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(0.5, 0.0)
		t.width = 64
		t.height = 64
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		m.albedo_texture = t
		_lamp_mesh.append(m)
	return _lamp_mesh[0]


func carry(what: String, id := "") -> void:
	var key := what + ":" + id
	if (_load != null and String(_load.get_meta("key")) == key) or (_load == null and what == ""):
		return
	if _load != null:
		_load.get_parent().remove_child(_load)
		_load.queue_free()
		_load = null
	_load_kind = what
	if what == "":
		return
	_load = Townsfolk.load_of(what, id)
	_load.set_meta("key", key)
	if what == "fish":
		_elbows[0].add_child(_load)
		_load.position = Vector3(0, -0.32, -0.02)
	else:
		_torso.add_child(_load)
		_load.position = {"log": Vector3(-0.215, 0.56, 0.02), "book": Vector3(0, 0.2, -0.35)}.get(what, Vector3(0, 0.16, -0.29))
		if what == "book":
			_load.rotation.x = 0.62


## How the thing in the right hand is carried when nothing is happening: [arm, elbow, out, which way it points
## (0 level, up is more), how firmly, the other hand too, chest turn].
func _carry(kind: String, run: float, moving: float, t: float) -> Array:
	if kind in GUNS:       # across the body, muzzle down; up a little when running
		return [0.32, lerpf(1.12, 1.3, run), -0.12, lerpf(-0.5, 0.35, run), 1.0, 1.0, -0.18]
	match kind:
		"spear", "storm", "stick", "rod":   # upright like a staff, level at a run
			return [lerpf(0.42, 0.15, run) + sin(t * 1.9) * 0.01, lerpf(0.85, 0.75, run), 0.2, lerpf(1.45, 0.1, run), 1.0 - 0.35 * moving * (1.0 - run), 0.0, 0.0]
		"axe", "pick", "hammer", "club", "stone_club", "hoe":   # over the shoulder, down by the side at a run
			var up := (1.0 - run) * (1.0 - smoothstep(0.0, 0.5, _guard))
			return [0.4, 1.8, 0.34, 2.4, up, 0.0, 0.0]
		"bow":
			return [0.12, 0.45, 0.14, -0.15, 1.0 - 0.6 * moving, 0.0, 0.0]
	return [0.1, 0.4, 0.14, -0.35, 1.0 - 0.8 * moving, 0.0, 0.0]


## The parts that only the time traveller has: a face that moves, hands that close, and things that swing.
func _alive(delta: float, t: float, p: Dictionary, run: float) -> void:
	_blink -= delta
	if _blink < 0.0:
		_blink = randf_range(1.8, 5.0) if randf() > 0.15 else 0.22
	var shut := maxf(clampf(1.0 - absf(_blink - 0.08) / 0.07, 0.0, 1.0), float(p.get("shut", 0.0)))
	if lying or dead > 0.8:
		shut = 1.0
	_shut = move_toward(_shut, shut, delta * 14.0)
	for l in _lids:
		l.scale = Vector3(1.0, lerpf(0.3, 1.03, _shut), 1.0)
		l.position.y = lerpf(0.0165, 0.0, _shut)
	_open = lerpf(_open, float(p.get("mouth", 0.12 * run)), clampf(delta * 16.0, 0.0, 1.0))
	_mouth.visible = _open > 0.08
	_mouth.scale = Vector3(1.0 - 0.25 * _open + 0.25 * float(p.get("smile", 0.0)), maxf(0.1, _open), 1.0)
	var brow: float = p.get("brow", 0.0)      # knitted when 1, raised when -1... and up for a yawn
	_brows.position.y = lerpf(_brows.position.y, -0.006 * brow + 0.004 * float(p.get("smile", 0.0)), clampf(delta * 14.0, 0.0, 1.0))
	for i in 2:
		_palms[i][0].visible = not _fist
		_palms[i][1].visible = _fist
		var drag := clampf((_elbows[i].rotation.x - 0.4) * 0.12, -0.3, 0.3)
		_wrists[i].rotation.x = lerpf(_wrists[i].rotation.x, (0.1 + drag + sin(t * 1.3 + i) * 0.04) * float(_held_id == "" or i == 0), clampf(delta * 9.0, 0.0, 1.0))
	if spirit > 0.35 and not p.has("brow"):
		_brows.position.y = lerpf(_brows.position.y, 0.0035, clampf(delta * 5.0, 0.0, 1.0))
	elif spirit < -0.35 and not p.has("brow"):
		_brows.position.y = lerpf(_brows.position.y, -0.005, clampf(delta * 5.0, 0.0, 1.0))
	# Anything loose lags behind the body: the pack bounces, hair and scarf stream out.
	delta = minf(delta, 0.04)
	var y := _body.position.y
	var jolt := clampf((y - _was_y) / maxf(delta, 0.001), -4.0, 4.0)
	_was_y = y
	_bob.y += (-_bob.x * 260.0 - _bob.y * 17.0 - jolt * 5.0) * delta
	_bob.x = clampf(_bob.x + _bob.y * delta, -0.03, 0.03)
	if _pack != null:
		_pack.position.y = 0.25 + _bob.x + 0.03 * float(p.get("hitch", 0.0))
		_pack.rotation.x = _bob.x * 1.6
		_hand_of_clock.rotation.z = -t * TAU / 12.0
	var bow := _body.rotation.x + _torso.rotation.x if roll <= 0.0 else 0.0
	var wind := clampf(_pace * 0.2 * (0.3 + 0.7 * maxf(0.0, cos(heading))) + maxf(0.0, -rise) * 0.12 * float(_air > 0.0), 0.0, 1.5)
	var drift := sin(t * 1.1) * 0.05
	if _hair_tail != null:
		var hb := bow + _head.rotation.x
		_hair_tail.rotation.x = lerpf(_hair_tail.rotation.x, clampf(-hb * 0.7 - wind * 0.55 + sin(t * 9.0) * 0.06 * wind - _bob.x * 6.0 + drift * 0.4, -1.3, 0.5), clampf(delta * 9.0, 0.0, 1.0))
		_hair_tail.rotation.z = lerpf(_hair_tail.rotation.z, clampf(-_lean * 1.2 - _head.rotation.z * 0.6 + sin(_phase * TAU) * 0.1 * wind, -0.5, 0.5), clampf(delta * 7.0, 0.0, 1.0))
	for tail in _tails:
		var chain: Array = tail["chain"]
		var a: Array = tail["a"]
		var v: Array = tail["v"]
		var before := 0.0
		for i in chain.size():
			# Where this piece wants to lie, measured from straight down in the world: over the pack, then hanging.
			var hang: float = [1.5, 0.68, 0.03, 0.0, 0.0][i]
			var fly := 1.5 + sin(t * (7.0 + 3.0 * wind) - i * 1.1 + float(tail["off"])) * (0.1 + 0.09 * i)
			var want := lerpf(hang + drift * (0.4 + 0.3 * i) * float(i > 1), fly, smoothstep(0.1, 1.0, wind))
			v[i] += ((want - a[i]) * (120.0 - 14.0 * i) - v[i] * (13.0 - 1.2 * i) - jolt * 3.0 * float(i > 1)) * delta
			a[i] = clampf(a[i] + v[i] * delta, -0.2, 2.4)
			(chain[i] as Node3D).rotation.x = -a[i] + before - (bow if i == 0 else 0.0)
			(chain[i] as Node3D).rotation.z = clampf(-_lean * 0.35 + sin(t * 5.0 - i + float(tail["off"])) * 0.07 * wind, -0.4, 0.4)
			before = a[i]


## Puts the hand and the weapon where they belong u of the way through this swing, edge first.
func _follow(u: float, how: float) -> void:
	var now := Limbs.path(CUTS[_move], u)
	var next := Limbs.path(CUTS[_move], minf(u + 0.03, 1.0))
	var shift := _body.position - Vector3(0, HIP_HEIGHT, 0)
	var chest := _body.transform * _torso.transform
	var hand: Vector3 = chest.affine_inverse() * (now[0] + shift)
	Limbs.reach(_shoulders[1], _elbows[1], ARM_A, ARM_B, hand, Vector3(0.75, -0.7, 0.25), how)
	var way: Vector3 = now[1]
	var sweep: Vector3 = (next[0] + next[1] * 0.8) - (now[0] + now[1] * 0.8)
	var edge := -(sweep - way * sweep.dot(way))
	if edge.length() < 0.02 or _move == 2:
		edge = Vector3.UP - way * way.y
	var y := edge.normalized()
	var want := Basis(y.cross(-way), y, -way).orthonormalized()
	var arm := (chest * _shoulders[1].transform * _elbows[1].transform).basis.orthonormalized()
	_grip.quaternion = _grip.quaternion.slerp(Quaternion(arm.inverse() * want), how)


## The thing being struck, from where the body stands: [the spot, which way its surface faces].
func _aim_spot() -> Array:
	if mark.is_empty():
		return Toil.natural(work_kind)
	var back := (global_transform if is_inside_tree() else transform).affine_inverse()
	return [back * (mark["at"] as Vector3), (back.basis * (mark["out"] as Vector3)).normalized()]


## Puts the hand and the tool exactly where a stroke wants them, after the body has moved.
func _strike_with(held: Array, how: float) -> void:
	var chest := _body.transform * _torso.transform
	Limbs.reach(_shoulders[1], _elbows[1], ARM_A, ARM_B, chest.affine_inverse() * (held[0] as Vector3), Vector3(0.8, -0.6, 0.25), how)
	var arm := (chest * _shoulders[1].transform * _elbows[1].transform).basis.orthonormalized()
	_grip.quaternion = _grip.quaternion.slerp(Quaternion(arm.inverse() * (held[1] as Basis)), how)


## One arm's trip round in the front crawl: quick over the top, slower through the water.
static func _wheel(a: float) -> float:
	return -(a + 0.45 * sin(a))


## Starts an attack swing. Blows follow on from one another.
func swing() -> void:
	_swing_t = 0.0
	_stop = 0.0
	var kind: String = HeldItems.KINDS.get(_held_id, "")
	var set_: Array = {"spear": [2], "storm": [2, 1], "club": [0, 1], "stone_club": [0, 1], "hammer": [0, 1], "axe": [0, 1], "pick": [0], "sword": [1, 3, 0, 2], "blade": [1, 3, 0, 2],
		"fist": [4, 2, 4, 5, 6]}.get(kind, [4, 2, 4, 5, 6] if kind == "" else [0])
	_combo += 1
	_move = set_[_combo % set_.size()]
	_swing_time = 0.56 if kind in ["hammer", "club", "stone_club"] else (0.4 if kind in ["", "fist"] else SWING_TIME)


## Seconds into a swing when the weapon is out in front.
func contact() -> float:
	return _swing_time * 0.42


## The swing has hit something.
func impact() -> void:
	if _swing_t >= 0.0:
		_stop = 0.07


## Struck: rocks back for a moment.
func flinch() -> void:
	_flinch = FLINCH_TIME
	_flinch_side = 1.0 if randf() < 0.5 else -1.0


## Something small to do with the hands (see GESTURES). It gives way to anything more important.
func gesture(kind: String) -> void:
	_gesture = kind
	_gest_t = 0.0
	_bored = 0.0


## Comes to on the ground and gets up.
func wake() -> void:
	_wake = 1.9
	dead = 1.0


func gesturing() -> bool:
	return _gesture != ""


## Holds a bow or gun up for a moment as it fires.
func aim() -> void:
	_aim_t = AIM_TIME
	_guard = 0.0


func is_swinging() -> bool:
	return _swing_t >= 0.0


## Is the weapon cutting through the air right now? (for the trail behind it)
func is_cutting() -> bool:
	var u := _swing_t / _swing_time
	return _swing_t >= 0.0 and u > 0.26 and u < 0.58 and _held_id != ""


## The near and far ends of what is held, in the world.
func blade() -> Array:
	var tip := -0.6
	for c in _grip.get_children():
		if c is Node3D:
			for m in c.find_children("*", "MeshInstance3D", true, false):
				tip = minf(tip, (m as MeshInstance3D).mesh.get_aabb().position.z + (m as Node3D).position.z)
	return [_grip.global_transform * Vector3(0, 0, tip * 0.45), _grip.global_transform * Vector3(0, 0, tip)]


## Shows a tool or weapon in the right hand ("" for an empty hand).
func set_held(id: String) -> void:
	if id == _held_id:
		return
	if id != "" and _swing_t < 0.0 and is_inside_tree() and _pack != null:
		gesture("draw")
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
	if st.get("rock", false):
		Outfits.golem(self, st)
		return
	if st.get("hero", false):
		Traveller.build(self, st)
		return
	if st.get("folk", false):
		Townsfolk.build(self, st)
		return
	var skin: Color = st["skin"]
	var top: Color = st["top"]
	var legs: Color = st.get("legs", top)
	var hands: Color = st.get("hands", skin)
	var sleeve = st.get("sleeve", null)
	var cloth: int = st.get("cloth", MeshKit.CLOTH)
	var woman: bool = st.get("woman", false)
	var accent: Color = st.get("accent", top.lightened(0.25))
	var fat: float = st.get("build", 1.0)          # across
	var tall: float = st.get("tall", 1.0)
	_body = _node(self, Vector3(0, HIP_HEIGHT, 0))
	# Hips and trousers in one piece, then the chest, with the waist hidden under the belt.
	var hip_w := (0.178 if woman else 0.168) * fat
	var waist := (0.128 if woman else 0.15) * fat
	var hip_c: Color = legs if not st.has("skirt") else st["skirt"]
	_loft(_body, [[-0.12, 0.09, 0.075], [-0.07, 0.155 * fat, 0.112], [0.0, hip_w, 0.12], [0.07, hip_w * 0.95, 0.11], [0.13, waist, 0.1]], hip_c, 2.3, 14, false, cloth)
	_torso = _node(_body, Vector3(0, 0.08, 0))
	var chest := (0.172 if woman else 0.196) * fat
	var bust := -0.018 if woman else -0.008
	_loft(_torso, [[-0.02, waist * 1.02, 0.1], [0.07, waist, 0.099], [0.18, lerpf(waist, chest, 0.55), 0.112, bust * 0.4], [0.28, chest, 0.126 + (0.012 if woman else 0.0), bust],
		[0.37, chest * 1.05, 0.12, bust * 0.5], [0.44, chest * 1.0, 0.104, 0.002], [0.485, chest * 0.72, 0.09, 0.008], [0.515, 0.075, 0.074, 0.01]], top, 2.35, 16, false, cloth)
	_loft(_torso, [[-0.03, waist * 1.1, 0.112], [-0.02, waist * 1.14, 0.118], [0.03, waist * 1.12, 0.115], [0.04, waist * 1.06, 0.108]], st["belt"], 2.3, 14)
	if not st.has("glow"):
		_box(_torso, Vector3(0.055, 0.045, 0.02), Vector3(0, 0.005, -0.118), Color(0.75, 0.6, 0.3))
	if st.has("skirt"):
		# hem 0 is a short kilt, 1 a skirt to the ankles.
		var hem: float = st.get("hem", 0.0)
		var low := lerpf(-0.24, -0.72, hem)
		_loft(_body, [[low, lerpf(0.215, 0.3, hem) * fat, lerpf(0.165, 0.255, hem)], [low + 0.02, lerpf(0.215, 0.3, hem) * fat, lerpf(0.168, 0.258, hem)],
			[lerpf(-0.14, -0.4, hem), lerpf(0.205, 0.255, hem) * fat, lerpf(0.158, 0.21, hem)], [-0.05, 0.188 * fat, 0.138], [0.04, 0.172 * fat, 0.12], [0.1, waist * 1.03, 0.104]], st["skirt"], 2.2, 16, false, cloth)
		if st.has("accent") and hem > 0.05:
			_loft(_body, [[low - 0.002, lerpf(0.219, 0.305, hem) * fat, lerpf(0.17, 0.26, hem)], [low + 0.035, lerpf(0.218, 0.302, hem) * fat, lerpf(0.171, 0.26, hem)]], accent.darkened(0.15), 2.2, 16)
	Outfits.wear(self, st, chest, waist, fat, cloth, accent)
	# Neck and head, facing -z.
	_loft(_torso, [[0.46, 0.082, 0.07, 0.008], [0.5, 0.06, 0.058, 0.006], [0.54, 0.05, 0.053, 0.002], [0.61, 0.052, 0.058, 0.0]], skin, 2.1, 12)
	_head = _node(_torso, Vector3(0, 0.54, 0))
	if st.get("helm", false):
		Outfits.helm(self, st["trim"], st["glow"])
	else:
		Faces.face(self, st)
		Faces.hair(self, st)
		if st.get("bull", false):
			Outfits.bull(self, skin)
	# Arms hang from the shoulders, bend at the elbows. Left is -x, right is +x.
	for side in 2:
		var sx := -1.0 if side == 0 else 1.0
		var sh := _node(_torso, Vector3(sx * (chest + 0.022), 0.435, 0.004))
		var bare: bool = st.get("bare_arm", false) and side == 0
		var arm_c: Color = skin if sleeve == null else sleeve
		var arm_k: int = cloth if sleeve != null else MeshKit.PLAIN
		var th := (0.86 if woman else 1.0) * lerpf(1.0, fat, 0.6)
		_loft(sh, [[-0.32, 0.04 * th, 0.043 * th], [-0.24, 0.047 * th, 0.05 * th], [-0.14, 0.055 * th, 0.06 * th, -0.004], [-0.05, 0.057 * th, 0.063 * th], [0.0, 0.053 * th, 0.06 * th], [0.032, 0.036 * th, 0.045 * th], [0.05, 0.012, 0.018]], arm_c, 2.05, 12, false, arm_k)
		if not bare:   # the shoulder of the shirt, tapering into the arm
			var cap: Color = st.get("trim", st.get("shell", top))
			_loft(sh, [[-0.13, 0.062 * th, 0.066 * th], [-0.12, 0.066 * th, 0.071 * th], [-0.05, 0.068 * th, 0.075 * th, 0.002], [0.005, 0.063 * th, 0.072 * th, 0.004], [0.04, 0.045 * th, 0.055 * th, 0.004], [0.06, 0.016, 0.022, 0.004]], cap, 2.1, 12, false, cloth)
		var el := _node(sh, Vector3(0, -0.28, 0))
		_loft(el, [[-0.25, 0.028 * th, 0.032 * th], [-0.2, 0.033 * th, 0.037 * th], [-0.09, 0.046 * th, 0.05 * th, 0.002], [-0.02, 0.045 * th, 0.048 * th], [0.02, 0.038 * th, 0.042 * th], [0.05, 0.02, 0.022]], arm_c, 2.05, 12, false, arm_k)
		if sleeve != null and not st.has("glow"):
			_loft(el, [[-0.238, 0.037 * th, 0.041 * th], [-0.23, 0.04 * th, 0.044 * th], [-0.2, 0.04 * th, 0.044 * th], [-0.19, 0.036 * th, 0.04 * th]], (sleeve as Color).darkened(0.18), 2.1, 10)
		# A hand: palm, curled fingers and a thumb.
		_loft(el, [[-0.31, 0.021, 0.036, -0.004], [-0.285, 0.025, 0.041, -0.004], [-0.25, 0.024, 0.036, -0.002], [-0.225, 0.022, 0.028]], hands, 2.3, 10)
		if _simple:
			_loft(el, [[-0.365, 0.01, 0.026, -0.004], [-0.34, 0.013, 0.034, -0.004], [-0.3, 0.014, 0.034, -0.004]], hands, 2.3, 10)
		for fg in (0 if _simple else 4):
			var fz := 0.024 - fg * 0.019
			_loft(el, [[-0.368 + absf(fg - 1.5) * 0.007, 0.006, 0.007, fz - 0.004], [-0.345, 0.01, 0.0092, fz - 0.002], [-0.3, 0.0115, 0.0098, fz]], hands, 2.0, 6).position.x = -sx * 0.006
		_loft(el, [[-0.318, 0.006, 0.007, -0.053], [-0.295, 0.0105, 0.0115, -0.05], [-0.26, 0.012, 0.014, -0.034]], hands, 2.0, 6).position.x = -sx * 0.012
		if st.has("glow"):
			_loft(el, [[-0.232, 0.044, 0.048], [-0.225, 0.05, 0.054], [-0.195, 0.05, 0.054], [-0.188, 0.044, 0.048]], hands.lightened(0.1), 2.6, 12)
			_box(el, Vector3(0.094, 0.018, 0.102), Vector3(0, -0.21, 0), st["glow"], true)
		_shoulders.append(sh)
		_elbows.append(el)
		if side == 1:
			_grip = _node(el, Vector3(0, -0.315, -0.012))
			_grip.rotation.x = -0.6
	# Legs hang from the hips, bend at the knees.
	var leg_k: int = cloth if st.has("legs") and legs != skin else MeshKit.PLAIN
	for side in 2:
		var x := (-0.092 if side == 0 else 0.092) * fat
		var hp := _node(_body, Vector3(x, -0.05, 0))
		_loft(hp, [[-0.45, 0.047, 0.05], [-0.38, 0.055, 0.058, -0.002], [-0.24, 0.07, 0.076], [-0.1, 0.083 * fat, 0.093, 0.004], [0.0, 0.082 * fat, 0.1, 0.008], [0.06, 0.055, 0.07, 0.006]], legs, 2.15, 14, false, leg_k)
		var kn := _node(hp, Vector3(0, -0.4, 0))
		_loft(kn, [[-0.38, 0.038, 0.042, 0.004], [-0.28, 0.043, 0.05, 0.008], [-0.15, 0.056, 0.066, 0.014], [-0.05, 0.054, 0.059, 0.004], [0.0, 0.052, 0.056, -0.002], [0.045, 0.034, 0.038]], legs, 2.05, 14, false, leg_k)
		if st.has("trim"):
			_loft(kn, [[-0.08, 0.036, 0.018, -0.05], [-0.05, 0.048, 0.024, -0.052], [0.02, 0.05, 0.026, -0.05], [0.05, 0.03, 0.018, -0.044]], st["trim"], 2.8, 10)
		var boot: Color = st["boots"]
		_loft(kn, [[-0.42, 0.05, 0.064, 0.008], [-0.35, 0.052, 0.06, 0.006], [-0.26, 0.058, 0.066, 0.01], [-0.235, 0.061, 0.069, 0.01], [-0.225, 0.054, 0.06, 0.01]], boot, 2.2, 12)
		var foot := kn
		var drop_ := 0.0
		if not _simple:   # people near you roll their feet
			foot = _node(kn, Vector3(0, -LEG, 0))
			_ankles.append(foot)
			drop_ = LEG
		_loft(foot, [[-0.18, 0.03, 0.022, -0.418], [-0.155, 0.047, 0.032, -0.411], [-0.08, 0.055, 0.045, -0.4], [0.0, 0.052, 0.06, -0.386], [0.055, 0.05, 0.055, -0.39], [0.08, 0.035, 0.04, -0.4]], boot.darkened(0.04), 2.5, 12, true).position.y = drop_
		_loft(foot, [[-0.184, 0.03, 0.01, -0.441], [-0.155, 0.051, 0.011, -0.441], [-0.05, 0.058, 0.011, -0.441], [0.06, 0.053, 0.011, -0.441], [0.088, 0.034, 0.01, -0.441]], boot.darkened(0.45), 2.6, 12, true).position.y = drop_
		_hips.append(hp)
		_knees.append(kn)
	scale = Vector3(1, 1, 1) * tall


func _node(parent: Node3D, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	parent.add_child(n)
	return n


func _loft(parent: Node3D, rings: Array, c: Color, square := 2.3, sides := 10, lengthways := false, kind := MeshKit.PLAIN) -> MeshInstance3D:
	var m := MeshKit.add_loft(parent, rings if _simple else MeshKit.smooth(rings), c, Vector3.ZERO, lengthways, square, maxi(5, sides * 4 / 7) if _simple else sides)
	if kind != MeshKit.PLAIN:
		m.set_meta("kind", kind)
	return m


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
