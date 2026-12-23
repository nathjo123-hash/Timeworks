class_name CreatureModel
extends Node3D
## How every animal moves. Bodies come from Beasts, as one skin over the joints turned here.
## Faces -z with feet at y = 0 (before the creature's size scale). Feet stay planted while the body passes over
## them, back legs push off from the toe, and when nothing is happening each kind has things of its own to do.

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
	"mammoth": {"len": 1.3, "h": 0.78, "w": 0.7, "leg": 0.7, "thick": 0.24, "neck": 0.12, "tilt": 1.1,
		"head": Vector3(0.5, 0.56, 0.42), "snout": Vector3(0.24, 0.24, 0.12), "ears": "round", "tail": "thin",
		"belly": Color(0.34, 0.22, 0.14), "dark": Color(0.2, 0.14, 0.1)},
	"dragon": {"len": 1.4, "h": 0.5, "w": 0.46, "leg": 0.55, "thick": 0.16, "neck": 0.72, "tilt": 0.75,
		"head": Vector3(0.28, 0.26, 0.36), "snout": Vector3(0.18, 0.14, 0.3), "ears": "point", "tail": "dragon",
		"belly": Color(0.85, 0.62, 0.32), "dark": Color(0.25, 0.07, 0.06)},
	"horse": {"len": 1.15, "h": 0.46, "w": 0.38, "leg": 0.82, "thick": 0.11, "neck": 0.5, "tilt": 0.72,
		"head": Vector3(0.21, 0.26, 0.32), "snout": Vector3(0.14, 0.15, 0.24), "ears": "point", "tail": "hair",
		"belly": Color(0.45, 0.3, 0.2), "dark": Color(0.12, 0.09, 0.08)},
	"cow": {"len": 1.15, "h": 0.55, "w": 0.52, "leg": 0.58, "thick": 0.13, "neck": 0.24, "tilt": 1.05,
		"head": Vector3(0.28, 0.3, 0.32), "snout": Vector3(0.2, 0.17, 0.18), "ears": "long", "tail": "thin",
		"belly": Color(0.93, 0.9, 0.85), "dark": Color(0.16, 0.12, 0.1)},
	"sheep": {"len": 0.75, "h": 0.46, "w": 0.46, "leg": 0.36, "thick": 0.08, "neck": 0.14, "tilt": 0.95,
		"head": Vector3(0.19, 0.21, 0.24), "snout": Vector3(0.12, 0.12, 0.14), "ears": "long", "tail": "short",
		"belly": Color(0.94, 0.91, 0.84), "dark": Color(0.14, 0.12, 0.12)},
	"cave_bear": {"len": 1.15, "h": 0.6, "w": 0.6, "leg": 0.48, "thick": 0.19, "neck": 0.18, "tilt": 1.2,
		"head": Vector3(0.38, 0.34, 0.36), "snout": Vector3(0.2, 0.17, 0.2), "ears": "round", "tail": "short",
		"belly": Color(0.4, 0.28, 0.2), "dark": Color(0.12, 0.08, 0.06)},
}
const HOSTILE_EYES := Color(1.0, 0.35, 0.15)
const RIFT_GLOW := Color(0.75, 0.4, 1.0)
const FLINCH_TIME := 0.3
const LEAP := 0.34
## Those that rear up on their back legs before a blow. The rest crouch and spring.
const REARS := ["cave_bear", "horse", "mammoth", "dragon", "deer"]
const GRAZERS := ["deer", "boar", "horse", "cow", "sheep", "chicken"]
## When each foot sets off, as a share of a stride: back left, back right, front left, front right.
const WALK := [0.0, 0.5, 0.25, 0.75]
const TROT := [0.0, 0.5, 0.5, 1.0]
const GALLOP := [0.0, 0.13, 0.46, 0.6]
## How long each thing an animal does to pass the time takes.
const IDLES := {"shake": 1.0, "paw": 2.4, "stretch": 3.0, "yawn": 2.0, "howl": 3.8, "roar": 2.0, "sit": 8.0, "lie": 13.0,
	"call": 1.5, "scratch": 2.6, "toss": 1.5, "flap": 1.3, "preen": 2.8, "stand": 4.5, "sniff": 2.4, "trumpet": 2.8}
const HABITS := {
	"deer": ["shake", "scratch", "paw", "sniff", "lie", "call"],
	"horse": ["toss", "paw", "shake", "call", "scratch", "lie"],
	"cow": ["call", "scratch", "lie", "shake", "sniff"],
	"sheep": ["call", "shake", "lie", "sniff"],
	"boar": ["paw", "shake", "sniff", "call"],
	"chicken": ["flap", "preen", "shake", "sit", "call"],
	"dire_wolf": ["howl", "stretch", "shake", "yawn", "sit", "sniff", "lie"],
	"sabre_tooth": ["stretch", "yawn", "roar", "lie", "sit", "shake"],
	"cave_bear": ["stand", "roar", "shake", "yawn", "sit", "sniff"],
	"rift_raptor": ["roar", "shake", "sniff", "yawn", "preen"],
	"mammoth": ["trumpet", "shake", "sniff"],
	"dragon": ["roar", "flap", "yawn", "shake", "lie"],
}

