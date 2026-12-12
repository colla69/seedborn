extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const SkipEnd := preload("res://src/game/skip_end.gd")
const Records := preload("res://src/game/records.gd")


func test_passing_1k_pays_3_once() -> void:
	var game := _game_at(900)
	_reach(game, 1200)
	assert_eq(game.evolution_points, Records.POINTS)
	assert_eq(game.last_record_points, Records.POINTS)
	var record := {"region": GameState.NO_REGION, "amount": 3, "source": GameState.POINTS_RECORD}
	assert_true(game.last_step_points.has(record), str(game.last_step_points))
	_reach(game, 1500)
	assert_eq(game.evolution_points, Records.POINTS)


func test_passing_1k_again_after_a_drop_pays_nothing() -> void:
	var game := _game_at(900)
	_reach(game, 1200)
	_reach(game, 800)
	_reach(game, 1200)
	assert_eq(game.evolution_points, Records.POINTS)


func test_a_jump_past_three_marks_pays_each() -> void:
	var game := _game_at(900)
	_reach(game, 5500)
	assert_eq(game.evolution_points, 9)
	assert_eq(game.last_record_points, 9)
	var records: Array = game.history.filter(
		func(entry: Dictionary) -> bool: return entry["text"].begins_with("Record")
	)
	assert_eq(records.size(), 3)


func test_a_new_game_pays_nothing_at_the_start() -> void:
	var game: RefCounted = GameState.new_game(42, true)
	assert_eq(game.records_passed, Records.passed(GameState.START_POPULATION))
	assert_eq(game.evolution_points, GameState.START_POINTS)
	SkipEnd.pay_records(game)
	assert_eq(game.evolution_points, GameState.START_POINTS)


func test_a_record_counts_in_the_skip_log() -> void:
	var game := _game_at(900)
	_reach(game, 2500)
	SkipEnd.log_points(game)
	var last: Dictionary = game.history.back()
	assert_true(last["text"].ends_with(", 6 records"), last["text"])


## A new game whose species numbers total, with no points yet.
func _game_at(total: int) -> RefCounted:
	var game: RefCounted = GameState.new_game(42, true)
	_reach(game, total)
	game.records_passed = Records.passed(total)
	game.evolution_points = 0
	SkipEnd.clear_points(game)
	return game


func _reach(game: RefCounted, total: int) -> void:
	game.populations = {game.start_region: total}
	SkipEnd.pay_records(game)
