## For tests of spreading, moving and fleeing that are not about closed regions: opens
## every region of a game without giving the species a trait, so its fit stays the same.
##
##   var game := OpenMap.all_open(GameState.new_game(42, true))
extends RefCounted


static func all_open(game: RefCounted) -> RefCounted:
	for biome_id: String in game.opened_by:
		game.opened_by[biome_id] = game.unlocked.duplicate()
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
