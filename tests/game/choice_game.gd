## For tests of an event's choice: the first mild seed whose new game announces an event
## over the start region before the first turn, so the choice waits from the start, and
## whose species could flee it once the map is open. Picked from the generated maps, so a
## change to the map changes the seed, not the tests.
##
##   var game := ChoiceGame.new_game()
##   var event: Dictionary = game.events[game.pending_choice]
extends RefCounted

const GameState := preload("res://src/game/game_state.gd")
const OpenMap := preload("res://tests/game/open_map.gd")

## Far beyond the seeds needed: on the tests' map about one seed in twenty-five qualifies.
const SEARCH_SEEDS := 500

static var _seed := -1


static func seed_value() -> int:
	if _seed < 0:
		for candidate: int in SEARCH_SEEDS:
			var game: RefCounted = GameState.new_game(candidate, true)
			if game.pending_choice != GameState.NO_CHOICE and OpenMap.all_open(game).can_flee():
				_seed = candidate
				break
	assert(_seed >= 0, "no seed opens a choice the species can flee")
	return _seed


## three_trees false plays the old skill tree, for a test of its unlocks.
static func new_game(three_trees: bool = true) -> RefCounted:
	return GameState.new_game(seed_value(), true, three_trees)


## The name of the event the choice is about, such as "Volcano".
static func event_name(game: RefCounted) -> String:
	var event: Dictionary = game.events[game.pending_choice]
	return game.event_types[event["event_id"]]["name"]
