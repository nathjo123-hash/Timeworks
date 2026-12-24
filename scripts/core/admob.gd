class_name AdMob
extends Node
## Google's ads (AdMob), through the compiled Poing Studios plugin in addons/ads. It only exists on a phone.
##
## Nothing here touches the internet until somebody first asks to watch an ad: only then does it ask Google
## which privacy message applies, show it if one is needed (UK and Europe), start the ads and fetch one.
## Test builds always use Google's own test ads, so nobody can click a real one by mistake.

signal waiting(on: bool)

const TEST_UNIT := "ca-app-pub-3940256099942544/5224354917"
const PATIENCE := 20.0          # seconds to wait for any one step before giving up
const FRESH := 3000.0           # an ad fetched longer ago than this is thrown away
const LATE := 1.5               # how long a reward may trail behind its ad
const NONE := "There's no ad to show right now. Try again later"
const DECLINED := "Ads need your privacy choice first. Tap again to choose"
## ConsentInformation.ConsentStatus
const NOT_REQUIRED := 1
const REQUIRED := 2
const OBTAINED := 3

## The four parts of the plugin, or stand-ins in tests.
var core: Object
var rewarded: Object
var consent: Object
var forms: Object
var testing := true
var unit := TEST_UNIT

var _step := ""                 # what is being waited for: consent, form, start, load, open, watch
var _left := 0.0
var _started := false
var _uid := -1                  # the ad being fetched or shown
var _ready_uid := -1            # an ad that is fetched and waiting
var _fetched := 0.0
var _clock := 0.0
var _wanted := false            # somebody is waiting to watch
var _paid := false
var _on_paid := Callable()
var _on_failed := Callable()


## The real thing on a phone that has it, otherwise null.
static func create() -> AdMob:
	for n in ["PoingGodotAdMob", "PoingGodotAdMobRewardedAd", "PoingGodotAdMobConsentInformation", "PoingGodotAdMobUserMessagingPlatform"]:
		if not Engine.has_singleton(n):
			return null
	var a := AdMob.new()
	a.testing = OS.is_debug_build() or not has_live_ids()
	if not a.testing:
		a.unit = str(ProjectSettings.get_setting("ads/rewarded_id", ""))
	a.connect_to(Engine.get_singleton("PoingGodotAdMob"), Engine.get_singleton("PoingGodotAdMobRewardedAd"),
		Engine.get_singleton("PoingGodotAdMobConsentInformation"), Engine.get_singleton("PoingGodotAdMobUserMessagingPlatform"))
	return a


static func has_live_ids() -> bool:
	return str(ProjectSettings.get_setting("ads/app_id", "")) != "" and str(ProjectSettings.get_setting("ads/rewarded_id", "")) != ""


func connect_to(core_part: Object, rewarded_part: Object, consent_part: Object, forms_part: Object) -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	core = core_part
	rewarded = rewarded_part
	consent = consent_part
	forms = forms_part
	# The plugin calls from Android's own threads, so everything waits for the next frame.
	var d := CONNECT_DEFERRED
	core.connect("on_initialization_complete", _on_started, d)
	consent.connect("on_consent_info_updated_success", _on_consent_known, d)
	consent.connect("on_consent_info_updated_failure", _on_consent_unknown, d)
	forms.connect("on_consent_form_load_success_listener", _on_form_ready, d)
	forms.connect("on_consent_form_load_failure_listener", _on_consent_unknown, d)
	forms.connect("on_consent_form_dismissed", _on_form_closed, d)
	rewarded.connect("on_rewarded_ad_loaded", _on_loaded, d)
	rewarded.connect("on_rewarded_ad_failed_to_load", _on_not_loaded, d)
	rewarded.connect("on_rewarded_ad_showed_full_screen_content", _on_opened, d)
	rewarded.connect("on_rewarded_ad_failed_to_show_full_screen_content", _on_not_shown, d)
	rewarded.connect("on_rewarded_ad_user_earned_reward", _on_earned, d)
	rewarded.connect("on_rewarded_ad_dismissed_full_screen_content", _on_closed, d)


## Somebody tapped an ad button.
func show(on_paid: Callable, on_failed := Callable()) -> void:
	if _wanted:
		return
	_wanted = true
	_paid = false
	_on_paid = on_paid
	_on_failed = on_failed
	waiting.emit(true)
	if _ready_uid >= 0 and _clock - _fetched < FRESH:
		_open()
	elif _step == "":
		_ready_uid = -1
		_begin()


