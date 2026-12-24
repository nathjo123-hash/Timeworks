class_name AudioManager
extends Node
## Plays the game's sounds: a small pool for effects, footsteps while you walk, and looping
## ambience (wind, the odd bird by day, crickets by night, water near the shore) that follows the time of day.
## Animals are heard from where they stand, and each age has its own quiet tune.

const POOL := 8
const STEP_DISTANCE := 1.7
const MIN_GAP_MSEC := 45
const SHORE_CHECK := 0.5
const SHORE_RADIUS := 7.0
const LEVELS := {"off": 0.0, "low": 0.35, "medium": 0.7, "high": 1.0}
## How loud each ambience layer is at its best (0 to 1).
const LAYER_GAIN := {"wind": 0.35, "crickets": 0.4, "water": 0.45, "rain": 0.6}

## Music: how loud, how long a tune plays before a rest, and how long the rest is (seconds).
const TUNE := 0.34
const BOSS_TUNE := 0.55
const PLAY_FOR := 100.0
const REST := [45.0, 100.0]
const HEAR := 48.0           # animals further off than this aren't heard

## A bird sings now and then, never the same one twice running, and then keeps quiet for a good while (seconds).
const BIRD_REST := [40.0, 110.0]

## With no speakers there is no point in working out voices and tunes, unless a test asks for them.
static var always := false

var main: Node3D
var player: Player
var chunks: ChunkManager
var day_night: DayNight
var snowing := false

var _pool: Array[AudioStreamPlayer] = []
var _next := 0
var _layers := {}              # name -> {"player": AudioStreamPlayer, "level": float}
var _to_build: Array = Sfx.AMBIENCE.duplicate()
var _last_pos := Vector3.ZERO
var _have_pos := false
var _step_dist := 0.0
var _shore_timer := 0.0
var _near_water := false
var _bird_wait := 25.0
var _last_bird := ""
var _last_played := {}
var _around: Array[AudioStreamPlayer3D] = []
var _next_around := 0
var _busy := -1                # the worker thread's task: voices first, then tunes
var _tune := ""                # what is playing now
var _deck: Array[AudioStreamPlayer] = []
var _level := [0.0, 0.0]
var _side := 0
var _since := 0.0
var _wait := 8.0               # the first tune waits until you have looked round


## 0 to 1 loudness for a menu setting; anything unknown counts as medium.
static func level_gain(level: String) -> float:
	return float(LEVELS.get(level, LEVELS["medium"]))


func _ready() -> void:
	for i in POOL:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_pool.append(p)
	set_level(Settings.audio_level())
	for i in 7:
		var p := AudioStreamPlayer3D.new()
		p.unit_size = 7.0
		p.max_distance = HEAR + 8.0
		p.attenuation_filter_cutoff_hz = 6000.0
		add_child(p)
		_around.append(p)
	for i in 2:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_deck.append(p)
	CreatureModel.speak = call_out
	if _on():
		_busy = WorkerThreadPool.add_task(Voices.prepare)


func _exit_tree() -> void:
	CreatureModel.speak = Callable()
	if _busy >= 0:
		WorkerThreadPool.wait_for_task_completion(_busy)
		_busy = -1


static func _on() -> bool:
	return always or DisplayServer.get_name() != "headless"


## A voice from somewhere in the world.
func call_out(name: String, at: Vector3, volume := 1.0, pitch := 1.0) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or cam.global_position.distance_to(at) > HEAR:
		return
	var now := Time.get_ticks_msec()
	if now - int(_last_played.get(name, -1000)) < (70 if name == "hoof" else 260):
		return
	var s: AudioStreamWAV = Voices.stream(name) if Voices.has(name) else Sfx.get_stream(name)
	if s == null:
		return
	_last_played[name] = now
	var p := _around[_next_around]
	_next_around = (_next_around + 1) % _around.size()
	p.global_position = at
	p.stream = s
	p.volume_db = linear_to_db(maxf(volume, 0.001))
	p.pitch_scale = clampf(pitch * randf_range(0.95, 1.05), 0.3, 3.0)
	p.play()


## The tune that suits this moment, or "" for none.
func wanted_tune() -> String:
	if main == null or Settings.choice("music") == "off":
		return ""
	if day_night != null and day_night.on_moon:
		return "moon"
	if main.cave != null:
		return "cave"
	var b: Boss = main.creatures.boss
	if b != null and is_instance_valid(b) and b.fighting():
		return "boss"
	return "age%d" % clampi(int(main.age), 1, 9)


func _music(delta: float) -> void:
	if _busy >= 0 and WorkerThreadPool.is_task_completed(_busy):
		WorkerThreadPool.wait_for_task_completion(_busy)
		_busy = -1
	var want := wanted_tune()
	_wait = maxf(0.0, _wait - delta)
	if want != _tune and _tune != "":
		_tune = ""              # the old one fades out below
		_wait = 0.0 if want == "boss" else 2.0
	elif _tune != "" and _tune != "boss":
		_since += delta
		if _since > PLAY_FOR:
			_tune = ""
			_wait = randf_range(REST[0], REST[1])
	if _tune == "" and want != "" and _wait <= (1000.0 if want == "boss" else 0.0):
		var bytes = Music.ready(want)
		if bytes != null:
			_side = 1 - _side
			_deck[_side].stream = Music.stream(bytes)
			_level[_side] = 0.0
			_deck[_side].volume_db = -60.0
			_deck[_side].play()
			_tune = want
			_since = 0.0
		elif _busy < 0 and _on():
			_busy = WorkerThreadPool.add_task(Music.prepare.bind(want))
	for i in 2:
		var full := 0.0
		if i == _side and _tune != "":
			full = BOSS_TUNE if _tune == "boss" else TUNE
		_level[i] = move_toward(_level[i], full, delta * (0.5 if want == "boss" or full == 0.0 else 0.12))
		if _level[i] <= 0.001 and full == 0.0:
			if _deck[i].playing:
				_deck[i].stop()
				_deck[i].stream = null
		else:
			_deck[i].volume_db = linear_to_db(maxf(_level[i], 0.001))


