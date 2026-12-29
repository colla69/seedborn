## The living population of GameState.end_turn(): births, deaths by cause, food and seasons.
extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const ScriptedPlay := preload("res://tools/scripted_play.gd")
const FitTraits := preload("res://tests/game/fit_traits.gd")
const OpenMap := preload("res://tests/game/open_map.gd")


func test_region_with_full_fit_grows() -> void:
	var game := _game_with_traits([FitTraits.full()])
	assert_eq(game.fit(0), 100)
	game.end_turn()
	assert_true(game.populations[0] > 1000, str(game.populations))


func test_region_with_no_fit_starves_over_a_few_turns() -> void:
	var game := _game_with_traits([FitTraits.none()])
	assert_eq(game.fit(0), 0)
	game.end_turn()
	assert_true(game.last_deaths[0][GameState.DEATH_HUNGER] > 0, str(game.last_deaths))
	assert_true(game.last_births[0] < game.last_deaths[0][GameState.DEATH_AGE], "not replaced")
	assert_true(game.populations.get(0, 0) < 1000, str(game.populations))
	for _turn: int in 4:
		game.end_turn()
	assert_eq(game.populations, {})


func test_small_group_at_half_fit_grows() -> void:
	var game := _game_with_traits([FitTraits.at(50)])
	assert_eq(game.fit(0), 50)
	game.populations[0] = 100
	game.end_turn()
	assert_true(game.populations[0] > 100, str(game.populations))


func test_no_region_goes_over_one_hundred() -> void:
	var game := _game_with_traits([FitTraits.full()])
	game.populations[0] = 9500
	for _turn: int in 5:
		game.end_turn()
		assert_true(game.populations[0] <= 10000, str(game.populations))


## These traits leave every stat but Cunning at 0, so the species lives 30 years and
## booms to its food in the first skip; test_lifespan.gd compares short and long lives.
func test_good_region_grows_then_levels_off() -> void:
	var game := _game_with_traits([FitTraits.full()])
	# An event cuts births, and this species of 30 years falls fast under one.
	game.events = []
	var sizes: Array[int] = [game.populations[0]]
	for _turn: int in 30:
		game.end_turn()
		sizes.append(game.populations[0])
	var gains: Array[int] = []
	for index: int in 30:
		gains.append(sizes[index + 1] - sizes[index])
	assert_true(gains[0] > 0, "it grows: %s" % [sizes])
	var food := GameState.food(100)
	for size: int in sizes.slice(20):
		var near := size >= food * 0.75 and size <= GameState.MAX_POPULATION
		assert_true(near, "the last ten turns stay near the food of %d: %s" % [food, sizes])
	# It levels off: no swing around its food from one turn to the next.
	for gain: int in gains.slice(20):
		assert_true(absi(gain) <= food * 0.1, "a steady level near %d: %s" % [food, sizes])


func test_population_above_its_food_crashes_back_to_it() -> void:
	var game := _game_with_traits([FitTraits.at(50)])
	var food := GameState.food(game.fit(0))
	game.populations[0] = GameState.MAX_POPULATION
	game.end_turn()
	var crashed: int = game.populations[0]
	var lost := GameState.MAX_POPULATION - crashed
	assert_true(lost * 2 >= GameState.MAX_POPULATION - food, "a crash in one skip: %d" % crashed)
	assert_true(game.last_deaths[0][GameState.DEATH_HUNGER] > 0, "hunger caused it")
	for _turn: int in 10:
		game.end_turn()
	var size: int = game.populations[0]
	assert_true(size >= food * 0.75 and size <= food, "close to its food: %s" % [game.populations])


func test_each_cause_of_death_is_counted_on_its_own() -> void:
	var game := _game_with_traits([FitTraits.full()])
	game.events = [{"event_id": "x", "start_turn": 1, "end_turn": 1, "regions": [0]}]
	game.event_types = {"x": {"name": "Ash fall", "modifiers": {}, "scope": "regional"}}
	game.populations = {0: 10000, 1: 4000}
	assert_eq(GameState.food(100), 8000)
	game.end_turn()
	# Region 0 starts 20 above its food of 80 and is hit by the event. Its species lives
	# 30 years, so in the first step all 100 die of age, and the event's cut of births
	# leaves 62 born; then it loses 8 of hunger (150% of 20, rounded up) and 1 of the
	# event (10%, halved by an event fit of 100), each a quarter of a skip's share.
	assert_eq(game.last_steps[0][0], 5300)
	var deaths: Dictionary = game.last_deaths[0]
	for cause: String in [GameState.DEATH_AGE, GameState.DEATH_HUNGER, GameState.DEATH_EVENTS]:
		assert_true(deaths[cause] > 0, "%s: %s" % [cause, deaths])
	assert_eq(deaths[GameState.DEATH_PREDATORS], 0)
	assert_eq(deaths[GameState.DEATH_RIVALS], 0)
	var other: Dictionary = game.last_deaths[1]
	assert_true(other[GameState.DEATH_AGE] >= 4000, "a generation a step: %s" % [other])
	assert_eq(other[GameState.DEATH_EVENTS], 0, "no event")
	var lost: int = 0
	for count: int in game.last_deaths[0].values():
		lost += count
	# After the last step, before osmosis moves some of region 0 into region 1.
	var after_steps: Dictionary = game.last_steps.back()
	assert_eq(after_steps[0], 10000 + game.last_births[0] - lost, "the counts add up")


func test_seasons_swing_births_by_region_and_turn() -> void:
	var game := _game_with_traits([FitTraits.full()])
	var births := {}
	for _turn: int in 3:
		game.populations = {0: 5000, 1: 5000, 2: 5000, 3: 5000}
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


func test_a_skip_runs_its_inner_steps_and_ends_on_the_last() -> void:
	# A low fit, so the short-lived species does not reach its food in the first step.
	var game := _game_with_traits([FitTraits.at(40)])
	game.instinct_acts = false
	game.end_turn()
	assert_eq(game.last_steps.size(), GameState.SKIP_STEPS)
	assert_eq(game.last_steps[-1], game.populations, "the skip ends on its last step")
	var sizes := {1000: true}
	for step: Dictionary in game.last_steps:
		sizes[step[0]] = true
	assert_eq(sizes.size(), GameState.SKIP_STEPS + 1, "a growing group changes every step")


func test_same_seed_and_actions_give_the_same_inner_steps() -> void:
	var first := GameState.new_game(7, false)
	var second := GameState.new_game(7, false)
	for _turn: int in 20:
		ScriptedPlay.play_turn(first)
		ScriptedPlay.play_turn(second)
		assert_eq(first.last_steps, second.last_steps)
		assert_eq(first.populations, second.populations)


## A game whose species has exactly these traits, all unlocked from the start.
func _game_with_traits(traits: Array) -> RefCounted:
	var game := GameState.new_game(3, true)
	game.trait_entries = []
	game.unlocked = [] as Array[String]
	for index: int in traits.size():
		var entry: Dictionary = traits[index].duplicate()
		entry["id"] = "trait_%d" % index
		entry["tier"] = 1
		game.trait_entries.append(entry)
		game.unlocked.append(entry["id"])
	game.starting_count = traits.size()
	game.populations = {0: 1000}
	# These tests count the other causes of death; test_game_state_predators.gd counts this one.
	game.predators = {}
	FitTraits.level_lands(OpenMap.home_everywhere(game))
	return game
