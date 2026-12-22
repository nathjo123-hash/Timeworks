class_name AudioManager
extends Node
## Plays the game's sounds: a small pool for effects, footsteps while you walk, and looping
## ambience (wind, birds by day, crickets by night, water near the shore) that follows the time of day.

const POOL := 8
const STEP_DISTANCE := 1.7
const MIN_GAP_MSEC := 45
const SHORE_CHECK := 0.5
const SHORE_RADIUS := 7.0
const LEVELS := {"off": 0.0, "low": 0.35, "medium": 0.7, "high": 1.0}
## How loud each ambience layer is at its best (0 to 1).
const LAYER_GAIN := {"wind": 0.35, "birds": 0.5, "crickets": 0.4, "water": 0.45, "rain": 0.6}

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
var _last_played := {}


## 0 to 1 loudness for a menu setting; anything unknown counts as medium.
static func level_gain(level: String) -> float:
	return float(LEVELS.get(level, LEVELS["medium"]))


func _ready() -> void:
	for i in POOL:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_pool.append(p)
	set_level(Settings.audio_level())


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
		"birds": LAYER_GAIN["birds"] * smoothstep(0.35, 0.8, light) * (1.0 - day_night.rain),
		"crickets": LAYER_GAIN["crickets"] * (1.0 - smoothstep(0.1, 0.5, light)),
		"water": LAYER_GAIN["water"] if _near_water else 0.0,
		"rain": 0.0 if snowing else LAYER_GAIN["rain"] * day_night.rain,
	}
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


## For tests: how loud an ambience layer is right now, 0 to 1.
func layer_level(name: String) -> float:
	return float(_layers[name]["level"]) if _layers.has(name) else 0.0
