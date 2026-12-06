extends "res://tests/test_case.gd"


func test_first_names_unchanged() -> void:
	assert_eq(VillagerNames.pick([]), "Bryn", "older villages keep their first villager's name")
	assert_eq(VillagerNames.pick(["Bryn"]), "Nia")


func test_plenty_of_unique_welsh_names() -> void:
	var seen := {}
	for n in VillagerNames.NAMES:
		assert_true(not seen.has(n), "duplicate %s" % n)
		seen[n] = true
	assert_true(VillagerNames.NAMES.size() >= 100, "%d names" % VillagerNames.NAMES.size())
	for m in VillagerNames.MEN:
		assert_true(seen.has(m), "%s is in the main list" % m)


func test_family_names_after_the_list_runs_out() -> void:
	var taken: Array = VillagerNames.NAMES.duplicate()
	var a := VillagerNames.pick(taken)
	assert_eq(a, "Nia ferch Bryn", "daughters are ferch")
	taken.append(a)
	assert_eq(VillagerNames.pick(taken), "Cai ap Bryn", "sons are ap")
	var many := taken.duplicate()
	for i in 500:
		var n := VillagerNames.pick(many)
		assert_true(not many.has(n), "unique")
		many.append(n)
