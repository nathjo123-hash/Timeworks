class_name Voices
extends RefCounted
## What the animals (and the odd machine) sound like, made from maths like every other sound here. Each voice is a
## buzzing throat, some breath, and a mouth that shapes it. They are all worked out on a worker thread as the game
## starts; until one is ready it simply isn't heard.

const RATE := 22050
## length; pitch, mouth and loud: [time 0 to 1, value]; wob: [how fast, how wide]; rasp: [how fast, how deep];
## breath: share of noise; dull: 0 bright to 1 dark; forms: [shut Hz, open Hz, width, gain].
const VOICES := {
	"howl": {"len": 3.3, "pitch": [[0, 270], [.12, 430], [.3, 540], [.62, 520], [.85, 430], [1, 330]], "mouth": [[0, .1], [.2, .7], [.8, .6], [1, 0]], "loud": [[0, 0], [.12, .7], [.4, 1], [.75, .8], [1, 0]],
		"wob": [5.2, .012], "rasp": [0, 0], "breath": .05, "dull": .8, "forms": [[380, 620, 160, 1.0], [900, 1150, 220, .5], [2300, 2500, 400, .12]]},
	"growl": {"len": 1.1, "pitch": [[0, 74], [.5, 88], [1, 70]], "mouth": [[0, .2], [1, .4]], "loud": [[0, 0], [.15, 1], [.8, .9], [1, 0]],
		"wob": [9.0, .05], "rasp": [27.0, .75], "breath": .45, "dull": .45, "forms": [[320, 420, 120, 1.0], [880, 1000, 200, .7], [1900, 2100, 400, .3]]},
	"snap": {"len": .34, "pitch": [[0, 170], [.3, 260], [1, 110]], "mouth": [[0, 1], [.5, .8], [1, 0]], "loud": [[0, 0], [.06, 1], [.4, .7], [1, 0]],
		"wob": [0, 0], "rasp": [46.0, .6], "breath": .5, "dull": .2, "forms": [[450, 800, 180, 1.0], [1300, 1600, 260, .8], [2600, 2900, 400, .4]]},
	"yelp": {"len": .3, "pitch": [[0, 620], [.25, 980], [1, 480]], "mouth": [[0, .6], [1, .1]], "loud": [[0, 0], [.08, 1], [.5, .6], [1, 0]],
		"wob": [0, 0], "rasp": [0, 0], "breath": .12, "dull": .4, "forms": [[800, 1100, 220, 1.0], [2000, 2300, 300, .5]]},
	"moo": {"len": 1.9, "pitch": [[0, 118], [.25, 150], [.7, 158], [1, 112]], "mouth": [[0, 0], [.22, .15], [.45, 1], [.85, .7], [1, 0]], "loud": [[0, 0], [.1, .6], [.4, 1], [.8, .8], [1, 0]],
		"wob": [4.0, .008], "rasp": [31.0, .12], "breath": .06, "dull": .55, "forms": [[230, 520, 110, 1.0], [700, 980, 170, .65], [2100, 2300, 350, .16]]},
	"baa": {"len": 1.05, "pitch": [[0, 330], [.2, 372], [.8, 340], [1, 290]], "mouth": [[0, .2], [.2, 1], [.9, .8], [1, .1]], "loud": [[0, 0], [.08, 1], [.75, .8], [1, 0]],
		"wob": [8.5, .045], "rasp": [8.5, .55], "breath": .1, "dull": .25, "forms": [[520, 760, 140, 1.0], [1500, 1750, 220, .75], [2600, 2800, 350, .45]]},
	"neigh": {"len": 1.9, "pitch": [[0, 760], [.12, 1180], [.45, 1000], [.8, 620], [1, 300]], "mouth": [[0, .5], [.2, 1], [.8, .6], [1, 0]], "loud": [[0, 0], [.07, 1], [.5, .85], [.85, .5], [1, 0]],
		"wob": [11.0, .085], "rasp": [11.0, .5], "breath": .22, "dull": .35, "forms": [[900, 1200, 260, 1.0], [2100, 2500, 380, .6], [3400, 3700, 500, .25]]},
	"snort": {"len": .62, "pitch": [[0, 60], [1, 48]], "mouth": [[0, .5], [1, .3]], "loud": [[0, 0], [.08, 1], [.45, .6], [1, 0]],
		"wob": [0, 0], "rasp": [23.0, .8], "breath": .93, "dull": .3, "forms": [[500, 700, 380, 1.0], [1500, 1700, 600, .55]]},
	"cluck": {"len": .95, "pitch": [[0, 420], [.09, 560], [.13, 430], [.36, 430], [.44, 580], [.49, 430], [.68, 450], [.8, 640], [.88, 440], [1, 430]], "mouth": [[0, .3], [1, .5]],
		"loud": [[0, 0], [.03, 1], [.13, 0], [.36, 0], [.39, 1], [.49, 0], [.68, 0], [.72, 1], [.9, 0], [1, 0]], "wob": [0, 0], "rasp": [38.0, .25], "breath": .12, "dull": .35, "forms": [[900, 1150, 240, 1.0], [2300, 2600, 380, .5]]},
	"squawk": {"len": .8, "pitch": [[0, 480], [.2, 520], [.34, 980], [.6, 1080], [1, 640]], "mouth": [[0, .2], [.35, 1], [1, .3]], "loud": [[0, 0], [.04, .7], [.2, .35], [.34, 1], [.75, .7], [1, 0]],
		"wob": [0, 0], "rasp": [60.0, .4], "breath": .22, "dull": .15, "forms": [[1000, 1500, 300, 1.0], [2600, 3000, 450, .7]]},
	"crow": {"len": 2.3, "pitch": [[0, 520], [.08, 640], [.12, 560], [.16, 780], [.27, 800], [.3, 700], [.34, 930], [.72, 960], [.88, 760], [1, 520]], "mouth": [[0, .3], [.35, 1], [.8, .8], [1, .2]],
		"loud": [[0, 0], [.03, .8], [.12, .1], [.16, .9], [.28, .15], [.34, 1], [.8, .85], [1, 0]], "wob": [0, 0], "rasp": [52.0, .22], "breath": .1, "dull": .2, "forms": [[1000, 1400, 280, 1.0], [2500, 2900, 420, .7]]},
	"grunt": {"len": .5, "pitch": [[0, 92], [.3, 128], [1, 78]], "mouth": [[0, .2], [.3, .6], [1, 0]], "loud": [[0, 0], [.1, 1], [.5, .5], [.62, .9], [1, 0]],
		"wob": [0, 0], "rasp": [36.0, .7], "breath": .35, "dull": .4, "forms": [[380, 560, 130, 1.0], [1150, 1400, 240, .6]]},
	"roar": {"len": 2.0, "pitch": [[0, 78], [.2, 128], [.55, 112], [1, 58]], "mouth": [[0, .1], [.2, 1], [.7, .8], [1, .1]], "loud": [[0, 0], [.14, .9], [.35, 1], [.7, .7], [1, 0]],
		"wob": [6.0, .04], "rasp": [33.0, .6], "breath": .5, "dull": .4, "forms": [[330, 620, 150, 1.0], [900, 1200, 240, .8], [2300, 2600, 450, .35]]},
	"snarl": {"len": 1.6, "pitch": [[0, 130], [.25, 230], [.6, 190], [1, 90]], "mouth": [[0, .2], [.25, 1], [.8, .7], [1, .1]], "loud": [[0, 0], [.1, 1], [.6, .8], [1, 0]],
		"wob": [7.0, .05], "rasp": [41.0, .7], "breath": .42, "dull": .2, "forms": [[480, 850, 190, 1.0], [1400, 1750, 280, .8], [2900, 3200, 500, .45]]},
	"screech": {"len": 1.2, "pitch": [[0, 700], [.18, 1500], [.5, 1750], [.8, 1250], [1, 500]], "mouth": [[0, .3], [.2, 1], [1, .3]], "loud": [[0, 0], [.08, 1], [.6, .9], [1, 0]],
		"wob": [19.0, .06], "rasp": [71.0, .55], "breath": .3, "dull": .1, "forms": [[1300, 1900, 350, 1.0], [2900, 3500, 500, .8], [500, 700, 200, .4]]},
	"trumpet": {"len": 2.0, "pitch": [[0, 260], [.12, 520], [.3, 690], [.7, 720], [.9, 560], [1, 380]], "mouth": [[0, .1], [.25, 1], [.8, .9], [1, .2]], "loud": [[0, 0], [.1, .8], [.3, 1], [.8, .8], [1, 0]],
		"wob": [6.5, .02], "rasp": [54.0, .3], "breath": .14, "dull": .12, "forms": [[700, 1000, 240, 1.0], [1700, 2100, 320, .9], [3000, 3400, 500, .5]]},
	"dragon": {"len": 2.6, "pitch": [[0, 52], [.2, 98], [.5, 84], [1, 40]], "mouth": [[0, .1], [.2, 1], [.75, .9], [1, .1]], "loud": [[0, 0], [.15, .8], [.35, 1], [.75, .75], [1, 0]],
		"wob": [5.0, .05], "rasp": [24.0, .6], "breath": .62, "dull": .3, "forms": [[260, 520, 140, 1.0], [800, 1100, 260, .9], [2600, 3200, 700, .4]]},
	"bark": {"len": .42, "pitch": [[0, 380], [.2, 620], [1, 300]], "mouth": [[0, .8], [1, .2]], "loud": [[0, 0], [.05, 1], [.4, .6], [1, 0]],
		"wob": [0, 0], "rasp": [58.0, .4], "breath": .25, "dull": .3, "forms": [[700, 1000, 240, 1.0], [1900, 2200, 360, .55]]},
	"hiss": {"len": 1.1, "pitch": [[0, 90], [1, 60]], "mouth": [[0, .4], [1, .8]], "loud": [[0, 0], [.2, 1], [.7, .8], [1, 0]],
		"wob": [0, 0], "rasp": [62.0, .35], "breath": 1.0, "dull": 0.0, "forms": [[2600, 3400, 900, 1.0], [5200, 6000, 1500, .8]]},
	"chitter": {"len": .75, "pitch": [[0, 140], [1, 190]], "mouth": [[0, .3], [1, .7]], "loud": [[0, 0], [.1, 1], [.8, .8], [1, 0]],
		"wob": [0, 0], "rasp": [21.0, .97], "breath": .55, "dull": 0.0, "forms": [[1700, 2300, 300, 1.0], [4100, 4700, 600, .8]]},
	"servo": {"len": .7, "pitch": [[0, 210], [.3, 520], [.75, 540], [1, 240]], "mouth": [[0, .5], [1, .5]], "loud": [[0, 0], [.1, 1], [.85, .9], [1, 0]],
		"wob": [31.0, .02], "rasp": [96.0, .4], "breath": .08, "dull": .1, "forms": [[900, 1400, 300, 1.0], [2600, 2900, 400, .6]]},
	"alarm": {"len": 1.4, "pitch": [[0, 440], [.24, 440], [.25, 620], [.49, 620], [.5, 440], [.74, 440], [.75, 620], [1, 620]], "mouth": [[0, .8], [1, .8]], "loud": [[0, 0], [.02, 1], [.97, 1], [1, 0]],
		"wob": [0, 0], "rasp": [120.0, .35], "breath": .02, "dull": .1, "forms": [[700, 1000, 260, 1.0], [2000, 2500, 400, .8]]},
	"flutter": {"len": .8, "pitch": [[0, 60], [1, 60]], "mouth": [[0, .5], [1, .5]], "loud": [[0, .4], [.2, 1], [.7, .8], [1, 0]],
		"wob": [0, 0], "rasp": [13.0, .95], "breath": 1.0, "dull": .75, "forms": [[420, 600, 380, 1.0], [1300, 1500, 700, .5]]},
	"munch": {"len": .5, "pitch": [[0, 60], [1, 60]], "mouth": [[0, .3], [1, .6]], "loud": [[0, 0], [.1, .9], [.4, .1], [.55, .8], [1, 0]],
		"wob": [0, 0], "rasp": [17.0, .7], "breath": 1.0, "dull": .35, "forms": [[900, 1300, 500, 1.0], [2600, 3000, 900, .6]]},
	"hoof": {"len": .13, "knock": [[520, 34, .8], [860, 46, .5], [180, 26, .7]]},
	"clank": {"len": .5, "knock": [[210, 9, .8], [523, 13, .5], [1187, 17, .4], [2310, 24, .25]]},
}

