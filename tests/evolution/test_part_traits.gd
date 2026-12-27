extends "res://tests/test_case.gd"

const PartTraits := preload("res://src/evolution/part_traits.gd")


func test_a_trait_is_found_by_its_id_with_its_parts() -> void:
	var found := PartTraits.trait_by_id("night_eyes")
	assert_eq(found["tree"], "senses")
	assert_eq(PartTraits.parts_of("night_eyes"), ["eyes"])
	assert_eq(PartTraits.parts_of("digging_claws"), ["front", "back"])


func test_an_unknown_id_gives_nothing() -> void:
	assert_true(PartTraits.trait_by_id("no_such_trait").is_empty())
	assert_eq(PartTraits.parts_of("no_such_trait"), [])


func test_the_eyes_that_replace_each_other_form_a_group() -> void:
	var groups := PartTraits.swaps().filter(
		func(group: Array) -> bool: return group.has("night_eyes")
	)
	assert_eq(groups.size(), 1)
	assert_true((groups[0] as Array).has("hawk_sight"))
