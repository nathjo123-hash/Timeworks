class_name Sfx
extends RefCounted
## Every sound in the game is made from maths: each one is a short AudioStreamWAV built the first
## time it is needed, so there are no audio files to ship.

const RATE := 22050
const AMBIENT_RATE := 11025
const NAMES := ["footstep", "chop", "mine", "pick", "splash", "swing", "hit", "thud", "hurt", "coin", "place", "remove",
		"eat", "machine_start", "machine_done", "chime", "level_up", "age_up", "click", "bow", "shot", "launch", "zap", "rumble", "glow", "song1", "song2", "song3", "song4"]
const AMBIENCE := ["wind", "crickets", "water", "rain"]

static var _cache := {}


## The stream for a sound effect or an ambience loop (made once, then kept).
static func get_stream(name: String) -> AudioStreamWAV:
	if not _cache.has(name):
		_cache[name] = _make_ambience(name) if AMBIENCE.has(name) else _make(name)
	return _cache[name]


static func clear_cache() -> void:
	_cache.clear()


static func duration(s: AudioStreamWAV) -> float:
	return float(s.data.size() / 2) / float(s.mix_rate)


## The loudest sample, 0 to 1.
static func peak(s: AudioStreamWAV) -> float:
	var best := 0
	for i in range(0, s.data.size() - 1, 2):
		best = maxi(best, absi(s.data.decode_s16(i)))
	return float(best) / 32767.0


## Birdsong: each a short phrase from a different bird, as [start, from Hz, to Hz, seconds].
const SONGS := {
	"song1": [[0.0, 2300.0, 2500.0, 0.2], [0.3, 1950.0, 1850.0, 0.32]],
	"song2": [[0.0, 2100.0, 2700.0, 0.14], [0.19, 2700.0, 2200.0, 0.16], [0.42, 2300.0, 2900.0, 0.12], [0.6, 2500.0, 1900.0, 0.3]],
	"song3": [[0.0, 430.0, 470.0, 0.28], [0.36, 500.0, 480.0, 0.5], [0.98, 450.0, 430.0, 0.3], [1.4, 440.0, 425.0, 0.34]],
	"song4": [[0.0, 2700.0, 2500.0, 0.11], [0.26, 2700.0, 2500.0, 0.11], [0.52, 2600.0, 2100.0, 0.24]],
}


static func _song(notes: Array) -> PackedFloat32Array:
	var last: Array = notes[-1]
	var out := PackedFloat32Array()
	out.resize(int((float(last[0]) + float(last[3]) + 0.05) * RATE))
	for c in notes:
		var from := int(float(c[0]) * RATE)
		var n := int(float(c[3]) * RATE)
		var phase := 0.0
		for j in n:
			var u := float(j) / n
			phase += TAU * lerpf(c[1], c[2], u) * (1.0 + 0.012 * sin(TAU * 24.0 * u * float(c[3]))) / RATE
			out[from + j] += (sin(phase) + 0.12 * sin(phase * 2.0)) * pow(sin(PI * u), 1.4) * 0.45
	return out


