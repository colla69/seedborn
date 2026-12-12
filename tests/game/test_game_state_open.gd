## Traits open the map: only the region where life began is open until a trait opens more.
extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const TraitEffects := preload("res://src/evolution/trait_effects.gd")

const SEEDS := 200


## One loop over the seeds for three checks, since a new game is the slow part:
## - with only the seed of life the species cannot leave its first region;
## - a tier 1 trait of the tree opens a neighbor of the first region;
## - every biome on the map has a tier 1 opener in the tree.
func test_every_seed_starts_closed_with_tier_one_openers_for_its_map() -> void:
	for seed_value: int in range(1, SEEDS + 1):
		var game := GameState.new_game(seed_value, seed_value % 2 == 0)
		var start: int = game.start_region
		var neighbors: Array = game.region_map.regions[start]["neighbors"]
		var opened := neighbors.any(func(id: int) -> bool: return _tier_one_opener(game, id) != "")
		assert_true(opened, "seed %d: no tier 1 trait opens a neighbor" % seed_value)
		for region: Dictionary in game.region_map.regions:
			var label := "seed %d, %s" % [seed_value, region["biome"]]
			assert_true(_tier_one_opener(game, region["id"]) != "", label)
		game.populations = {start: GameState.MAX_POPULATION}
		game.evolution_points = 100
		game.pending_choice = GameState.NO_CHOICE
		for neighbor: int in game.region_map.regions[start]["neighbors"]:
			var label := "seed %d, region %d" % [seed_value, neighbor]
			assert_true(not game.is_open(neighbor), label)
			assert_true(not game.can_spread(start, neighbor), label)
			assert_true(not game.can_move(start, neighbor), label)
		assert_true(not game.spread(start, game.region_map.regions[start]["neighbors"][0]))
		assert_eq(game.populations.keys(), [start], "seed %d" % seed_value)


func test_after_unlocking_an_opener_the_species_can_spread_into_that_biome() -> void:
	var game := GameState.new_game(42, true)
	game.pending_choice = GameState.NO_CHOICE
	var start: int = game.start_region
	var neighbor: int = game.region_map.regions[start]["neighbors"][0]
	var opener := _tier_one_opener(game, neighbor)
	assert_true(opener != "", "no tier 1 opener for region %d" % neighbor)
	game.populations = {start: 4000}
	game.evolution_points = 100
	assert_true(not game.can_spread(start, neighbor), "closed before the trait")
	assert_true(game.unlock(opener), opener)
	assert_true(game.is_open(neighbor), "open after the trait")
	assert_true(game.spread(start, neighbor), "spread")
	assert_true(game.populations.has(neighbor), "the species holds the new region")


func test_openers_of_names_the_tree_traits_that_open_a_region() -> void:
	var game := GameState.new_game(42, true)
	var neighbor: int = game.region_map.regions[game.start_region]["neighbors"][0]
	var opener := _tier_one_opener(game, neighbor)
	var entry: Dictionary = game.tree.filter(func(e: Dictionary) -> bool: return e["id"] == opener)[0]
	assert_true(game.openers_of(neighbor).has(entry["name"]), str(game.openers_of(neighbor)))


func test_opens_ground_names_closed_biomes_and_forgets_them_once_open() -> void:
	var game := GameState.new_game(42, true)
	game.pending_choice = GameState.NO_CHOICE
	var neighbor: int = game.region_map.regions[game.start_region]["neighbors"][0]
	var opener := _tier_one_opener(game, neighbor)
	var biome_name: String = game.biome_name(game.region_map.regions[neighbor]["biome"])
	assert_true(game.opens_ground(opener).has(biome_name), str(game.opens_ground(opener)))
	assert_eq(game.opens_ground("seed_of_life"), [] as Array[String])
	game.evolution_points = 100
	assert_true(game.unlock(opener), opener)
	assert_true(not game.opens_ground(opener).has(biome_name), "already open")


## The id of a tier 1 trait of the game's tree that opens the region, or "".
static func _tier_one_opener(game: RefCounted, region_id: int) -> String:
	var biome: String = game.region_map.regions[region_id]["biome"]
	var openers := TraitEffects.openers(game.tree, game.opened_by, biome)
	for entry: Dictionary in game.tree:
		if entry["tier"] == 1 and openers.has(entry["id"]):
			return entry["id"]
	return ""
