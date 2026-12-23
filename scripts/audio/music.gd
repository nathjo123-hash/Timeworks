class_name Music
extends RefCounted
## The game's own tunes, written here as notes and played by instruments made from maths. A tune is worked out on a
## worker thread when it is first wanted, as one seamless loop.
##
## A theme: bpm; beat (beats in a bar); root (MIDI note); scale (steps up from the root); chords (one per bar, as a
## step of the scale); tune (one string per bar of "step:beats", "-" for a rest; "=" repeats the bar before);
## lead, pad, bass, arp: which instrument and how loud; walk: the bass's beats; run: the arpeggio's steps of the
## chord, evenly across the bar; drums: one string per drum, a letter for each slice of the bar (x loud, o soft).

const RATE := 22050
const MINOR := [0, 2, 3, 5, 7, 8, 10]
const DORIAN := [0, 2, 3, 5, 7, 9, 10]
const MAJOR := [0, 2, 4, 5, 7, 9, 11]
const LYDIAN := [0, 2, 4, 6, 7, 9, 11]
const EASTERN := [0, 1, 4, 5, 7, 8, 10]
const FIVE := [0, 3, 5, 7, 10]

const THEMES := {
	"age1": {"bpm": 66, "beat": 4, "root": 57, "scale": FIVE, "chords": [0, 0, 0, 0, -1, -1, 0, 0, 0, 0, 2, 2, -1, -1, 0, 0],
		"tune": ["-:1 4:1.5 3:.5 2:1", "3:3 -:1", "-:1 2:1 1:.5 0:1.5", "0:3 -:1", "-:1 1:1 2:1 3:1", "4:2.5 3:.5 2:1", "0:1 1:.5 0:2.5", "-:4", "-:1 5:1.5 4:.5 3:1", "4:3 -:1", "5:1 6:.5 5:.5 4:1 3:1", "2:3 -:1", "3:1 2:.5 1:.5 2:2", "1:3 -:1", "0:4", "-:4"],
		"lead": ["bone", .5], "pad": ["drone", .3], "bass": ["drum", .5], "walk": [0, 2.5], "drums": {"shaker": "o.o.x.o.", "tap": "......o."}},
	"age2": {"bpm": 84, "beat": 4, "root": 62, "scale": EASTERN, "chords": [0, 0, 1, 0, 3, 3, 1, 0, 0, 0, 1, 0, 5, 3, 1, 0],
		"tune": ["0:1 1:.5 2:.5 4:2", "5:.5 4:.5 2:1 4:2", "3:1 2:.5 1:.5 3:1 1:1", "0:3 -:1", "3:1 5:.5 7:.5 6:1 5:1", "4:.5 5:.5 4:.5 3:.5 2:2", "1:1 3:.5 2:.5 1:1 -1:1", "0:3 -:1", "7:1.5 6:.5 5:.5 4:1.5", "5:.5 4:.5 2:.5 1:.5 2:2", "3:1 4:.5 5:.5 3:1 1:1", "2:3 -:1", "5:1 6:.5 7:.5 8:1 7:1", "5:1 4:.5 3:.5 5:2", "1:.5 2:.5 3:.5 2:.5 1:1 -1:1", "0:4"],
		"lead": ["lyre", .6], "pad": ["drone", .2], "bass": ["drum", .4], "walk": [0, 1.5, 2.5], "arp": ["lyre", .16], "run": [0, 1, 2, 1, 0, 1, 2, 1], "drums": {"tap": "x..o..o.", "shaker": "o.o.o.o."}},
	"age3": {"bpm": 74, "beat": 4, "root": 50, "scale": DORIAN, "chords": [0, 0, 6, 0, 3, 2, 6, 0, 0, 2, 3, 0, 5, 3, 6, 0],
		"tune": ["7:2 9:1 8:1", "7:1 4:1 7:2", "6:1.5 7:.5 8:1 6:1", "7:3 -:1", "10:2 9:1 8:1", "9:1 8:.5 7:.5 6:2", "8:1 6:1 5:1 6:1", "7:4", "11:2 10:1 9:1", "9:1 8:.5 9:.5 11:2", "10:1.5 9:.5 8:1 7:1", "7:1 8:.5 7:.5 4:2", "9:1 10:.5 11:.5 12:2", "10:1 9:.5 8:.5 10:2", "8:1 9:.5 8:.5 6:2", "7:4"],
		"lead": ["horn", .42], "pad": ["strings", .34], "bass": ["bass", .4], "walk": [0, 2], "arp": ["harp", .22], "run": [0, 1, 2, 3, 2, 1, 2, 1], "drums": {"drum": "x...o.o."}},
	"age4": {"bpm": 108, "beat": 3, "root": 55, "scale": DORIAN, "chords": [0, 0, 6, 6, 0, 2, 6, 0, 0, 3, 2, 6, 5, 6, 0, 0],
		"tune": ["7:1 8:.5 9:.5 8:1", "7:1 4:1 7:1", "6:1 7:.5 8:.5 6:1", "4:2 5:1", "7:1 8:.5 9:.5 11:1", "9:1 8:1 7:1", "8:1 6:.5 7:.5 8:1", "7:2 -:1", "11:1.5 10:.5 9:1", "10:1 9:.5 8:.5 7:1", "9:1 8:.5 7:.5 6:1", "8:2 6:1", "9:1 9:.5 10:.5 11:1", "10:.5 9:.5 8:1 6:1", "7:1 8:.5 7:.5 6:.5 6:.5", "7:3"],
		"lead": ["recorder", .42], "pad": ["strings", .18], "bass": ["bass", .35], "walk": [0], "arp": ["lute", .34], "run": [0, 2, 3, 2, 1, 2], "drums": {"tap": "x..o.o", "shaker": "o.o.o."}},
	"age5": {"bpm": 92, "beat": 4, "root": 60, "scale": MAJOR, "chords": [0, 4, 5, 2, 3, 0, 3, 4, 0, 4, 5, 2, 3, 0, 4, 0],
		"tune": ["4:1 2:.5 3:.5 4:1 7:1", "6:1 4:.5 5:.5 6:2", "5:.5 6:.5 7:.5 5:.5 9:1 7:1", "6:1 4:1 2:2", "3:.5 4:.5 5:.5 3:.5 7:1 5:1", "4:1 2:.5 3:.5 4:2", "5:1 4:.5 3:.5 2:1 1:1", "1:1 4:1 4:2", "9:1 7:.5 8:.5 9:1 11:1", "8:1 6:.5 7:.5 8:2", "7:.5 6:.5 5:.5 6:.5 7:1 9:1", "6:1 6:.5 5:.5 4:2", "5:.5 7:.5 5:.5 3:.5 5:1 7:1", "4:.5 5:.5 4:.5 2:.5 4:2", "3:.5 2:.5 1:.5 3:.5 1:1 -1:1", "0:4"],
		"lead": ["harpsi", .4], "pad": ["strings", .16], "bass": ["cello", .3], "walk": [0, 1, 2, 3], "arp": ["musicbox", .16], "run": [0, 2, 1, 2, 3, 2, 1, 2], "drums": {"tick": "o.o.o.o."}},
	"age6": {"bpm": 88, "beat": 4, "root": 52, "scale": MINOR, "chords": [0, 0, 5, 5, 3, 3, 4, 4, 0, 6, 5, 2, 3, 5, 4, 0],
		"tune": ["-:.5 7:.5 9:1 8:.5 7:1.5", "4:2 -:2", "-:.5 9:.5 10:1 9:.5 7:1.5", "5:2 -:2", "-:.5 10:.5 12:1 11:.5 10:1.5", "9:1 8:1 7:2", "8:1 9:.5 8:.5 6:2", "8:3 -:1", "11:1.5 9:.5 11:1 14:1", "13:1 11:1 10:2", "12:1 11:.5 10:.5 9:1 7:1", "9:3 -:1", "10:1 9:.5 8:.5 7:1 10:1", "9:1 7:1 5:2", "8:1 6:.5 8:.5 11:1 8:1", "7:4"],
		"lead": ["piano", .5], "pad": ["strings", .26], "bass": ["cello", .4], "walk": [0, .5, 1, 2, 2.5, 3], "drums": {"clank": "..o...o.", "drum": "x...x...", "steam": "...o...o"}},
	"age7": {"bpm": 100, "beat": 4, "root": 60, "scale": MAJOR, "chords": [0, 5, 1, 4, 0, 5, 1, 4, 3, 3, 0, 5, 1, 4, 0, 0],
		"tune": ["4:.66 5:.34 4:.66 2:.34 7:2", "-:.66 7:.34 5:.66 4:.34 2:2", "3:.66 4:.34 5:.66 8:.34 7:1 5:1", "4:3 -:1", "4:.66 5:.34 4:.66 2:.34 9:2", "-:.66 9:.34 7:.66 5:.34 4:2", "5:.66 4:.34 3:.66 1:.34 3:1 1:1", "0:3 -:1", "5:1 7:.66 5:.34 10:2", "9:.66 7:.34 5:1 7:2", "9:1 7:.66 4:.34 2:2", "4:.66 5:.34 7:1 5:2", "8:1 7:.66 5:.34 3:1 5:1", "4:.66 3:.34 1:1 6:2", "7:3 -:1", "-:4"],
		"lead": ["vibes", .44], "pad": ["ep", .2], "bass": ["bass", .5], "walk": [0, 1, 2, 3], "swing": true, "drums": {"brush": "o.xo..o.xo..", "tick": "...o.....o.."}},
	"age8": {"bpm": 78, "beat": 4, "root": 57, "scale": MAJOR, "seven": true, "chords": [3, 2, 1, 0, 3, 2, 5, 5, 3, 2, 1, 0, 3, 4, 0, 0],
		"tune": ["-:1 9:.5 7:.5 8:2", "-:1 8:.5 6:.5 4:2", "-:.5 5:.5 7:.5 8:.5 9:1 5:1", "7:3 -:1", "-:1 9:.5 11:.5 10:1 9:1", "8:1.5 6:.5 4:2", "-:.5 7:.5 9:.5 7:.5 5:2", "-:4", "12:1 11:.5 9:.5 10:2", "11:1 9:.5 8:.5 6:2", "-:.5 8:.5 9:.5 8:.5 7:.5 5:1.5", "4:3 -:1", "5:.5 7:.5 9:1 12:2", "11:1 10:.5 8:.5 6:2", "7:4", "-:4"],
		"lead": ["vibes", .3], "pad": ["ep", .42], "bass": ["bass", .55], "walk": [0, 1.75, 2.5], "drums": {"kick": "x.....x.x.......", "snap": "....x.......x...", "tick": "o.o.o.o.o.o.o.oo"}},
	"age9": {"bpm": 70, "beat": 4, "root": 53, "scale": LYDIAN, "seven": true, "chords": [0, 0, 1, 1, 4, 4, 0, 0, 5, 5, 1, 1, 2, 4, 0, 0],
		"tune": ["11:3 9:1", "10:2 7:2", "8:3 10:1", "12:4", "11:2 13:1 11:1", "8:4", "9:2 7:1 4:1", "7:4", "12:2 11:1 9:1", "12:4", "10:1 12:1 15:2", "14:4", "13:2 11:1 9:1", "11:2 8:2", "7:4", "-:4"],
		"lead": ["glass", .34], "pad": ["synth", .42], "bass": ["bass", .35], "walk": [0], "arp": ["blip", .15], "run": [0, 2, 4, 6, 7, 6, 4, 2, 0, 2, 4, 6, 7, 6, 4, 2], "drums": {"kick": "o.......o......."}},
	"cave": {"bpm": 50, "beat": 4, "root": 45, "scale": MINOR, "chords": [0, 0, 5, 5, 0, 0, 3, 3],
		"tune": ["-:2 14:2", "-:4", "-:1 16:1 15:2", "-:4", "-:3 11:1", "14:4", "-:2 17:1 16:1", "14:4"], "lead": ["glass", .34], "pad": ["synth", .42], "drums": {"drum": "o......."}},
	"moon": {"bpm": 56, "beat": 4, "root": 48, "scale": LYDIAN, "seven": true, "chords": [0, 1, 0, 1, 4, 1, 0, 0],
		"tune": ["11:2 14:2", "15:4", "13:1 11:1 9:2", "10:4", "15:2 14:1 11:1", "12:4", "11:4", "-:4"], "lead": ["glass", .36], "pad": ["synth", .46], "arp": ["blip", .1], "run": [0, 4, 7, 4, 2, 6, 7, 4]},
	"boss": {"bpm": 132, "beat": 4, "root": 50, "scale": MINOR, "chords": [0, 0, 5, 6, 0, 0, 3, 4, 0, 5, 3, 4, 0, 5, 6, 0],
		"tune": ["7:1.5 9:.5 8:1 7:1", "11:3 -:1", "12:1.5 11:.5 9:1 7:1", "8:2 6:2", "7:1.5 9:.5 11:1 14:1", "13:1 12:1 11:2", "10:1 11:.5 12:.5 10:1 8:1", "8:1 9:1 8:2", "14:3 13:1", "12:2 11:1 9:1", "10:1 12:1 15:2", "11:1 13:1 15:2", "14:1.5 12:.5 11:1 9:1", "12:1 11:.5 9:.5 7:2", "8:1 9:.5 8:.5 6:1 8:1", "7:3 -:1"],
		"lead": ["horn", .42], "pad": ["strings", .24], "bass": ["cello", .5], "walk": [0, .5, 1, 1.5, 2, 2.5, 3, 3.5], "arp": ["stab", .2], "run": [0, 0, 1, 0, 2, 0, 1, 0, 0, 0, 1, 0, 2, 0, 3, 2], "drums": {"drum": "x..x..x.x..x..xx", "clank": "....o.......o...", "tap": "..o...o...o...o."}},
}

