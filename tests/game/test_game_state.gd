extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const RegionMap := preload("res://src/world/region_map.gd")
const OpenMap := preload("res://tests/game/open_map.gd")

const NEVER_MET := {"light": {"min": 5}}


func test_new_game_has_ten_in_the_start_region() -> void:
	var game := GameState.new_game(42, true)
	var start := RegionMap.start_region(42, game.planet, game.region_map)
	assert_eq(game.populations, {start: 10})
	assert_eq(game.turn, 1)
	assert_eq(game.evolution_points, GameState.START_POINTS)


func test_start_points_buy_the_cheapest_tier_one_trait() -> void:
	assert_eq(GameState.START_POINTS, GameState.TIER_COSTS.values().min())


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


func test_new_game_gets_three_base_points_in_its_first_turn() -> void:
	var game := GameState.new_game(42, true)
	game.end_turn()
	assert_eq(game.populations.size(), 1)
	assert_eq(game.last_regions_held, 1)
	assert_eq(game.last_base_points, 3)


func test_five_regions_held_give_seven_base_points() -> void:
	var game := _game_with_traits([{"requires": {}}])
	game.populations = {0: 10, 1: 10, 2: 10, 3: 10, 4: 10}
	game.end_turn()
	assert_eq(game.last_regions_held, 5)
	assert_eq(game.last_base_points, 7)
	assert_eq(game.evolution_points, 7)


func test_base_points_ignore_population_size() -> void:
	var small := _game_with_traits([{"requires": {}}])
	small.populations = {0: 1}
	var full := _game_with_traits([{"requires": {}}])
	full.populations = {0: 100}
	small.end_turn()
	full.end_turn()
	assert_eq(small.last_base_points, 3)
	assert_eq(full.last_base_points, 3)


func test_full_fit_gives_only_base_points() -> void:
	var game := _game_with_traits([{"requires": {}}])
	game.populations[0] = 50
	game.end_turn()
	# One region held: 2 + 1 = 3.
	assert_eq(game.last_base_points, 3)
	assert_eq(game.last_pressure_points, 0)
	assert_eq(game.evolution_points, 3)


func test_low_fit_that_survives_gives_pressure_points() -> void:
	var never: Dictionary = {"requires": NEVER_MET}
	var game := _game_with_traits([{"requires": {}}, never, never, never])
	assert_eq(game.fit(0), 25)
	game.populations[0] = 100
	game.end_turn()
	# 100 shrinks by 35 to 65. Base 2 + 1 region = 3. Pressure 65 * 25 / 100 = 16, 16 / 3 = 5.
	assert_eq(game.populations[0], 65)
	assert_eq(game.last_base_points, 3)
	assert_eq(game.last_pressure_points, 5)
	assert_eq(game.evolution_points, 8)


func test_population_that_dies_gives_no_pressure_points() -> void:
	var game := _game_with_traits([{"requires": NEVER_MET}])
	game.populations[0] = 1
	game.end_turn()
	assert_eq(game.populations, {})
	assert_eq(game.last_pressure_points, 0)
	# No region held: only BASE_POINTS.
	assert_eq(game.evolution_points, 2)


func test_spread_moves_half_to_a_neighbor_and_pays() -> void:
	var game := _game_with_traits([{"requires": {}}])
	game.populations = {0: 9, 1: 95}
	game.evolution_points = 5
	assert_true(game.spread(0, 6), "0 and 6 are neighbors")
	assert_eq(game.populations, {0: 5, 1: 95, 6: 4})
	assert_eq(game.evolution_points, 2)


func test_spread_into_a_population_adds_up_to_the_cap() -> void:
	var game := _game_with_traits([{"requires": {}}])
	game.populations = {0: 9, 1: 98}
	game.evolution_points = 3
	assert_true(game.spread(0, 1), "spread into 1")
	assert_eq(game.populations, {0: 5, 1: 100})
	assert_eq(game.evolution_points, 0)


func test_spread_that_is_not_allowed_changes_nothing() -> void:
	var cases := [
		{"why": "not a neighbor", "from": 0, "to": 2, "size": 10, "points": 3},
		{"why": "too few points", "from": 0, "to": 1, "size": 10, "points": 2},
		{"why": "population under 4", "from": 0, "to": 1, "size": 3, "points": 3},
		{"why": "no population", "from": 7, "to": 1, "size": 10, "points": 3},
	]
	for entry: Dictionary in cases:
		var game := _game_with_traits([{"requires": {}}])
		game.populations = {0: entry["size"]}
		game.evolution_points = entry["points"]
		assert_true(not game.spread(entry["from"], entry["to"]), entry["why"])
		assert_eq(game.populations, {0: entry["size"]}, entry["why"])
		assert_eq(game.evolution_points, entry["points"], entry["why"])


func test_move_empties_the_source_and_fills_the_neighbor() -> void:
	var game := _game_with_traits([{"requires": {}}])
	game.populations = {0: 9}
	game.evolution_points = 2
	assert_true(game.move(0, 6), "0 and 6 are neighbors")
	assert_eq(game.populations, {6: 9})
	assert_eq(game.evolution_points, 1)


func test_move_into_a_population_leaves_behind_what_does_not_fit() -> void:
	var game := _game_with_traits([{"requires": {}}])
	game.populations = {0: 9, 1: 95}
	game.evolution_points = 1
	assert_true(game.move(0, 1), "move into 1")
	assert_eq(game.populations, {0: 4, 1: 100})
	assert_eq(game.evolution_points, 0)


func test_move_that_is_not_allowed_changes_nothing() -> void:
	var cases := [
		{"why": "not a neighbor", "from": 0, "to": 2, "populations": {0: 10}, "points": 1},
		{"why": "too few points", "from": 0, "to": 1, "populations": {0: 10}, "points": 0},
		{"why": "no population", "from": 7, "to": 1, "populations": {0: 10}, "points": 1},
		{"why": "target full", "from": 0, "to": 1, "populations": {0: 10, 1: 100}, "points": 1},
	]
	for entry: Dictionary in cases:
		var game := _game_with_traits([{"requires": {}}])
		game.populations = entry["populations"].duplicate()
		game.evolution_points = entry["points"]
		assert_true(not game.move(entry["from"], entry["to"]), entry["why"])
		assert_eq(game.populations, entry["populations"], entry["why"])
		assert_eq(game.evolution_points, entry["points"], entry["why"])


func test_same_seed_and_same_moves_give_the_same_game() -> void:
	var games: Array[RefCounted] = [
		OpenMap.all_open(GameState.new_game(42, true)),
		OpenMap.all_open(GameState.new_game(42, true)),
	]
	for game: RefCounted in games:
		game.evolution_points = 10
		var start: int = game.populations.keys()[0]
		var neighbor: int = game.region_map.regions[start]["neighbors"][0]
		assert_true(game.move(start, neighbor), "move to the first neighbor")
		game.end_turn()
		assert_true(game.move(neighbor, start), "move back")
		game.end_turn()
	assert_eq(games[0].populations, games[1].populations)
	assert_eq(games[0].evolution_points, games[1].evolution_points)
	assert_eq(games[0].turn, games[1].turn)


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
	game.evolution_points = 0
	return OpenMap.all_open(game)
