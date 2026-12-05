extends RefCounted
## Base class for tests run by tests/run_tests.gd.

var failures: Array[String] = []


func assert_eq(a, b, msg := "") -> void:
	if a != b:
		failures.append("expected %s == %s %s" % [str(a), str(b), msg])


func assert_true(v, msg := "") -> void:
	if not v:
		failures.append("expected true %s" % msg)


func assert_near(a: float, b: float, eps := 0.001, msg := "") -> void:
	if absf(a - b) > eps:
		failures.append("expected %f ≈ %f %s" % [a, b, msg])
