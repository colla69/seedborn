extends "res://tests/test_case.gd"

const EventCatalog := preload("res://src/world/event_catalog.gd")

const BIOME_IDS: Array[String] = ["test_bog", "test_peak"]


func test_shipped_events_load_without_errors() -> void:
	var catalog := EventCatalog.load_file(EventCatalog.DEFAULT_PATH)
	assert_eq(catalog.errors, [] as Array[String])
	assert_true(catalog.events.size() >= 8, "%d events" % catalog.events.size())


func test_good_events_have_no_errors() -> void:
	var catalog := EventCatalog.from_data([_regional({}), _global({})], BIOME_IDS)
	assert_eq(catalog.errors, [] as Array[String])
	assert_eq(catalog.events.size(), 2)
	var without_biomes := _regional({})
	without_biomes.erase("biomes")
	assert_eq(EventCatalog.from_data([without_biomes], BIOME_IDS).errors, [] as Array[String])


func test_unknown_dial_is_an_error() -> void:
	var catalog := EventCatalog.from_data(
		[_regional({"requires": {"humidity": {"min": 1}}})], BIOME_IDS
	)
	assert_eq(catalog.errors, ["test_hail: unknown dial humidity"] as Array[String])
	assert_eq(catalog.events.size(), 0)
	catalog = EventCatalog.from_data([_regional({"modifiers": {"humidity": 1}})], BIOME_IDS)
	assert_eq(catalog.errors, ["test_hail: unknown dial humidity in modifiers"] as Array[String])
	catalog = EventCatalog.from_data(
		[_regional({"requires": {"chemistry": {"any": ["iron"]}}})], BIOME_IDS
	)
	assert_eq(catalog.errors, ["test_hail: unknown dial chemistry"] as Array[String])


func test_bad_entry_inside_any_of_is_an_error() -> void:
	var good := {"any_of": [{"temperature": {"min": 3}}, {"geology": {"any": ["sulfur"]}}]}
	assert_eq(
		EventCatalog.from_data([_regional({"requires": good})], BIOME_IDS).errors,
		[] as Array[String]
	)
	var catalog := EventCatalog.from_data(
		[_regional({"requires": {"any_of": [{"humidity": {"min": 1}}]}})], BIOME_IDS
	)
	assert_eq(catalog.errors, ["test_hail any_of: unknown dial humidity"] as Array[String])
	catalog = EventCatalog.from_data(
		[_regional({"requires": {"any_of": [{"chemistry": {"any": ["iron"]}}]}})], BIOME_IDS
	)
	assert_eq(catalog.errors, ["test_hail any_of: unknown dial chemistry"] as Array[String])


func test_unknown_biome_is_an_error() -> void:
	var catalog := EventCatalog.from_data([_regional({"biomes": ["test_moon"]})], BIOME_IDS)
	assert_eq(catalog.errors, ["test_hail: unknown biome test_moon"] as Array[String])
	assert_eq(EventCatalog.from_data([_regional({"biomes": []})], BIOME_IDS).errors.size(), 1)


func test_bad_event_fields_are_errors() -> void:
	var bad: Array[Dictionary] = [
		_regional({"name": ""}),
		_regional({"description": ""}),
		_regional({"scope": "local"}),
		_regional({"duration": 0}),
		_regional({"duration": 2.5}),
		_regional({"size": {"min": 3, "max": 2}}),
		_regional({"size": {"min": 0, "max": 2}}),
		_regional({"size": 3}),
		_global({"size": {"min": 2, "max": 3}}),
		_global({"biomes": ["test_bog"]}),
	]
	for entry: Dictionary in bad:
		assert_eq(EventCatalog.from_data([entry], BIOME_IDS).errors.size(), 1, str(entry))
	assert_eq(EventCatalog.from_data([_regional({}), _regional({})], BIOME_IDS).errors.size(), 1)


func test_weight_by_takes_a_level_dial() -> void:
	var good: Array[Dictionary] = [
		_regional({"weight_by": "radiation"}),
		_global({"id": "test_frost", "weight_by": {"dial": "temperature", "low": true}}),
		_global({"weight_by": {"dial": "light"}}),
	]
	assert_eq(EventCatalog.from_data(good, BIOME_IDS).errors, [] as Array[String])


func test_bad_weight_by_is_an_error() -> void:
	var catalog := EventCatalog.from_data([_regional({"weight_by": "humidity"})], BIOME_IDS)
	assert_eq(catalog.errors, ["test_hail: unknown dial humidity in weight_by"] as Array[String])
	assert_eq(catalog.events.size(), 0)
	var bad: Array[Dictionary] = [
		_regional({"weight_by": "liquid"}),
		_regional({"weight_by": 2}),
		_regional({"weight_by": {"dial": "humidity"}}),
		_regional({"weight_by": {"low": true}}),
		_regional({"weight_by": {"dial": "radiation", "low": "yes"}}),
		_regional({"weight_by": {"dial": "radiation", "high": true}}),
	]
	for entry: Dictionary in bad:
		assert_eq(EventCatalog.from_data([entry], BIOME_IDS).errors.size(), 1, str(entry))


func _regional(overrides: Dictionary) -> Dictionary:
	var entry := {
		"id": "test_hail",
		"name": "Test Hail",
		"description": "Made-up hail.",
		"scope": "regional",
		"requires": {"temperature": {"max": 2}},
		"modifiers": {"temperature": -1},
		"duration": 2,
		"biomes": ["test_bog"],
		"size": {"min": 2, "max": 3},
	}
	entry.merge(overrides, true)
	return entry


func _global(overrides: Dictionary) -> Dictionary:
	var entry := {
		"id": "test_dimming",
		"name": "Test Dimming",
		"description": "A made-up dimming.",
		"scope": "global",
		"requires": {},
		"modifiers": {"light": -1},
		"duration": 5,
	}
	entry.merge(overrides, true)
	return entry
