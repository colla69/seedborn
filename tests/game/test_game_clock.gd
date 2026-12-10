## The game clock: inner steps on real time, at one pace.
extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const GameClock := preload("res://src/game/game_clock.gd")

const SEED := 42
const SKIPS := 3


func test_clock_plays_the_same_game_as_end_turn() -> void:
	var by_turns: RefCounted = GameState.new_game(SEED, false)
	for _skip: int in SKIPS:
		by_turns.end_turn()
	var by_clock: RefCounted = GameState.new_game(SEED, false)
	var clock: RefCounted = GameClock.new(by_clock)
	for _step: int in SKIPS * GameState.SKIP_STEPS:
		clock.advance(_step_seconds())
	_assert_same_game(by_clock, by_turns)


func test_one_step_at_1x_after_its_seconds() -> void:
	var game: RefCounted = GameState.new_game(SEED, false)
	var clock: RefCounted = GameClock.new(game)
	clock.advance(_step_seconds() * 0.99)
	assert_eq(game.last_steps.size(), 0, "not yet")
	clock.advance(_step_seconds() * 0.02)
	assert_eq(game.last_steps.size(), 1)


func test_one_step_at_2x_after_half_the_seconds() -> void:
	var game: RefCounted = GameState.new_game(SEED, false)
	var clock: RefCounted = GameClock.new(game)
	clock.speed = GameClock.SPEED_2X
	clock.advance(_step_seconds() * 0.49)
	assert_eq(game.last_steps.size(), 0, "not yet")
	clock.advance(_step_seconds() * 0.02)
	assert_eq(game.last_steps.size(), 1)


func test_paused_clock_never_steps() -> void:
	var game: RefCounted = GameState.new_game(SEED, false)
	var clock: RefCounted = GameClock.new(game)
	clock.speed = GameClock.SPEED_PAUSED
	clock.advance(_step_seconds() * 1000)
	assert_eq(game.last_steps.size(), 0)
	assert_eq(game.turn, 1)
	assert_eq(clock.fraction(), 0.0)


func test_one_large_delta_runs_the_same_steps_as_many_small_ones() -> void:
	var large: RefCounted = GameState.new_game(SEED, false)
	GameClock.new(large).advance(_step_seconds() * (SKIPS * GameState.SKIP_STEPS + 0.5))
	var small: RefCounted = GameState.new_game(SEED, false)
	var clock: RefCounted = GameClock.new(small)
	for _frame: int in (SKIPS * GameState.SKIP_STEPS + 1) * 10:
		clock.advance(_step_seconds() / 10.0 - 0.0001)
	assert_eq(large.turn, 1 + SKIPS)
	_assert_same_game(large, small)


func test_last_skip_numbers_hold_until_the_skip_ends() -> void:
	var game: RefCounted = GameState.new_game(SEED, false)
	var clock: RefCounted = GameClock.new(game)
	clock.advance(_step_seconds() * GameState.SKIP_STEPS)
	var change: int = game.last_population_change
	clock.advance(_step_seconds())
	assert_eq(game.last_population_change, change, "mid-skip, the last skip's change shows")


func test_shown_population_moves_from_this_step_to_the_next() -> void:
	var game: RefCounted = GameState.new_game(SEED, false)
	var region_id: int = game.start_region
	var clock: RefCounted = GameClock.new(game)
	clock.advance(_step_seconds())
	var now: int = game.populations[region_id]
	assert_eq(clock.shown_population(region_id), now, "fraction 0")
	clock.advance(_step_seconds() * 0.5)
	var halfway: int = clock.shown_population(region_id)
	clock.advance(_step_seconds() * 0.4999)
	var almost: int = clock.shown_population(region_id)
	clock.advance(_step_seconds() * 0.0002)
	var next: int = game.populations[region_id]
	assert_true(now != next, "the step changes the population: %d" % now)
	assert_eq(halfway, roundi((now + next) / 2.0))
	assert_eq(almost, next, "fraction near 1")


func test_shown_population_of_an_empty_region_is_zero() -> void:
	var game: RefCounted = GameState.new_game(SEED, false)
	var empty: int = 0 if game.start_region != 0 else 1
	assert_eq(GameClock.new(game).shown_population(empty), 0)


func test_seconds_per_step_follows_the_pace_and_the_speed() -> void:
	var clock: RefCounted = GameClock.new(GameState.new_game(SEED, false))
	assert_eq(clock.seconds_per_step(), _step_seconds())
	clock.years_per_second = GameClock.YEARS_PER_SECOND * 2.0
	clock.speed = GameClock.SPEED_4X
	assert_eq(clock.seconds_per_step(), _step_seconds() / 8.0)
	clock.speed = GameClock.SPEED_PAUSED
	assert_eq(clock.seconds_per_step(), INF)


func test_a_saved_clock_restores_its_place_and_speed() -> void:
	var game: RefCounted = GameState.new_game(SEED, false)
	var clock: RefCounted = GameClock.new(game)
	clock.speed = GameClock.SPEED_2X
	clock.advance(_step_seconds() * 0.75)
	var years: float = clock.years_into_skip()
	assert_true(years > GameClock.YEARS_PER_STEP, "past the first step: %s" % years)
	var again: RefCounted = GameClock.new(game)
	again.restore(clock.saved())
	assert_eq(again.years_into_skip(), years)
	assert_eq(again.speed, GameClock.SPEED_2X)


func _step_seconds() -> float:
	return GameClock.YEARS_PER_STEP / GameClock.YEARS_PER_SECOND


func _assert_same_game(actual: RefCounted, expected: RefCounted) -> void:
	assert_eq(actual.turn, expected.turn)
	assert_eq(actual.populations, expected.populations)
	assert_eq(actual.evolution_points, expected.evolution_points)
	assert_eq(actual.last_steps, expected.last_steps)
	assert_eq(actual.last_population_change, expected.last_population_change)
	assert_eq(actual.rivals, expected.rivals)
	assert_eq(actual.history, expected.history)