static var _lock := Mutex.new()
static var _raw := {}


## Bytes of a finished tune, or null.
static func ready(name: String) -> Variant:
	_lock.lock()
	var b = _raw.get(name)
	_lock.unlock()
	return b


## Works a tune out and keeps it. Only the last few are kept, as each is a couple of megabytes.
static func prepare(name: String) -> void:
	if ready(name) != null:
		return
	var bytes := Voices.pack(compose(name))
	_lock.lock()
	while _raw.size() >= 3:
		_raw.erase(_raw.keys()[0])
	_raw[name] = bytes
	_lock.unlock()


static func stream(bytes: PackedByteArray) -> AudioStreamWAV:
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = bytes
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_begin = 0
	w.loop_end = bytes.size() / 2
	return w


## [[start in beats, step or -99 for a rest, beats], ...] for a whole tune.
static func notes_of(t: Dictionary) -> Array:
	var out := []
	for b in t["tune"].size():
		var at := float(b * int(t["beat"]))
		for word in str(t["tune"][b]).split(" ", false):
			var q := word.split(":")
			if q[0] != "-":
				out.append([at, int(q[0]), float(q[1])])
			at += float(q[1])
	return out


static func pitch(t: Dictionary, step: int) -> int:
	var s: Array = t["scale"]
	return int(t["root"]) + 12 * floori(float(step) / s.size()) + int(s[posmod(step, s.size())])