static var _raw := {}
static var _made := {}
static var _lock := Mutex.new()


static func has(name: String) -> bool:
	return VOICES.has(name)


## Works out all of them. For a worker thread.
static func prepare() -> void:
	for name in VOICES:
		_work_out(name)


static func _work_out(name: String) -> void:
	_lock.lock()
	var done := _raw.has(name)
	_lock.unlock()
	if done:
		return
	var s := make(name)
	var bytes := pack(s)
	_lock.lock()
	_raw[name] = bytes
	_lock.unlock()


static func pack(s: PackedFloat32Array) -> PackedByteArray:
	var bytes := PackedByteArray()
	bytes.resize(s.size() * 2)
	for i in s.size():
		bytes.encode_s16(i * 2, int(clampf(s[i], -1.0, 1.0) * 32767.0))
	return bytes


## The voice ready to play, or null while it is still being worked out.
static func stream(name: String) -> AudioStreamWAV:
	if _made.has(name):
		return _made[name]
	_lock.lock()
	var bytes = _raw.get(name)
	_lock.unlock()
	if bytes == null:
		return null
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = bytes
	_made[name] = w
	return w


static func _at(keys: Array, u: float) -> float:
	for i in keys.size() - 1:
		if u <= float(keys[i + 1][0]):
			var a: float = keys[i][0]
			var b: float = keys[i + 1][0]
			var w := clampf((u - a) / maxf(b - a, 0.0001), 0.0, 1.0)
			return lerpf(keys[i][1], keys[i + 1][1], w * w * (3.0 - 2.0 * w))
	return keys[-1][1]


