extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const TraitLands := preload("res://src/story/trait_lands.gd")


## Seed 42 starts in the Plains: a trait that opens the other Plains regions opens no
## new land for the story, which would tell them the land they already live in.
func test_the_lands_leave_out_the_biomes_the_species_lives_in() -> void:
	var game := GameState.new_game(42, true)
	var home: String = game.biome_name(game.region_map.regions[game.start_region]["biome"])
	var opener := ""
	for entry: Dictionary in game.tree:
		if opener.is_empty() and game.opens_ground(entry["id"]).has(home):
			opener = entry["id"]
	assert_true(not opener.is_empty(), "a trait opens the rest of the home biome")
	assert_true(not TraitLands.names(game, opener).has(home), str(TraitLands.names(game, opener)))
	assert_true(not TraitLands.told(game, opener).contains(home), TraitLands.told(game, opener))
	game.populations = {}
	assert_true(TraitLands.names(game, opener).has(home), "nobody lives there any more")
	assert_true(TraitLands.told(game, opener).contains("the %s" % home))


## Stubby Legs opens three lands: "and" goes only before the last one.
func test_three_lands_are_joined_with_commas_and_one_and() -> void:
	var three: Array[String] = ["Plains", "Highlands", "Dust Desert"]
	assert_eq(TraitLands.phrase(three), "the Plains, the Highlands and the Dust Desert")
	assert_eq(
		TraitLands.phrase(["Deep Caves", "Open Sea"] as Array[String]),
		"the Deep Caves and the Open Sea"
	)
	assert_eq(TraitLands.phrase(["Deep Caves"] as Array[String]), "the Deep Caves")
	assert_eq(TraitLands.phrase([] as Array[String]), "")