static func _make(name: String) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(name)
	var out: PackedFloat32Array
	match name:
		"song1", "song2", "song3", "song4":
			out = _song(SONGS[name])
		"footstep":
			out = _buf(0.14)
			var lp := 0.0
			for i in out.size():
				var t := float(i) / RATE
				lp += (rng.randf_range(-1.0, 1.0) - lp) * 0.22
				out[i] = lp * exp(-t * 32.0) * 1.6 + sin(TAU * 85.0 * t) * exp(-t * 38.0) * 0.6
		"chop":
			out = _buf(0.24)
			var lp := 0.0
			for i in out.size():
				var t := float(i) / RATE
				var n := rng.randf_range(-1.0, 1.0)
				lp += (n - lp) * 0.3
				out[i] = (n - lp) * exp(-t * 55.0) * 0.8 + sin(TAU * 170.0 * t) * exp(-t * 22.0) * 0.9
		"mine":
			out = _buf(0.3)
			for i in out.size():
				var t := float(i) / RATE
				out[i] = rng.randf_range(-1.0, 1.0) * exp(-t * 120.0) * 0.8 \
						+ (sin(TAU * 1180.0 * t) + 0.6 * sin(TAU * 1790.0 * t) + 0.3 * sin(TAU * 2610.0 * t)) * exp(-t * 16.0) * 0.45
		"pick":
			out = _buf(0.12)
			var phase := 0.0
			for i in out.size():
				var t := float(i) / RATE
				phase += TAU * lerpf(480.0, 820.0, t / 0.12) / RATE
				out[i] = sin(phase) * exp(-t * 30.0)
		"splash":
			out = _buf(0.4)
			var lp := 0.0
			for i in out.size():
				var t := float(i) / RATE
				lp += (rng.randf_range(-1.0, 1.0) - lp) * lerpf(0.4, 0.08, t / 0.4)
				out[i] = lp * sin(PI * minf(t / 0.4, 1.0)) * exp(-t * 4.0) * 2.2
		"swing":
			out = _buf(0.22)
			var lp := 0.0
			var lp2 := 0.0
			for i in out.size():
				var t := float(i) / RATE
				var a := lerpf(0.04, 0.35, t / 0.22)
				lp += (rng.randf_range(-1.0, 1.0) - lp) * a
				lp2 += (lp - lp2) * a
				var shape := sin(PI * t / 0.22)
				out[i] = lp2 * shape * shape * 3.0
		"hit":
			out = _buf(0.2)
			var lp := 0.0
			for i in out.size():
				var t := float(i) / RATE
				var n := rng.randf_range(-1.0, 1.0)
				lp += (n - lp) * 0.4
				out[i] = lp * exp(-t * 45.0) * 1.2 + sin(TAU * 130.0 * t) * exp(-t * 28.0)
		"thud":
			out = _buf(0.35)
			var lp := 0.0
			for i in out.size():
				var t := float(i) / RATE
				lp += (rng.randf_range(-1.0, 1.0) - lp) * 0.12
				out[i] = sin(TAU * 62.0 * t) * exp(-t * 11.0) + lp * exp(-t * 30.0) * 1.5
		"bow":   # the string's twang, falling in pitch, with a soft whoosh
			out = _buf(0.3)
			var phase := 0.0
			var lp := 0.0
			for i in out.size():
				var t := float(i) / RATE
				phase += TAU * lerpf(220.0, 140.0, minf(t / 0.12, 1.0)) / RATE
				lp += (rng.randf_range(-1.0, 1.0) - lp) * 0.2
				out[i] = sin(phase) * exp(-t * 14.0) * 0.9 + lp * sin(PI * minf(t / 0.3, 1.0)) * 0.5
		"shot":   # a sharp crack, then a low boom
			out = _buf(0.45)
			var lp := 0.0
			for i in out.size():
				var t := float(i) / RATE
				var n := rng.randf_range(-1.0, 1.0)
				lp += (n - lp) * lerpf(0.9, 0.08, minf(t / 0.08, 1.0))
				out[i] = n * exp(-t * 90.0) * 0.9 + lp * exp(-t * 9.0) * 1.6 + sin(TAU * 55.0 * t) * exp(-t * 12.0) * 0.6
		"launch":   # a deep, growing roar that fades as the rocket climbs
			out = _buf(2.9)
			var lp := 0.0
			var lp2 := 0.0
			for i in out.size():
				var t := float(i) / RATE
				lp += (rng.randf_range(-1.0, 1.0) - lp) * 0.08
				lp2 += (lp - lp2) * 0.15
				var env := minf(t / 0.6, 1.0) * exp(-maxf(t - 1.2, 0.0) * 1.1)
				out[i] = (lp2 * 4.0 + sin(TAU * 38.0 * t) * 0.3) * env
		"hurt":
			out = _buf(0.32)
			var phase := 0.0
			for i in out.size():
				var t := float(i) / RATE
				phase += TAU * lerpf(250.0, 110.0, t / 0.32) / RATE
				var saw := fposmod(phase / TAU, 1.0) * 2.0 - 1.0
				out[i] = (saw * 0.6 + sin(phase) * 0.5) * exp(-t * 7.0)
		"coin":
			out = _buf(0.4)
			for i in out.size():
				var t := float(i) / RATE
				var a := sin(TAU * 1318.5 * t) * exp(-t * 13.0)
				var t2 := t - 0.07
				var b := sin(TAU * 1760.0 * t2) * exp(-t2 * 11.0) if t2 > 0.0 else 0.0
				out[i] = a * 0.6 + b
		"place":
			out = _buf(0.22)
			var lp := 0.0
			for i in out.size():
				var t := float(i) / RATE
				lp += (rng.randf_range(-1.0, 1.0) - lp) * 0.2
				out[i] = sin(TAU * 140.0 * t) * exp(-t * 20.0) + lp * exp(-t * 40.0) * 1.2
		"remove":
			out = _buf(0.22)
			var phase := 0.0
			for i in out.size():
				var t := float(i) / RATE
				phase += TAU * lerpf(320.0, 120.0, t / 0.22) / RATE
				out[i] = sin(phase) * exp(-t * 15.0)
		"eat":
			out = _buf(0.3)
			var lp := 0.0
			for i in out.size():
				var t := float(i) / RATE
				lp += (rng.randf_range(-1.0, 1.0) - lp) * 0.5
				var crunch := 0.0
				for k in 3:
					var tk := t - k * 0.085
					if tk > 0.0:
						crunch += exp(-tk * 70.0)
				out[i] = lp * crunch * 1.2
		"machine_start":
			out = _buf(0.45)
			var phase := 0.0
			var lp := 0.0
			for i in out.size():
				var t := float(i) / RATE
				phase += TAU * lerpf(90.0, 200.0, t / 0.45) / RATE
				lp += (rng.randf_range(-1.0, 1.0) - lp) * 0.1
				var sq := 1.0 if sin(phase) > 0.0 else -1.0
				out[i] = (sq * 0.35 + lp * 0.8) * sin(PI * minf(t / 0.45, 1.0))
		"machine_done":
			out = _buf(0.7)
			for i in out.size():
				var t := float(i) / RATE
				out[i] = (sin(TAU * 880.0 * t) + 0.5 * sin(TAU * 1320.0 * t)) * exp(-t * 6.0)
		"zap":   # a bolt leaving your hand
			out = _buf(0.35)
			var phase := 0.0
			for i in out.size():
				var t := float(i) / RATE
				phase += TAU * lerpf(900.0, 160.0, t / 0.35) / RATE
				out[i] = (sin(phase) * 0.6 + rng.randf_range(-1.0, 1.0) * 0.35) * exp(-t * 9.0) * minf(t * 120.0, 1.0)
		"rumble":   # the ground, or thunder
			out = _buf(0.9)
			var lp := 0.0
			for i in out.size():
				var t := float(i) / RATE
				lp += (rng.randf_range(-1.0, 1.0) - lp) * 0.06
				out[i] = (lp * 3.2 + sin(TAU * 48.0 * t) * 0.5) * exp(-t * 4.0) * minf(t * 60.0, 1.0)
		"glow":   # a warm rising shimmer
			out = _buf(0.8)
			for i in out.size():
				var t := float(i) / RATE
				var v := 0.0
				for k in 4:
					v += sin(TAU * [330.0, 415.0, 495.0, 660.0][k] * t) * smoothstep(k * 0.09, k * 0.09 + 0.06, t)
				out[i] = v * 0.25 * sin(PI * minf(t / 0.8, 1.0))
		"chime":
			out = _arpeggio([523.25, 659.25, 783.99], 0.11, 0.7, 7.0)
		"level_up":
			out = _arpeggio([523.25, 659.25, 783.99, 1046.5], 0.1, 0.9, 5.5)
		"age_up":
			out = _buf(2.2)
			for i in out.size():
				var t := float(i) / RATE
				var env := minf(t / 0.7, 1.0) * exp(-maxf(t - 0.9, 0.0) * 1.8)
				var chord := sin(TAU * 220.0 * t) + sin(TAU * 277.2 * t) + sin(TAU * 329.6 * t) + 0.7 * sin(TAU * 440.0 * t)
				var ts := t - 1.0
				var sparkle := (sin(TAU * 1760.0 * ts) + sin(TAU * 2349.0 * ts)) * exp(-ts * 4.0) * 0.6 if ts > 0.0 else 0.0
				out[i] = chord * env * 0.3 + sparkle
		"click":
			out = _buf(0.06)
			for i in out.size():
				var t := float(i) / RATE
				out[i] = sin(TAU * 900.0 * t) * exp(-t * 90.0)
		_:
			out = _buf(0.05)
	_normalise(out, 0.85)
	_fade_ends(out, 0.004)
	return _wav(out, RATE, false)


