## What a GameState puts on the map board as marks: the regions no trait opens yet, and
## those a coming event warns. It lives beside the map screen and not in it, since the map
## screen is at its limit of lines.
##
##   board.show_closed(BoardMarks.closed_regions(game))
extends RefCounted

const EventCatalog := preload("res://src/world/event_catalog.gd")


## The regions no unlocked trait opens yet.
static func closed_regions(game: RefCounted) -> Array[int]:
	var closed: Array[int] = []
	for region: Dictionary in game.region_map.regions:
		if not game.is_open(region["id"]):
			closed.append(region["id"])
	return closed


## The regions the coming event warns with a line around them. A global event warns none: a
## line around the whole planet tells nothing, and its banner says it.
static func warned_regions(game: RefCounted, event: Dictionary) -> Array[int]:
	var warned: Array[int] = []
	if game.event_types[event["event_id"]]["scope"] != EventCatalog.GLOBAL:
		warned.assign(event["regions"])
	return warned
