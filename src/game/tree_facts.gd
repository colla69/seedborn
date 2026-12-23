## Everything in the game that the cards of the skill tree show, as one value: while it
## equals the last one, no card can have changed, and the tree screen leaves them alone.
## A card that comes to show something new needs its fact here.
##
##   if TreeFacts.of(game) == _facts_shown: return
extends RefCounted

const GameState := preload("res://src/game/game_state.gd")


static func of(game: RefCounted) -> Dictionary:
	var affordable: Array[int] = []
	for tier: int in GameState.TIER_COSTS:
		if game.evolution_points >= game.tier_cost(tier):
			affordable.append(tier)
	var lived_in := {}
	for region_id: int in game.populations:
		lived_in[game.region_map.regions[region_id]["biome"]] = true
	return {
		"held": game.unlocked.duplicate(),
		"affordable": affordable,
		"lived_in": lived_in,
		"drifting": game.drift.trait_id if game.drift.warned(game.drift.trait_id) else "",
		"split_waits": game.split.waits(),
	}