static func _arpeggio(notes: Array, gap: float, length: float, decay: float) -> PackedFloat32Array:
	var out := _buf(length)
	for i in out.size():
		var t := float(i) / RATE
		var v := 0.0
		for k in notes.size():
			var tk := t - k * gap
			if tk > 0.0:
				v += (sin(TAU * float(notes[k]) * tk) + 0.25 * sin(TAU * float(notes[k]) * 2.0 * tk)) * exp(-tk * decay)
		out[i] = v * 0.5
	return out


## Looping background layers. Made at a lower rate to keep them small and quick to build.
static func _make_ambience(name: String) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(name)
	var rate := AMBIENT_RATE
	var out: PackedFloat32Array
	match name:
		"rain":
			# A steady hiss with single drops pattering over it.
			var n := rate * 6
			out = PackedFloat32Array()
			out.resize(n)
			var low := 0.0
			var drop := 0.0
			for i in n:
				var hiss := rng.randf_range(-1.0, 1.0)
				low += (hiss - low) * 0.35
				if rng.randf() < 0.004:
					drop = rng.randf_range(0.3, 1.0)
				drop *= 0.985
				out[i] = low * 0.32 + rng.randf_range(-1.0, 1.0) * drop * 0.35
		"wind":
			var n := rate * 7
			out = PackedFloat32Array()
			out.resize(n)
			var lp := 0.0
			var lp2 := 0.0
			for i in n:
				var t := float(i) / rate
				var gust := 0.55 + 0.3 * sin(TAU * t / 7.0) + 0.15 * sin(TAU * t * 3.0 / 7.0 + 1.3)
				var a := 0.02 + 0.05 * gust
				lp += (rng.randf_range(-1.0, 1.0) - lp) * a
				lp2 += (lp - lp2) * a * 2.0
				out[i] = lp2 * gust * 6.0
		"crickets":
			var n := rate * 5
			out = PackedFloat32Array()
			out.resize(n)
			for cricket in 2:
				var freq := 3900.0 + cricket * 520.0
				var offset := 0.18 * cricket
				for burst in 6:
					var t0 := offset + burst * 0.8
					for pulse in 3:
						var start := int((t0 + pulse * 0.045) * rate)
						var len := int(0.03 * rate)
						for j in len:
							if start + j >= n:
								break
							var u := float(j) / len
							out[start + j] += sin(TAU * freq * float(j) / rate) * sin(PI * u) * 0.5
		"water":
			var n := rate * 6
			out = PackedFloat32Array()
			out.resize(n)
			var lp := 0.0
			var lp2 := 0.0
			var wob := 0.0
			for i in n:
				var t := float(i) / rate
				wob += (rng.randf_range(-1.0, 1.0) - wob) * 0.0015
				var a := 0.18 + 0.1 * sin(TAU * t / 6.0)
				lp += (rng.randf_range(-1.0, 1.0) - lp) * a
				lp2 += (lp - lp2) * 0.3
				out[i] = (lp - lp2) * (0.5 + 12.0 * wob) * 2.5
		_:
			out = _buf(0.05)
	out = _loopify(out, rate / 2)
	_normalise(out, 0.8)
	return _wav(out, rate, true)


## Blends the end of a loop into its start so the join can't be heard.
static func _loopify(s: PackedFloat32Array, xfade: int) -> PackedFloat32Array:
	var n := s.size() - xfade
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		out[i] = s[i]
	for i in xfade:
		var w := float(i) / xfade
		out[i] = s[n + i] * (1.0 - w) + s[i] * w
	return out


static func _buf(seconds: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(seconds * RATE))
	return out


static func _normalise(s: PackedFloat32Array, target: float) -> void:
	var m := 0.0
	for v in s:
		m = maxf(m, absf(v))
	if m < 0.0001:
		return
	var k := target / m
	for i in s.size():
		s[i] *= k


static func _fade_ends(s: PackedFloat32Array, seconds: float) -> void:
	var n := mini(int(seconds * RATE), s.size() / 2)
	for i in n:
		var w := float(i) / n
		s[i] *= w
		s[s.size() - 1 - i] *= w


static func _wav(s: PackedFloat32Array, rate: int, loop: bool) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(s.size() * 2)
	for i in s.size():
		bytes.encode_s16(i * 2, int(clampf(s[i], -1.0, 1.0) * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.stereo = false
	w.data = bytes
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = s.size()
	return w
