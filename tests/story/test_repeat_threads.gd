extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const Narration := preload("res://src/story/narration.gd")
const ScriptedPlay := preload("res://tools/scripted_play.gd")

const SEEDS := 20
const STORY_TURNS := 40


## The review of PR 162 found the numbers thread closing straight from its builds with
## "Their numbers in the Plains began to rise anew." (seed 5, stretch 4), though nothing
## had fallen. Its close tells a change after a swing, so it follows a peak of the thread.
func test_the_numbers_thread_closes_only_after_its_peak() -> void:
	for seed_value: int in SEEDS:
		var game := GameState.new_game(seed_value, seed_value % 2 == 0)
		var peaked := {}
		for turn: int in STORY_TURNS:
			ScriptedPlay.play_turn(game)
			for beat: Dictionary in game.last_story:
				if beat["thread"] != "numbers":
					continue
				if beat["beat"] == "peak":
					peaked[beat["subject"]] = true
				elif beat["beat"] == "close" and beat["fact"] != "region_lost":
					var label := "seed %d, stretch %d: %s" % [seed_value, turn + 1, beat["text"]]
					assert_true(peaked.has(beat["subject"]), label)
					peaked.erase(beat["subject"])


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
		var game := GameState.new_game(seed_value, seed_value % 2 == 0)
		var peak_fact := {}
		for turn: int in STORY_TURNS:
			ScriptedPlay.play_turn(game)
			for beat: Dictionary in game.last_story:
				if beat["thread"] != "numbers":
					continue
				if beat["beat"] == "peak":
					peak_fact[beat["subject"]] = beat["fact"]
				elif beat["beat"] == "close":
					var label := "seed %d, stretch %d: %s" % [seed_value, turn + 1, beat["text"]]
					assert_true(peak_fact.get(beat["subject"], "") != beat["fact"], label)
					peak_fact.erase(beat["subject"])
