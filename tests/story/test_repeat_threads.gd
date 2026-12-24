extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const Narration := preload("res://src/story/narration.gd")
const ScriptedPlay := preload("res://tools/scripted_play.gd")
const PlayedGames := preload("res://tests/played_games.gd")
const FitTraits := preload("res://tests/game/fit_traits.gd")

const SEEDS := 20
const STORY_TURNS := 40


## Seed 5 told "the change made this land fit" four turns in a row about the Plains: a land
## comes to fit only when its fit crosses GROWTH_FIT from below, not when it rises above it.
func test_a_land_comes_to_fit_only_when_it_crosses_growth_fit() -> void:
	# Old tree: goes with its code
	var game := FitTraits.level_lands(GameState.new_game(3, true, false))
	var fitting: Dictionary = FitTraits.at(GameState.GROWTH_FIT + 20).duplicate()
	fitting["id"] = "fitting"
	fitting["tier"] = 1
	game.tree = [fitting]
	game.unlocked = ["fitting"] as Array[String]
	game.populations = {game.start_region: 10}
	var narration: RefCounted = game.narration
	narration._fit_before[game.start_region] = GameState.GROWTH_FIT + 5
	assert_true(
		not narration._holds_region_fact("region_came_to_fit", game, game.start_region),
		"already fit"
	)
	narration._fit_before[game.start_region] = GameState.GROWTH_FIT - 5
	assert_true(narration._holds_region_fact("region_came_to_fit", game, game.start_region))


## The review of PR 162 found the numbers thread closing straight from its builds with
## "Their numbers in the Plains began to rise anew." (seed 5, stretch 4), though nothing
## had fallen. A close that tells a change after a swing follows a peak; with no peak, only
## the close that says the numbers held after their rise is told.
func test_the_numbers_thread_closes_after_a_peak_only_in_words_that_need_one() -> void:
	for seed_value: int in SEEDS:
		var stories := PlayedGames.stories(seed_value)
		var peaked := {}
		for turn: int in STORY_TURNS:
			for beat: Dictionary in stories[turn]:
				if beat["thread"] != "numbers":
					continue
				if beat["beat"] == "peak":
					peaked[beat["subject"]] = true
				elif beat["beat"] == "close" and beat["fact"] != "region_lost":
					var label := "seed %d, stretch %d: %s" % [seed_value, turn + 1, beat["text"]]
					assert_eq(peaked.has(beat["subject"]), beat["fact"] != "region_kept", label)
					peaked.erase(beat["subject"])


## Issue 199: seed 2's numbers thread stayed open from stretch 22 past 45, since a thread
## that had built its two builds waited for a peak that did not come. It now closes with
## the numbers held, and that close is never told after a peak.
func test_a_numbers_thread_with_no_peak_closes_as_held_and_one_with_a_peak_does_not() -> void:
	var game := GameState.new_game(42, true)
	var region: int = game.populations.keys()[0]
	var size: int = game.populations[region]
	var narration: RefCounted = Narration.create(
		game, GameState.GROWTH_FIT, GameState.ANNOUNCE_TURNS
	)
	var built := {"id": "numbers", "subject": region, "next": Narration.BUILD, "builds": 2}
	narration._before[region] = size - 10000
	var due: Dictionary = narration._due(built, game)
	assert_eq(due.get("index", -1), Narration.CLOSE, "builds done, numbers still rising")
	assert_eq(due.get("case", {}).get("fact", ""), "region_kept", "builds done, no peak")
	narration._before[region] = size + 100 + Narration.LEVEL_BAND
	assert_eq(narration._due(built, game), {}, "fell, though short of a crash: not kept")
	var crashed := {
		"id": "numbers", "subject": region, "next": Narration.CLOSE, "peak": "region_crashed"
	}
	narration._before[region] = size - 10000
	assert_eq(narration._due(crashed, game)["case"]["fact"], "region_grew", "climbs again")
	narration._before[region] = size + 10000
	assert_eq(narration._due(crashed, game), {}, "after a crash, no held close")


## Seed 8 levelled out in a land of the 8 × 6 test map and stayed at that number, with no
## rival there, so its numbers thread waited for a rise, a loss or a rival and never closed.
## After a levelled peak, a land they still hold closes the thread.
func test_a_levelled_numbers_thread_closes_while_the_number_stays() -> void:
	var game := GameState.new_game(42, true)
	var region: int = game.populations.keys()[0]
	var narration: RefCounted = Narration.create(
		game, GameState.GROWTH_FIT, GameState.ANNOUNCE_TURNS
	)
	var levelled := {
		"id": "numbers", "subject": region, "next": Narration.CLOSE, "peak": "region_levelled"
	}
	assert_eq(game.rival_at(region), game.NO_RIVAL, "no rival shares the land")
	narration._before[region] = game.populations[region]
	var due: Dictionary = narration._due(levelled, game)
	assert_eq(due.get("index", -1), Narration.CLOSE, "the number stayed")
	assert_eq(due.get("case", {}).get("fact", ""), "region_held")