## Steps of the scale in the chord built on this one.
static func chord(t: Dictionary, on: int) -> Array:
	if (t["scale"] as Array).size() == 5:
		return [on, on + 2, on + 3]
	return [on, on + 2, on + 4, on + 6] if t.get("seven", false) else [on, on + 2, on + 4]


static func compose(name: String) -> PackedFloat32Array:
	var t: Dictionary = THEMES[name]
	var spb := 60.0 / float(t["bpm"])
	var beat: int = t["beat"]
	var bars: int = t["chords"].size()
	var mix := PackedFloat32Array()
	mix.resize(int(bars * beat * spb * RATE))
	var kept := {}
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(name)
	var put := func(inst: String, midi: int, beats: float, at: float, loud: float) -> void:
		var secs := beats * spb
		var key := "%s %d %d" % [inst, midi, int(secs * 100.0)]
		if not kept.has(key):
			kept[key] = play(inst, midi, secs)
		_lay(mix, kept[key], int(at * spb * RATE), loud)
	for n in notes_of(t):
		put.call(t["lead"][0], pitch(t, n[1]), n[2], float(n[0]) + rng.randf_range(0.0, 0.02), float(t["lead"][1]) * rng.randf_range(0.85, 1.0))
	for b in bars:
		var steps := chord(t, t["chords"][b])
		var at := float(b * beat)
		if t.has("pad"):
			for k in steps.size():
				put.call(t["pad"][0], pitch(t, steps[k]), float(beat), at, float(t["pad"][1]) / sqrt(steps.size()))
		if t.has("bass"):
			var walk: Array = t["walk"]
			for k in walk.size():
				var next: float = walk[k + 1] if k < walk.size() - 1 else float(beat)
				# A walking bass steps through the chord; otherwise it keeps to the bottom note and its fifth.
				var step: int = steps[k % steps.size()] if t.get("swing", false) else (steps[0] if k % 4 != 3 else steps[mini(2, steps.size() - 1)])
				put.call(t["bass"][0], pitch(t, step) - 12 - (12 if pitch(t, step) > 57 else 0), minf(next - float(walk[k]), 2.0), at + float(walk[k]), t["bass"][1])
		if t.has("arp"):
			var run: Array = t["run"]
			for k in run.size():
				var step: int = steps[int(run[k]) % steps.size()] + (t["scale"] as Array).size() * (int(run[k]) / steps.size()) if int(run[k]) < 8 else 0
				put.call(t["arp"][0], pitch(t, step) + 12, float(beat) / run.size() * 1.6, at + float(beat) * k / run.size(), float(t["arp"][1]) * (1.0 if k % 4 == 0 else 0.78))
		for d in t.get("drums", {}):
			var hits: String = t["drums"][d]
			for k in hits.length():
				if hits[k] != ".":
					put.call(d, 0, 1.0, at + float(beat) * k / hits.length(), (0.5 if hits[k] == "x" else 0.26) * rng.randf_range(0.85, 1.0))
	_room(mix, 0.34 if name in ["cave", "moon", "age9"] else 0.2)
	# Bring every tune to the same loudness, rounding off the odd sharp pluck rather than turning it all down for it.
	var sum := 0.0
	for v in mix:
		sum += v * v
	var k := 0.2 / sqrt(maxf(sum / mix.size(), 0.000001))
	for i in mix.size():
		mix[i] = tanh(mix[i] * k) * 0.95
	return mix


