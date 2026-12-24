extends "res://tests/test_case.gd"

const PopulationScale := preload("res://src/core/population_scale.gd")
const GameState := preload("res://src/game/game_state.gd")
const Lifespan := preload("res://src/game/lifespan.gd")
const RivalGenerator := preload("res://src/world/rival_generator.gd")
const Narration := preload("res://src/story/narration.gd")
const ScriptedPlay := preload("res://tools/scripted_play.gd")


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


## The same scripted game as before the scale, on seed 42 (measured on dev on 12 Dec
## 2026): the same points, and every population 100 times as big. The path changed with
## the tier prices of #312, so the numbers are a snapshot of the new path. Measured again on
## 13 Dec 2026 on the tests' 8 × 6 map of #348, again on 13 Dec 2026 after a Spread
## settles a patch of up to 3 hexes (#410): the group splits, so fewer individuals grow,
## again after #413 opened the whole home biome, and again after the slower base points
## of #408 on 13 Dec 2026.
func test_a_scripted_game_scores_as_before_the_scale() -> void:
	# Old tree: goes with its code
	var game: RefCounted = GameState.new_game(42, true, false)
	# Records came after the scale; with every record paid the game plays as it did then.
	game.records_passed = GameState.SkipEnd.Records.MARKS.size()
	var pressure := 0
	var gained := 0
	for turn: int in 10:
		ScriptedPlay.play_turn(game)
		pressure += game.last_pressure_points
		gained += (
			game.last_base_points
			+ game.last_pressure_points
			+ game.last_survival_points
			+ game.last_trait_points
		)
	assert_eq(pressure, 0)
	# Measured with the slower points of #408, osmosis (#405), spread patches (#410), the
	# whole home biome (#413), the seeded start biome and region of #424, and the instinct
	# of #427 with its SHRINK_SHARE, and the rivals' instinct of #430. Measured again on
	# 14 Dec 2026 with the five-tier tree of #475, whose traits the script buys, and on
	# 22 Dec 2026 when the species' SETTLE seep and the heading of #500 began to work.
	assert_eq(gained, 43)
	assert_eq(game.evolution_points, 6)
	assert_eq(game.total_population(), 92100)
	assert_eq(game.populations.size(), 17)
