## A game for tests of a spread that settles a patch: full fit in every land, every land
## open, and a target hex with exactly two free neighbours. The source holds 1,200, so a
## spread from it sends 600.
##
##   var game := PatchGame.make()
##   game.spread(PatchGame.source(), PatchGame.target())
extends RefCounted

const GameState := preload("res://src/game/game_state.gd")
const RegionMap := preload("res://src/world/region_map.gd")
const OpenMap := preload("res://tests/game/open_map.gd")
const FitTraits := preload("res://tests/game/fit_traits.gd")

const SOURCE_SIZE := 1200
const HELD_SIZE := 100
const CLOSED_BIOME := "test_closed"


static func make() -> RefCounted:
	# Old tree: goes with its code
	var game := GameState.new_game(3, true, false)
	var entry := FitTraits.full()
	entry["id"] = "trait_0"
	entry["tier"] = 1
	game.tree = [entry]
	game.unlocked = ["trait_0"] as Array[String]
	game.starting_count = 1
	game.records_passed = GameState.SkipEnd.Records.MARKS.size()
	FitTraits.level_lands(OpenMap.all_open(game))
	game.populations = {source(): SOURCE_SIZE}
	for id: int in held():
		game.populations[id] = HELD_SIZE
	for rival: Dictionary in game.rivals:
		for id: int in RegionMap.neighbors_of(target()) + [target()]:
			rival["populations"].erase(id)
	return game


## A hex inside the map, two rows down.
static func target() -> int:
	return 2 * RegionMap.columns + 5


static func source() -> int:
	return RegionMap.neighbors_of(target())[0]


## The two neighbours of target() nobody holds.
static func empty_ones() -> Array[int]:
	return RegionMap.neighbors_of(target()).slice(1, 3)


## The other neighbours of target(), each held by HELD_SIZE of the species.
static func held() -> Array[int]:
	return RegionMap.neighbors_of(target()).slice(3)


## Closes the region: its land becomes one no trait opens.
static func close(game: RefCounted, id: int) -> void:
	game.region_map.regions[id]["biome"] = CLOSED_BIOME
	game.opened_by[CLOSED_BIOME] = []
