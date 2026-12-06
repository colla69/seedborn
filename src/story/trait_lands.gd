## The lands a trait opens, as the story tells them: the biomes of game.opens_ground()
## that the species lives in nowhere yet. The start region's biome is open without a
## trait, so a trait that opens the rest of it opens no new land to tell. Call it before
## the trait is the species', since opens_ground() leaves out the biomes already open.
##
##   var lands := TraitLands.told(game, "burrow_claws")  # "the Deep Caves", or ""
extends RefCounted


## The new lands as one phrase, such as "the Deep Caves and the Open Sea", or "" for none.
static func told(game: RefCounted, trait_id: String) -> String:
	return phrase(names(game, trait_id))


## Biome names as one phrase: "the Plains, the Highlands and the Dust Desert".
static func phrase(biome_names: Array[String]) -> String:
	var lands: Array[String] = []
	for biome_name: String in biome_names:
		lands.append("the %s" % biome_name)
	if lands.size() < 2:
		return "".join(lands)
	return "%s and %s" % [", ".join(lands.slice(0, -1)), lands[-1]]


## The names of the new lands' biomes, in catalog order.
static func names(game: RefCounted, trait_id: String) -> Array[String]:
	var held := {}
	for region_id: int in game.populations:
		held[game.biome_name(game.region_map.regions[region_id]["biome"])] = true
	var found: Array[String] = []
	for biome_name: String in game.opens_ground(trait_id):
		if not held.has(biome_name):
			found.append(biome_name)
	return found
