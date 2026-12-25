extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")

const SEED := 42


## The thread of a trait paying off opens when a held region rises past GROWTH_FIT, so it is
## not dead text. The test sets the fit before by hand: a region the species holds that fits
## well now was a poor fit at the last look.
func test_the_trait_payoff_thread_opens_when_a_held_region_comes_to_fit() -> void:
	var game := GameState.new_game(SEED, true)
	var region := _fitting_held_region(game)
	assert_true(region >= 0, "seed %d holds a region at GROWTH_FIT or more" % SEED)
	if region < 0:
		return
	game.narration._fit_before[region] = GameState.GROWTH_FIT - 1
	var opened := false
	for beat: Dictionary in game.narration.tell(game, 1):
		if beat["thread"] == "trait_payoff" and beat["beat"] == "open":
			opened = true
			assert_eq(beat["subject"], region)
	assert_true(opened, "trait_payoff never opened")


static func _fitting_held_region(game: RefCounted) -> int:
	for region_id: int in game.populations:
		if game.fit(region_id) >= GameState.GROWTH_FIT:
			return region_id
	return -1
