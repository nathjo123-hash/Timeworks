class_name Settings
extends RefCounted
## Player settings saved in user://settings.cfg.

const PATH := "user://settings.cfg"
const RADIUS := {"low": 4, "medium": 6, "high": 9}
const AUDIO_LEVELS := ["off", "low", "medium", "high"]


## The graphics choice in use, kept so nothing has to read the file to know it.
static var quality_now := "medium"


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


## Everything else is one of a few choices, and anything unknown falls back to the default.
const CHOICES := {
	"fps": {"section": "graphics", "options": ["30", "60", "max"], "default": "60"},
	"music": {"section": "audio", "options": ["off", "on"], "default": "on"},
	"look_speed": {"section": "controls", "options": ["slow", "normal", "fast"], "default": "normal"},
	"vibrate": {"section": "controls", "options": ["off", "on"], "default": "on"},
	"raids": {"section": "game", "options": ["off", "on"], "default": "on"},
	"fishing": {"section": "game", "options": ["reel in", "automatic"], "default": "reel in"},
	"show_fps": {"section": "graphics", "options": ["off", "on"], "default": "on"},
}
const LOOK_SPEEDS := {"slow": 0.6, "normal": 1.0, "fast": 1.6}
static var _cache := {}


static func choice(id: String) -> String:
	if not _cache.has(id):
		var c: Dictionary = CHOICES[id]
		var cfg := ConfigFile.new()
		cfg.load(PATH)
		var v := str(cfg.get_value(c["section"], id, c["default"]))
		_cache[id] = v if (c["options"] as Array).has(v) else c["default"]
	return _cache[id]


static func set_choice(id: String, value: String) -> void:
	var c: Dictionary = CHOICES[id]
	if not (c["options"] as Array).has(value):
		return
	_cache[id] = value
	var cfg := ConfigFile.new()
	cfg.load(PATH)
	cfg.set_value(c["section"], id, value)
	cfg.save(PATH)


static func max_fps() -> int:
	return 0 if choice("fps") == "max" else int(choice("fps"))


static func look_speed() -> float:
	return LOOK_SPEEDS[choice("look_speed")]


## A short buzz, if the phone can and you haven't turned it off.
static func buzz(ms: int) -> void:
	if choice("vibrate") == "on" and OS.has_feature("mobile"):
		Input.vibrate_handheld(ms)
