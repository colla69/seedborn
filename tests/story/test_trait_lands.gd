extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const TraitLands := preload("res://src/story/trait_lands.gd")


## Seed 42 starts in the Plains, which are open from the start (issue #413): no trait
## opens them as a new land for the story, even when none of them lives there any more.
func test_the_lands_never_name_the_home_biome() -> void:
	var game := GameState.new_game(42, true)
	var home: String = game.biome_name(game.region_map.regions[game.start_region]["biome"])
	for populations: Dictionary in [game.populations.duplicate(), {}]:
		game.populations = populations
		for entry: Dictionary in game.tree:
			var label := "%s: %s" % [entry["id"], TraitLands.told(game, entry["id"])]
			assert_true(not TraitLands.names(game, entry["id"]).has(home), label)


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
