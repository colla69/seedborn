## A skip tells several passages, and none of them repeats a line of another (issue #219).
extends "res://tests/test_case.gd"

const PlayedGames := preload("res://tests/story/played_games.gd")

const SEEDS := 20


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
