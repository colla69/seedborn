extends "res://tests/test_case.gd"

const ScriptedPlay := preload("res://tools/scripted_play.gd")
const GameState := preload("res://src/game/game_state.gd")

const TURNS := 10


## Until 25 Dec 2026 the scripted play unlocked only from the old tree, so on the three
## trees its species never evolved and the story tests read books with no evolution.
func test_the_scripted_play_evolves_on_the_three_trees() -> void:
	for seed_value: int in [1, 5, 42]:
		var game := GameState.new_game(seed_value, seed_value != 1)
		for turn: int in TURNS:
			ScriptedPlay.play_turn(game)
		var evolved: Array = game.history.filter(
			func(entry: Dictionary) -> bool: return entry["kind"] == GameState.HISTORY_EVOLVE
		)
		assert_true(evolved.size() >= 2, "seed %d evolved %d times" % [seed_value, evolved.size()])