## What each says: when it calls, when it is angry, when it bites and when it is hurt.
const SAYS := {
	"deer": ["bark", "snort", "snort", "bark"], "horse": ["neigh", "snort", "neigh", "neigh"], "cow": ["moo", "moo", "grunt", "moo"],
	"sheep": ["baa", "baa", "baa", "baa"], "boar": ["grunt", "growl", "grunt", "squawk"], "chicken": ["cluck", "squawk", "squawk", "squawk"],
	"dire_wolf": ["howl", "growl", "snap", "yelp"], "sabre_tooth": ["snarl", "growl", "snarl", "snarl"], "cave_bear": ["roar", "growl", "roar", "roar"],
	"rift_raptor": ["screech", "hiss", "screech", "screech"], "mammoth": ["trumpet", "trumpet", "trumpet", "trumpet"], "dragon": ["dragon", "dragon", "dragon", "dragon"],
}
## How high its voice is beside the one that was made for it.
const VOICED := {"sabre_tooth": 0.85, "boar": 0.9, "mammoth": 0.85, "deer": 1.0, "cave_bear": 0.9}

## Set by the game to hear them: func(sound, where, how loud, how high).
static var speak := Callable()

## Set while the creature rears up before an attack.
var windup := false
## Set before a wolf is built to give it a kind face.
static var tame := false

var type := ""
## Which way it is looking, from straight ahead; 0 when nothing in particular has its eye.
var look := 0.0
## 0 to 1 through falling down.
var dead := 0.0
var tame_ := false

# The joints, filled in by Beasts.
var _body: Node3D
var _loin: Node3D
var _neck: Node3D
var _head: Node3D
var _jaw: Node3D
var _lids: Node3D
var _tail: Node3D
var _tail2: Node3D
var _tail3: Node3D
var _trunk: Node3D
var _trunk2: Node3D
var _trunk3: Node3D
var _ears: Array[Node3D] = []
var _wings: Array[Node3D] = []
var _tips: Array[Node3D] = []
var _arms: Array[Node3D] = []
var _legs: Array = []         # {hip, knee, foot, a, b: lengths, h: hip to ankle, f: ankle to ground, toe, ahead, back, y, z, n}
var _body_y := 0.0
var _girth := 0.2             # how high it lies on its side

var _pelt: Pelt
var _movers: Array[int] = []
var _biped := false
var _phase := 0.0
var _pace := 0.0
var _yaw := 0.0
var _lean := 0.0
var _order := [0.0, 0.5, 0.25, 0.75]
var _lunge := 0.0
var _wind := 0.0
var _flinch := 0.0
var _graze := 0.0
var _flap := 0.0
var _head_rest := 0.0
var _grazer := false
var _low := 0.3               # the height of its belly
var _sit := Vector2(0.6, 0.2) # how far back it leans to sit, and how far down it goes
var _down_neck := -0.6        # how far neck and head turn to bring its mouth to the ground
var _down_head := -0.3
var _down_pitch := 0.0
var _down_stretch := 0.0
var _head_at := Vector3.ZERO
var _idle := ""
var _idle_t := 0.0
var _idle_w := 0.0
var _rest_for := 2.0
var _seen := 0.0              # how long it has been watching something
var _t := 0.0
var _said := false
var _form := 0
var _rng := RandomNumberGenerator.new()


## form picks between looks of the same kind: a stag or a doe, a ram or a ewe, a hen or a cockerel.
func _init(t: String, colour: Color, form := 0) -> void:
	type = t
	tame_ = tame
	_form = form
	name = "Model"
	_biped = t in ["rift_raptor", "chicken"]
	_grazer = t in GRAZERS
	_pelt = Beasts.build(self, t if Beasts.BODY.has(t) or _biped else "dire_wolf", SHAPES.get(t, SHAPES["dire_wolf"]), colour, form)
	_head_rest = _head.rotation.x
	_head_at = _head.position
	for l in _legs:
		var hip: Node3D = l["hip"]
		l["y"] = hip.position.y
		l["z"] = hip.position.z
		l["n"] = (0 if hip.position.x < 0.0 else 1) + (2 if hip.position.z < 0.0 and not _biped else 0)
	var trunk: Array = Beasts.BODY[t]["trunk"] if Beasts.BODY.has(t) else []
	_low = 0.19 if t == "chicken" else 0.72
	for r in trunk:
		_low = minf(_low, float(r[1]) - float(r[2 + 1]))
	_reach_down()
	if not trunk.is_empty():
		var seat: Array = trunk[2]
		var fore: float = absf(float(_legs[1]["z"]))
		var lean := clampf((float(seat[1]) - float(seat[3]) - 0.09) / (fore + float(seat[0])), 0.3, 0.8)
		_sit = Vector2(asin(lean), fore * lean)
	var big: float = {"chicken": 0.5, "mammoth": 2.4, "dragon": 2.3, "sheep": 1.4, "cave_bear": 1.9}.get(t, 1.6)
	_pelt.finish(AABB(Vector3(-2.2, -0.6, -2.6), Vector3(4.4, 4.2, 5.4)))
	_movers = [_pelt.number(_body), _pelt.number(_head)]
	if not Pelt.aside():
		add_child(MeshKit.shade(big))
	_rng.seed = get_instance_id()
	_t = _rng.randf() * 90.0
	_rest_for = _rng.randf_range(1.5, 7.0)


