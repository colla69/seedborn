extends "res://tests/test_case.gd"

const PlayedGames := preload("res://tests/story/played_games.gd")
const ScriptedPlay := preload("res://tools/scripted_play.gd")
const RegionMap := preload("res://src/world/region_map.gd")

## On the 8 × 6 test map no game of the scripted play has a held land that a trait lifts
## to growth fit, so this test plays on a larger map. 16 × 12 opens the thread in seed 4.
const COLUMNS := 16
const ROWS := 12
const SEEDS := 20
const TURNS := 10


## The thread of a trait paying off opens in some game of the scripted play, so it is not
## dead text. Plays its own games: the shared PlayedGames are on the test map.
func test_the_trait_payoff_thread_opens_in_some_game() -> void:
	RegionMap.use_size(COLUMNS, ROWS)
	var opened_in := -1
	for seed_value: int in SEEDS:
		if _opens_trait_payoff(seed_value):
			opened_in = seed_value
			break
	RegionMap.use_size(RegionMap.TEST_COLUMNS, RegionMap.TEST_ROWS)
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
