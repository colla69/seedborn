extends "res://tests/test_case.gd"

const TraitCatalog := preload("res://src/evolution/trait_catalog.gd")
const ChemistryPicker := preload("res://src/evolution/chemistry_picker.gd")

## Tier 1 traits that only one chemistry can grow: 3 each, but silicon has one more for
## each of its lava-free worlds (methane seas and dry).
const OWN_TRAIT_COUNTS := {"silicon": 5}
## Short and vivid, shown as the note on a trait card (concept, "The story", 12 Dec 2026).
const MAX_DESCRIPTION_WORDS := 15


func _trait(overrides: Dictionary) -> Dictionary:
	var entry := {
		"id": "test_fin",
		"name": "Test Fin",
		"description": "A made-up fin.",
		"kind": "body",
		"tier": 0,
		"after": [],
		"requires": {"light": {"min": 2}},
	}
	entry.merge(overrides, true)
	return entry


func test_every_shipped_description_is_one_short_line() -> void:
	var catalog := TraitCatalog.load_file(TraitCatalog.DEFAULT_PATH)
	for entry: Dictionary in catalog.traits:
		var description := String(entry["description"]).strip_edges()
		var words := description.split(" ", false).size()
		assert_true(words > 0, entry["id"] + " has no description")
		assert_true(
			words <= MAX_DESCRIPTION_WORDS,
			"%s has %d words: %s" % [entry["id"], words, description]
		)


func test_shipped_catalog_loads_without_errors() -> void:
	var catalog := TraitCatalog.load_file(TraitCatalog.DEFAULT_PATH)
	assert_eq(catalog.errors, [] as Array[String])
	assert_true(
		catalog.traits.size() >= 80 and catalog.traits.size() <= 110,
		"got %d traits" % catalog.traits.size()
	)
	for chemistry: Dictionary in ChemistryPicker.all_chemistries():
		var own: Array[Dictionary] = catalog.traits.filter(
			func(entry: Dictionary) -> bool:
				return (
					entry["tier"] == 1
					and entry["requires"].get("chemistry", {}).get("any", []) == [chemistry["id"]]
				)
		)
		var expected: int = OWN_TRAIT_COUNTS.get(chemistry["id"], 3)
		assert_eq(own.size(), expected, "traits only for %s" % chemistry["id"])
	for entry: Dictionary in catalog.traits:
		if int(entry["tier"]) == 1:
			assert_eq(entry["after"], ["seed_of_life"], "%s grows from the root" % entry["id"])
		var requires: Dictionary = entry["requires"]
		if requires.has("chemistry"):
			assert_true(requires.size() >= 2, "%s needs a planet dial or a liquid" % entry["id"])


func test_shipped_catalog_uses_every_dial() -> void:
	var catalog := TraitCatalog.load_file(TraitCatalog.DEFAULT_PATH)
	var used: Array[String] = catalog.used_dials()
	for dial: String in TraitCatalog.all_dials():
		assert_true(used.has(dial), "no trait requires %s" % dial)


func test_shipped_catalog_has_traits_that_need_low_values() -> void:
	var catalog := TraitCatalog.load_file(TraitCatalog.DEFAULT_PATH)
	var low_count := 0
	for entry: Dictionary in catalog.traits:
		for dial: String in entry["requires"]:
			if entry["requires"][dial].has("max"):
				low_count += 1
	assert_true(low_count >= 3, "only %d conditions need low values" % low_count)


func test_valid_trait_has_no_errors() -> void:
	var catalog := TraitCatalog.from_data([_trait({})])
	assert_eq(catalog.errors, [] as Array[String])
	assert_eq(catalog.traits.size(), 1)


func test_needs_kind_takes_known_kinds_and_whole_counts() -> void:
	var good := _trait({TraitCatalog.NEEDS_KIND: {"sense": 2.0}})
	assert_eq(TraitCatalog.from_data([good]).errors, [] as Array[String])
	for needs: Variant in [{"brain": 2}, {"sense": 0}, {"sense": 1.5}, ["sense"]]:
		var bad := _trait({TraitCatalog.NEEDS_KIND: needs})
		assert_eq(TraitCatalog.from_data([bad]).errors.size(), 1, str(needs))


