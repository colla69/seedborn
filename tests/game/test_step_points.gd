extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const OpenMap := preload("res://tests/game/open_map.gd")
const FitTraits := preload("res://tests/game/fit_traits.gd")


func test_two_regions_earn_points_in_more_than_one_step() -> void:
	var game := _game_with_trait(FitTraits.full())
	game.populations = {0: 5000, 1: 5000}
	var gains := _play_skip(game)
	assert_true(gains.filter(func(gain: int) -> bool: return gain > 0).size() >= 2, str(gains))
	# The same as one skip paid in one lump: 2, as 2 regions are fewer than 5, no pressure at
	# full fit.
	assert_eq(_sum(gains), GameState.BASE_POINTS)
	assert_eq(game.last_base_points, GameState.BASE_POINTS)
	assert_eq(game.evolution_points, GameState.BASE_POINTS)


func test_the_steps_add_up_to_the_skip_totals() -> void:
	var game := _game_with_trait(FitTraits.at(25))
	game.populations = {0: 3000, 1: 3000}
	var gains := _play_skip(game)
	var totals: int = (
		game.last_base_points
		+ game.last_pressure_points
		+ game.last_survival_points
		+ game.last_trait_points
	)
	assert_true(game.last_pressure_points > 0, "a low fit earns pressure")
	assert_eq(_sum(gains), totals)
	assert_eq(game.evolution_points, totals)


func test_step_points_add_up_to_the_step_and_name_held_regions() -> void:
	var game := _game_with_trait(FitTraits.at(25))
	game.populations = {0: 3000, 1: 3000}
	game.start_skip()
	for step: int in GameState.SKIP_STEPS:
		var before: int = game.evolution_points
		game.run_step(step)
		var paid := 0
		for payment: Dictionary in game.last_step_points:
			paid += payment["amount"]
			assert_true(payment["amount"] > 0, str(payment))
			var region: int = payment["region"]
			assert_true(region == GameState.NO_REGION or game.populations.has(region), str(payment))
		assert_eq(paid, game.evolution_points - before)
	game.finish_skip()


func test_pressure_is_paid_on_its_region() -> void:
	var game := _game_with_trait(FitTraits.at(25))
	game.populations = {0: 3000}
	game.end_turn()
	var sources: Array = game.last_step_points.map(
		func(payment: Dictionary) -> String: return payment["source"]
	)
	assert_true(sources.has(GameState.POINTS_PRESSURE), str(game.last_step_points))
	for payment: Dictionary in game.last_step_points:
		var source: String = payment["source"]
		if source == GameState.POINTS_PRESSURE:
			assert_eq(payment["region"], 0)


func test_base_points_grow_one_for_every_five_hexes() -> void:
	var game := _game_with_trait(FitTraits.full())
	game.populations = _hexes(10, 5000)
	_play_skip(game)
	assert_eq(game.last_base_points, 4, "10 hexes: 2 + 10 / 5")
	game.populations = _hexes(4, 5000)
	_play_skip(game)
	assert_eq(game.last_base_points, 2, "4 hexes: 2 + 0")


func test_only_the_five_harshest_hexes_pay_pressure() -> void:
	var game := _game_with_trait(FitTraits.at(25))
	game.populations = {}
	for region_id: int in 8:
		game.populations[region_id] = (region_id + 1) * 3000
	var pressure: Dictionary = GameState.SkipEnd.pressure_by_region(game)
	assert_eq(pressure.size(), GameState.SkipEnd.PRESSURE_HEXES, str(pressure))
	for region_id: int in [3, 4, 5, 6, 7]:
		assert_true(pressure.has(region_id), "the largest pay most: %s" % str(pressure))


func test_an_event_pays_once_on_its_most_populous_held_hex() -> void:
	var game := _game_with_trait(FitTraits.full())
	game.populations = _hexes(6, 3000)
	game.populations[4] = 9000
	game.events = [{"end_turn": game.turn, "regions": [0, 1, 2, 3, 4, 5, 6, 7]}]
	var survival: Dictionary = GameState.SkipEnd.survival_by_region(game)
	assert_eq(survival, {4: GameState.EVENT_SURVIVAL_POINTS})


func _hexes(count: int, size: int) -> Dictionary:
	var populations := {}
	for region_id: int in count:
		populations[region_id] = size
	return populations


func _play_skip(game: RefCounted) -> Array[int]:
	var gains: Array[int] = []
	game.start_skip()
	for step: int in GameState.SKIP_STEPS:
		var before: int = game.evolution_points
		game.run_step(step)
		gains.append(game.evolution_points - before)
	game.finish_skip()
	return gains


func _sum(values: Array[int]) -> int:
	var total := 0
	for value: int in values:
		total += value
	return total


func _game_with_trait(entry: Dictionary) -> RefCounted:
	# Old tree: goes with its code
	var game := GameState.new_game(3, true, false)
	var made_up: Dictionary = entry.duplicate()
	made_up["id"] = "trait_0"
	made_up["tier"] = 1
	game.tree = [made_up]
	game.unlocked = ["trait_0"] as Array[String]
	game.starting_count = 1
	game.evolution_points = 0
	# Every record paid, so the tests of other points do not count records.
	game.records_passed = GameState.SkipEnd.Records.MARKS.size()
	return FitTraits.level_lands(OpenMap.all_open(game))
