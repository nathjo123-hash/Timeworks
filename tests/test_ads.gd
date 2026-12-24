extends "res://tests/test_case.gd"

const TMP := "user://test_ads.cfg"


class Fake:
	var pay: Callable
	var fail: Callable
	func show(rewarded: Callable, failed: Callable) -> void:
		pay = rewarded
		fail = failed


## Stands in for the four parts of the plugin and writes down what it was asked to do.
class Part extends Object:
	signal on_initialization_complete(d: Dictionary)
	signal on_consent_info_updated_success
	signal on_consent_info_updated_failure(d: Dictionary)
	signal on_consent_form_load_success_listener(uid: int)
	signal on_consent_form_load_failure_listener(d: Dictionary)
	signal on_consent_form_dismissed(uid: int, d: Dictionary)
	signal on_rewarded_ad_loaded(uid: int)
	signal on_rewarded_ad_failed_to_load(uid: int, d: Dictionary)
	signal on_rewarded_ad_showed_full_screen_content(uid: int)
	signal on_rewarded_ad_failed_to_show_full_screen_content(uid: int, d: Dictionary)
	signal on_rewarded_ad_user_earned_reward(uid: int, d: Dictionary)
	signal on_rewarded_ad_dismissed_full_screen_content(uid: int)
	var did: Array = []
	var status := 1
	var made := -1
	func initialize() -> void: did.append("start")
	func set_request_configuration(c: Dictionary, _ids: Array) -> void: did.append("rating " + c["max_ad_content_rating"])
	func update(_d: Dictionary) -> void: did.append("consent")
	func get_consent_status() -> int: return status
	func get_privacy_options_requirement_status() -> int: return 2
	func load_consent_form() -> void: did.append("form")
	func show(uid: int) -> void: did.append("show %d" % uid)
	func create() -> int:
		made += 1
		return made
	func load(unit: String, _r: Dictionary, _k: Array, uid: int) -> void: did.append("load %d %s" % [uid, unit])


var _parts: Array = []
var _got := 0
var _why := ""


func _fresh() -> void:
	Ads.path = TMP
	if FileAccess.file_exists(TMP):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TMP))
	Ads._seen = -1
	Ads._next = 0.0
	Ads.provider = null


func _done() -> void:
	_fresh()
	Ads.path = Ads.PATH


func _admob() -> AdMob:
	_parts = [Part.new(), Part.new(), Part.new(), Part.new()]
	_got = 0
	_why = ""
	var a := AdMob.new()
	a.testing = false
	a.unit = "real"
	a.connect_to(_parts[0], _parts[1], _parts[2], _parts[3])
	return a


func _ask(a: AdMob) -> void:
	a.show(func() -> void: _got += 1, func(w: String) -> void: _why = w)


func _tidy(a: AdMob) -> void:
	a.free()
	for p in _parts:
		p.free()


func test_no_ads_without_a_provider() -> void:
	_fresh()
	assert_true(not Ads.supported())
	assert_true(not Ads.available())
	assert_true(not Ads.show(func() -> void: pass))
	_done()


func test_reward_once_after_watching_then_a_break() -> void:
	_fresh()
	var got := [0]
	var f := Fake.new()
	Ads.provider = f
	assert_true(Ads.show(func() -> void: got[0] += 1))
	assert_eq(got[0], 0, "nothing yet")
	assert_eq(Ads.left_today(), Ads.PER_DAY, "asking doesn't use one up")
	f.pay.call()
	f.pay.call()
	assert_eq(got[0], 1, "paid once however often it is told")
	assert_eq(Ads.left_today(), Ads.PER_DAY - 1)
	assert_true(not Ads.available(), "a break before the next one")
	_done()


func test_the_day_has_a_limit_that_survives_a_restart() -> void:
	_fresh()
	var f := Fake.new()
	Ads.provider = f
	for i in Ads.PER_DAY:
		Ads._next = 0.0
		assert_true(Ads.show(func() -> void: pass))
		f.pay.call()
	Ads._next = 0.0
	Ads._seen = -1       # as if the game had just been opened again
	assert_eq(Ads.left_today(), 0)
	assert_true(not Ads.show(func() -> void: pass))
	Ads._day = "2001-01-01"
	var cfg := ConfigFile.new()
	cfg.set_value("ads", "day", "2001-01-01")
	cfg.set_value("ads", "seen", 10)
	cfg.save(TMP)
	assert_eq(Ads.left_today(), Ads.PER_DAY, "and starts again the next day")
	_done()


func test_nothing_is_asked_of_google_until_somebody_wants_an_ad() -> void:
	var a := _admob()
	for i in 100:
		a.tick(1.0)
	for p in _parts:
		assert_eq(p.did, [])
	_tidy(a)


