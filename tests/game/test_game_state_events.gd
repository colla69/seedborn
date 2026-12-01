extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")

## A trait that needs gravity at most 2, so a quake (gravity +1) on gravity 2 breaks it.
const LOW_GRAVITY := {"requires": {"gravity": {"max": 2}}}


func test_new_game_schedules_events_for_two_hundred_turns() -> void:
	var game := GameState.new_game(42, true)
	assert_true(not game.events.is_empty(), "no events scheduled")
	var last: Dictionary = game.events[game.events.size() - 1]
	assert_true(last["start_turn"] > 150, "last event starts at %d" % last["start_turn"])
	assert_true(last["start_turn"] <= 200, "last event starts at %d" % last["start_turn"])


func test_event_changes_the_fit_while_active_and_then_returns() -> void:
	var game := _game_with_quake_on_region_0(2, 3)
	assert_eq(game.fit(0), 100)
	assert_eq(game.fit(1), 100)
	game.turn = 2
	assert_eq(game.dials(0)["gravity"], 3)
	assert_eq(game.fit(0), 0)
	assert_eq(game.fit(1), 100, "region 1 is not hit")
	game.turn = 3
	assert_eq(game.fit(0), 0)
	game.turn = 4
	assert_eq(game.dials(0)["gravity"], 2)
	assert_eq(game.fit(0), 100)


func test_event_dials_stay_within_the_levels() -> void:
	var game := _game_with_quake_on_region_0(1, 1)
	game.region_map.regions[0]["dials"]["gravity"] = 4
	assert_eq(game.dials(0)["gravity"], 4)


func test_upcoming_lists_an_event_three_turns_before_its_start() -> void:
	var game := _game_with_quake_on_region_0(10, 11)
	game.turn = 6
	assert_eq(game.upcoming(GameState.ANNOUNCE_TURNS), [])
	game.turn = 7
	assert_eq(game.upcoming(GameState.ANNOUNCE_TURNS), game.events)
	assert_eq(game.upcoming(GameState.ANNOUNCE_TURNS)[0]["regions"], [0])
	game.turn = 10
	assert_eq(game.upcoming(GameState.ANNOUNCE_TURNS), [], "it has started")


func test_survivors_of_an_event_get_points_and_the_dead_do_not() -> void:
	var game := _game_with_quake_on_region_0(1, 1)
	game.events[0]["regions"] = [0, 1, 2]
	game.region_map.regions[2]["dials"]["gravity"] = 2
	# Regions 0 and 2 have fit 0: 0 survives with 10, 2 dies with 1. Region 1 is empty.
	game.populations = {0: 10, 2: 1}
	game.end_turn()
	assert_eq(game.populations.keys(), [0])
	assert_eq(game.last_survival_points, GameState.EVENT_SURVIVAL_POINTS)
	assert_eq(
		game.evolution_points,
		game.last_base_points + game.last_pressure_points + GameState.EVENT_SURVIVAL_POINTS
	)


## A flight into a neighbor with little room once left the rest in the event's path,
## though another neighbor had room.
func test_flee_sends_what_does_not_fit_the_best_refuge_on_to_the_next() -> void:
	var game := _game_with_quake_on_region_0(4, 4)
	game.region_map.regions[6]["dials"]["gravity"] = 5
	assert_true(game.fit(1) > game.fit(6), "region 1 is the best refuge")
	game.populations = {0: 60, 1: 80}
	game.pending_choice = 0
	assert_true(game.flee())
	assert_true(not game.populations.has(0), "all left the quake: %s" % [game.populations])
	assert_eq(game.populations[1], GameState.MAX_POPULATION)
	assert_eq(game.total_population(), 140)


func test_no_survival_points_before_the_event_ends() -> void:
	var game := _game_with_quake_on_region_0(1, 2)
	game.end_turn()
	assert_eq(game.last_survival_points, 0)
	game.end_turn()
	assert_eq(game.last_survival_points, GameState.EVENT_SURVIVAL_POINTS)


func test_same_seed_stays_equal_over_sixty_turns() -> void:
	var first := GameState.new_game(7, false)
	var second := GameState.new_game(7, false)
	assert_eq(first.events, second.events)
	for _turn: int in 60:
		first.end_turn()
		second.end_turn()
		assert_eq(first.populations, second.populations)
		assert_eq(first.evolution_points, second.evolution_points)
		assert_eq(first.last_survival_points, second.last_survival_points)


## A game whose species has only LOW_GRAVITY, with gravity 2 in regions 0 and 1 and a
## single quake on region 0 from start_turn to end_turn.
func _game_with_quake_on_region_0(start_turn: int, end_turn: int) -> RefCounted:
	var game := GameState.new_game(3, true)
	var entry: Dictionary = LOW_GRAVITY.duplicate()
	entry["id"] = "low_gravity"
	entry["tier"] = 1
	game.tree = [entry]
	game.unlocked = ["low_gravity"] as Array[String]
	game.starting_count = 1
	game.populations = {0: 10}
	game.region_map.regions[0]["dials"]["gravity"] = 2
	game.region_map.regions[1]["dials"]["gravity"] = 2
	game.events = [
		{"event_id": "quake", "start_turn": start_turn, "end_turn": end_turn, "regions": [0]}
	]
	return game
