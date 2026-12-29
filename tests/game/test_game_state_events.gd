extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const OpenMap := preload("res://tests/game/open_map.gd")
const FitTraits := preload("res://tests/game/fit_traits.gd")
const FightGame := preload("res://tests/game/fight_game.gd")
const PatchGame := preload("res://tests/game/patch_game.gd")
const NO_REGION: int = GameState.NO_REGION


func test_new_game_schedules_events_for_two_hundred_turns() -> void:
	var game := GameState.new_game(42, true)
	assert_true(not game.events.is_empty(), "no events scheduled")
	var last: Dictionary = game.events[game.events.size() - 1]
	assert_true(last["start_turn"] > 150, "last event starts at %d" % last["start_turn"])
	assert_true(last["start_turn"] <= 200, "last event starts at %d" % last["start_turn"])


## Fit comes from the stats and the land since #238; an event kills on its own.
func test_event_changes_the_dials_while_active_but_not_the_fit() -> void:
	var game := _game_with_quake_on_region_0(2, 3)
	var before: int = game.fit(0)
	game.turn = 2
	assert_eq(game.dials(0)["gravity"], 3)
	assert_eq(game.fit(0), before)
	game.turn = 4
	assert_eq(game.dials(0)["gravity"], 2)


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
	# The quake cuts births below the deaths of age: region 0 shrinks but survives with
	# 10,000, 2 dies with 100. Region 1 is empty.
	game.populations = {0: 10000, 2: 100}
	game.instinct_acts = false
	game.end_turn()
	assert_eq(game.populations.keys(), [0])
	assert_eq(game.last_survival_points, GameState.EVENT_SURVIVAL_POINTS)
	assert_eq(
		game.evolution_points,
		(
			game.last_base_points
			+ game.last_pressure_points
			+ GameState.EVENT_SURVIVAL_POINTS
			+ game.last_record_points
		)
	)


## A flight into a neighbor with little room once left the rest in the event's path,
## though another neighbor had room.
func test_flee_sends_what_does_not_fit_the_best_refuge_on_to_the_next() -> void:
	var game := _game_with_quake_on_region_0(4, 4)
	_give_species(game, FitTraits.at(50))
	PatchGame.reshape(game, 1, {FitTraits.CARRIER: 2})
	assert_true(game.fit(1) > game.fit(6), "region 1 is the best refuge")
	game.populations = {0: 6000, 1: 8000}
	game.pending_choice = 0
	assert_true(game.flee())
	assert_true(not game.populations.has(0), "all left the quake: %s" % [game.populations])
	assert_eq(game.populations[1], GameState.MAX_POPULATION)
	assert_eq(game.total_population(), 14000)


## Seeds 3 and 10 once fled with every refuge full, left some in the path, and the book
## told an escape and then that they held their ground.
func test_no_flight_when_the_refuges_lack_room_for_all() -> void:
	var game := _game_with_quake_on_region_0(4, 4)
	var neighbors: Array = game.region_map.regions[0]["neighbors"]
	game.populations = {0: 6000}
	for neighbor: int in neighbors:
		game.populations[neighbor] = GameState.MAX_POPULATION - 1000
	game.pending_choice = 0
	assert_true(neighbors.size() * 1000 < 6000, "the neighbors hold fewer than 6,000 more")
	assert_true(not game.can_flee())
	assert_true(not game.flee())
	assert_eq(game.populations[0], 6000)


## Seed 0 once fled a volcano into a land the methane rain struck, and the book later
## found them back in the rain with no return told. The choice opens before the event
## starts, so a rain that starts later, while the fled event still strikes, counts too.
func test_a_flight_never_runs_into_another_regional_event() -> void:
	var game := _game_with_quake_on_region_0(4, 5)
	var neighbors: Array = game.region_map.regions[0]["neighbors"]
	var open: int = neighbors[neighbors.size() - 1]
	var rained: Array = neighbors.filter(func(id: int) -> bool: return id != open)
	game.events.append({"event_id": "quake", "start_turn": 5, "end_turn": 6, "regions": rained})
	game.pending_choice = 0
	assert_true(game.flee())
	assert_eq(game.populations, {open: 1000})


## Seed 4 once fled a quake out of two lands, and the story counted only the land most of
## them left: a later spread back into the other one went untold as a return.
func test_a_flight_out_of_two_lands_counts_both_as_left() -> void:
	var game := _game_with_quake_on_region_0(1, 1)
	var other := NO_REGION
	for neighbor: int in game.region_map.regions[0]["neighbors"]:
		if game._region_names[neighbor] != game._region_names[0]:
			other = neighbor
			break
	assert_true(other != NO_REGION, "region 0 has a neighbor of another name")
	game.events[0]["regions"] = [0, other]
	game.populations = {0: 3000, other: 500}
	game.pending_choice = 0
	assert_true(game.flee())
	var name: String = game._region_names[other]
	game.narration.note_choice(game, "spread", {"region": name})
	assert_true(game.narration.record.back()["returning"], "a spread into the %s" % name)


func test_no_survival_points_before_the_event_ends() -> void:
	var game := _game_with_quake_on_region_0(1, 2)
	# A species of 480 years lives through two turns of the quake's cut of births.
	var long_lived := FitTraits.full()
	long_lived["stats"]["toughness"] = 12
	_give_species(game, long_lived)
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


## A game whose species fits every level land fully, with gravity 2 in regions 0 and 1 and
## a single quake on region 0 from start_turn to end_turn, on a map with every region open.
func _game_with_quake_on_region_0(start_turn: int, end_turn: int) -> RefCounted:
	var plain := GameState.new_game(3, true)
	var game := FitTraits.level_lands(plain)
	_give_species(game, FitTraits.full())
	game.starting_count = 1
	game.populations = {0: 1000}
	# These tests count what events do; test_game_state_predators.gd counts what predators do.
	game.predators = {}
	game.evolution_points = 0
	game.region_map.regions[0]["dials"]["gravity"] = 2
	game.region_map.regions[1]["dials"]["gravity"] = 2
	game.events = [
		{"event_id": "quake", "start_turn": start_turn, "end_turn": end_turn, "regions": [0]}
	]
	return OpenMap.home_everywhere(OpenMap.all_open(game))


## Makes fixture, a trait of FitTraits, the species' only trait.
func _give_species(game: RefCounted, fixture: Dictionary) -> void:
	var entry := fixture.duplicate()
	entry["id"] = "fixture"
	entry["tier"] = 1
	game.trait_entries = [entry]
	game.unlocked = ["fixture"] as Array[String]
	FightGame.changed(game)
