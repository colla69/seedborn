## Traits open the map: only the biome where life began is open until a trait opens more.
extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const RivalTurn := preload("res://src/game/rival_turn.gd")

const SEEDS := 200


## With only the seed of life every region of the home biome is open and every region of
## another biome is closed.
func test_every_seed_opens_only_the_home_biome() -> void:
	for seed_value: int in range(1, SEEDS + 1):
		var game := GameState.new_game(seed_value, seed_value % 2 == 0)
		var start: int = game.start_region
		var home: String = game.region_map.regions[start]["biome"]
		for region: Dictionary in game.region_map.regions:
			var label := "seed %d, region %d" % [seed_value, region["id"]]
			assert_eq(game.is_open(region["id"]), region["biome"] == home, label)
		game.populations = {start: GameState.MAX_POPULATION}
		game.evolution_points = 100
		game.pending_choice = GameState.NO_CHOICE
		for neighbor: int in game.region_map.regions[start]["neighbors"]:
			if game.region_map.regions[neighbor]["biome"] == home:
				continue
			var label := "seed %d, region %d" % [seed_value, neighbor]
			assert_true(not game.can_spread(start, neighbor), label)
			assert_true(not game.can_move(start, neighbor), label)


func test_the_species_spreads_into_its_home_biome_without_a_trait() -> void:
	var game := GameState.new_game(42, true)
	game.pending_choice = GameState.NO_CHOICE
	var start: int = game.start_region
	var home: String = game.region_map.regions[start]["biome"]
	var same := _neighbor_where(game, start, func(biome: String) -> bool: return biome == home)
	assert_true(same >= 0, "seed 42 has a neighbour of the home biome")
	game.populations = {start: 4000}
	assert_true(game.can_spread(start, same), "home biome open")
	assert_true(game.spread(start, same), "spread")


func test_a_rival_may_enter_its_home_biome_without_a_trait() -> void:
	var game := GameState.new_game(42, true)
	var rival: Dictionary = game.rivals[0]
	rival["traits"] = []
	var home: int = rival["home"]
	var biome: String = game.region_map.regions[home]["biome"]
	var same := -1
	var other := -1
	for region: Dictionary in game.region_map.regions:
		if region["id"] == home:
			continue
		if region["biome"] == biome and same < 0:
			same = region["id"]
		elif region["biome"] != biome and other < 0:
			other = region["id"]
	assert_true(same >= 0, "the rival's home biome has a second region")
	assert_true(RivalTurn.is_open(game, 0, same), "home biome open to the rival")
	assert_true(not RivalTurn.is_open(game, 0, other), "another biome closed to the rival")


static func _neighbor_where(game: RefCounted, region_id: int, wanted: Callable) -> int:
	for neighbor: int in game.region_map.regions[region_id]["neighbors"]:
		if wanted.call(game.region_map.regions[neighbor]["biome"]):
			return neighbor
	return -1