## Works out how the neck and head must turn for the mouth to touch the ground.
func _reach_down() -> void:
	var tip := Vector3(0, -0.02, -0.09)
	if Beasts.BODY.has(type):
		var nose: Array = Beasts.BODY[type]["skull"][-2]
		tip = Vector3(0, float(nose[3]) - float(nose[2]), nose[0])
	elif type == "rift_raptor":
		tip = Vector3(0, -0.05, -0.46)
	var face := -1.3
	var bird := type == "chicken"
	# A little at a time: first the neck alone, then stretching it and tipping the shoulders down as well.
	for q in 17:
		_down_pitch = -(0.8 if bird else 0.24) * q / 10.0
		_down_stretch = (0.5 if bird else 0.36) * q / 10.0
		var at := _body.position + Basis(Vector3.RIGHT, _down_pitch) * _neck.position
		_down_neck = 0.0
		while _down_neck > -2.0:
			var head_at := at + Basis(Vector3.RIGHT, _down_pitch + _down_neck) * _head.position * (1.0 + _down_stretch)
			if (head_at + Basis(Vector3.RIGHT, face) * tip).y < 0.04:
				_down_head = face - _down_neck - _down_pitch - _head_rest
				return
			_down_neck -= 0.04
	_down_head = face - _down_neck - _down_pitch - _head_rest


## The spring forward when the bite lands.
func lunge() -> void:
	_lunge = LEAP
	say(2)


## Struck: shies back for a moment.
func flinch() -> void:
	_flinch = FLINCH_TIME
	say(3)


## Starts one of its habits now (see IDLES).
func act(what: String) -> void:
	_idle = what
	_idle_t = 0.0
	_said = false


## Makes one of its noises: 0 a call, 1 angry, 2 a bite, 3 hurt.
func say(which: int, loud := 1.0) -> void:
	if SAYS.has(type):
		var word: String = SAYS[type][which]
		if type == "chicken" and which == 0 and _form % 3 == 1:
			word = "crow"
		sound(word, loud)


func sound(word: String, loud := 1.0, high := 1.0) -> void:
	if speak.is_valid() and is_inside_tree():
		# The big are deep and the young are high.
		speak.call(word, global_position + Vector3(0, 1, 0), loud, high * float(VOICED.get(type, 1.0)) / pow(clampf(scale.y, 0.3, 3.0), 0.35))


func _choose(delta: float, still: float) -> void:
	var busy := still < 0.95 or windup or _lunge > 0.0 or _flinch > 0.0 or dead > 0.0
	if _idle != "":
		_idle_t += delta
		var long: float = IDLES[_idle]
		if busy or _idle_t > long:
			_idle_w = move_toward(_idle_w, 0.0, delta * (5.0 if busy else 2.2))
			if _idle_w <= 0.0:
				_idle = ""
				_rest_for = _rng.randf_range(2.5, 8.0)
		else:
			_idle_w = move_toward(_idle_w, 1.0, delta * (4.0 if long < 3.5 else 1.6))
		return
	if busy or _graze > 0.0:
		return
	_rest_for -= delta
	if _rest_for <= 0.0:
		var can: Array = HABITS.get(type, ["shake"])
		act(can[_rng.randi() % can.size()])


