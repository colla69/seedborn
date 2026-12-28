## A game on the three trees, every land its home, whose home is not the Plains and whose
## species cannot walk yet, with one neighbour of the start made Plains, with its name.
## A first step that walks is open, and points are plenty, so the step opens the Plains.
##
##   var game := PlainsGame.make()
##   game.unlock(PlainsGame.walk(game))  # its "why" names PlainsGame.plains(game)
extends RefCounted

const GameState := preload("res://src/game/game_state.gd")
const OpenMap := preload("res://tests/game/open_map.gd")
const ThreeTrees := preload("res://src/evolution/three_trees.gd")

const PLAINS := "plains"
const RICH := 1000
const SEEDS := 50


## The first such game of seeds below SEEDS, its event answered by staying; null if none.
static func make() -> RefCounted:
	for seed_value: int in SEEDS:
		var game := OpenMap.home_everywhere(
			GameState.new_game_on_paths(seed_value, seed_value % 2 == 0)
		)
		if game.pending_choice != GameState.NO_CHOICE:
			game.stay()
		var home: Dictionary = game.region_map.regions[game.start_region]
		if home["biome"] == PLAINS or game.three.reaches(game, PLAINS):
			continue
		for open: Dictionary in game.three.open_now(game):
			if not ThreeTrees.trait_by_id(open["id"])["abilities"].has("walk"):
				continue
			var region: int = home["neighbors"][0]
			game.region_map.regions[region]["biome"] = PLAINS
			game._region_names[region] = game.biome_name(PLAINS)
			game.narration._region_names[region] = game.biome_name(PLAINS)
			game.three._changed()
			game.evolution_points = RICH
			game.set_meta("plains", region)
			game.set_meta("walk", open["id"])
			return game
	return null


## The region made Plains.
static func plains(game: RefCounted) -> int:
	return game.get_meta("plains")


## The open first step that walks.
static func walk(game: RefCounted) -> String:
	return game.get_meta("walk")
