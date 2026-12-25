extends "res://tests/test_case.gd"

const Narration := preload("res://src/story/narration.gd")
const PlayedGames := preload("res://tests/played_games.gd")
const PrintStories := preload("res://tools/print_stories.gd")
const SteadyBeat := preload("res://src/story/steady_beat.gd")
const GameState := preload("res://src/game/game_state.gd")
const SENTENCE_END := "[.!?](\\s|$)"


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
	for game: Array in _games():
		var turns: Array[Dictionary] = PlayedGames.plain_turns(game[0], game[1])
		for turn: int in PrintStories.STORY_TURNS:
			for passage: Array[Dictionary] in turns[turn + 1]["passages"]:
				_check_steady(passage, game[0])


## An empty passage gets the steady beat of a held region whose numbers stayed level, so
## the thread is not dead text. Since the home biome is open from the start (issue #413),
## no game of tools/print_stories.gd tells one, on the test map or on 16 × 12: their
## passages are never empty, and many lands share the home biome's name.
func test_an_empty_passage_gets_the_steady_beat_of_a_level_region() -> void:
	var game := GameState.new_game(42, true)
	var start: int = game.start_region
	game.populations = {start: 1000}
	var narration: RefCounted = game.narration
	narration._before = {start: 1000}
	var beats := SteadyBeat.filling(narration, game, [] as Array[Dictionary])
	assert_eq(beats.size(), 1, "one steady beat")
	if beats.size() == 1:
		assert_eq(beats[0]["thread"], SteadyBeat.THREAD)
		assert_eq(beats[0]["subject"], start)


## Issue #668: seed 3 told "Their crowd in the Plains kept its size, and the land kept
## feeding it." in two passages of one skip. The skip marks the steady beat as built, and a
## region built in the skip gets no second steady beat.
func test_a_region_gets_one_steady_beat_per_skip() -> void:
	var game := GameState.new_game(42, true)
	var start: int = game.start_region
	game.populations = {start: 1000}
	var narration: RefCounted = game.narration
	narration._before = {start: 1000}
	narration._built_in_skip["%s:%d" % [SteadyBeat.THREAD, start]] = true
	assert_eq(SteadyBeat.filling(narration, game, [] as Array[Dictionary]), [] as Array[Dictionary])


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