func test_a_whole_ad_from_tap_to_reward() -> void:
	var a := _admob()
	_ask(a)
	assert_eq(_parts[2].did, ["consent"])
	assert_eq(_parts[0].did, [], "the ads don't start before the privacy check")
	a._on_consent_known()
	assert_eq(_parts[0].did, ["start"])
	a._on_started({})
	assert_eq(_parts[0].did, ["start", "rating PG"])
	assert_eq(_parts[1].did, ["load 0 real"])
	a._on_loaded(0)
	assert_eq(_parts[1].did[-1], "show 0")
	a._on_opened(0)
	a.tick(500.0)
	assert_eq(_why, "", "a long ad isn't cut off")
	a._on_earned(0, {})
	a._on_closed(0)
	assert_eq(_got, 1)
	assert_eq(_parts[1].did[-1], "load 1 real", "the next one is fetched ready")
	a._on_loaded(1)
	assert_eq(_parts[1].did[-1], "load 1 real", "but never opens by itself")
	_ask(a)
	assert_eq(_parts[1].did[-1], "show 1")
	_tidy(a)


func test_the_privacy_message_comes_first_where_the_law_asks() -> void:
	var a := _admob()
	_parts[2].status = AdMob.REQUIRED
	_ask(a)
	a._on_consent_known()
	assert_eq(_parts[3].did, ["form"])
	a._on_form_ready(0)
	assert_eq(_parts[3].did, ["form", "show 0"])
	a.tick(300.0)
	assert_eq(_why, "", "they can read it in their own time")
	a._on_form_closed(0, {})
	assert_eq(_parts[0].did, [], "no choice, no ads")
	assert_true(_why != "")
	_ask(a)
	a._on_consent_known()
	a._on_form_ready(1)
	_parts[2].status = AdMob.OBTAINED
	a._on_form_closed(1, {})
	assert_eq(_parts[0].did, ["start"])
	_tidy(a)


func test_closing_early_earns_nothing_but_a_late_reward_still_counts() -> void:
	for late in [false, true]:
		var a := _admob()
		_ask(a)
		a._on_consent_known()
		a._on_started({})
		a._on_loaded(0)
		a._on_opened(0)
		a._on_closed(0)
		if late:
			a._on_earned(0, {})
		a.tick(5.0)
		assert_eq(_got, 1 if late else 0)
		assert_eq(_why == "", late)
		_tidy(a)


func test_changing_your_mind_means_no_ad_opens() -> void:
	var a := _admob()
	_ask(a)
	a._on_consent_known()
	a._on_started({})
	a.cancel()
	a._on_loaded(0)
	assert_eq(_parts[1].did, ["load 0 real"], "kept, not shown")
	_ask(a)
	assert_eq(_parts[1].did[-1], "show 0")
	_tidy(a)


func test_no_signal_gives_up_politely_and_can_be_tried_again() -> void:
	var a := _admob()
	_ask(a)
	a.tick(AdMob.PATIENCE + 1.0)
	assert_eq(_why, AdMob.NONE)
	_ask(a)
	assert_eq(_parts[2].did, ["consent", "consent"])
	a._on_consent_known()
	a._on_started({})
	a._on_not_loaded(0, {})
	assert_eq(_got, 0)
	_ask(a)
	assert_eq(_parts[1].did[-1], "load 1 real")
	_tidy(a)


func test_every_crate_is_real_and_fits_an_empty_bag() -> void:
	for age in range(1, 10):
		for kind in AdRewards.CRATES:
			var c := AdRewards.crate(kind, age)
			assert_true(not c.is_empty())
			for id in c:
				assert_true(ItemDB.exists(id), id)
			assert_true(Inventory.new().fits(c))


func test_research_halves_what_is_left() -> void:
	var r := Research.new()
	r.current = "stone_tools"
	r.progress = 20.0
	r.halve()
	assert_near(r.progress, 70.0)
	assert_near(r.seconds_left(0), 50.0)


func test_building_help_is_half_rounded_up() -> void:
	assert_eq(AdRewards.building_help({"need": {"log": 5, "stone": 1}}), {"log": 3, "stone": 1})


func test_test_builds_use_test_ads() -> void:
	assert_eq(AdMob.TEST_UNIT.split("/")[0], "ca-app-pub-3940256099942544")
	for v in ["ads-debug", "ads-release", "core-debug", "core-release"]:
		assert_true(FileAccess.file_exists("res://addons/ads/bin/poing-godot-admob-%s.aar" % v))
	assert_true(FileAccess.get_file_as_string("res://addons/ads/export_plugin.gd").contains("if debug or live"))