## Adds a note into the loop, running round from the end to the beginning.
static func _lay(mix: PackedFloat32Array, note: PackedFloat32Array, from: int, loud: float) -> void:
	var n := mix.size()
	var j := posmod(from, n)
	for v in note:
		mix[j] += v * loud
		j += 1
		if j == n:
			j = 0


## The sound of a room: two echoes that feed back, run round the loop twice so its start hears its end.
static func _room(mix: PackedFloat32Array, much: float) -> void:
	var a := int(0.137 * RATE)
	var b := int(0.311 * RATE)
	var wet := PackedFloat32Array()
	var n := mix.size()
	wet.resize(n)
	var low := 0.0
	for pass_ in 2:
		for i in (n if pass_ == 0 else mini(n, RATE * 3)):
			low += (mix[i] + 0.42 * wet[i - a] + 0.36 * wet[i - b] - low) * 0.45
			wet[i] = low
	for i in n:
		mix[i] += wet[i - a] * much


static func play(inst: String, midi: int, secs: float) -> PackedFloat32Array:
	var hz := 440.0 * pow(2.0, (midi - 69) / 12.0)
	match inst:
		"lyre":
			return _string(hz, maxf(secs, 1.2), 0.994, 0.5)
		"harp":
			return _string(hz, maxf(secs, 1.6), 0.997, 0.32)
		"lute":
			return _string(hz, maxf(secs, 0.8), 0.989, 0.62)
		"harpsi":
			return _string(hz, minf(maxf(secs, 0.5), 1.2), 0.993, 0.95)
		"bone":
			return _tone(hz, secs, [1.0, 0.12, 0.05], 0.09, 0.2, 5.0, 0.007, 0.16)
		"recorder":
			return _tone(hz, secs * 0.95, [1.0, 0.1, 0.16, 0.03], 0.035, 0.08, 5.4, 0.004, 0.05)
		"horn":
			return _tone(hz, secs, [1.0, 0.7, 0.45, 0.25, 0.12], 0.08, 0.14, 4.6, 0.003, 0.01)
		"strings":
			return _saws(hz, secs, 0.5, 0.6, 0.12)
		"drone":
			return _saws(hz * 0.5, secs, 0.7, 0.8, 0.07)
		"cello":
			return _saws(hz, secs * 0.92, 0.03, 0.1, 0.16)
		"stab":
			return _saws(hz, secs, 0.006, 0.08, 0.35)
		"synth":
			return _saws(hz, secs, 1.0, 1.2, 0.09)
		"piano":
			return _bell(hz, maxf(secs, 1.0), [[1.0, 1.0, 1.6], [2.0, 0.5, 2.4], [3.0, 0.26, 3.4], [4.01, 0.14, 4.6], [6.03, 0.06, 7.0]], 0.004)
		"ep":
			return _bell(hz, maxf(secs, 1.2), [[1.0, 1.0, 1.0], [2.0, 0.22, 1.8], [14.0, 0.05, 9.0]], 0.01)
		"vibes":
			return _bell(hz, maxf(secs, 1.4), [[1.0, 1.0, 1.7], [4.0, 0.22, 4.5], [9.9, 0.04, 9.0]], 0.003)
		"musicbox":
			return _bell(hz * 2.0, 0.9, [[1.0, 1.0, 5.0], [3.01, 0.35, 8.0], [5.4, 0.16, 13.0]], 0.002)
		"glass":
			return _bell(hz, maxf(secs, 2.2), [[1.0, 1.0, 1.0], [2.003, 0.3, 1.3], [2.996, 0.22, 1.9], [5.02, 0.06, 3.5]], 0.05)
		"blip":
			return _bell(hz, 0.5, [[1.0, 1.0, 7.0], [2.0, 0.3, 10.0]], 0.004)
		"bass":
			return _bell(hz, minf(secs, 1.6), [[1.0, 1.0, 1.5], [2.0, 0.35, 3.0], [3.0, 0.1, 6.0]], 0.008)
	return _drum(inst)


