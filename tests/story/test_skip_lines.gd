## A skip tells several passages, and none of them repeats a line of another (issue #219).
extends "res://tests/test_case.gd"

const PlayedGames := preload("res://tests/story/played_games.gd")
const Narration := preload("res://src/story/narration.gd")
const GameState := preload("res://src/game/game_state.gd")
const ScriptedPlay := preload("res://tools/scripted_play.gd")

const SEEDS := 20
## The mild seeds of the story check that the gone test plays, and its turns: seed 5 lost
## the Plains at turn 12.
const GONE_SEEDS: Array[int] = [5, 175, 117]
const GONE_TURNS := 20


## The narrator's review of issue #219 found seed 5 telling "Long years passed, and the
## Volcanic Vents stayed out of reach." twice, and rival threads closing and opening again
## with the same lines, as each passage of a skip built every open thread anew. A thread
## builds at most once per skip, so one skip never tells the same line twice.
func test_one_skip_never_tells_the_same_line_twice() -> void:
	for seed_value: int in SEEDS:
		var turn := 0
		for passages: Array in PlayedGames.passages_of(seed_value):
			turn += 1
			var said := {}
			for passage: Array[Dictionary] in passages:
				for beat: Dictionary in passage:
					var label := "seed %d, turn %d: %s" % [seed_value, turn, beat["text"]]
					assert_true(not said.has(beat["text"]), label)
					said[beat["text"]] = true


## Seed 5 (mild), turn 12 told "None of them were left in the Plains." and then "The
## Plains emptied of them.": two threads closed on the same lost region in one passage. A
## passage tells them gone from a region once.
func test_no_passage_tells_them_gone_from_one_region_twice() -> void:
	for seed_value: int in GONE_SEEDS:
		var game: RefCounted = GameState.new_game(seed_value, true)
		for turn: int in range(1, GONE_TURNS + 1):
			ScriptedPlay.play_turn(game)
			for passage: Array[Dictionary] in game.story.last_turn_passages(game):
				_assert_gone_once(game.narration, passage, "seed %d, turn %d" % [seed_value, turn])


func _assert_gone_once(narration: RefCounted, passage: Array[Dictionary], at: String) -> void:
	var gone := {}
	for beat: Dictionary in passage:
		if not Narration.REGION_GONE_FACTS.has(beat["fact"]):
			continue
		var region: int = narration.region_of(beat)
		assert_true(not gone.has(region), "%s: %s" % [at, beat["text"]])
		gone[region] = true


## On the branch of issue #244, seed 175 opened its wide_range thread in one passage of
## its 6th stretch and built it in a second passage of the same skip, which held only
## "They kept all the land they held." A thread that opens in a skip builds no sooner
## than the next one, except in a passage that tells a choice.
func test_a_thread_does_not_build_in_the_skip_it_opens() -> void:
	for seed_value: int in GONE_SEEDS:
		var game := GameState.new_game(seed_value, true)
		for turn: int in 12:
			ScriptedPlay.play_turn(game)
			var opened: Dictionary = {}
			for passage: Array[Dictionary] in game.story.last_turn_passages(game):
				var tells_choice := passage.any(
					func(b: Dictionary) -> bool:
						return [Narration.CHOICE_FACT, Narration.RIVAL_CHOICE_FACT].has(b["fact"])
				)
				for beat: Dictionary in passage:
					var key := "%s:%d" % [beat["thread"], beat["subject"]]
					var label := "seed %d, stretch %d: %s" % [seed_value, turn + 1, key]
					if beat["beat"] == "build" and not tells_choice:
						assert_true(not opened.has(key), label)
					if beat["beat"] == "open":
						opened[key] = true


## The opening passage is told before the first skip, under the same turn. With the
## rule above, the threads it opened waited through the whole first skip, and seed 7's
## first skip told nothing at all.
func test_the_first_skip_builds_the_threads_the_opening_opened() -> void:
	var game := GameState.new_game(7, true)
	game.end_turn()
	assert_true(not game.last_story.is_empty(), "seed 7's first skip tells a passage")