## The review of PR 363 found the levelled close saying the numbers "still held" after a
## fall too small to count as a crash. A small fall closes the thread with lines of its own.
func test_a_levelled_numbers_thread_closes_on_a_small_fall_without_saying_it_held() -> void:
	var game := GameState.new_game(42, true)
	var region: int = game.populations.keys()[0]
	var narration: RefCounted = Narration.create(
		game, GameState.GROWTH_FIT, GameState.ANNOUNCE_TURNS
	)
	var levelled := {
		"id": "numbers", "subject": region, "next": Narration.CLOSE, "peak": "region_levelled"
	}
	narration._before[region] = game.populations[region] + 1
	var due: Dictionary = narration._due(levelled, game)
	var case: Dictionary = due.get("case", {})
	assert_eq(due.get("index", -1), Narration.CLOSE, "a small fall still closes the thread")
	assert_eq(case.get("fact", ""), "region_shrank")
	for line: String in case.get("lines", []) + case.get("spoken", []):
		assert_true(not "held" in line and not "packed" in line, line)


## The review of PR 363 found the fall close after a levelled peak saying the crowd
## "thinned a little" though any fall reaches it, a crash too. Its lines must not say how
## far the numbers fell.
func test_a_levelled_numbers_thread_closes_on_a_big_fall_without_saying_it_was_small() -> void:
	var game := GameState.new_game(42, true)
	var region: int = game.populations.keys()[0]
	var narration: RefCounted = Narration.create(
		game, GameState.GROWTH_FIT, GameState.ANNOUNCE_TURNS
	)
	var levelled := {
		"id": "numbers", "subject": region, "next": Narration.CLOSE, "peak": "region_levelled"
	}
	narration._before[region] = game.populations[region] * 4
	var due: Dictionary = narration._due(levelled, game)
	var case: Dictionary = due.get("case", {})
	assert_eq(due.get("index", -1), Narration.CLOSE, "a big fall closes the thread")
	for line: String in case.get("lines", []) + case.get("spoken", []):
		for small: String in ["a little", "a few", "just", "most of them", "so long"]:
			assert_true(not small in line, line)


## A case of a repeat thread's build whose fact is also a peak case is never told, since
## the peak comes first: the hunger build of the numbers thread was dead text.
func test_no_build_case_of_a_repeat_thread_is_also_a_peak_case() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Narration.DEFAULT_PATH))
	for kind: Dictionary in data["threads"]:
		if not kind.has("repeat"):
			continue
		var peak_facts: Array = kind["beats"]["peak"].map(
			func(case: Dictionary) -> String: return case["fact"]
		)
		for case: Dictionary in kind["beats"]["build"]:
			assert_true(not peak_facts.has(case["fact"]), "%s: %s" % [kind["id"], case["fact"]])


## The review of PR 178 found the rival thread opening a second time in the words of a first
## fight, right after a close that said it was over. The enemy threads follow narrator.md:
## a repeat thread has at least repeat + 2 build lines, and the rival thread, which can
## open again, has an "again" line on each open case.
func test_the_enemy_threads_follow_the_repeat_thread_rule() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Narration.DEFAULT_PATH))
	for kind: Dictionary in data["threads"]:
		if not kind["id"] in ["predator", "rival"]:
			continue
		var build_lines := 0
		for case: Dictionary in kind["beats"]["build"]:
			build_lines += case["lines"].size()
		assert_true(
			build_lines >= kind["repeat"] + 2, "%s: %d build lines" % [kind["id"], build_lines]
		)
		if kind["id"] == "rival":
			for case: Dictionary in kind["beats"]["open"]:
				assert_true(case.has("again"), "rival open %s has no again line" % case["fact"])


## The review of PR 162 found a level-off peak followed at once by a level-off close
## (seed 5, stretches 7-8): "came to rest", then "found their level". The close tells the
## same fact as the peak, so it said nothing new. No numbers close repeats its peak's fact.
func test_no_numbers_close_tells_the_fact_of_its_peak() -> void:
	for seed_value: int in SEEDS:
		var stories := PlayedGames.stories(seed_value)
		var peak_fact := {}
		for turn: int in STORY_TURNS:
			for beat: Dictionary in stories[turn]:
				if beat["thread"] != "numbers":
					continue
				if beat["beat"] == "peak":
					peak_fact[beat["subject"]] = beat["fact"]
				elif beat["beat"] == "close":
					var label := "seed %d, stretch %d: %s" % [seed_value, turn + 1, beat["text"]]
					assert_true(peak_fact.get(beat["subject"], "") != beat["fact"], label)
					peak_fact.erase(beat["subject"])
