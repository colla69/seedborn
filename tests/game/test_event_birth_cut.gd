## Planet events cut births: EVENT_BIRTH_CUT_PERCENT off each generation's growth in the
## regions they hit, for the species and for rivals.
extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const SituationFit := preload("res://src/game/situation_fit.gd")
const RivalTurn := preload("res://src/game/rival_turn.gd")

const SIZE := 6000
const FIT := 100
const SHORT_LIFE := 30
const LONG_LIFE := 1000
const LATER_STEP := 1


func test_an_event_cuts_births_in_its_region_and_not_in_others() -> void:
	var game := _game()
	var calm_0 := _births(game, 0)
	var calm_1 := _births(game, 1)
	game.events = [_event([0])]
	assert_true(_births(game, 0) < calm_0, "%d against %d" % [_births(game, 0), calm_0])
	assert_eq(_births(game, 1), calm_1)


func test_two_events_add_up_and_the_cut_stops_at_one_hundred() -> void:
	var game := _game()
	game.events = [_event([0])]
	assert_eq(SituationFit.birth_cut(game, 0), GameState.EVENT_BIRTH_CUT_PERCENT)
	game.events = [_event([0]), _event([0])]
	assert_eq(SituationFit.birth_cut(game, 0), 2 * GameState.EVENT_BIRTH_CUT_PERCENT)
	game.events = [_event([0]), _event([0]), _event([0]), _event([0]), _event([0])]
	assert_eq(SituationFit.birth_cut(game, 0), 100)
	var change := GameState._renewal(SIZE, FIT, 100, SHORT_LIFE, LATER_STEP, 100)
	assert_eq(change["births"], 0, "a full cut leaves no births: %s" % [change])
	assert_eq(change["age"], SIZE, "deaths of age stay")


func test_a_short_lived_species_falls_more_under_the_same_event() -> void:
	var cut := GameState.EVENT_BIRTH_CUT_PERCENT
	var short := _after(GameState._renewal(SIZE, FIT, 100, SHORT_LIFE, LATER_STEP, cut))
	var long := _after(GameState._renewal(SIZE, FIT, 100, LONG_LIFE, LATER_STEP, cut))
	assert_true(long < SIZE, "the long-lived fall too: %d" % long)
	assert_true(short < long, "%d against %d" % [short, long])


func test_a_rival_gets_the_cut() -> void:
	var calm := _game()
	var hit := _game()
	var region_id: int = calm.rivals[0]["populations"].keys()[0]
	hit.events = [_event([region_id])]
	for game: RefCounted in [calm, hit]:
		game.rivals[0]["populations"][region_id] = SIZE
		RivalTurn.play(game, 0)
	var calm_size: int = calm.rivals[0]["populations"].get(region_id, 0)
	var hit_size: int = hit.rivals[0]["populations"].get(region_id, 0)
	# The event's direct kill takes at most EVENT_DEATH_PERCENT of SIZE: more lost is the cut.
	var most_killed := ceili(SIZE * GameState.EVENT_DEATH_PERCENT / 100.0)
	var text := "%d against %d" % [hit_size, calm_size]
	assert_true(hit_size < calm_size - most_killed, text)


func _game() -> RefCounted:
	var game := GameState.new_game(3, true)
	game.predators = {}
	game.events = []
	return game


func _event(regions: Array) -> Dictionary:
	return {"event_id": "quake", "start_turn": 0, "end_turn": 99, "regions": regions}


## The births of SIZE in the region on a later step, as if it fit fully.
func _births(game: RefCounted, region_id: int) -> int:
	var change: Dictionary = game._next_size(region_id, SIZE, FIT, [], {}, LATER_STEP, 100)
	return change["births"]


func _after(change: Dictionary) -> int:
	return SIZE + change["births"] - change["age"]
