## Osmosis: at the end of each skip the species' population flows from fuller held regions
## into emptier held neighbours, and a rival's full edge region seeps into free land. The
## species' own claims are its instinct's, see test_instinct.gd.
extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const Osmosis := preload("res://src/game/osmosis.gd")
const RivalTurn := preload("res://src/game/rival_turn.gd")
const FitTraits := preload("res://tests/game/fit_traits.gd")
const OpenMap := preload("res://tests/game/open_map.gd")
const PopulationScale := preload("res://src/core/population_scale.gd")

## A land no trait reaches.
const CLOSED_BIOME := "test_closed"
const FULL := GameState.MAX_POPULATION
## A turn on which osmosis claims land, and one on which it does not.
const CLAIM_TURN := Osmosis.CLAIM_SKIPS * 2
const NO_CLAIM_TURN := CLAIM_TURN + 1


func test_a_boxed_in_full_region_passes_population_to_emptier_neighbours() -> void:
	var game := _game()
	var middle := _busy_region(game)
	game.populations = {middle: FULL}
	for neighbour: int in _neighbours(game, middle):
		game.populations[neighbour] = 2000
	var total: int = game.total_population()
	Osmosis.flow(game)
	assert_true(game.populations[middle] < FULL, str(game.populations))
	for neighbour: int in _neighbours(game, middle):
		assert_true(game.populations[neighbour] > 2000, str(game.populations))
	assert_eq(game.total_population(), total, "osmosis only moves population")


func test_flow_skips_a_region_at_its_cap_and_never_empties_a_source() -> void:
	var game := _game()
	var middle := _busy_region(game)
	var neighbours := _neighbours(game, middle)
	var capped := neighbours[0]
	var apart := neighbours.filter(
		func(id: int) -> bool: return not _neighbours(game, capped).has(id)
	)
	var emptier: int = apart[1]
	game.populations = {middle: FULL, capped: FULL, emptier: PopulationScale.POPULATION_SCALE}
	game.turn = NO_CLAIM_TURN
	Osmosis.flow(game)
	assert_eq(game.populations[capped], FULL, "a region at its cap takes nobody in")
	assert_true(game.populations[emptier] > PopulationScale.POPULATION_SCALE, "the emptier gains")
	for region_id: int in game.populations:
		assert_true(game.populations[region_id] >= PopulationScale.POPULATION_SCALE)
	var tiny := _game()
	tiny.populations = {middle: PopulationScale.POPULATION_SCALE}
	tiny.populations[neighbours[0]] = PopulationScale.POPULATION_SCALE
	Osmosis.flow(tiny)
	assert_eq(tiny.populations[middle], PopulationScale.POPULATION_SCALE, "never emptied")


func test_the_species_flow_claims_no_land_even_on_a_claim_turn() -> void:
	var game := _game()
	var middle := _busy_region(game)
	game.populations = {middle: FULL}
	Osmosis.flow(game)
	assert_eq(game.populations, {middle: FULL}, "the instinct claims, not the flow")
	assert_eq(game.last_instinct_claims, [] as Array[int])


func test_the_same_state_gives_the_same_result() -> void:
	var results: Array[Dictionary] = []
	for _run: int in 2:
		var game := _game()
		var middle := _busy_region(game)
		var neighbours := _neighbours(game, middle)
		game.populations = {middle: FULL, neighbours[0]: 3000, neighbours[1]: 8000}
		Osmosis.flow(game)
		results.append(game.populations)
	assert_eq(results[0], results[1])


func test_a_rivals_full_region_passes_population_to_its_emptier_neighbour() -> void:
	var game := _game()
	var middle := _busy_region(game)
	var neighbour := _neighbours(game, middle)[0]
	game.rivals[0]["populations"] = {middle: FULL, neighbour: 2000}
	game.turn = NO_CLAIM_TURN
	Osmosis.flow_rivals(game)
	var held: Dictionary = game.rivals[0]["populations"]
	assert_true(held[middle] < FULL, str(held))
	assert_true(held[neighbour] > 2000, str(held))
	assert_eq(held[middle] + held[neighbour], FULL + 2000, "osmosis only moves population")


func test_a_skip_lets_a_rival_claim_a_free_region_open_to_it_and_not_the_species() -> void:
	var game := _game()
	var middle := _busy_region(game)
	var neighbours := _neighbours(game, middle)
	neighbours.erase(game.start_region)
	neighbours.erase(game.rivals[0]["home"])
	var species := neighbours[0]
	var closed := neighbours[1]
	game.region_map.regions[closed]["biome"] = CLOSED_BIOME
	# Still, so only the rival claims.
	game.instinct_acts = false
	game.start_skip()
	game.populations = {species: 1000}
	game.rivals[0]["populations"] = {middle: FULL}
	var history_size: int = game.history.size()
	game.finish_skip()
	var held: Dictionary = game.rivals[0]["populations"]
	assert_eq(held.size(), 2, str(held))
	var claimed: int = held.keys().filter(func(id: int) -> bool: return id != middle)[0]
	assert_true(neighbours.has(claimed), "a neighbour of the full region: %d" % claimed)
	assert_true(claimed != species, "not the species' region")
	assert_true(RivalTurn.is_open(game, 0, claimed), "open to the rival: %d" % claimed)
	assert_true(not game.populations.has(claimed), "the species did not take it")
	var seeped: Array = game.history.slice(history_size).filter(
		func(entry: Dictionary) -> bool: return entry["text"].begins_with("Seeped into ")
	)
	assert_eq(seeped, [], "a rival's claim is not in the player's history")
	assert_eq(game.last_instinct_claims, [] as Array[int])


## A game on a claim turn with one fitting trait, every biome open, no rivals, events or
## predators, so each test sets only what it looks at.
func _game() -> RefCounted:
	var game := GameState.new_game(3, true)
	game.trait_entries = [FitTraits.full().merged({"id": "trait_0", "tier": 1})]
	game.unlocked = ["trait_0"] as Array[String]
	game.starting_count = 1
	game.rivals = game.rivals.slice(0, 1)
	game.rivals[0]["populations"] = {}
	game.rivals[0]["traits"] = ["trait_0"] as Array[String]
	game.events = []
	game.predators = {}
	game.pending_choice = GameState.NO_CHOICE
	game.turn = CLAIM_TURN
	return OpenMap.home_everywhere(game)


## The region with the most neighbours, the lowest id on a tie, not the start region.
func _busy_region(game: RefCounted) -> int:
	var best := GameState.NO_REGION
	for region: Dictionary in game.region_map.regions:
		if region["id"] == game.start_region:
			continue
		if (
			best == GameState.NO_REGION
			or region["neighbors"].size() > _neighbours(game, best).size()
		):
			best = region["id"]
	assert_true(_neighbours(game, best).size() >= 5, "a region with five neighbours")
	return best


func _neighbours(game: RefCounted, region_id: int) -> Array[int]:
	var found: Array[int] = []
	found.assign(game.region_map.regions[region_id]["neighbors"])
	found.sort()
	return found
