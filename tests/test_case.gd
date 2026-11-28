## Base for every test file. A test is a method whose name starts with "test_".
extends RefCounted

var failures: Array[String] = []


func assert_eq(actual: Variant, expected: Variant, message: String = "") -> void:
	if actual != expected:
		failures.append("expected %s, got %s. %s" % [expected, actual, message])


func assert_true(condition: bool, message: String = "") -> void:
	if not condition:
		failures.append("expected true. %s" % message)