## speed is how fast it is really travelling: the feet stay planted while the body passes over them.
func animate(delta: float, speed: float) -> void:
	speed /= maxf(scale.y, 0.1)
	_t += delta
	var t := _t
	var k := 1.0 - exp(-SMOOTH * delta)
	var leg_k := 1.0 - exp(-46.0 * delta)
	_pace = lerpf(_pace, speed, clampf(delta * 9.0, 0.0, 1.0))
	var spin := clampf(angle_difference(_yaw, rotation.y) / maxf(delta, 0.001), -7.0, 7.0)
	_yaw = rotation.y
	_lean = lerpf(_lean, clampf(spin * _pace * 0.012, -0.24, 0.24), clampf(delta * 7.0, 0.0, 1.0))
	var long: float = _legs[0]["h"] + _legs[0]["f"]
	var moving := clampf(_pace * 2.0, 0.0, 1.0)
	var run := smoothstep(2.2, 5.0, _pace / sqrt(long / 0.6))          # small legs break into a run sooner
	var trot := smoothstep(0.9, 1.9, _pace / sqrt(long / 0.6))
	var down := lerpf(lerpf(0.64, 0.5, trot), 0.36, run)
	var reach := long * lerpf(0.34, 0.68, clampf(_pace / 6.0, 0.0, 1.0))
	var cycle := clampf(_pace * down / (2.0 * reach), 0.0, 4.0)
	var was := _phase
	_phase = fposmod(_phase + delta * cycle, 1.0)
	if type in ["horse", "cow", "deer", "mammoth"] and _pace > 1.0 and speak.is_valid():
		for i in 4:         # each foot as it lands
			if fposmod(_phase + _order[i], 1.0) < fposmod(was + _order[i], 1.0):
				sound("thud" if type == "mammoth" else "hoof", (0.16 if type != "mammoth" else 0.6) + 0.3 * clampf(_pace / 7.0, 0.0, 1.0))
	var stride := minf(reach, _pace * down / maxf(2.0 * cycle, 0.01)) * moving
	var high := long * lerpf(0.13, 0.3, run) * moving
	# A walk, a trot and a gallop each have their own order of feet, and slide from one to the next.
	var order: Array = [0.0, 0.5] if _biped else (GALLOP if run > 0.5 else (TROT if trot > 0.5 else WALK))
	for i in order.size():
		_order[i] = move_toward(_order[i], order[i], delta * 1.6)
	var beat := _phase * TAU
	var still := 1.0 - moving
	_choose(delta, still)

	# Everything below adds to these; the joints are turned at the end.
	var pitch := 0.0
	var drop := long * lerpf(0.032, 0.07, run) * moving
	var ahead := 0.0
	var roll := 0.0
	var head := _head_rest
	var neck := 0.0
	var turn := 0.0
	var tilt := 0.0               # head cocked to one side
	var jaw := 0.0
	var shut := 0.0               # eyelids: 0 open, 1 closed
	var ears := 0.0               # back is more
	var lift := 0.0               # tail
	var wag := 0.0
	var tuck := 0.0               # forefeet off the ground
	var fold := 0.0               # legs folded under it
	var fold_back := 0.0
	var scrape := 0.0
	var beatup := 0.0             # wings
	var curl := 0.0               # mammoth's trunk
	var arms := 0.0
	var reaching := 0.0           # neck stretched to the ground
	var gallop := run if not _biped else 0.0

	# Moving.
	pitch += sin(beat + 0.9) * 0.12 * gallop
	drop -= sin(beat * (1.0 if gallop > 0.5 else 2.0) + 2.2) * long * lerpf(0.016, 0.07, gallop) * moving
	roll += sin(beat) * 0.035 * (1.0 - run) * moving
	head += -sin(beat + 0.9) * 0.14 * gallop
	neck += (sin(beat * 2.0 + 0.4) * 0.05 * (1.0 - gallop) - sin(beat + 0.5) * 0.09 * gallop) * moving
	ears += 0.45 * run
	lift += 0.5 * run
	if type in ["dire_wolf", "sabre_tooth", "cave_bear", "boar"]:      # hunters carry their heads low as they come
		neck -= 0.2 * run + 0.06 * moving
		head += 0.16 * run
	elif type == "horse":
		neck -= 0.22 * run
		head += 0.2 * run
	if _biped:
		roll *= 1.6
		neck += sin(beat * 2.0 + 0.6) * (0.34 if type == "chicken" else 0.07) * moving
		head -= sin(beat * 2.0 + 0.6) * (0.34 if type == "chicken" else 0.05) * moving

	# Standing: breathing, ears and tail never quite still, the odd blink.
	var breath := sin(t * 1.7)
	drop += breath * 0.006 * still
	neck += (breath * 0.012 + sin(t * 0.6) * 0.03) * still
	if fposmod(t, 3.9) < 0.15 or fposmod(t + 1.1, 9.7) < 0.14:
		shut = 1.0
	turn = sin(t * 0.37) * smoothstep(0.2, 0.7, sin(t * 0.23)) * 0.55 * still
	_seen = _seen + delta if look != 0.0 else 0.0
	var hunts := not _grazer and not tame_
	var watching := look != 0.0 and (hunts or fposmod(_seen, 9.0) < 3.2)
	if watching:         # something has its attention
		turn = clampf(look, -0.9, 0.9)
		if _grazer:
			neck += 0.16
			ears -= 0.25
	var grazing := _grazer and still > 0.9 and not watching and _idle == "" and sin(t * 0.4) > 0.1
	var startled := windup or _lunge > 0.0 or _flinch > 0.0 or dead > 0.0 or run > 0.2
	_graze = move_toward(_graze, 1.0 if grazing and not startled else 0.0, delta * (6.0 if startled else (1.1 if type != "chicken" else 2.4)))
	if _graze > 0.0:     # head down, tearing at the grass
		var g := smoothstep(0.0, 1.0, _graze)
		if type == "chicken":     # up to look, then peck, peck
			var peck := pow(maxf(0.0, sin(t * 7.0)), 2.0) * float(sin(t * 1.3) > -0.4)
			neck += _down_neck * g * (0.5 + 0.5 * peck)
			head += _down_head * g * (0.5 + 0.5 * peck)
			pitch += _down_pitch * g
			reaching = g * (0.5 + 0.5 * peck)
			jaw += 0.2 * peck
		else:
			var tear := sin(t * 1.9)
			neck += (_down_neck + 0.06 + 0.03 * tear) * g
			head += (_down_head + sin(t * 1.9 + 1.0) * 0.07) * g
			pitch += _down_pitch * g
			reaching = g
			jaw += maxf(0.0, sin(t * 7.5)) * 0.16 * g
		turn *= 1.0 - g
	elif _grazer and still > 0.9 and _idle == "" and type != "chicken":
		jaw += maxf(0.0, sin(t * 6.5)) * 0.09 * smoothstep(-0.2, 0.3, sin(t * 0.31))     # chewing it over

	# Things it does to pass the time.
	if _idle != "":
		var w := smoothstep(0.0, 1.0, _idle_w)
		var it := _idle_t
		var u := it / float(IDLES[_idle])
		if not _said and u > 0.07:
			_said = true
			match _idle:
				"howl", "roar", "call", "trumpet":
					say(0, 0.8)
				"toss":
					sound("snort", 0.6)
				"flap":
					sound("flutter", 0.6)
				"stand", "yawn":
					if not _grazer:
						sound("growl", 0.4, 0.85)
		match _idle:
			"shake":
				var q := sin(it * 34.0) * w
				roll += q * 0.075
				tilt += sin(it * 34.0 - 0.9) * 0.3 * w
				ears += q * 0.6
				wag += sin(it * 34.0 - 2.0) * 0.3 * w
				shut = maxf(shut, w * 0.7)
			"paw":
				scrape = w
				neck -= 0.25 * w
				head -= 0.1 * w
			"stretch":
				var bow := sin(clampf(u * 1.15, 0.0, 1.0) * PI) * w
				pitch -= 0.3 * bow
				ahead += long * 0.22 * bow
				drop += long * 0.12 * bow
				neck += 0.42 * bow
				head += 0.1 * bow
				lift += 0.8 * bow
				jaw += 0.75 * smoothstep(0.35, 0.55, u) * smoothstep(0.85, 0.65, u) * w
				shut = maxf(shut, bow * 0.8)
			"yawn":
				var wide := smoothstep(0.1, 0.4, u) * smoothstep(0.95, 0.7, u) * w
				jaw += 0.85 * wide
				head += 0.32 * wide
				ears += 0.6 * wide
				shut = maxf(shut, wide)
			"howl":
				var up := smoothstep(0.0, 0.18, u) * smoothstep(1.0, 0.85, u) * w
				neck += 0.5 * up
				head += (0.72 + sin(it * 5.0) * 0.03) * up
				jaw += (0.3 + sin(it * 9.0) * 0.03) * up
				ears += 0.7 * up
				shut = maxf(shut, up)
				lift -= 0.2 * up
			"roar", "call", "trumpet":
				var loud := smoothstep(0.08, 0.28, u) * smoothstep(1.0, 0.72, u) * w
				var deep := _idle != "call"
				neck += (0.12 if deep else 0.26) * loud
				head += (0.3 if deep else 0.2) * loud
				jaw += ((0.75 if deep else 0.32) + sin(it * 31.0) * 0.04) * loud
				turn += sin(it * 3.0) * 0.3 * loud * float(deep)
				ears += 0.5 * loud * float(deep)
				drop += sin(it * 40.0) * 0.004 * loud
				lift += 0.25 * loud
				arms += 0.6 * loud
				curl += 1.0 * loud
				beatup += 0.5 * loud
			"sit":
				if type == "chicken":
					fold = w
					drop += (_low - 0.02) * w
				else:
					pitch += _sit.x * w          # haunches on the ground, forelegs straight
					fold_back = w
					drop += _sit.y * w
					ahead -= long * 0.12 * w
					neck -= _sit.x * 0.5 * w
					head -= _sit.x * 0.42 * w
					lift += 1.6 * w
				turn += sin(it * 0.9) * 0.35 * w
			"lie":
				fold = w
				drop += (_low - 0.02 - 0.3 * float(SHAPES[type]["thick"])) * w
				roll += 0.05 * w
				neck += (_down_neck * 0.35 * smoothstep(0.3, 0.5, u) * smoothstep(0.92, 0.82, u)) * w
				shut = maxf(shut, smoothstep(0.38, 0.5, u) * smoothstep(0.88, 0.8, u) * w)
				turn *= 1.0 - w
			"scratch", "preen":     # nose round to its own flank
				var side := 1.0 if int(_rest_for * 100.0) % 2 == 0 else -1.0
				turn += side * 1.9 * w
				neck -= (0.25 if _idle == "scratch" else 0.45) * w
				head -= (0.3 + sin(it * 17.0) * 0.1) * w
				jaw += maxf(0.0, sin(it * 17.0)) * 0.15 * w
			"toss":
				neck += sin(it * 9.0) * 0.2 * w
				head += sin(it * 9.0 - 0.7) * 0.32 * w
				ears += 0.3 * w
			"flap":
				beatup += w
				pitch += 0.32 * w
				drop -= long * 0.08 * w
				neck += 0.25 * w
			"stand":       # up on its back legs to smell the air
				var up := smoothstep(0.0, 0.2, u) * smoothstep(1.0, 0.82, u) * w
				pitch += 0.95 * up
				tuck = up * 0.75
				drop -= long * 0.16 * up
				ahead += long * 0.3 * up
				neck -= 0.45 * up
				head += (-0.15 + sin(it * 7.0) * 0.05) * up
				turn += sin(it * 1.7) * 0.5 * up
			"sniff":
				neck += (_down_neck * 0.8) * w
				pitch += _down_pitch * 0.7 * w
				reaching = 0.7 * w
				head += (_down_head * 0.75 + sin(it * 13.0) * 0.05) * w
				turn += sin(it * 1.8) * 0.4 * w
				ears -= 0.2 * w

	# Fighting.
	var rears := type in REARS
	if windup and _wind == 0.0:
		say(1, 0.9)
	_wind = move_toward(_wind, 1.0 if windup else 0.0, delta * (4.5 if windup else 7.0))
	if _wind > 0.0:
		var w := smoothstep(0.0, 1.0, _wind)
		ears += 0.8 * w
		jaw += (0.34 + sin(t * 27.0) * 0.03) * w * float(type not in ["deer", "sheep", "chicken"])
		shut = maxf(0.3 * w, shut * (1.0 - w))
		arms += 0.7 * w
		curl += w
		beatup += 0.8 * w
		if rears:        # up on the back legs, forefeet pawing
			pitch += 0.62 * w
			drop -= long * 0.1 * w
			tuck = maxf(tuck, w)
			head -= 0.42 * w
		else:            # sinking back on its haunches, eyes on you
			drop += long * 0.24 * w
			pitch += 0.08 * w
			ahead += long * 0.2 * w
			neck -= 0.3 * w
			head += 0.28 * w
			lift += 0.3 * w
			wag += sin(t * 11.0) * 0.25 * w
			roll += sin(t * 16.0) * 0.016 * w
	if _lunge > 0.0:
		_lunge = maxf(0.0, _lunge - delta)
		var u := 1.0 - _lunge / LEAP
		var out := sin(u * PI)
		ahead -= long * (0.85 if not rears else 0.45) * out
		drop -= long * (0.3 if not rears else -0.12) * out
		pitch += lerpf(0.28, -0.34, u) * out
		neck += (0.2 if not rears else 0.05) * out
		head += lerpf(-0.1, 0.25, u) * out
		jaw += smoothstep(0.0, 0.3, u) * smoothstep(0.72, 0.55, u) * 0.95 * float(type != "horse")       # jaws wide, then shut
		ears += 0.8 * out
		arms += 1.2 * out
		lift += 0.6 * out
		k = maxf(k, 0.55)
	if _flinch > 0.0:
		_flinch = maxf(0.0, _flinch - delta)
		var f := sin(_flinch / FLINCH_TIME * PI)
		pitch += 0.13 * f
		ahead += long * 0.2 * f
		drop += long * 0.1 * f
		head -= 0.25 * f
		tilt += 0.4 * f
		turn += 0.5 * f
		jaw += 0.4 * f
		shut = maxf(shut, f)
		ears += 0.8 * f
		k = maxf(k, 0.5)
	var limp := 0.0
	if dead > 0.0:       # legs give way, and over on its side
		var folded := smoothstep(0.0, 0.4, dead)
		var over := smoothstep(0.25, 0.9, dead)
		over *= over
		limp = over
		fold = folded * 0.6
		drop = (_low * 0.75) * folded * (1.0 - over) + (_body_y - _girth) * over
		roll = PI * 0.5 * over
		pitch = 0.0
		ahead = 0.0
		head = lerpf(head, _head_rest + 0.25, over)
		neck = -0.3 * over
		turn = 0.0
		jaw = 0.22 * over
		shut = over
		ears = 0.3
		lift = 0.0
		wag = 0.0
		tuck = 0.0
		scrape = 0.0
		_lean = 0.0
		k = maxf(k, 0.4)

	# Body, neck and head.
	_body.rotation.x = lerp_angle(_body.rotation.x, pitch, k)
	_body.rotation.z = lerp_angle(_body.rotation.z, roll + _lean, k)
	_body.position = Vector3(lerpf(_body.position.x, -_lean * long, k), lerpf(_body.position.y, _body_y - drop, leg_k), lerpf(_body.position.z, ahead, k))
	_loin.rotation.x = lerp_angle(_loin.rotation.x, cos(beat + 0.3) * 0.15 * gallop, k)       # the back folds and opens
	_loin.rotation.y = lerp_angle(_loin.rotation.y, clampf(-_lean * 1.3, -0.25, 0.25) + sin(beat) * 0.05 * moving * (1.0 - run), k)
	_neck.rotation.x = lerp_angle(_neck.rotation.x, neck, k * 0.6)
	_neck.rotation.y = lerp_angle(_neck.rotation.y, turn * 0.5 + _lean * 0.8, k * 0.35)
	_head.rotation.x = lerp_angle(_head.rotation.x, head, k * 0.8)
	_head.position = _head.position.lerp(_head_at * (1.0 + _down_stretch * reaching), k)
	_head.rotation.y = lerp_angle(_head.rotation.y, turn * 0.6, k * 0.35)
	_head.rotation.z = lerp_angle(_head.rotation.z, tilt, k)
	_jaw.rotation.x = lerp_angle(_jaw.rotation.x, -clampf(jaw, 0.0, 1.0), maxf(k, 0.4))
	_lids.rotation.x = lerp_angle(_lids.rotation.x, lerpf(1.0, -0.6, shut), maxf(k, 0.45))
	for i in _ears.size():
		var side := -1.0 if i == 0 else 1.0
		var twitch := smoothstep(0.93, 0.99, sin(t * (1.13 + 0.2 * i) + i * 2.0)) * sin(t * 31.0) * 0.45
		var swing := sin(beat * 2.0 - 0.8) * 0.12 * moving
		if type == "mammoth":      # great ears that fan
			_ears[i].rotation = Vector3(0.0, side * (0.2 + sin(t * 1.3) * 0.18 + 0.7 * curl), 0.0)
		else:
			_ears[i].rotation.x = lerp_angle(_ears[i].rotation.x, clampf(ears, -0.3, 1.1) + twitch + swing, k)
			_ears[i].rotation.y = lerp_angle(_ears[i].rotation.y, twitch * side * 0.8, k)
			_ears[i].rotation.z = lerp_angle(_ears[i].rotation.z, -side * (0.25 * clampf(ears, 0.0, 1.0) + swing * 0.6), k)
	for i in _arms.size():
		_arms[i].rotation.x = lerp_angle(_arms[i].rotation.x, 0.5 - 0.2 * run + 0.7 * arms + sin(t * 2.1 + i) * 0.05 + sin(beat * 2.0 + i) * 0.1 * moving, k)

	# Wings.
	if not _wings.is_empty():
		var busy := beatup > 0.1 or (run > 0.3 and type == "dragon") or _lunge > 0.0
		_flap = fposmod(_flap + delta * ((26.0 if busy else 1.4) if type == "chicken" else (4.6 if busy else 0.8)), TAU)
		for i in _wings.size():
			var side := -1.0 if i == 0 else 1.0
			if type == "chicken":
				_wings[i].rotation.z = lerp_angle(_wings[i].rotation.z, side * ((0.9 + sin(_flap) * 0.8) * clampf(beatup, 0.0, 1.0) + 0.1 * run), maxf(k, 0.5))
				_wings[i].rotation.y = lerp_angle(_wings[i].rotation.y, side * (0.6 * clampf(beatup, 0.0, 1.0)), k)
				continue
			var size := 0.62 if busy else 0.08
			_wings[i].rotation.z = lerp_angle(_wings[i].rotation.z, side * (0.5 + sin(_flap) * size) if dead == 0.0 else side * 1.4, k)
			_tips[i].rotation.z = lerp_angle(_tips[i].rotation.z, side * (-0.15 + sin(_flap - 0.95) * size * 1.1) if dead == 0.0 else 0.0, k)   # the tips follow late
			_tips[i].rotation.y = lerp_angle(_tips[i].rotation.y, -side * (0.55 if busy else 1.15), k * 0.4)      # half folded at rest
	if _trunk != null:
		var sway := sin(t * 0.9)
		_trunk.rotation = Vector3(sway * 0.08 + 0.75 * curl, 0.0, sin(t * 0.7) * 0.08 + sin(beat) * 0.07 * moving)
		_trunk2.rotation = Vector3(sin(t * 0.9 - 0.7) * 0.12 + 0.6 * curl, 0.0, sin(t * 0.7 - 0.8) * 0.12 + sin(beat - 0.6) * 0.1 * moving)
		_trunk3.rotation = Vector3(0.25 + sin(t * 0.9 - 1.4) * 0.22 + 0.7 * curl, 0.0, sin(t * 0.7 - 1.6) * 0.16)
	_step_legs(delta, t, down, stride, high, tuck, fold, fold_back, limp, scrape, k, leg_k)
	_swing_tail(t, beat, run, still, lift, wag, k)
	_pelt.follow(_movers)