## A plucked string: a burst of noise going round and round, losing its edge.
static func _string(hz: float, secs: float, hold: float, bright: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(secs * RATE))
	var rng := RandomNumberGenerator.new()
	rng.seed = int(hz * 10.0)
	var long := RATE / hz - 0.5
	var n := int(long)
	var part := long - n
	var line := PackedFloat32Array()
	line.resize(n + 1)
	var low := 0.0
	for i in n + 1:
		low += (rng.randf_range(-1.0, 1.0) - low) * bright
		line[i] = low
	var at := 0
	var before := 0.0
	var size := n + 1
	for i in out.size():
		var a := line[at]
		var b := line[(at + 1) % size]
		var v := lerpf(b, a, part)
		out[i] = v
		line[at] = (v + before) * 0.5 * hold
		before = v
		at = (at + 1) % size
	_ease(out, 0.001, 0.08)
	return out


## Something blown: a few pure tones, a little breath, and a waver that comes in as the note is held.
static func _tone(hz: float, secs: float, parts: Array, rise: float, fall: float, wob: float, wide: float, breath: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int((secs + fall) * RATE))
	var rng := RandomNumberGenerator.new()
	rng.seed = int(hz)
	var ph := 0.0
	var low := 0.0
	var many := parts.size()
	for i in out.size():
		var t := float(i) / RATE
		ph += TAU * hz * (1.0 + sin(TAU * wob * t) * wide * minf(t * 2.0, 1.0)) / RATE
		var v := 0.0
		for k in many:
			v += sin(ph * (k + 1)) * parts[k]
		if breath > 0.02:
			low += (rng.randf_range(-1.0, 1.0) - low) * 0.3
			v += low * breath
		out[i] = v * 0.5
	_ease(out, rise, fall + 0.05)
	return out


