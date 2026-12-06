class_name Settings
extends RefCounted
## Player settings saved in user://settings.cfg.

const PATH := "user://settings.cfg"
const RADIUS := {"low": 4, "medium": 6, "high": 9}
const AUDIO_LEVELS := ["off", "low", "medium", "high"]


static func view_quality() -> String:
	var cfg := ConfigFile.new()
	cfg.load(PATH)
	var q: String = cfg.get_value("graphics", "view", "medium")
	return q if RADIUS.has(q) else "medium"


static func view_radius() -> int:
	return RADIUS[view_quality()]


static func set_view_quality(q: String) -> void:
	var cfg := ConfigFile.new()
	cfg.load(PATH)
	cfg.set_value("graphics", "view", q)
	cfg.save(PATH)


static func audio_level() -> String:
	var cfg := ConfigFile.new()
	cfg.load(PATH)
	var q: String = cfg.get_value("audio", "volume", "medium")
	return q if AUDIO_LEVELS.has(q) else "medium"


static func set_audio_level(q: String) -> void:
	var cfg := ConfigFile.new()
	cfg.load(PATH)
	cfg.set_value("audio", "volume", q)
	cfg.save(PATH)
