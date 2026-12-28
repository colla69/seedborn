## A game on the three trees whose stats the test sets, for tests that need a step with
## chosen stats. Every land weighs each stat 1, and the species and its one rival fit
## every land POOR_FIT, reach every land and live in it. The rival holds no land, and
## there are no events, predators or choices, so each test sets only what it looks at.
## make_rich() gives a hex a land that fits better, close() a land that neither side may
## enter, and with_stats() the species stats of its own.
##
##   var game := SetTreesGame.make()
##   SetTreesGame.make_rich(game, id)
##   Instinct.act(game)
extends RefCounted

const GameState := preload("res://src/game/game_state.gd")
const Niche := preload("res://src/game/niche.gd")
const TraitStats := preload("res://src/evolution/trait_stats.gd")
const FitTraits := preload("res://tests/game/fit_traits.gd")

const POOR_FIT := 20
const RICH := "test_rich"
## The weight of FitTraits.CARRIER in RICH: there the fit is three times POOR_FIT.
const RICH_WEIGHT := 3


## Trees whose stats, for the species and every group, are set by the test, and which
## reach and live in every land but those in closed.
class SetTrees:
	extends "res://src/game/three_tree_game.gd"
	var stats: Dictionary = {}
	## Biome → true for each land these trees neither reach nor live in.
	var closed: Dictionary = {}

	func reaches(_game: RefCounted, biome: String) -> bool:
		return not closed.has(biome)

	func lives_in(_game: RefCounted, biome: String) -> bool:
		return not closed.has(biome)

	func species_stats(_game: RefCounted) -> Dictionary:
		return stats

	func group_stats(_game: RefCounted, _biome: String) -> Dictionary:
		return stats


static func make() -> RefCounted:
	var game := FitTraits.level_lands(GameState.new_game_on_paths(3, true))
	game.rivals = game.rivals.slice(0, 1)
	game.rivals[0]["populations"] = {}
	var stats := TraitStats.of([FitTraits.at(POOR_FIT)])
	game.three = set_trees(game.three, stats)
	game.rivals[0][Niche.RIVAL_TREES] = set_trees(game.rivals[0][Niche.RIVAL_TREES], stats)
	game.events = []
	game.predators = {}
	game.pending_choice = GameState.NO_CHOICE
	return game


## Gives the species the base stats with changes added, as one step of a tree would.
static func with_stats(game: RefCounted, changes: Dictionary) -> RefCounted:
	game.three.stats = TraitStats.of([{TraitStats.FIELD: changes}])
	game.three._changed()
	return game


## Puts the hex in a land of its own where both sides fit RICH_WEIGHT times as well.
static func make_rich(game: RefCounted, region_id: int) -> void:
	game.region_map.regions[region_id]["biome"] = RICH
	game.land_weights[RICH] = {FitTraits.CARRIER: RICH_WEIGHT}
	changed(game)


## Gives the hex a land that neither the species nor the rival may enter.
static func close(game: RefCounted, region_id: int, biome: String) -> void:
	game.region_map.regions[region_id]["biome"] = biome
	game.three.closed[biome] = true
	game.rivals[0][Niche.RIVAL_TREES].closed[biome] = true
	changed(game)


## Clears what both trees worked out, after a test changed the map by hand.
static func changed(game: RefCounted) -> void:
	game.three._changed()
	game.rivals[0][Niche.RIVAL_TREES]._changed()


## SetTrees with the steps, groups and owner of trees, and these stats.
static func set_trees(trees: RefCounted, stats: Dictionary) -> RefCounted:
	var copy := SetTrees.new()
	copy.growth = trees.growth
	copy.groups = trees.groups
	copy.owner = trees.owner
	copy.stats = stats
	return copy
