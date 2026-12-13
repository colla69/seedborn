extends "res://tests/test_case.gd"

const PlayedGames := preload("res://tests/played_games.gd")
const ScriptedPlay := preload("res://tools/scripted_play.gd")

## Since the home biome is open from the start (issue #413), seed 18 opens the thread on
## the 8 × 6 test map. Before, no game there held a land that a trait lifted to growth fit,
## and the test played on a 16 × 12 map, where no seed opens it any more.
const SEEDS := 20
const TURNS := 10


## The thread of a trait paying off opens in some game of the scripted play, so it is not
## dead text.
func test_the_trait_payoff_thread_opens_in_some_game() -> void:
	var opened_in := -1
	for seed_value: int in SEEDS:
		if _opens_trait_payoff(seed_value):
			opened_in = seed_value
			break
	assert_true(opened_in >= 0, "trait_payoff never opened")


static func _opens_trait_payoff(seed_value: int) -> bool:
	var game := PlayedGames.new_game(seed_value, seed_value % 2 == 0)
	for _turn: int in TURNS:
		ScriptedPlay.play_turn(game)
		for passage: Array[Dictionary] in game.story.last_turn_passages(game):
			for beat: Dictionary in passage:
				if beat["thread"] == "trait_payoff" and beat["beat"] == "open":
					return true
	return false