func _step_legs(_delta: float, t: float, down: float, stride: float, high: float, tuck: float, fold: float, fold_back: float, limp: float, scrape: float, k: float, leg_k: float) -> void:
	var th := _body.rotation.x
	var cs := cos(th)
	var sn := sin(th)
	for i in _legs.size():
		var l: Dictionary = _legs[i]
		var a: float = l["a"]
		var b: float = l["b"]
		var f: float = l["f"]
		var toe: float = l["toe"]
		var y: float = l["y"]
		var z: float = l["z"]
		var back: bool = l["back"]
		var foot := Limbs.step(_phase + _order[l["n"]], down, 0.85)
		# Where the toe is, from the hip: how far in front and how far below, once the body has moved and tipped.
		var front: float = float(l["ahead"]) + toe + foot.x * stride + _body.position.z + z * (cs - 1.0) + y * sn
		var under: float = float(l["h"]) + f + (_body.position.y - _body_y) + y * (cs - 1.0) - z * sn - foot.y * high
		var flat := -foot.y * (0.75 if back else 1.0) * clampf(stride * 4.0, 0.0, 1.0)      # toes trail as it swings through
		if scrape > 0.0 and int(l["n"]) == 2:
			var c := t * 5.0
			front += (0.1 + cos(c) * 0.13) * scrape
			under -= maxf(0.0, sin(c)) * 0.1 * scrape
			flat -= maxf(0.0, sin(c)) * 0.8 * scrape
		var tucked := maxf(fold, fold_back) if back or _biped else fold
		if tucked > 0.0:     # shins flat along the ground
			flat = lerpf(flat, 1.3 if back or _biped else -1.35, tucked)
			front += (f * 0.55 if back or _biped else -f * 0.3) * tucked
			under -= 0.03 * tucked
		var fs := sin(flat)
		var fc := cos(flat)
		var x := front - (f * fs + toe * fc)
		var d := under - (f * fc - toe * fs)
		var most := (a + b) * 0.992
		if foot.y == 0.0 and tucked < 0.5:       # too far for the leg: up on its toes
			for go in 2:
				var far := sqrt(x * x + d * d)
				if far <= most:
					break
				var by := clampf((far - most) / maxf(f * absf(x) / far + toe * 0.3, 0.03), 0.0, 0.7)
				flat = clampf(flat + (by if x > 0.0 else -by), -1.15, 0.4)
				fs = sin(flat)
				fc = cos(flat)
				x = front - (f * fs + toe * fc)
				d = under - (f * fc - toe * fs)
		var want := Limbs.leg(a, b, x, maxf(d, 0.02), 1.0)
		var ankle := flat - want.x - want.y
		if tuck > 0.0 and not back:
			var paw := sin(t * 9.0 + float(i) * 2.4) * 0.3
			want = want.lerp(Vector2(1.1 + paw + th, -1.7 - paw * 0.6), tuck)
			ankle = lerpf(ankle, -0.7, tuck)
		if limp > 0.0:
			want = want.lerp(Vector2(0.45 + 0.12 * i, -0.75), limp)
			ankle = lerpf(ankle, 0.25 if back else -0.4, limp)
		var hip: Node3D = l["hip"]
		_turn(hip, want.x - th, leg_k)
		_turn(l["knee"], want.y, leg_k)
		_turn(l["foot"], ankle, leg_k)
		hip.rotation.z = lerpf(hip.rotation.z, -_body.rotation.z if dead == 0.0 else 0.0, k)


