## The living population of GameState.end_turn(): births, deaths by cause, food and seasons.
extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")

const NEVER_MET := {"light": {"min": 5}}


func test_region_with_full_fit_grows() -> void:
	var game := _game_with_traits([{"requires": {}}])
	assert_eq(game.fit(0), 100)
	game.end_turn()
	assert_true(game.populations[0] > 10, str(game.populations))


func test_region_with_no_fit_starves_over_a_few_turns() -> void:
	var game := _game_with_traits([{"requires": NEVER_MET}])
	assert_eq(game.fit(0), 0)
	game.end_turn()
	assert_eq(game.last_births[0], 0)
	assert_eq(game.last_deaths[0][GameState.DEATH_HUNGER], 6, "hunger takes 60% a turn")
	assert_eq(game.populations[0], 4)
	game.end_turn()
	game.end_turn()
	assert_eq(game.populations, {})


func test_small_group_at_half_fit_gets_at_least_one_birth() -> void:
	var game := _game_with_traits([{"requires": {}}, {"requires": NEVER_MET}])
	assert_eq(game.fit(0), 50)
	game.populations[0] = 1
	game.end_turn()
	assert_eq(game.last_births[0], 1)
	assert_eq(game.populations[0], 2)


func test_no_region_goes_over_one_hundred() -> void:
	var game := _game_with_traits([{"requires": {}}])
	game.populations[0] = 95
	for _turn: int in 5:
		game.end_turn()
		assert_true(game.populations[0] <= 100, str(game.populations))


func test_good_region_grows_slowly_then_fast_then_levels_off() -> void:
	var game := _game_with_traits([{"requires": {}}])
	var sizes: Array[int] = [game.populations[0]]
	for _turn: int in 30:
		game.end_turn()
		sizes.append(game.populations[0])
	var gains: Array[int] = []
	for index: int in 30:
		gains.append(sizes[index + 1] - sizes[index])
	var biggest := gains.max() as int
	var biggest_at := gains.find(biggest)
	assert_true(biggest_at >= 3, "the fastest growth comes after a slow start: %s" % [sizes])
	assert_true(gains[0] * 2 <= biggest, "the start is slow next to the boom: %s" % [sizes])
	var food := GameState.food(100)
	for size: int in sizes.slice(20):
		var near := size >= food * 0.75 and size <= GameState.MAX_POPULATION
		assert_true(near, "the last ten turns stay near the food of %d: %s" % [food, sizes])
	# It levels off: no swing around its food from one turn to the next.
	for gain: int in gains.slice(20):
		assert_true(absi(gain) <= food * 0.1, "a steady level near %d: %s" % [food, sizes])


func test_population_above_its_food_crashes_then_recovers() -> void:
	var game := _game_with_traits([{"requires": {}}, {"requires": NEVER_MET}])
	var food := GameState.food(game.fit(0))
	game.populations[0] = GameState.MAX_POPULATION
	game.end_turn()
	var crashed: int = game.populations[0]
	assert_true(crashed < food, "the crash falls below the food of %d: %d" % [food, crashed])
	assert_true(game.last_deaths[0][GameState.DEATH_HUNGER] > 0, "hunger caused it")
	for _turn: int in 10:
		game.end_turn()
	assert_true(game.populations[0] > crashed, "it recovers: %s" % [game.populations])
	assert_true(game.populations[0] >= food * 0.75, "close to its food: %s" % [game.populations])


func test_each_cause_of_death_is_counted_on_its_own() -> void:
	var game := _game_with_traits([{"requires": {}}])
	game.events = [{"event_id": "x", "start_turn": 1, "end_turn": 1, "regions": [0]}]
	game.event_types = {"x": {"name": "Ash fall", "modifiers": {}, "scope": "regional"}}
	game.populations = {0: 100, 1: 40}
	assert_eq(GameState.food(100), 80)
	game.end_turn()
	# Region 0: 5% of 100 of age, 150% of the 20 above the food of hunger, 10% of the event.
	assert_eq(game.last_births[0], 0, "a hungry population has no births")
	assert_eq(
		game.last_deaths[0],
		{
			GameState.DEATH_AGE: 5,
			GameState.DEATH_HUNGER: 30,
			GameState.DEATH_EVENTS: 10,
			GameState.DEATH_PREDATORS: 0,
			GameState.DEATH_RIVALS: 0,
		}
	)
	assert_eq(
		game.last_deaths[1],
		{
			GameState.DEATH_AGE: 2,
			GameState.DEATH_HUNGER: 0,
			GameState.DEATH_EVENTS: 0,
			GameState.DEATH_PREDATORS: 0,
			GameState.DEATH_RIVALS: 0,
		},
		"no event and enough food"
	)
	var lost: int = 0
	for count: int in game.last_deaths[0].values():
		lost += count
	assert_eq(game.populations[0], 100 + game.last_births[0] - lost, "the counts add up")


func test_seasons_swing_births_by_region_and_turn() -> void:
	var game := _game_with_traits([{"requires": {}}])
	var births := {}
	for _turn: int in 3:
		game.populations = {0: 50, 1: 50, 2: 50, 3: 50}
		game.end_turn()
		for region_id: int in game.last_births:
			births[game.last_births[region_id]] = true
	assert_true(births.size() > 1, "same size and fit, different births: %s" % [births.keys()])


func test_same_seed_gives_the_same_births_and_deaths() -> void:
	var first := GameState.new_game(7, false)
	var second := GameState.new_game(7, false)
	for _turn: int in 20:
		first.end_turn()
		second.end_turn()
		assert_eq(first.last_births, second.last_births)
		assert_eq(first.last_deaths, second.last_deaths)


## A game whose species has exactly these traits, all unlocked from the start.
func _game_with_traits(traits: Array) -> RefCounted:
	var game := GameState.new_game(3, true)
	game.tree = []
	game.unlocked = [] as Array[String]
	for index: int in traits.size():
		var entry: Dictionary = traits[index].duplicate()
		entry["id"] = "trait_%d" % index
		entry["tier"] = 1
		game.tree.append(entry)
		game.unlocked.append(entry["id"])
	game.starting_count = traits.size()
	game.populations = {0: 10}
	# These tests count the other causes of death; test_game_state_predators.gd counts this one.
	game.predators = {}
	return game
