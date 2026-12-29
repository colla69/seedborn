extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const RegionMap := preload("res://src/world/region_map.gd")
const ThreeTreeGame := preload("res://src/game/three_tree_game.gd")
const OpenMap := preload("res://tests/game/open_map.gd")
const FitTraits := preload("res://tests/game/fit_traits.gd")


func test_new_game_has_ten_in_the_start_region() -> void:
	var game := GameState.new_game(42, true)
	var start := ThreeTreeGame.start_region(42, game.region_map)
	assert_eq(game.populations, {start: 1000})
	assert_eq(game.turn, 1)
	assert_eq(game.evolution_points, GameState.START_POINTS)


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


func test_new_game_gets_two_base_points_in_its_first_turn() -> void:
	var game := GameState.new_game(42, true)
	game.end_turn()
	# The species spreads by itself, but fewer than five hexes still earn only the base 2.
	assert_true(game.populations.size() < 5, "%d hexes" % game.populations.size())
	assert_eq(game.last_regions_held, game.populations.size())
	assert_eq(game.last_base_points, 2)


func test_five_regions_held_give_three_base_points() -> void:
	var game := _game_with_traits([FitTraits.full()])
	game.populations = {0: 1000, 1: 1000, 2: 1000, 3: 1000, 4: 1000}
	game.instinct_acts = false
	game.end_turn()
	assert_eq(game.last_regions_held, 5)
	assert_eq(game.last_base_points, 3)
	assert_eq(game.evolution_points, 3)


func test_base_points_ignore_population_size() -> void:
	var small := _game_with_traits([FitTraits.full()])
	small.populations = {0: 100}
	var full := _game_with_traits([FitTraits.full()])
	full.populations = {0: 10000}
	small.end_turn()
	full.end_turn()
	assert_eq(small.last_base_points, 2)
	assert_eq(full.last_base_points, 2)


func test_full_fit_gives_only_base_points() -> void:
	var game := _game_with_traits([FitTraits.full()])
	game.populations[0] = 5000
	game.end_turn()
	# One region held: 2, as fewer than 5 regions add nothing.
	assert_eq(game.last_base_points, 2)
	assert_eq(game.last_pressure_points, 0)
	assert_eq(game.evolution_points, 2)


func test_low_fit_that_survives_gives_pressure_points() -> void:
	var game := _game_with_traits([FitTraits.at(25)])
	assert_eq(game.fit(0), 25)
	game.populations[0] = 2000
	game.instinct_acts = false
	game.end_turn()
	# Base 2 for one region. Pressure size * 25 / 100 / 3, per 100 individuals.
	var size: int = game.populations[0]
	assert_true(size > 0, "it survives")
	assert_eq(game.last_base_points, 2)
	assert_eq(game.last_pressure_points, floori(size / 100.0 * 25 / 100.0 / 3.0))
	assert_true(game.last_pressure_points > 0, "barely fitting still earns points")
	assert_eq(game.evolution_points, 2 + game.last_pressure_points)


func test_population_that_dies_gives_no_pressure_points() -> void:
	var game := _game_with_traits([FitTraits.none()])
	game.populations[0] = 100
	game.end_turn()
	assert_eq(game.populations, {})
	assert_eq(game.last_pressure_points, 0)
	# No region held: only BASE_POINTS.
	assert_eq(game.evolution_points, 2)


func test_spread_moves_half_to_a_neighbor_for_no_points() -> void:
	var game := _game_with_traits([FitTraits.full()])
	game.populations = {0: 900, 1: 9500}
	game.evolution_points = 0
	var below := RegionMap.columns
	assert_true(game.spread(0, below), "0 and the hex below are neighbors")
	# The 400 who go share themselves with the free neighbour of below that fits best.
	assert_eq(game.populations, {0: 500, 1: 9500, below: 200, below + 1: 200})
	assert_eq(game.evolution_points, 0)


func test_spread_into_a_population_adds_up_to_the_cap() -> void:
	var game := _game_with_traits([FitTraits.full()])
	game.populations = {0: 900, 1: 9800}
	assert_true(game.spread(0, 1), "spread into 1")
	assert_eq(game.populations, {0: 500, 1: 10000, 2: 200}, "200 of the 400 settle 2")


func test_spread_that_is_not_allowed_changes_nothing() -> void:
	var cases := [
		{"why": "not a neighbor", "from": 0, "to": 2, "size": 1000, "points": 3},
		{"why": "population under 4", "from": 0, "to": 1, "size": 300, "points": 0},
		{"why": "population under 4 with points", "from": 0, "to": 1, "size": 300, "points": 30},
		{"why": "no population", "from": 7, "to": 1, "size": 1000, "points": 3},
	]
	for entry: Dictionary in cases:
		var game := _game_with_traits([FitTraits.full()])
		game.populations = {0: entry["size"]}
		game.evolution_points = entry["points"]
		assert_true(not game.spread(entry["from"], entry["to"]), entry["why"])
		assert_eq(game.populations, {0: entry["size"]}, entry["why"])
		assert_eq(game.evolution_points, entry["points"], entry["why"])


func test_move_empties_the_source_and_fills_the_neighbor() -> void:
	var game := _game_with_traits([FitTraits.full()])
	game.populations = {0: 900}
	game.evolution_points = 0
	var below := RegionMap.columns
	assert_true(game.move(0, below), "0 and the hex below are neighbors")
	assert_eq(game.populations, {below: 900})
	assert_eq(game.evolution_points, 0, "a move costs no points")


func test_move_into_a_population_leaves_behind_what_does_not_fit() -> void:
	var game := _game_with_traits([FitTraits.full()])
	game.populations = {0: 900, 1: 9500}
	assert_true(game.move(0, 1), "move into 1")
	assert_eq(game.populations, {0: 400, 1: 10000})


func test_move_that_is_not_allowed_changes_nothing() -> void:
	var cases := [
		{"why": "no population", "from": 7, "to": 1, "populations": {0: 1000}, "points": 1},
		{"why": "target full", "from": 0, "to": 1, "populations": {0: 1000, 1: 10000}, "points": 1},
	]
	for entry: Dictionary in cases:
		var game := _game_with_traits([FitTraits.full()])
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
	game.evolution_points = 0
	# Every record paid, so the tests of other points do not count records.
	game.records_passed = GameState.SkipEnd.Records.MARKS.size()
	return FitTraits.level_lands(OpenMap.home_everywhere(OpenMap.all_open(game)))
