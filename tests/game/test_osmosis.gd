## Osmosis: at the end of each skip the species' population flows from fuller held regions
## into emptier held neighbours, and every few skips a full edge region seeps into free land.
extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const Osmosis := preload("res://src/game/osmosis.gd")
const RivalTurn := preload("res://src/game/rival_turn.gd")
const FitTraits := preload("res://tests/game/fit_traits.gd")
const BoxedIn := preload("res://tests/game/boxed_in.gd")
const PopulationScale := preload("res://src/core/population_scale.gd")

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


func test_a_full_edge_region_claims_its_best_fitting_free_neighbour() -> void:
	var game := _game()
	var middle := _busy_region(game)
	game.populations = {middle: FULL}
	var expected := _best_fitting(game, _neighbours(game, middle))
	Osmosis.flow(game)
	assert_eq(game.last_osmosis_claim, expected)
	assert_eq(game.populations.size(), 2, str(game.populations))
	assert_eq(
		game.populations[expected], PopulationScale.round_down(FULL * Osmosis.SEEP_PERCENT / 100.0)
	)
	assert_eq(game.populations[middle] + game.populations[expected], FULL)
	var last: Dictionary = game.history.back()
	assert_eq(last["kind"], GameState.HISTORY_ACTION)
	assert_eq(last["region"], expected)
	assert_true(last["text"].begins_with("Seeped into "), last["text"])


func test_only_the_largest_full_edge_region_claims_one_region() -> void:
	var game := _game()
	var first := _busy_region(game)
	var second := _apart_from(game, first)
	game.populations = {first: FULL - 500, second: FULL}
	Osmosis.flow(game)
	assert_eq(game.populations.size(), 3, str(game.populations))
	assert_true(_neighbours(game, second).has(game.last_osmosis_claim), "the larger one seeps")


func test_no_claim_into_closed_rival_or_event_regions() -> void:
	var game := _game()
	var middle := _busy_region(game)
	# The start region is always open, so it cannot stand for a closed one.
	var neighbours := _neighbours(game, middle)
	neighbours.erase(game.start_region)
	game.populations = {middle: FULL}
	# The home biome is always open, so the closed one is of another biome.
	var closed := BoxedIn.foreign_neighbor(game, middle)
	neighbours.erase(closed)
	var biome: String = game.region_map.regions[closed]["biome"]
	game.opened_by[biome] = []
	var rival := neighbours[0]
	game.rivals[0]["populations"] = {rival: 1000}
	var event_id: String = game.event_types.keys()[0]
	var announced := neighbours[1]
	var striking := neighbours[2]
	game.events = [
		_event(event_id, game.turn + 1, announced),
		_event(event_id, game.turn, striking),
	]
	var free := _neighbours(game, middle).filter(
		func(id: int) -> bool:
			return not [closed, rival, announced, striking].has(id) and game.is_open(id)
	)
	# Held, so not free, and below FULL_PERCENT after the flow, so they claim nothing.
	for id: int in free:
		game.populations[id] = PopulationScale.round_down(FULL * 0.85)
	Osmosis.flow(game)
	assert_eq(game.last_osmosis_claim, GameState.NO_REGION, str(game.populations))
	for id: int in [closed, rival, announced, striking]:
		assert_true(not game.populations.has(id), "no seep into %d" % id)


func test_no_claim_on_a_turn_that_is_not_a_claim_turn() -> void:
	var game := _game()
	var middle := _busy_region(game)
	game.populations = {middle: FULL}
	game.turn = NO_CLAIM_TURN
	Osmosis.flow(game)
	assert_eq(game.populations, {middle: FULL})
	assert_eq(game.last_osmosis_claim, GameState.NO_REGION)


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


func test_a_skip_runs_osmosis_and_a_later_skip_clears_the_claim() -> void:
	var game := _game()
	var middle := _busy_region(game)
	# Without the inner steps, which keep a region near food() and below FULL_PERCENT.
	game.start_skip()
	game.populations = {middle: FULL}
	game.finish_skip()
	assert_true(game.last_osmosis_claim != GameState.NO_REGION, str(game.populations))
	assert_true(game.populations.has(game.last_osmosis_claim))
	assert_eq(game.turn, CLAIM_TURN + 1)
	game.start_skip()
	assert_eq(game.last_osmosis_claim, GameState.NO_REGION, "a new skip clears the claim")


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
	game.opened_by[game.region_map.regions[closed]["biome"]] = []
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
	assert_eq(game.last_osmosis_claim, GameState.NO_REGION)


## A game on a claim turn with one fitting trait, every biome open, no rivals, events or
## predators, so each test sets only what it looks at.
func _game() -> RefCounted:
	var game := GameState.new_game(3, true)
	game.tree = [FitTraits.full().merged({"id": "trait_0", "tier": 1})]
	game.unlocked = ["trait_0"] as Array[String]
	game.starting_count = 1
	for biome_id: String in game.opened_by:
		game.opened_by[biome_id] = ["trait_0"]
	game.rivals = game.rivals.slice(0, 1)
	game.rivals[0]["populations"] = {}
	game.rivals[0]["traits"] = ["trait_0"] as Array[String]
	game.events = []
	game.predators = {}
	game.pending_choice = GameState.NO_CHOICE
	game.turn = CLAIM_TURN
	return FitTraits.without_drift(game)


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


## A region that neither is nor touches region_id, nor shares a neighbour with it.
func _apart_from(game: RefCounted, region_id: int) -> int:
	var near := {region_id: true}
	for neighbour: int in _neighbours(game, region_id):
		near[neighbour] = true
		for next: int in _neighbours(game, neighbour):
			near[next] = true
	for region: Dictionary in game.region_map.regions:
		var id: int = region["id"]
		if not near.has(id) and id != game.start_region and region["neighbors"].size() >= 2:
			return id
	return GameState.NO_REGION


func _best_fitting(game: RefCounted, ids: Array[int]) -> int:
	var best: int = ids[0]
	for id: int in ids:
		if game.fit(id) > game.fit(best):
			best = id
	return best


func _event(event_id: String, start_turn: int, region_id: int) -> Dictionary:
	return {
		"event_id": event_id,
		"start_turn": start_turn,
		"end_turn": start_turn,
		"regions": [region_id]
	}