## Sets the master volume from a menu setting ("off", "low", "medium" or "high").
func set_level(level: String) -> void:
	var g := level_gain(level)
	AudioServer.set_bus_volume_db(0, -80.0 if g <= 0.0 else linear_to_db(g))


## Plays one effect. `volume` is 0 to 1; `pitch_var` shakes the pitch a little so repeats don't sound identical.
func play(name: String, volume := 1.0, pitch_var := 0.07) -> void:
	var now := Time.get_ticks_msec()
	if now - int(_last_played.get(name, -1000)) < MIN_GAP_MSEC:
		return
	_last_played[name] = now
	var p := _pool[_next]
	_next = (_next + 1) % POOL
	p.stream = Sfx.get_stream(name)
	p.volume_db = linear_to_db(maxf(volume, 0.001))
	p.pitch_scale = 1.0 + randf_range(-pitch_var, pitch_var)
	p.play()


func _process(delta: float) -> void:
	if not _to_build.is_empty():
		_build_layer(_to_build.pop_front())
	_footsteps()
	_ambience(delta)
	_birdsong(delta)
	_music(delta)


func _build_layer(name: String) -> void:
	var p := AudioStreamPlayer.new()
	p.stream = Sfx.get_stream(name)
	p.volume_db = -80.0
	add_child(p)
	_layers[name] = {"player": p, "level": 0.0}


func _footsteps() -> void:
	if player == null or not player.is_inside_tree():
		return
	var pos := player.global_position
	if not _have_pos:
		_last_pos = pos
		_have_pos = true
		return
	var d := Vector2(pos.x - _last_pos.x, pos.z - _last_pos.z).length()
	_last_pos = pos
	if player.frozen or d > 4.0:
		return
	if player.is_swimming():
		_step_dist += d
		if _step_dist >= STEP_DISTANCE * 1.5:
			_step_dist = 0.0
			play("splash", 0.35)
		return
	if not player.is_on_floor():
		return
	_step_dist += d
	if _step_dist >= STEP_DISTANCE:
		_step_dist = 0.0
		play("footstep", 0.55, 0.12)


func _ambience(delta: float) -> void:
	if day_night == null:
		return
	_shore_timer -= delta
	if _shore_timer <= 0.0:
		_shore_timer = SHORE_CHECK
		_near_water = _shore_close()
	var light := DayNight.daylight(day_night.time)
	var targets := {
		"wind": LAYER_GAIN["wind"] * lerpf(0.7, 1.0, 1.0 - light),
		"crickets": LAYER_GAIN["crickets"] * (1.0 - smoothstep(0.1, 0.5, light)),
		"water": LAYER_GAIN["water"] if _near_water else 0.0,
		"rain": 0.0 if snowing else LAYER_GAIN["rain"] * day_night.rain,
	}
	if day_night.underground:   # only a low draught
		for k in targets:
			targets[k] = LAYER_GAIN["wind"] * 0.3 if k == "wind" else 0.0
	for name in _layers:
		var layer: Dictionary = _layers[name]
		var p: AudioStreamPlayer = layer["player"]
		layer["level"] = move_toward(float(layer["level"]), float(targets[name]), delta * 0.4)
		if float(layer["level"]) <= 0.002:
			if p.playing:
				p.stop()
			continue
		p.volume_db = linear_to_db(float(layer["level"]))
		if not p.playing:
			p.play()


## One phrase from a tree somewhere near, by day and in the dry.
func _birdsong(delta: float) -> void:
	if day_night == null or day_night.underground or day_night.on_moon or day_night.rain > 0.2 or DayNight.daylight(day_night.time) < 0.5:
		return
	_bird_wait -= delta
	if _bird_wait > 0.0 or player == null or not player.is_inside_tree():
		return
	_bird_wait = randf_range(BIRD_REST[0], BIRD_REST[1])
	var songs := Sfx.SONGS.keys()
	songs.erase(_last_bird)
	_last_bird = songs[randi() % songs.size()]
	var a := randf() * TAU
	call_out(_last_bird, player.global_position + Vector3(cos(a) * 15.0, 6.0, sin(a) * 15.0), 0.4)


## True when water lies within a few metres of the player.
func _shore_close() -> bool:
	if player == null or chunks == null or not player.is_inside_tree():
		return false
	var c := player.global_position
	for k in 8:
		var a := k * TAU / 8.0
		var x := c.x + cos(a) * SHORE_RADIUS
		var z := c.z + sin(a) * SHORE_RADIUS
		if not chunks.is_loaded(ChunkManager.chunk_coord(Vector3(x, 0.0, z))):
			continue
		if chunks.ground_height(x, z) < WorldGen.SEA_LEVEL:
			return true
	return false


## For tests: the tune playing now.
func tune() -> String:
	return _tune if _deck[_side].playing else ""


## For tests: how loud an ambience layer is right now, 0 to 1.
func layer_level(name: String) -> float:
	return float(_layers[name]["level"]) if _layers.has(name) else 0.0
