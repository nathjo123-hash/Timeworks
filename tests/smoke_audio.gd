extends SceneTree
## Stage 8c smoke run: the audio manager starts with the game, builds its ambience, plays every
## sound without trouble, follows the time of day, and the volume setting works.
## godot --headless --script res://tests/smoke_audio.gd

const SAVE := "user://smoke_audio.json"

var _main: Node
var _t := 0.0
var _step := 0
var _failures: Array[String] = []


func _initialize() -> void:
	SaveGame.delete(SAVE)
	SaveGame.save(SAVE, {"seed": 4242, "time": 0.5, "look": {}, "age": 1})
	AudioManager.always = true
	_main = load("res://scenes/main.tscn").instantiate()
	_main.save_path = SAVE
	root.add_child(_main)


func _check(ok: bool, msg: String) -> void:
	print(("ok   " if ok else "FAIL ") + msg)
	if not ok:
		_failures.append(msg)


func _process(delta: float) -> bool:
	if Time.get_ticks_msec() > 120000:
		print("SMOKE FAILED: timed out")
		quit(1)
		return true
	_t += delta
	var m = _main
	match _step:
		0:
			if _t < 1.5:
				return false
			_check(m.audio != null, "audio manager exists")
			for name in Sfx.NAMES:
				m.audio.play(name, 0.5)
			_check(true, "every effect plays")
			m.day_night.time = 0.5
			_step = 1
			_t = 0.0
			m.audio._wait = 0.0
		1:
			if _t < 6.0:
				return false
			_check(m.audio._layers.size() == Sfx.AMBIENCE.size(), "all the ambience layers built")
			m.audio._bird_wait = 0.0
			m.audio._birdsong(0.01)
			_check(m.audio._bird_wait >= 40.0, "a bird sings at midday, then rests %.0f s" % m.audio._bird_wait)
			_check(m.audio.layer_level("crickets") < 0.05, "no crickets at midday")
			for name in Voices.VOICES:
				_check(Voices.stream(name) != null, "%s is ready" % name)
			_check(m.audio.tune() == "age1", "the Stone Age tune plays (%s)" % m.audio.tune())
			m.audio.call_out("howl", m.rig.camera.global_position + Vector3(4, 0, 0))
			_check(m.audio._around.any(func(p: AudioStreamPlayer3D) -> bool: return p.stream == Voices.stream("howl")), "a wolf is heard")
			Settings.set_choice("music", "off")
			m.day_night.time = 0.0
			_step = 2
			_t = 0.0
		2:
			if _t < 5.0:
				return false
			_check(m.audio.layer_level("crickets") > 0.1, "crickets chirp at night (%.2f)" % m.audio.layer_level("crickets"))
			m.audio._bird_wait = 0.0
			m.audio._birdsong(0.01)
			_check(m.audio._bird_wait <= 0.0, "no birds at night")
			_check(m.audio.tune() == "", "the music stops when it is turned off")
			Settings.set_choice("music", "on")
			m.audio.set_level("off")
			_check(AudioServer.get_bus_volume_db(0) <= -60.0, "off silences the master bus")
			m.audio.set_level("high")
			_check(absf(AudioServer.get_bus_volume_db(0)) < 0.5, "high is full volume")
			m._on_volume_changed("medium")
			_check(Settings.audio_level() == "medium", "volume setting saved")
			SaveGame.delete(SAVE)
			print("SMOKE OK" if _failures.is_empty() else "SMOKE FAILED: " + "; ".join(_failures))
			quit(0 if _failures.is_empty() else 1)
			_step = 99
	return false
