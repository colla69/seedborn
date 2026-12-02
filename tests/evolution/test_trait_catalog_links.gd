extends "res://tests/test_case.gd"

## The skill tree checks across traits: parents, tiers, excludes and regions.

const TraitCatalog := preload("res://src/evolution/trait_catalog.gd")


func test_bad_tier_is_an_error() -> void:
	for tier: Variant in [-1, 4, 1.5, "1", null]:
		var catalog := TraitCatalog.from_data([_trait({"id": "root", "tier": tier, "after": []})])
		assert_eq(catalog.errors.size(), 1, "tier %s" % tier)


func test_link_field_that_is_not_a_list_of_ids_is_an_error() -> void:
	var entry := _trait({"id": "root", "tier": 1, "after": [], "excludes": "child"})
	var catalog := TraitCatalog.from_data([entry])
	assert_eq(catalog.errors, ["root: excludes must be a list of ids"] as Array[String])


func test_tree_links_are_valid() -> void:
	var catalog := TraitCatalog.from_data(_tree({}, {}))
	assert_eq(catalog.errors, [] as Array[String])


func test_unknown_parent_is_an_error() -> void:
	var catalog := TraitCatalog.from_data(_tree({}, {"after": ["no_such"]}))
	assert_eq(catalog.errors, ["child: unknown parent no_such"] as Array[String])


func test_parent_of_the_same_or_a_higher_tier_is_an_error() -> void:
	var catalog := TraitCatalog.from_data(_tree({"tier": 2, "after": ["child"]}, {}))
	assert_true("child: parent root is not of a lower tier" in catalog.errors, str(catalog.errors))
	assert_true("root: parent child is not of a lower tier" in catalog.errors, str(catalog.errors))


func test_root_trait_with_a_parent_is_an_error() -> void:
	var catalog := TraitCatalog.from_data(_tree({}, {"tier": 0}))
	assert_true("child: a tier 0 trait cannot have parents" in catalog.errors, str(catalog.errors))


func test_tier_one_trait_without_a_parent_is_an_error() -> void:
	var catalog := TraitCatalog.from_data(_tree({}, {"tier": 1, "after": []}))
	assert_eq(catalog.errors, ["child: a tier 1 trait needs a parent"] as Array[String])


func test_higher_tier_without_parent_is_an_error() -> void:
	var catalog := TraitCatalog.from_data(_tree({}, {"after": []}))
	assert_eq(catalog.errors, ["child: a tier 2 trait needs a parent"] as Array[String])


func test_unknown_excludes_is_an_error() -> void:
	var catalog := TraitCatalog.from_data(_tree({}, {"excludes": ["no_such"]}))
	assert_eq(catalog.errors, ["child: excludes unknown trait no_such"] as Array[String])


func test_excludes_that_is_not_mutual_is_an_error() -> void:
	var catalog := TraitCatalog.from_data(_tree({"excludes": ["child"]}, {}))
	assert_eq(
		catalog.errors, ["root: excludes child, but child does not exclude it"] as Array[String]
	)


func test_mutual_excludes_is_valid() -> void:
	var catalog := TraitCatalog.from_data(_tree({"excludes": ["child"]}, {"excludes": ["root"]}))
	assert_eq(catalog.errors, [] as Array[String])


func test_unknown_region_is_an_error() -> void:
	var known := TraitCatalog.from_data(_tree({}, {"needs_region": ["shallows"]}))
	assert_eq(known.errors, [] as Array[String])
	var unknown := TraitCatalog.from_data(_tree({}, {"needs_region": ["moon_base"]}))
	assert_eq(unknown.errors, ["child: unknown region moon_base"] as Array[String])


## A tier 0 "root" and a tier 2 "child" that grows from it, overridden by the two dicts.
func _tree(root: Dictionary, child: Dictionary) -> Array:
	var root_entry := _trait({"id": "root", "tier": 0, "after": []})
	root_entry.merge(root, true)
	var child_entry := _trait({"id": "child", "tier": 2, "after": ["root"]})
	child_entry.merge(child, true)
	return [root_entry, child_entry]


func _trait(overrides: Dictionary) -> Dictionary:
	var entry := {
		"name": "Test Trait",
		"description": "A made-up trait.",
		"kind": "body",
		"requires": {"light": {"min": 2}},
	}
	entry.merge(overrides, true)
	return entry
