## How far a Move reaches, "The rules on the big map" in research/concept.md: the whole
## population of a hex can move up to MOVE_STEPS hexes over open land no competitor holds,
## so it can still leave an event that covers hundreds of hexes. Plain data, no nodes.
##
##   MoveRange.reachable(game, 12)  # [3, 4, 11, 13, 20]: the hexes a move from 12 can end on
extends RefCounted

const Niche := preload("res://src/game/niche.gd")

const MOVE_STEPS := 8


## The hexes a move from from_id can end on, in ascending id order. The way goes through
## open hexes no competitor holds, the species' own included; the move ends only where
## there is room. from_id itself is never in the list.
static func reachable(game: RefCounted, from_id: int) -> Array[int]:
	var seen: Dictionary = {from_id: true}
	var frontier: Array[int] = [from_id]
	var ends: Array[int] = []
	for _step: int in MOVE_STEPS:
		var next: Array[int] = []
		for id: int in frontier:
			for neighbor: int in game.region_map.regions[id]["neighbors"]:
				if seen.has(neighbor) or not _passable(game, neighbor):
					continue
				seen[neighbor] = true
				next.append(neighbor)
				if game.cap(neighbor) - game.populations.get(neighbor, 0) > 0:
					ends.append(neighbor)
		frontier = next
	ends.sort()
	return ends


## The hexes the map lights for from_id: every hex a move reaches and every neighbour a
## spread reaches, each once.
static func lit(game: RefCounted, from_id: int) -> Array[int]:
	var hexes := reachable(game, from_id)
	for neighbor: int in game.region_map.regions[from_id]["neighbors"]:
		if game.can_spread(from_id, neighbor) and not hexes.has(neighbor):
			hexes.append(neighbor)
	return hexes


static func _passable(game: RefCounted, region_id: int) -> bool:
	return game.is_open(region_id) and not Niche.competitor_at(game, region_id)
