extends "res://tests/test_case.gd"

const Narration := preload("res://src/story/narration.gd")
const PlayedGames := preload("res://tests/played_games.gd")
const PrintStories := preload("res://tools/print_stories.gd")
const SteadyBeat := preload("res://src/story/steady_beat.gd")
const RegionMap := preload("res://src/world/region_map.gd")
const SENTENCE_END := "[.!?](\\s|$)"
## On the 8 × 6 test map no seed of tools/print_stories.gd tells a steady beat, so the
## steady beat test plays on a larger map.
const STEADY_COLUMNS := 16
const STEADY_ROWS := 12


## Issue #302: under the lifespan rule most regions reach their food within one skip and
## stay flat, and seed 47 told stretches with almost nothing in them. Since 12 Dec 2026
## (issue #338) a passage is one or two sentences, so one sentence is a full passage; over
## the seeds of tools/print_stories.gd, no passage is empty.
func test_no_passage_is_empty() -> void:
	var sentence := RegEx.create_from_string(SENTENCE_END)
	for game: Array in _games():
		var seed_value: int = game[0]
		var turns: Array[Dictionary] = PlayedGames.plain_turns(seed_value, game[1])
		for turn: int in PrintStories.STORY_TURNS:
			for passage: Array[Dictionary] in turns[turn + 1]["passages"]:
				var text := Narration.text_of(passage)
				var label := "seed %d, turn %d" % [seed_value, turn + 1]
				assert_true(sentence.search_all(text).size() >= 1, label)


## Seed 27 told "In the Volcanic Vents, the Ossapax held steady. In the Volcanic Vents,
## their numbers stayed as they were." A steady beat never tells of a region whose
## numbers the passage already told.
func test_a_steady_beat_does_not_say_twice_that_numbers_held() -> void:
	RegionMap.use_size(STEADY_COLUMNS, STEADY_ROWS)
	var told_steady := 0
	for game: Array in _games():
		var turns: Array[Dictionary] = PlayedGames.plain_turns(game[0], game[1])
		for turn: int in PrintStories.STORY_TURNS:
			for passage: Array[Dictionary] in turns[turn + 1]["passages"]:
				told_steady += _check_steady(passage, game[0])
	RegionMap.use_size(RegionMap.TEST_COLUMNS, RegionMap.TEST_ROWS)
	assert_true(told_steady > 0, "no seed told a steady beat")


## The steady beats of the passage, after checking that none repeats a numbers beat.
func _check_steady(passage: Array[Dictionary], seed_value: int) -> int:
	var steady := passage.filter(
		func(beat: Dictionary) -> bool: return beat["thread"] == SteadyBeat.THREAD
	)
	for beat: Dictionary in steady:
		var region: int = beat["subject"]
		for other: Dictionary in passage:
			var says_held: bool = (
				other["thread"] == SteadyBeat.NUMBERS_THREAD
				or other["fact"] == SteadyBeat.HELD_FACT
			)
			var label := "seed %d: %s" % [seed_value, Narration.text_of(passage)]
			assert_true(not (says_held and other["subject"] == region), label)
	return steady.size()


## The seed and mild of each game of tools/print_stories.gd, as [seed, mild].
func _games() -> Array[Array]:
	var games: Array[Array] = []
	for seed_value: int in PrintStories.MILD_SEEDS:
		games.append([seed_value, true])
	for seed_value: int in PrintStories.WILD_SEEDS:
		games.append([seed_value, false])
	return games
