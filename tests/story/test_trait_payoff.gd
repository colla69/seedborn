extends "res://tests/test_case.gd"

const PlayedGames := preload("res://tests/played_games.gd")
const ScriptedPlay := preload("res://tools/scripted_play.gd")

## Since the home biome is open from the start (issue #413), seed 18 opened the thread on
## the 8 × 6 test map. Since the start biome and region are seeded picks (#424), no seed
## from 0 to 177 opens it within TURNS turns, and seed 178 does, on turn 4. The test checks
## that seed alone, so it does not play 178 games. Since the five-tier tree (#475), no seed
## from 0 to 79 opens it, and seed 80 does, on turn 4.
const OPENING_SEED := 80
const TURNS := 10


## The thread of a trait paying off opens in some game of the scripted play, so it is not
## dead text.
func test_the_trait_payoff_thread_opens_in_some_game() -> void:
	assert_true(_opens_trait_payoff(OPENING_SEED), "trait_payoff never opened")


static func _opens_trait_payoff(seed_value: int) -> bool:
	# Old tree: goes with its code
	var game := PlayedGames.new_game(seed_value, seed_value % 2 == 0, false)
	for _turn: int in TURNS:
		ScriptedPlay.play_turn(game)
		for passage: Array[Dictionary] in game.story.last_turn_passages(game):
			for beat: Dictionary in passage:
				if beat["thread"] == "trait_payoff" and beat["beat"] == "open":
					return true
	return false
