extends "res://tests/test_case.gd"

const PopulationScale := preload("res://src/core/population_scale.gd")
const GameState := preload("res://src/game/game_state.gd")
const Lifespan := preload("res://src/game/lifespan.gd")
const RivalGenerator := preload("res://src/world/rival_generator.gd")
const Narration := preload("res://src/story/narration.gd")


## Each count of individuals is 100 times what it was before the scale; percents are not.
func test_every_count_of_individuals_is_a_hundred_times_the_old_one() -> void:
	assert_eq(PopulationScale.POPULATION_SCALE, 100)
	assert_eq(GameState.START_POPULATION, 1000)
	assert_eq(GameState.MAX_POPULATION, 10000)
	assert_eq(GameState.SHARED_MAX_POPULATION, 7500)
	assert_eq(GameState.FOOD_AT_FULL_FIT, 8000)
	assert_eq(GameState.SPREAD_MIN_POPULATION, 400)
	assert_eq(GameState.PREY_PER_PREDATOR_BIRTH, 200)
	assert_eq(Lifespan.MIN_BIRTHS, 100)
	assert_eq(RivalGenerator.START_POPULATION, 1000)
	assert_eq(Narration.FEW, 500)
	assert_eq(Narration.THRIVING, 6000)
	assert_eq(Narration.LEVEL_BAND, 200)
	assert_eq(Narration.AGE_MANY, 500)


func test_rounding_keeps_whole_hundreds() -> void:
	assert_eq(PopulationScale.round_down(1799.0), 1700)
	assert_eq(PopulationScale.round_up(1701.0), 1800)
	assert_eq(PopulationScale.round_down(1700.0), 1700)
	var total := 0
	for step: int in 4:
		total += PopulationScale.step_share(1000.0, step, 4)
	assert_eq(total, 1000, "the shares of the steps add up to the whole")
