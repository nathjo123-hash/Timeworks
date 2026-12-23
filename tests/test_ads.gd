extends "res://tests/test_case.gd"


class Fake:
	var pay: Callable
	func ready() -> bool:
		return true
	func show(rewarded: Callable) -> void:
		pay = rewarded


func test_no_ads_without_a_provider() -> void:
	assert_true(not Ads.available())
	assert_true(not Ads.show(func() -> void: pass))


func test_reward_only_after_watching_then_a_break() -> void:
	var got := [0]
	var f := Fake.new()
	Ads.provider = f
	assert_true(Ads.show(func() -> void: got[0] += 1))
	assert_eq(got[0], 0, "nothing yet")
	f.pay.call()
	assert_eq(got[0], 1)
	assert_true(not Ads.available(), "a break before the next one")
	Ads.provider = null
	Ads._next = 0.0
