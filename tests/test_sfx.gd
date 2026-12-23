extends "res://tests/test_case.gd"


func test_every_effect_is_a_real_short_sound() -> void:
	for name in Sfx.NAMES:
		var s := Sfx.get_stream(name)
		assert_true(s is AudioStreamWAV, name)
		var d := Sfx.duration(s)
		assert_true(d > 0.03 and d < 3.0, "%s length %.2f" % [name, d])
		var p := Sfx.peak(s)
		assert_true(p > 0.3 and p <= 1.0, "%s peak %.2f" % [name, p])
		assert_eq(s.loop_mode, AudioStreamWAV.LOOP_DISABLED, name)


func test_ambience_loops_and_stays_quiet_enough_to_mix() -> void:
	for name in Sfx.AMBIENCE:
		var s := Sfx.get_stream(name)
		assert_eq(s.loop_mode, AudioStreamWAV.LOOP_FORWARD, name)
		assert_eq(s.loop_end, s.data.size() / 2, name)
		assert_true(Sfx.duration(s) >= 4.0 and Sfx.duration(s) <= 8.0, name)
		assert_true(Sfx.peak(s) > 0.3, name)
		assert_eq(s.mix_rate, Sfx.AMBIENT_RATE, name)


func test_sounds_are_the_same_every_time() -> void:
	var a := Sfx.get_stream("coin").data
	var b := Sfx.get_stream("chop").data
	Sfx.clear_cache()
	assert_eq(Sfx.get_stream("coin").data, a)
	assert_eq(Sfx.get_stream("chop").data, b)
	assert_true(a != b)


func test_loop_join_has_no_jump() -> void:
	for name in Sfx.AMBIENCE:
		var s := Sfx.get_stream(name)
		var last := s.data.decode_s16(s.data.size() - 2)
		var first := s.data.decode_s16(0)
		# The join is no bigger than the biggest step inside the sound.
		var biggest := 0
		for i in range(2, 4000, 2):
			biggest = maxi(biggest, absi(s.data.decode_s16(i) - s.data.decode_s16(i - 2)))
		assert_true(absi(last - first) <= biggest * 3 + 200, "%s seam %d vs %d" % [name, absi(last - first), biggest])


func test_volume_levels() -> void:
	assert_near(AudioManager.level_gain("off"), 0.0)
	assert_near(AudioManager.level_gain("high"), 1.0)
	assert_true(AudioManager.level_gain("low") < AudioManager.level_gain("medium"))
	assert_near(AudioManager.level_gain("nonsense"), AudioManager.level_gain("medium"))
	for q in Settings.AUDIO_LEVELS:
		assert_true(AudioManager.LEVELS.has(q), q)


func test_every_animal_has_a_voice() -> void:
	for t in CreatureModel.HABITS:
		assert_true(CreatureModel.SAYS.has(t), t)
		for word in CreatureModel.SAYS[t]:
			assert_true(Voices.has(word), "%s says %s" % [t, word])
	for name in Voices.VOICES:
		var s := Voices.make(name)
		var top := 0.0
		for v in s:
			top = maxf(top, absf(v))
		assert_true(top > 0.5 and top <= 1.0, "%s peak %.2f" % [name, top])
		assert_true(absf(s[0]) < 0.05 and absf(s[-1]) < 0.05, name + " starts and ends quietly")


func test_tunes_fill_their_bars_and_loop() -> void:
	for name in Music.THEMES:
		var t: Dictionary = Music.THEMES[name]
		assert_eq(t["tune"].size(), t["chords"].size(), name)
		for bar in t["tune"]:
			var sum := 0.0
			for w in str(bar).split(" "):
				sum += float(w.split(":")[1])
			assert_near(sum, float(t["beat"]), 0.01, "%s: %s" % [name, bar])
	for age in Ages.AGES.size():
		assert_true(Music.THEMES.has("age%d" % (age + 1)), "a tune for age %d" % (age + 1))
	var s := Music.compose("boss")
	assert_near(s.size() / float(Music.RATE), 16 * 4 * 60.0 / 132.0, 0.1)
	assert_true(absf(s[0] - s[-1]) < 0.1, "no click where it loops")