func _swing_tail(t: float, beat: float, run: float, still: float, lift: float, wag: float, k: float) -> void:
	if _tail == null:
		return
	var fast := clampf(_pace / 4.0, 0.0, 1.0)
	var side := sin(t * lerpf(1.7, 6.0, fast)) * lerpf(0.12, 0.2, fast) + wag
	var late := sin(t * lerpf(1.7, 6.0, fast) - 0.9) * lerpf(0.16, 0.24, fast) + wag * 0.8
	var last := sin(t * lerpf(1.7, 6.0, fast) - 1.8) * lerpf(0.2, 0.28, fast) + wag * 0.8
	if type in ["horse", "cow", "mammoth"]:      # a swish at the flies
		var swish := smoothstep(0.55, 0.9, sin(t * 0.83)) * still * sin(t * 6.5) * 0.7
		side += swish
		late += smoothstep(0.55, 0.9, sin(t * 0.83 - 0.2)) * still * sin(t * 6.5 - 0.8) * 0.7
	elif type in ["deer", "sheep"]:
		side += smoothstep(0.8, 0.95, sin(t * 0.9)) * sin(t * 26.0) * 0.5
	if tame_ and still > 0.5 and _idle != "lie":
		side += sin(t * 9.0) * 0.5
		late += sin(t * 9.0 - 0.8) * 0.4
	var limp := float(dead > 0.3)
	# A tail streams out behind when it runs. Positive lift raises it.
	var up := -lift * (0.9 if type in ["horse", "deer"] else 0.45) + sin(beat * 2.0) * 0.1 * run + sin(t * 0.8) * 0.05
	_tail.rotation = Vector3(lerp_angle(_tail.rotation.x, up * (1.0 - limp), k), lerp_angle(_tail.rotation.y, (side - _lean * 1.6) * (1.0 - limp), k), 0.0)
	if _tail2 != null:
		var up2 := -lift * 0.3 + sin(beat * 2.0 - 0.9) * 0.14 * run + sin(t * 0.8 - 0.7) * 0.06
		_tail2.rotation = Vector3(lerp_angle(_tail2.rotation.x, up2, k), lerp_angle(_tail2.rotation.y, (late - _lean) * (1.0 - limp), k), 0.0)
		_tail3.rotation = Vector3(lerp_angle(_tail3.rotation.x, -lift * 0.2 + sin(beat * 2.0 - 1.8) * 0.18 * run + sin(t * 0.8 - 1.4) * 0.08, k), lerp_angle(_tail3.rotation.y, (last - _lean) * (1.0 - limp), k), 0.0)


## Up and down (metres) and rocking (radians) at the saddle, for whoever is riding.
func jog() -> Vector2:
	return Vector2(_body.position.y - _body_y, _body.rotation.x)


func _turn(n: Node3D, x: float, k: float) -> void:
	n.rotation.x = lerp_angle(n.rotation.x, x, k)
