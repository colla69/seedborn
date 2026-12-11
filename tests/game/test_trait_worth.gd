## What a trait would do for the species on this map, from trait_worth.gd.
extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const TraitWorth := preload("res://src/game/trait_worth.gd")
const Conditions := preload("res://src/evolution/conditions.gd")
const FitTraits := preload("res://tests/game/fit_traits.gd")

const SEEDS := 20
const COLD := 0
const WARM := 1


func test_fit_with_trait_gives_what_fit_gives_after_the_unlock_for_20_seeds() -> void:
	for seed_value: int in SEEDS:
		var game := GameState.new_game(seed_value, seed_value % 2 == 0)
		game.evolution_points = 1000
		game.populations = {}
		for region: Dictionary in game.region_map.regions:
			game.populations[region["id"]] = 10
		var checked := 0
		for entry: Dictionary in game.tree:
			var id: String = entry["id"]
			if game.can_unlock(id) != "":
				continue
			var expected := {}
			for region_id: int in game.populations:
				expected[region_id] = TraitWorth.fit_with_trait(game, region_id, id)
			game.unlock(id)
			checked += 1
			for region_id: int in game.populations:
				var label := "seed %d, %s, region %d" % [seed_value, id, region_id]
				assert_eq(game.fit(region_id), expected[region_id], label)
		assert_true(checked > 0, "seed %d unlocks a trait" % seed_value)


func test_fits_count_matches_conditions_meets_over_the_map_for_20_seeds() -> void:
	for seed_value: int in SEEDS:
		var game := GameState.new_game(seed_value, seed_value % 2 == 0)
		for entry: Dictionary in game.tree:
			var count := 0
			for region: Dictionary in game.region_map.regions:
				var dials: Dictionary = game.dials(region["id"])
				dials[Conditions.CHEMISTRY_DIAL] = game.chemistry["id"]
				if Conditions.meets(dials, entry["requires"]):
					count += 1
			var label := "seed %d, %s" % [seed_value, entry["id"]]
			assert_eq(TraitWorth.regions_fitting(game, entry["id"]).size(), count, label)


func test_is_near_counts_held_regions_and_their_neighbors() -> void:
	var game := GameState.new_game(42, true)
	game.populations = {0: 10}
	assert_true(TraitWorth.is_near(game, 0), "held")
	for neighbor: int in game.region_map.regions[0]["neighbors"]:
		assert_true(TraitWorth.is_near(game, neighbor), "neighbor %d" % neighbor)
	for region: Dictionary in game.region_map.regions:
		var id: int = region["id"]
		if id != 0 and not region["neighbors"].has(0):
			assert_true(not TraitWorth.is_near(game, id), "far %d" % id)


func test_fit_changes_list_the_held_regions_that_change_the_biggest_first() -> void:
	var game := _handmade_game()
	game.populations = {COLD: 10, WARM: 10}
	# Before: root gives 50% everywhere. Cold Lover trades Cunning for Toughness, which
	# the cold land weighs double.
	var changes: Array[Dictionary] = TraitWorth.fit_changes(game, "cold_lover")
	assert_eq(
		changes,
		(
			[
				{"region_id": COLD, "now": 50, "with": 62},
				{"region_id": WARM, "now": 50, "with": 43},
			]
			as Array[Dictionary]
		)
	)
	game.populations = {COLD: 10}
	game.unlocked.append("anywhere")
	assert_eq(TraitWorth.fit_changes(game, "anywhere"), [] as Array[Dictionary], "already unlocked")
	assert_eq(TraitWorth.fit_with_trait(game, COLD, "anywhere"), game.fit(COLD), "already unlocked")


func test_opens_and_closes_name_the_right_traits_on_a_handmade_tree() -> void:
	var game := _handmade_game()
	var from_root: Array[String] = ["Cold Lover", "Anywhere", "Rival A", "Rival B"]
	assert_eq(TraitWorth.opens(game, "root"), from_root)
	assert_eq(TraitWorth.opens(game, "rival_a"), ["Leaf"] as Array[String])
	assert_eq(TraitWorth.opens(game, "leaf"), [] as Array[String])
	assert_eq(game.closes("rival_a"), ["Rival B"] as Array[String])
	assert_eq(game.closes("leaf"), [] as Array[String])


## Starts with never (no stats) and root (fit 50 on a level land). Region COLD is a cold
## land that weighs Toughness double and region WARM a warm, level land, with no events.
func _handmade_game() -> RefCounted:
	var game := FitTraits.level_lands(GameState.new_game(3, true))
	game.events = []
	game.region_map.regions[COLD]["dials"]["temperature"] = 1
	game.region_map.regions[WARM]["dials"]["temperature"] = 4
	game.region_map.regions[COLD]["biome"] = "cold_test_land"
	game.region_map.regions[WARM]["biome"] = "warm_test_land"
	game.land_weights["cold_test_land"] = {"toughness": 2}
	game.land_weights["warm_test_land"] = {}
	game.tree = [
		{"id": "never", "name": "Never", "tier": 1, "requires": {"light": {"min": 9}}},
		FitTraits.at(50).merged({"id": "root", "name": "Root", "tier": 1}),
		{
			"id": "cold_lover",
			"name": "Cold Lover",
			"tier": 2,
			"after": ["root"],
			"requires": {"temperature": {"max": 2}},
			"stats": {FitTraits.CARRIER: -40, "toughness": 30},
		},
		{"id": "anywhere", "name": "Anywhere", "tier": 2, "after": ["root"], "requires": {}},
		{
			"id": "rival_a",
			"name": "Rival A",
			"tier": 2,
			"after": ["root"],
			"excludes": ["rival_b"],
			"requires": {},
		},
		{
			"id": "rival_b",
			"name": "Rival B",
			"tier": 2,
			"after": ["root"],
			"excludes": ["rival_a"],
			"requires": {},
		},
		{"id": "leaf", "name": "Leaf", "tier": 3, "after": ["rival_a"], "requires": {}},
	]
	game.unlocked = ["never", "root"] as Array[String]
	game.starting_count = 2
	return game
