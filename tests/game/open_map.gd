## For tests of spreading, moving and fleeing that are not about closed regions. No held
## trait opens ground any more, so every region is open already and all_open() only
## returns the game.
##
##   var game := OpenMap.all_open(GameState.new_game(42, true))
extends RefCounted


static func all_open(game: RefCounted) -> RefCounted:
	return game


## Opens every region on the three trees: each takes the biome of the species' home,
## where the species reaches and lives without a step of a tree. Clears what the trees
## worked out for the old map.
static func home_everywhere(game: RefCounted) -> RefCounted:
	var home: String = game.region_map.regions[game.start_region]["biome"]
	for region: Dictionary in game.region_map.regions:
		region["biome"] = home
	game.three._changed()
	return game
