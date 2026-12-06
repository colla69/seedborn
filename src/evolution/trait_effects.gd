## The effects of a game's traits that the rules read by trait id. A handwritten trait is
## named in data/biomes.json "opened_by" and data/predators.json "protected_by". A trait
## from trait_generator.gd carries its own "opens", "protects" and "ep" instead.
##
##   TraitEffects.openers(game.tree, game.opened_by, "lava_field")
extends RefCounted


## The ids of the traits that open the biome.
static func openers(tree: Array, opened_by: Dictionary, biome_id: String) -> Array:
	var found: Array = opened_by.get(biome_id, []).duplicate()
	for entry: Dictionary in tree:
		if entry.get("opens", []).has(biome_id):
			found.append(entry["id"])
	return found


## The ids of the traits that protect against the predator kind, an entry of
## data/predators.json.
static func protectors(tree: Array, predator_kind: Dictionary) -> Array:
	var found: Array = predator_kind["protected_by"].duplicate()
	for entry: Dictionary in tree:
		if entry.get("protects", []).has(predator_kind["id"]):
			found.append(entry["id"])
	return found


## The evolution points the traits, tree entries, give each turn. game_state.gd keeps the
## last turn's in last_trait_points.
static func points(traits: Array) -> int:
	var total := 0
	for entry: Dictionary in traits:
		total += int(entry.get("ep", 0))
	return total
