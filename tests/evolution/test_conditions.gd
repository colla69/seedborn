extends "res://tests/test_case.gd"

const Conditions := preload("res://src/evolution/conditions.gd")
const TraitCatalog := preload("res://src/evolution/trait_catalog.gd")

const VOLCANIC := {
	"any_of": [{"temperature": {"min": 3}}, {"geology": {"any": ["sulfur", "silicon"]}}]
}


func test_any_of_is_met_when_one_option_is_met() -> void:
	assert_true(Conditions.meets(_dials(3, []), VOLCANIC))
	assert_true(Conditions.meets(_dials(1, ["silicon"]), VOLCANIC))
	assert_true(Conditions.meets(_dials(4, ["sulfur"]), VOLCANIC))
	assert_true(not Conditions.meets(_dials(2, ["iron"]), VOLCANIC))


func test_keys_beside_any_of_must_all_be_met() -> void:
	var requires := VOLCANIC.duplicate()
	requires["light"] = {"min": 2}
	assert_true(Conditions.meets(_dials(3, [], 2), requires))
	assert_true(not Conditions.meets(_dials(3, [], 1), requires))


func test_any_of_is_a_valid_requires() -> void:
	var requires := VOLCANIC.duplicate()
	requires["light"] = {"min": 1}
	assert_eq(TraitCatalog.check_requires("test_fin", requires), [] as Array[String])


func test_bad_entry_inside_any_of_is_an_error() -> void:
	var requires := {"any_of": [{"temperature": {"min": 3}}, {"geology": {"any": ["gold"]}}]}
	assert_eq(
		TraitCatalog.check_requires("test_fin", requires),
		["test_fin any_of: unknown material gold"] as Array[String]
	)
	for bad: Variant in [[], {"temperature": {"min": 3}}, ["hot"]]:
		var errors := TraitCatalog.check_requires("test_fin", {"any_of": bad})
		assert_eq(errors.size(), 1, str(bad))


func _dials(temperature: int, geology: Array, light: int = 2) -> Dictionary:
	return {"temperature": temperature, "geology": geology, "light": light}
