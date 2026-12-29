extends "res://tests/test_case.gd"

const ThreeTrees := preload("res://src/evolution/three_trees.gd")
const PartTraits := preload("res://src/evolution/part_traits.gd")

const PART_TRAITS := "res://data/part_traits.json"
const ANSWERS := 30
const ABILITIES: Array[String] = [
	"walk",
	"climb",
	"swim",
	"glide",
	"fly_few",
	"fly_far",
	"dark",
	"light",
	"frugal",
	"warm",
	"heatproof",
	"thin_air",
	"dig",
]
const WATER_WORLD := {
	"temperature": 2,
	"light": 2,
	"gravity": 3,
	"radiation": 2,
	"atmosphere": 2,
	"liquid": "water",
	"geology": ["iron", "carbon"],
}


func test_counts_of_answers() -> void:
	assert_eq(ThreeTrees.answers().size(), ANSWERS)


func test_answer_names_and_ids_differ_and_ids_are_snake_case_names() -> void:
	var ids := {}
	var names := {}
	for entry: Dictionary in ThreeTrees.answers():
		ids[entry["id"]] = true
		names[entry["name"]] = true
		assert_eq(entry["id"], String(entry["name"]).to_lower().replace(" ", "_"))
	assert_eq(ids.size(), ANSWERS)
	assert_eq(names.size(), ANSWERS)


## The traits of the body's parts take names that answers had, such as Night Eyes, so both
## can live in one game only while no answer keeps such an id or name.
func test_no_answer_shares_an_id_or_name_with_a_part_trait() -> void:
	var parts: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PART_TRAITS))
	var ids := {}
	var names := {}
	for part_trait: Dictionary in parts["traits"]:
		ids[part_trait["id"]] = true
		names[part_trait["name"]] = true
	assert_true(ids.has("night_eyes"), "the part traits are read")
	for answer: Dictionary in ThreeTrees.answers():
		assert_true(not ids.has(answer["id"]), "a part trait has the id %s" % answer["id"])
		assert_true(not names.has(answer["name"]), "a part trait has the name %s" % answer["name"])


func test_stats_and_abilities_are_known() -> void:
	var stats := _ids_in("res://data/stats.json")
	for entry: Dictionary in ThreeTrees.answers():
		assert_true(stats.has(entry["up"]), "%s: %s" % [entry["id"], entry["up"]])
		_assert_abilities(entry["id"], entry["abilities"])
	for entry: Dictionary in ThreeTrees.lands():
		_assert_abilities(entry["biome"], entry["reach"])
		_assert_abilities(entry["biome"], entry["live"])


func test_every_biome_has_one_land_and_every_danger_is_known() -> void:
	var biomes := _ids_in("res://data/biomes.json")
	var lands := {}
	for entry: Dictionary in ThreeTrees.lands():
		assert_true(biomes.has(entry["biome"]), entry["biome"])
		lands[entry["biome"]] = true
		assert_true(
			entry["danger"] == ThreeTrees.NO_DANGER or _danger_ids().has(entry["danger"]),
			entry["biome"]
		)
	assert_eq(lands.size(), biomes.size())
	for entry: Dictionary in ThreeTrees.answers():
		assert_true(_danger_ids().has(entry["danger"]), entry["id"])


func test_every_event_belongs_to_one_known_danger() -> void:
	var events := _ids_in("res://data/events.json")
	var seen := {}
	for entry: Dictionary in ThreeTrees.dangers():
		for event_id: String in entry["events"]:
			assert_true(events.has(event_id), event_id)
			assert_true(not seen.has(event_id), "%s is in two dangers" % event_id)
			seen[event_id] = true


func test_lookups() -> void:
	assert_eq(ThreeTrees.trait_by_id("tool_hands")["id"], "tool_hands")
	assert_eq(ThreeTrees.answer("cold", "metabolism", 2)["id"], "lava_belly")
	assert_eq(ThreeTrees.trait_by_id("lava_belly")["level"], 2)
	assert_eq(ThreeTrees.land("deep_caves")["danger"], "hunters")
	assert_eq(ThreeTrees.danger_of_event("quake"), "storm")
	assert_eq(ThreeTrees.danger_of_event("no_such_event"), ThreeTrees.NO_DANGER)


func test_answer_stat_numbers() -> void:
	assert_eq(ThreeTrees.stats("winter_down"), {"toughness": ThreeTrees.ANSWER_PER_LEVEL})
	assert_eq(ThreeTrees.stats("deep_down"), {"toughness": ThreeTrees.ANSWER_PER_LEVEL})


func test_sight_sun_and_wings_are_useless_in_deep_caves() -> void:
	for id: String in ["big_eyes", "sun_skin", "four_wings", "sky_wings"]:
		assert_true(PartTraits.is_useless_in(id, "deep_caves"), id)
		assert_true(not PartTraits.is_useless_in(id, "plains"), id)
	for id: String in ["fins", "sucker_arms", "night_eyes", "big_ears"]:
		assert_true(not PartTraits.is_useless_in(id, "deep_caves"), id)


func _danger_ids() -> Dictionary:
	var ids := {}
	for entry: Dictionary in ThreeTrees.dangers():
		ids[entry["id"]] = true
	return ids


func _ids_in(path: String) -> Dictionary:
	var ids := {}
	for entry: Dictionary in JSON.parse_string(FileAccess.get_file_as_string(path)):
		ids[entry["id"]] = true
	return ids


func _assert_abilities(label: String, abilities: Array) -> void:
	for ability: String in abilities:
		assert_true(ABILITIES.has(ability), "%s: %s" % [label, ability])
