extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const RegionMap := preload("res://src/world/region_map.gd")

const NEVER_MET := {"light": {"min": 5}}


func test_new_game_has_ten_in_the_start_region() -> void:
	var game := GameState.new_game(42, true)
	var start := RegionMap.start_region(42, game.planet, game.region_map)
	assert_eq(game.populations, {start: 10})
	assert_eq(game.turn, 1)
	assert_eq(game.evolution_points, 0)


func test_region_with_full_fit_grows() -> void:
	var game := _game_with_traits([{"requires": {}}])
	assert_eq(game.fit(0), 100)
	game.end_turn()
	assert_eq(game.populations[0], 16)


func test_region_with_no_fit_shrinks_and_disappears() -> void:
	var game := _game_with_traits([{"requires": NEVER_MET}])
	assert_eq(game.fit(0), 0)
	game.end_turn()
	assert_eq(game.populations[0], 4)
	game.end_turn()
	game.end_turn()
	game.end_turn()
	assert_eq(game.populations, {})


func test_half_fit_grows_by_at_least_one() -> void:
	var game := _game_with_traits([{"requires": {}}, {"requires": NEVER_MET}])
	assert_eq(game.fit(0), 50)
	game.populations[0] = 5
	game.end_turn()
	assert_eq(game.populations[0], 6)


func test_no_region_goes_over_one_hundred() -> void:
	var game := _game_with_traits([{"requires": {}}])
	game.populations[0] = 95
	for _turn: int in 5:
		game.end_turn()
		assert_true(game.populations[0] <= 100, str(game.populations))
	assert_eq(game.populations[0], 100)


func test_same_seed_stays_equal_over_twenty_turns() -> void:
	var first := GameState.new_game(7, false)
	var second := GameState.new_game(7, false)
	for _turn: int in 20:
		first.end_turn()
		second.end_turn()
		assert_eq(first.populations, second.populations)
		assert_eq(first.evolution_points, second.evolution_points)
		assert_eq(first.turn, second.turn)
	assert_eq(first.turn, 21)


func test_evolution_points_follow_total_population() -> void:
	var game := _game_with_traits([{"requires": {}}])
	game.populations[0] = 30
	game.populations[1] = 20
	game.end_turn()
	# 30 grows by 18 to 48, 20 grows by 12 to 32: 80 in total, 80 / 20 = 4.
	assert_eq(game.total_population(), 80)
	assert_eq(game.evolution_points, 4)
	game.end_turn()
	# 48 → 76, 32 → 51: 127 in total, 127 / 20 = 6.
	assert_eq(game.evolution_points, 10)


func _game_with_traits(traits: Array) -> RefCounted:
	var game := GameState.new_game(3, true)
	game.traits = traits
	game.populations = {0: 10}
	return game