## Bowed strings and soft synths: three saws a hair apart, rounded off.
static func _saws(hz: float, secs: float, rise: float, fall: float, bright: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int((secs + fall * 0.5) * RATE))
	var a := 0.0
	var b := 0.33
	var c := 0.71
	var sa := hz * 0.996 / RATE
	var sb := hz / RATE
	var sc := hz * 1.005 / RATE
	var l1 := 0.0
	var l2 := 0.0
	for i in out.size():
		a = fmod(a + sa, 1.0)
		b = fmod(b + sb, 1.0)
		c = fmod(c + sc, 1.0)
		l1 += (a + b + c - 1.5 - l1) * bright
		l2 += (l1 - l2) * bright
		out[i] = l2 * 0.9
	_ease(out, rise, fall)
	return out


## Struck things: tones that each die away at their own speed. parts: [times the pitch, loudness, how fast it fades].
static func _bell(hz: float, secs: float, parts: Array, rise: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(secs * RATE))
	for q in parts:
		var w: float = TAU * hz * float(q[0]) / RATE
		if w > 2.6:
			continue
		# A fading tone can be stepped along with two multiplies.
		var r := exp(-float(q[2]) / RATE)
		var k := 2.0 * r * cos(w)
		var y1 := 0.0
		var y2 := -sin(w) * float(q[1]) * 0.5 / r
		for i in out.size():
			var y := k * y1 - r * r * y2
			y2 = y1
			y1 = y
			out[i] += y
	_ease(out, rise, 0.12)
	return out


