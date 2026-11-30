extends "res://tests/test_case.gd"

const PrintStories := preload("res://tools/print_stories.gd")
const PlanetGenerator := preload("res://src/world/planet_generator.gd")
const ChemistryPicker := preload("res://src/evolution/chemistry_picker.gd")
const Book := preload("res://src/story/book.gd")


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


## No fixed seed dies out within 40 turns, so the printer forces one death for the review.
func test_one_printed_book_ends_with_the_species_dying_out() -> void:
	var book := PrintStories.dying_book_of(PrintStories.DYING_SEED, true)
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Book.DEFAULT_PATH))
	var closings: Array = data["closing"]
	assert_true(closings.any(func(line: String) -> bool: return book[-1].ends_with(line)), book[-1])


func _count(seeds: Array[int], mild: bool, counts: Dictionary) -> void:
	for world_seed: int in seeds:
		var planet := PlanetGenerator.generate(world_seed, mild)
		counts[ChemistryPicker.chemistry(world_seed, planet)["id"]] += 1
