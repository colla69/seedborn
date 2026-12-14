extends "res://tests/test_case.gd"

## Every tier 1 and tier 2 trait of the shipped catalog has a child that fits every game
## the trait fits, so no trait in a tree can end up without a child.

const TraitCatalog := preload("res://src/evolution/trait_catalog.gd")
const Conditions := preload("res://src/evolution/conditions.gd")
const Planet := preload("res://src/world/planet.gd")
const SkillTree := preload("res://src/evolution/skill_tree.gd")


func test_every_tier_one_and_tier_two_trait_has_a_child_as_permissive_as_itself() -> void:
	var catalog := TraitCatalog.load_file(TraitCatalog.DEFAULT_PATH)
	assert_eq(catalog.errors, [] as Array[String])
	# The top traits of the catalog, where the rarities start, need no child.
	var top_tier := SkillTree.top_tier_of(catalog.traits)
	for parent: Dictionary in catalog.traits:
		if int(parent["tier"]) == top_tier:
			continue
		var children: Array = catalog.traits.filter(
			func(child: Dictionary) -> bool: return child.get("after", []).has(parent["id"])
		)
		assert_true(
			children.any(func(child: Dictionary) -> bool: return is_as_permissive(child, parent)),
			"%s has no child as permissive as itself" % parent["id"]
		)


func test_a_child_without_conditions_is_as_permissive_as_any_parent() -> void:
	var parent := {
		"requires": {"chemistry": {"any": ["carbon"]}, "light": {"min": 2}},
		"needs_region": ["shallows"],
	}
	assert_true(is_as_permissive({"requires": {}}, parent), "no conditions")


func test_a_child_with_a_wider_or_equal_condition_is_as_permissive() -> void:
	var parent := {"requires": _all_kinds_of_condition()}
	var child := {
		"requires":
		{
			"chemistry": {"any": ["carbon", "iron"]},
			"light": {"min": 1},
			"liquid": {"in": ["water", "none"]},
			"geology": {"any": ["iron"]},
		},
		"needs_region": [],
	}
	assert_true(is_as_permissive(child, parent), "wider or equal")


func test_a_child_with_a_stricter_condition_is_not_as_permissive() -> void:
	var parent := {"requires": _all_kinds_of_condition(), "needs_region": ["shallows"]}
	var stricter: Array[Dictionary] = [
		{"requires": {"chemistry": {"any": ["iron"]}}},
		{"requires": {"light": {"min": 3}}},
		{"requires": {"light": {"max": 3}}},
		{"requires": {"gravity": {"max": 2}}},
		{"requires": {"liquid": {"in": ["none"]}}},
		{"requires": {"geology": {"any": ["copper"]}}},
		{"requires": {}, "needs_region": ["open_sea"]},
	]
	for child: Dictionary in stricter:
		assert_true(not is_as_permissive(child, parent), str(child))
	assert_true(
		not is_as_permissive({"requires": {}, "needs_region": ["shallows"]}, {"requires": {}}),
		"a region need where the parent has none"
	)


## True when every game that the parent's conditions allow also allows the child.
static func is_as_permissive(child: Dictionary, parent: Dictionary) -> bool:
	var regions: Array = child.get("needs_region", [])
	var parent_regions: Array = parent.get("needs_region", [])
	if (
		not regions.is_empty()
		and (parent_regions.is_empty() or not _covers(regions, parent_regions))
	):
		return false
	var requires: Dictionary = child["requires"]
	var parent_requires: Dictionary = parent["requires"]
	for dial: String in requires:
		if not parent_requires.has(dial):
			return false
		if not _is_as_wide(dial, requires[dial], parent_requires[dial]):
			return false
	return true


static func _is_as_wide(dial: String, condition: Variant, parent_condition: Variant) -> bool:
	if dial == Conditions.ANY_OF:
		return condition == parent_condition
	if dial == Planet.LIQUID_DIAL:
		return _covers(condition["in"], parent_condition["in"])
	if dial == Conditions.CHEMISTRY_DIAL or dial == Planet.GEOLOGY_DIAL:
		return _covers(condition["any"], parent_condition["any"])
	return (
		condition.get("min", Planet.LEVEL_MIN) <= parent_condition.get("min", Planet.LEVEL_MIN)
		and condition.get("max", Planet.LEVEL_MAX) >= parent_condition.get("max", Planet.LEVEL_MAX)
	)


static func _covers(wide: Array, narrow: Array) -> bool:
	return narrow.all(func(item: Variant) -> bool: return wide.has(item))


func _all_kinds_of_condition() -> Dictionary:
	return {
		"chemistry": {"any": ["carbon"]},
		"light": {"min": 2},
		"gravity": {"max": 3},
		"liquid": {"in": ["water"]},
		"geology": {"any": ["iron"]},
	}