static func _drum(kind: String) -> PackedFloat32Array:
	# [seconds, start Hz, end Hz, how fast it fades, noise, how fast the noise fades, how bright the noise is]
	var d: Array = {"drum": [.6, 105, 62, 9, .25, 60, .25], "kick": [.35, 120, 45, 13, .15, 120, .3], "tap": [.18, 310, 240, 32, .5, 60, .5], "shaker": [.12, 0, 0, 1, .7, 38, .95],
		"tick": [.05, 0, 0, 1, .6, 110, 1.0], "clank": [.5, 415, 412, 11, .25, 70, .8], "steam": [.4, 0, 0, 1, .55, 11, .9], "brush": [.22, 0, 0, 1, .6, 20, .7], "snap": [.2, 190, 160, 40, .8, 32, .6]}[kind]
	var out := PackedFloat32Array()
	out.resize(int(float(d[0]) * RATE))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(kind)
	var ph := 0.0
	var low := 0.0
	for i in out.size():
		var t := float(i) / RATE
		var n := rng.randf_range(-1.0, 1.0)
		low += (n - low) * float(d[6])
		if float(d[1]) > 0.0:
			ph += TAU * lerpf(d[2], d[1], exp(-t * 30.0)) / RATE
			out[i] = sin(ph) * exp(-t * float(d[3]))
			if kind == "clank":
				out[i] = out[i] * 0.5 + sin(ph * 2.76) * exp(-t * 15.0) * 0.4
		out[i] += (low if kind not in ["shaker", "tick", "steam"] else n - low * 0.6) * float(d[4]) * exp(-t * float(d[5])) * (minf(t * 60.0, 1.0) if kind == "steam" else 1.0)
	_ease(out, 0.001, 0.02)
	return out


static func _ease(s: PackedFloat32Array, rise: float, fall: float) -> void:
	var n := s.size()
	var a := mini(int(rise * RATE), n / 2)
	var b := mini(int(fall * RATE), n - a)
	for i in a:
		s[i] *= float(i) / a
	for i in b:
		s[n - 1 - i] *= float(i) / b
