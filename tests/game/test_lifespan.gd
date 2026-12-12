## Lifespan: years from the stats, and births and deaths of age by generations.
extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const Lifespan := preload("res://src/game/lifespan.gd")
const Bond := preload("res://src/game/bond.gd")

const STEP_YEARS := float(GameState.SKIP_YEARS) / GameState.SKIP_STEPS
const LATER_STEP := 1


func test_years_double_every_three_points_and_stay_in_bounds() -> void:
	assert_eq(Lifespan.years(_stats(0)), 30)
	assert_eq(Lifespan.years(_stats(9)), 240)
	assert_eq(Lifespan.years(_stats(-9)), 5, "3.75 years, clamped up")
	assert_eq(Lifespan.years(_stats(30)), 5000, "clamped down")
	assert_eq(Lifespan.years(_stats(-30)), 5)
	assert_eq(Lifespan.years({"toughness": 21}), 3840)


func test_the_shown_lifespan_keeps_two_significant_digits() -> void:
	assert_eq(Lifespan.rounded(40), 40)
	assert_eq(Lifespan.rounded(5), 5)
	assert_eq(Lifespan.rounded(240), 240)
	assert_eq(Lifespan.rounded(243), 240)
	assert_eq(Lifespan.rounded(3840), 3800)
	assert_eq(GameState.grouped(Lifespan.rounded(3840)), "3,800")


func test_generations_are_capped() -> void:
	assert_eq(Lifespan.generations(STEP_YEARS, 5), float(Lifespan.GENERATIONS_MAX))
	assert_eq(Lifespan.generations(STEP_YEARS, 500), 0.5)


func test_short_lived_grow_faster_in_land_of_full_fit() -> void:
	var short := _renewal(4000, 100, 30)
	var long := _renewal(4000, 100, 1000)
	assert_true(_after(4000, short) > _after(4000, long), "%s against %s" % [short, long])
	assert_true(_after(4000, long) > 4000, "the long-lived grow too: %s" % [long])


func test_land_below_break_even_shrinks_faster_when_short_lived() -> void:
	# 40% at fit 20 is 8%, less the 10% loss: -2% a generation.
	var short := _renewal(5000, 20, 30)
	var long := _renewal(5000, 20, 1000)
	assert_true(_after(5000, long) < 5000, "it shrinks: %s" % [long])
	assert_true(_after(5000, short) < _after(5000, long), "%s against %s" % [short, long])


func test_births_and_deaths_of_age_add_up() -> void:
	for years: int in [5, 30, 240, 5000]:
		for fit: int in [0, 20, 60, 100]:
			var change := _renewal(4000, fit, years)
			assert_true(change["births"] >= 0 and change["age"] >= 0, str(change))
	var short := _renewal(4000, 100, 30)
	assert_eq(short["age"], 4000, "a generation passes in full")
	assert_true(short["births"] > 4000, str(short))
	assert_eq(_renewal(4000, 100, 1000)["age"], 1000, "a quarter of a generation")


func test_hungry_population_does_not_grow() -> void:
	var food := GameState.food(50)
	var change := _renewal(food + 1000, 50, 30)
	assert_true(_after(food + 1000, change) <= food + 1000, str(change))


## A few of a long life grow by less than one a step, which rounds down to none: without
## MIN_BIRTHS they never grow back, such as a prey that predators ate down to a few.
func test_a_few_of_a_long_life_still_grow_once_a_skip() -> void:
	var later := _renewal(400, 100, 5000)
	assert_eq(_after(400, later), 400, "less than one, rounded down: %s" % [later])
	var first := GameState._renewal(400, 100, 100, 5000, 0, 0)
	assert_eq(_after(400, first), 400 + Lifespan.MIN_BIRTHS, str(first))


func test_step_reports_births_and_age_that_add_up() -> void:
	var game := GameState.new_game(3, true)
	game.predators = {}
	game.events = []
	game.populations = {0: 3000}
	var change: Dictionary = game._next_size(0, 3000, 100, [], {}, 0, 10000)
	var deaths: Dictionary = change["deaths"]
	assert_true(change["births"] > 0 and deaths[GameState.DEATH_AGE] > 0, str(change))
	var lost: int = 0
	for count: int in deaths.values():
		lost += count
	assert_eq(change["next"], 3000 + change["births"] - lost)


func test_rival_with_other_stats_gets_another_lifespan() -> void:
	var spans := {}
	for world: int in 5:
		var game := GameState.new_game(world, true)
		spans[Lifespan.of_species(game)] = true
		for index: int in game.rivals.size():
			var own := Lifespan.years(Bond.rival_stats(game, index))
			assert_eq(Lifespan.of_rival(game, index), own, "from the rival's own stats")
			spans[own] = true
	assert_true(spans.size() > 1, "lifespans: %s" % [spans.keys()])


func _stats(lead: int) -> Dictionary:
	return {"toughness": 5 + lead, "hardiness": 5, "fertility": 10}


## A step after the first of a skip, which gets no MIN_BIRTHS, with no event.
func _renewal(size: int, fit: int, years: int) -> Dictionary:
	return GameState._renewal(size, fit, 100, years, LATER_STEP, 0)


func _after(size: int, change: Dictionary) -> int:
	return size + change["births"] - change["age"]