## They changed their mind before it opened. An ad that turns up later is kept, never sprung on them.
func cancel() -> void:
	if _wanted and _step not in ["open", "watch"]:
		_wanted = false
		waiting.emit(false)


## Whether the player must be able to change their privacy choice from the menu.
func has_choices() -> bool:
	return consent != null and int(consent.call("get_privacy_options_requirement_status")) == REQUIRED


func open_choices() -> void:
	forms.call("show_privacy_options_form")


func _process(delta: float) -> void:
	tick(delta)


func tick(delta: float) -> void:
	_clock += delta
	if _step == "" or _step == "watch" or _step == "form":   # a person is reading or watching: no hurry
		return
	_left -= delta
	if _left > 0.0:
		return
	if _step == "start":
		_fetch()
	elif _step == "closed":
		_fail("You closed it early, so there's no reward this time")
	else:
		_fail(NONE)


func _wait_for(step: String) -> void:
	_step = step
	_left = PATIENCE


func _begin() -> void:
	if _started:
		_fetch()
		return
	_wait_for("consent")
	consent.call("update", {"tag_for_under_age_of_consent": false, "consent_debug_settings": null})


func _on_consent_known() -> void:
	if _step != "consent":
		return
	if int(consent.call("get_consent_status")) == REQUIRED:
		_wait_for("load_form")
		forms.call("load_consent_form")
	else:
		_go_if_allowed()


func _on_consent_unknown(_error: Dictionary) -> void:
	if _step in ["consent", "load_form"]:
		_go_if_allowed()


func _on_form_ready(uid: int) -> void:
	if _step != "load_form":
		return
	if not _wanted:
		_step = ""
		return
	_wait_for("form")
	forms.call("show", uid)


func _on_form_closed(_uid_closed: int, _error: Dictionary) -> void:
	if _step == "form":
		_go_if_allowed()


func _go_if_allowed() -> void:
	var allowed: bool = int(consent.call("get_consent_status")) in [NOT_REQUIRED, OBTAINED]
	if not allowed and not testing:
		_fail(DECLINED if int(consent.call("get_consent_status")) == REQUIRED else NONE)
		return
	_wait_for("start")
	core.call("initialize")


func _on_started(_status: Dictionary) -> void:
	if _step == "start":
		_fetch()


func _fetch() -> void:
	if not _started:
		_started = true
		# Nothing stronger than "parental guidance", whatever the age of the player.
		core.call("set_request_configuration", {"max_ad_content_rating": "PG", "tag_for_child_directed_treatment": -1,
			"tag_for_under_age_of_consent": -1}, [] as Array[String])
	_wait_for("load")
	_uid = int(rewarded.call("create"))
	rewarded.call("load", unit, {"mediation_extras": {}, "extras": {}, "google_request_agent": "Godot-PoingStudios-5.1.0"},
		[] as Array[String], _uid)


func _on_loaded(uid: int) -> void:
	if uid != _uid or _step != "load":
		return
	_ready_uid = uid
	_fetched = _clock
	_step = ""
	if _wanted:
		_open()


func _on_not_loaded(uid: int, _error: Dictionary) -> void:
	if uid == _uid and _step == "load":
		_fail(NONE)


func _open() -> void:
	_uid = _ready_uid
	_ready_uid = -1
	_wait_for("open")
	rewarded.call("show", _uid)


func _on_opened(uid: int) -> void:
	if uid == _uid and _step == "open":
		_step = "watch"


func _on_not_shown(uid: int, _error: Dictionary) -> void:
	if uid == _uid and _step in ["open", "watch"]:
		_fail(NONE)


func _on_earned(uid: int, _item: Dictionary) -> void:
	if uid == _uid and _wanted and not _paid:
		_paid = true
		_on_paid.call()
		if _step == "closed":
			_done()


func _on_closed(uid: int) -> void:
	if uid != _uid or not _wanted:
		return
	if _paid:
		_done()
	else:
		_step = "closed"    # the reward can arrive a moment after the ad has gone
		_left = LATE


func _done() -> void:
	_step = ""
	_finish()
	_fetch()          # have the next one ready


func _fail(why: String) -> void:
	_step = ""
	var told := _wanted and not _paid
	_finish()
	if told and _on_failed.is_valid():
		_on_failed.call(why)


func _finish() -> void:
	if _wanted:
		_wanted = false
		waiting.emit(false)
