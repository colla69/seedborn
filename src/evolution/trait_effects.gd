## The effects of a game's traits that the rules read from their entries.
##
##   TraitEffects.points(game.species_traits())
extends RefCounted


## The evolution points the traits, entries of game.trait_entries, give each turn.
## game_state.gd keeps the last turn's in last_trait_points.
static func points(traits: Array) -> int:
	var total := 0
	for entry: Dictionary in traits:
		total += int(entry.get("ep", 0))
	return total
