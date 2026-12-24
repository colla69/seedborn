## Traits open the map: only the biome where life began is open until a trait opens more.
extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const RivalTurn := preload("res://src/game/rival_turn.gd")
const TraitEffects := preload("res://src/evolution/trait_effects.gd")

const SEEDS := 200


## One loop over the seeds for three checks, since a new game is the slow part:
## - with only the seed of life every region of the home biome is open and every region of
##   another biome is closed;
## - a tier 1 trait of the tree opens the nearest region of another biome;
## - every biome on the map has a tier 1 opener in the tree.
func test_every_seed_opens_only_the_home_biome_with_tier_one_openers_for_its_map() -> void:
	for seed_value: int in range(1, SEEDS + 1):
		var game := GameState.new_game(seed_value, seed_value % 2 == 0)
		var start: int = game.start_region
		var home: String = game.region_map.regions[start]["biome"]
		# On a small map, a seed can be all one biome: then nothing is closed.
		var foreign := _nearest_foreign(game)
		if foreign >= 0:
			var opener := _tier_one_opener(game, foreign)
			assert_true(
				opener != "", "seed %d: no tier 1 opener of region %d" % [seed_value, foreign]
			)
		var checked := {}
		for region: Dictionary in game.region_map.regions:
			var label := "seed %d, region %d" % [seed_value, region["id"]]
			assert_eq(game.is_open(region["id"]), region["biome"] == home, label)
			if checked.has(region["biome"]):
				continue
			checked[region["biome"]] = true
			assert_true(_tier_one_opener(game, region["id"]) != "", label)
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


func test_after_unlocking_an_opener_the_species_can_spread_into_that_biome() -> void:
	# Old tree: goes with its code
	var game := GameState.new_game(42, true, false)
	game.pending_choice = GameState.NO_CHOICE
	var start: int = game.start_region
	var neighbor := _foreign_neighbor(game)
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
	# Old tree: goes with its code
	var game := GameState.new_game(42, true, false)
	game.pending_choice = GameState.NO_CHOICE
	var neighbor := _foreign_neighbor(game)
	var opener := _tier_one_opener(game, neighbor)
	var biome_name: String = game.biome_name(game.region_map.regions[neighbor]["biome"])
	assert_true(game.opens_ground(opener).has(biome_name), str(game.opens_ground(opener)))
	assert_eq(game.opens_ground("seed_of_life"), [] as Array[String])
	game.evolution_points = 100
	assert_true(game.unlock(opener), opener)
	assert_true(not game.opens_ground(opener).has(biome_name), "already open")


func test_opens_ground_never_names_the_home_biome() -> void:
	var game := GameState.new_game(42, true)
	var home: String = game.region_map.regions[game.start_region]["biome"]
	var opener := _tier_one_opener(game, game.start_region)
	assert_true(
		not game.opens_ground(opener).has(game.biome_name(home)), str(game.opens_ground(opener))
	)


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


## The id of a tier 1 trait of the game's tree that opens the region, or "".
static func _tier_one_opener(game: RefCounted, region_id: int) -> String:
	var biome: String = game.region_map.regions[region_id]["biome"]
	var openers := TraitEffects.openers(game.tree, game.opened_by, biome)
	for entry: Dictionary in game.tree:
		if entry["tier"] == 1 and openers.has(entry["id"]):
			return entry["id"]
	return ""


## A neighbour of the start region of another biome than the home biome; the test fails
## when there is none.
func _foreign_neighbor(game: RefCounted) -> int:
	var home: String = game.region_map.regions[game.start_region]["biome"]
	var found := _neighbor_where(game, game.start_region, func(b: String) -> bool: return b != home)
	assert_true(found >= 0, "seed 42 has a neighbour of another biome")
	return found


static func _neighbor_where(game: RefCounted, region_id: int, wanted: Callable) -> int:
	for neighbor: int in game.region_map.regions[region_id]["neighbors"]:
		if wanted.call(game.region_map.regions[neighbor]["biome"]):
			return neighbor
	return -1


## The region of another biome than the home biome nearest to the start region, by steps
## over neighbours, or -1.
static func _nearest_foreign(game: RefCounted) -> int:
	var home: String = game.region_map.regions[game.start_region]["biome"]
	var seen := {game.start_region: true}
	var queue: Array[int] = [game.start_region]
	while not queue.is_empty():
		var current: int = queue.pop_front()
		if game.region_map.regions[current]["biome"] != home:
			return current
		for neighbor: int in game.region_map.regions[current]["neighbors"]:
			if not seen.has(neighbor):
				seen[neighbor] = true
				queue.append(neighbor)
	return -1
