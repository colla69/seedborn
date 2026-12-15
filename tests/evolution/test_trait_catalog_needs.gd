extends "res://tests/test_case.gd"

## The catalog's check of `needs_kind`, the Spark of Mind's demand for traits of one kind.

const TraitCatalog := preload("res://src/evolution/trait_catalog.gd")


func test_needs_kind_takes_known_kinds_and_whole_counts() -> void:
	var good := _trait({TraitCatalog.NEEDS_KIND: {"sense": 2.0}})
	assert_eq(TraitCatalog.from_data([good]).errors, [] as Array[String])
	for needs: Variant in [{"brain": 2}, {"sense": 0}, {"sense": 1.5}, ["sense"]]:
		var bad := _trait({TraitCatalog.NEEDS_KIND: needs})
		assert_eq(TraitCatalog.from_data([bad]).errors.size(), 1, str(needs))


func _trait(overrides: Dictionary) -> Dictionary:
	var entry := {
		"id": "test_eye",
		"name": "Test Eye",
		"description": "A made-up eye.",
		"kind": "sense",
		"tier": 0,
		"after": [],
		"requires": {},
	}
	entry.merge(overrides, true)
	return entry
