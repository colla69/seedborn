extends "res://tests/test_case.gd"

const PrintStories := preload("res://tools/print_stories.gd")
const PlanetGenerator := preload("res://src/world/planet_generator.gd")
const ChemistryPicker := preload("res://src/evolution/chemistry_picker.gd")


func test_fixed_seeds_show_every_chemistry_twice() -> void:
	var counts := {}
	for entry: Dictionary in ChemistryPicker.all_chemistries():
		counts[entry["id"]] = 0
	_count(PrintStories.MILD_SEEDS, true, counts)
	_count(PrintStories.WILD_SEEDS, false, counts)
	for id: String in counts:
		assert_true(counts[id] >= 2, "%s appears %d times: %s" % [id, counts[id], counts])


## Seed 42 hands its first choice in new_game(), before turn 1, so the printer must show it.
func test_the_story_told_before_turn_1_is_printed() -> void:
	var lines := PrintStories.turn_stories(42, true)
	assert_true(lines[0].begins_with("turn 0: "), lines[0])


func _count(seeds: Array[int], mild: bool, counts: Dictionary) -> void:
	for world_seed: int in seeds:
		var planet := PlanetGenerator.generate(world_seed, mild)
		counts[ChemistryPicker.chemistry(world_seed, planet)["id"]] += 1