static func make(name: String) -> PackedFloat32Array:
	var o: Dictionary = VOICES[name]
	var out := PackedFloat32Array()
	out.resize(int(float(o["len"]) * RATE))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(name)
	if o.has("knock"):
		for i in out.size():
			var t := float(i) / RATE
			var v := rng.randf_range(-1.0, 1.0) * exp(-t * 260.0) * 0.6
			for k in o["knock"]:
				v += sin(TAU * float(k[0]) * t) * exp(-t * float(k[1])) * float(k[2])
			out[i] = v
	else:
		_sing(o, out, rng)
		var sag := 0.0        # take out the slow drift under the note, which only wastes loudness
		for i in out.size():
			sag += (out[i] - sag) * 0.012
			out[i] -= sag
	var most := 0.001
	for v in out:
		most = maxf(most, absf(v))
	var n := out.size()
	for i in n:
		out[i] *= 0.88 / most * minf(1.0, minf(i, n - 1 - i) / 60.0)
	return out


static func _sing(o: Dictionary, out: PackedFloat32Array, rng: RandomNumberGenerator) -> void:
	var n := out.size()
	var forms: Array = o["forms"]
	var many := forms.size()
	var b1 := PackedFloat32Array()
	var b2 := PackedFloat32Array()
	var a0 := PackedFloat32Array()
	var y1 := PackedFloat32Array()
	var y2 := PackedFloat32Array()
	for q in [b1, b2, a0, y1, y2]:
		q.resize(many)
	var phase := 0.0
	var step := 0.0
	var loud := 0.0
	var loud_to := 0.0
	var breath: float = o["breath"]
	var soft := lerpf(0.85, 0.1, float(o["dull"]))
	var low := 0.0
	var wob: Array = o["wob"]
	var rasp: Array = o["rasp"]
	var am := 1.0
	var drift := 0.0
	for i in n:
		if i % 48 == 0:       # the slow things change a few hundred times a second
			var u := float(i) / n
			var t := float(i) / RATE
			drift = drift * 0.9 + rng.randf_range(-1.0, 1.0) * 0.006
			step = _at(o["pitch"], u) * (1.0 + sin(TAU * float(wob[0]) * t) * float(wob[1]) + drift) / RATE
			loud_to = _at(o["loud"], u)
			var open := _at(o["mouth"], u)
			am = 1.0 - float(rasp[1]) * (0.5 + 0.5 * sin(TAU * float(rasp[0]) * t * (1.0 + drift * 2.0)))
			for f in many:
				var hz := lerpf(forms[f][0], forms[f][1], open)
				var r := exp(-PI * float(forms[f][2]) / RATE)
				b1[f] = 2.0 * r * cos(TAU * hz / RATE)
				b2[f] = -r * r
				a0[f] = (1.0 - r) * float(forms[f][3])
		loud += (loud_to - loud) * 0.01
		phase = fmod(phase + step, 1.0)
		var throat := (phase * 2.0 - 1.0) if phase < 0.7 else (0.4 - (phase - 0.7) * 4.67)
		low += (throat - low) * soft
		var x := (low * (1.0 - breath) + rng.randf_range(-1.0, 1.0) * breath * (0.4 + 0.6 * phase)) * am
		var y := low * 0.02 * (1.0 - breath)
		for f in many:
			var v := a0[f] * x + b1[f] * y1[f] + b2[f] * y2[f]
			y2[f] = y1[f]
			y1[f] = v
			y += v
		out[i] = y * loud
