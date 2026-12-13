## For tests of closed regions. The home biome is open from the start, so such a test needs
## a neighbour of another biome, or a seed whose start region touches only other biomes.
## The seeds are picked from the generated maps, so a change to the map changes the seeds,
## not the tests.
##
##   var neighbor := BoxedIn.foreign_neighbor(game, game.start_region)
##   var game := GameState.new_game(BoxedIn.seeds(1)[0], true)
extends RefCounted

const GameState := preload("res://src/game/game_state.gd")

## Far beyond the seeds needed.
const SEARCH_SEEDS := 500


## The first neighbour of region_id of another biome than the start region's, or
## GameState.NO_REGION.
static func foreign_neighbor(game: RefCounted, region_id: int) -> int:
	for neighbor: int in game.region_map.regions[region_id]["neighbors"]:
		if _is_foreign(game, neighbor):
			return neighbor
	return GameState.NO_REGION


## Kept across tests, since each new game costs time.
static var _found: Array[int] = []
static var _searched := 0


## The first count seeds whose start region has only neighbours of other biomes.
static func seeds(count: int) -> Array[int]:
	while _found.size() < count and _searched < SEARCH_SEEDS:
		var game: RefCounted = GameState.new_game(_searched, true)
		var neighbors: Array = game.region_map.regions[game.start_region]["neighbors"]
		if neighbors.all(func(id: int) -> bool: return _is_foreign(game, id)):
			_found.append(_searched)
		_searched += 1
	assert(_found.size() >= count, "too few seeds start boxed in")
	return _found.slice(0, count)


static func _is_foreign(game: RefCounted, region_id: int) -> bool:
	var home: String = game.region_map.regions[game.start_region]["biome"]
	return game.region_map.regions[region_id]["biome"] != home
