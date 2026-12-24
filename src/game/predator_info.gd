## The predator line of a region's info box: what hunts there, how much of the species
## it eats, and what protects against it.
extends RefCounted

const GameState := preload("res://src/game/game_state.gd")
const StatScore := preload("res://src/game/stat_score.gd")
const Bond := preload("res://src/game/bond.gd")


## Empty in a region without predators.
static func text(game: GameState, region_id: int) -> String:
	if not game.predators.has(region_id):
		return ""
	var count: int = game.predators[region_id]["count"]
	var kind: Dictionary = game.predator_kinds[game.predators[region_id]["kind"]]
	var line := (
		"%d %s: eat %d%% of your life here every %s years"
		% [
			count,
			kind["name"],
			game.predator_share(region_id),
			GameState.grouped(GameState.SKIP_YEARS),
		]
	)
	var stats := Bond.species_stats(game)
	var escape := StatScore.heaviest_text(stats, StatScore.PREDATOR, game.weights_of(region_id))
	line += ". Escape by: %s" % escape
	# The protectors are traits of the old tree, which the three trees do not grow.
	if game.three != null:
		return line
	var protections: Array[String] = game.protections_against(region_id)
	if protections.is_empty():
		return line + ". Nothing this world grows protects against them."
	return line + ". Protects: %s" % ", ".join(protections)