func test_unknown_dial_is_an_error() -> void:
	var catalog := TraitCatalog.from_data([_trait({"requires": {"humidity": {"min": 1}}})])
	assert_eq(catalog.errors.size(), 1)
	assert_true("unknown dial humidity" in catalog.errors[0], str(catalog.errors))
	assert_eq(catalog.traits.size(), 0)


func test_empty_id_is_an_error() -> void:
	var catalog := TraitCatalog.from_data([_trait({"id": ""})])
	assert_eq(catalog.errors, ["a trait has an empty id"] as Array[String])


func test_duplicate_id_is_an_error() -> void:
	var catalog := TraitCatalog.from_data([_trait({}), _trait({})])
	assert_eq(catalog.errors, ["test_fin: the id is used twice"] as Array[String])


func test_unknown_kind_is_an_error() -> void:
	var catalog := TraitCatalog.from_data([_trait({"kind": "magic"})])
	assert_eq(catalog.errors.size(), 1)


func test_unknown_liquid_is_an_error() -> void:
	var catalog := TraitCatalog.from_data([_trait({"requires": {"liquid": {"in": ["lava"]}}})])
	assert_eq(catalog.errors, ["test_fin: unknown liquid lava"] as Array[String])


func test_new_liquids_are_valid() -> void:
	var condition := {"liquid": {"in": ["methane", "molten_rock"]}}
	var catalog := TraitCatalog.from_data([_trait({"requires": condition})])
	assert_eq(catalog.errors, [] as Array[String])


func test_geology_condition_is_valid() -> void:
	var condition := {"geology": {"any": ["iron", "copper"]}}
	var catalog := TraitCatalog.from_data([_trait({"requires": condition})])
	assert_eq(catalog.errors, [] as Array[String])


func test_unknown_material_is_an_error() -> void:
	var condition := {"geology": {"any": ["gold"]}}
	var catalog := TraitCatalog.from_data([_trait({"requires": condition})])
	assert_eq(catalog.errors, ["test_fin: unknown material gold"] as Array[String])


func test_chemistry_condition_takes_only_known_chemistries() -> void:
	var known := {"chemistry": {"any": ["iron", "crystal"]}}
	assert_eq(TraitCatalog.from_data([_trait({"requires": known})]).errors, [] as Array[String])
	var unknown := {"chemistry": {"any": ["gold"]}}
	assert_eq(
		TraitCatalog.from_data([_trait({"requires": unknown})]).errors,
		["test_fin: unknown chemistry gold"] as Array[String]
	)
	var without_any := {"chemistry": {"in": ["iron"]}}
	assert_eq(TraitCatalog.from_data([_trait({"requires": without_any})]).errors.size(), 1)


func test_geology_without_any_is_an_error() -> void:
	var condition := {"geology": {"in": ["iron"]}}
	var catalog := TraitCatalog.from_data([_trait({"requires": condition})])
	assert_eq(catalog.errors.size(), 1)


func test_unknown_condition_key_is_an_error() -> void:
	var catalog := TraitCatalog.from_data([_trait({"requires": {"light": {"above": 2}}})])
	assert_eq(catalog.errors.size(), 1)


func test_min_above_max_is_an_error() -> void:
	var catalog := TraitCatalog.from_data([_trait({"requires": {"light": {"min": 3, "max": 1}}})])
	assert_eq(catalog.errors.size(), 1)


func test_missing_file_is_an_error() -> void:
	var catalog := TraitCatalog.load_file("res://data/no_such_file.json")
	assert_eq(catalog.errors.size(), 1)


func test_level_outside_the_scale_is_an_error() -> void:
	var catalog := TraitCatalog.from_data([_trait({"requires": {"light": {"min": 5}}})])
	assert_eq(catalog.errors, ["test_fin: light min must be between 0 and 4"] as Array[String])
	catalog = TraitCatalog.from_data([_trait({"requires": {"gravity": {"max": -1}}})])
	assert_eq(catalog.errors.size(), 1)


func test_duplicate_id_with_spaces_is_an_error() -> void:
	var catalog := TraitCatalog.from_data([_trait({}), _trait({"id": " test_fin "})])
	assert_eq(catalog.errors, ["test_fin: the id is used twice"] as Array[String])
