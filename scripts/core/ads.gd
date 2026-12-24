class_name Ads
extends RefCounted
## Reward ads: something extra for anyone who chooses to watch one. Nothing is ever forced, nothing in the
## game needs one, and the buttons don't exist until an ad provider is plugged in.
##
## A provider is any object with show(rewarded: Callable, failed: Callable). rewarded is called only after
## the ad has been watched to the end; failed(why) when there was none to show. AdMob is the real one.

const GAP := 60.0         # seconds between one ad and the next
const PER_DAY := 10       # then the buttons rest until tomorrow
const PATH := "user://ads.cfg"

static var provider: Object = null
static var path := PATH
static var _next := 0.0
static var _day := ""
static var _seen := -1


## True when this build has ads at all, so there is something to offer.
static func supported() -> bool:
	return provider != null


static func available() -> bool:
	return why_not() == ""


## "" when an ad can be offered now, otherwise the reason it can't.
static func why_not() -> String:
	if provider == null:
		return "No ads in this version"
	if left_today() <= 0:
		return "That's all for today. More tomorrow"
	var wait := ceili(_next - _now())
	return "Ready again in %d s" % wait if wait > 0 else ""


static func left_today() -> int:
	_load()
	return maxi(0, PER_DAY - _seen)


## Asks for an ad, then calls rewarded if it was watched. Returns false when none can be offered.
static func show(rewarded: Callable, failed := Callable()) -> bool:
	if not available():
		return false
	var paid := [false]
	provider.call("show", func() -> void:
		if paid[0]:
			return
		paid[0] = true
		_next = _now() + GAP
		_load()
		_seen += 1
		_save()
		rewarded.call(), failed)
	return true


static func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


## The count belongs to the phone, not the world, so a new world doesn't start it again.
static func _load() -> void:
	var today := Time.get_date_string_from_system()
	if _seen >= 0 and _day == today:
		return
	var cfg := ConfigFile.new()
	cfg.load(path)
	_day = today
	_seen = int(cfg.get_value("ads", "seen", 0)) if str(cfg.get_value("ads", "day", "")) == today else 0


static func _save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("ads", "day", _day)
	cfg.set_value("ads", "seen", _seen)
	cfg.save(path)
