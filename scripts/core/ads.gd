class_name Ads
extends RefCounted
## Reward ads: something extra for anyone who chooses to watch one. Nothing is ever forced, nothing in the
## game needs one, and the buttons don't exist until an ad provider is plugged in, so a build without one
## has no ads, no internet access and collects nothing.
##
## A provider is any object with ready() -> bool and show(rewarded: Callable), where rewarded is called only
## after the ad has been watched to the end. See docs/playstore/STEPS.md.

const GAP := 180.0        # seconds between one ad and the next offer

static var provider: Object = null
static var _next := 0.0


static func available() -> bool:
	return provider != null and Time.get_ticks_msec() / 1000.0 >= _next and bool(provider.call("ready"))


## Shows an ad, then calls rewarded if it was watched. Returns false when there was none to show.
static func show(rewarded: Callable) -> bool:
	if not available():
		return false
	provider.call("show", func() -> void:
		_next = Time.get_ticks_msec() / 1000.0 + GAP
		rewarded.call())
	return true
