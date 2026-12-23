## What a GameState puts on the map board as marks: the regions no trait opens yet. It
## lives beside the map screen and not in it, since the map screen is at its limit of lines.
##
##   board.show_closed(BoardMarks.closed_regions(game))
extends RefCounted


## The regions no unlocked trait opens yet.
static func closed_regions(game: RefCounted) -> Array[int]:
	var closed: Array[int] = []
	for region: Dictionary in game.region_map.regions:
		if not game.is_open(region["id"]):
			closed.append(region["id"])
	return closed
