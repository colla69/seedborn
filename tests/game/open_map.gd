## For tests of spreading, moving and fleeing that are not about closed regions: opens
## every region of a game without giving the species a trait, so its fit stays the same.
##
##   var game := OpenMap.all_open(GameState.new_game(42, true))
extends RefCounted


static func all_open(game: RefCounted) -> RefCounted:
	for biome_id: String in game.opened_by:
		game.opened_by[biome_id] = game.unlocked.duplicate()
	return game
