## The species spreads a little by itself at the end of each skip, with no tap and no cost:
## population flows from fuller held regions into emptier held neighbours, and every
## CLAIM_SKIPS skips a full region at the edge seeps a small group into its best-fitting
## free neighbour. See research/concept.md, "Osmosis: the species spreads a little by
## itself". Fully determined by the state, so it draws nothing.
##
##   Osmosis.flow(game)  # in GameState.finish_skip(), before turn goes up
extends RefCounted

const PopulationScale := preload("res://src/core/population_scale.gd")
## The share of a source's population that flows per 100 points of fullness it has over
## its neighbour, in percent.
const FLOW_PERCENT := 10
## A held region at least this full, in percent of its cap, may seep into free land.
const FULL_PERCENT := 90
## The share of the source's population that seeps into the claimed region, in percent.
const SEEP_PERCENT := 5
## Free land is claimed only on a skip whose turn is a multiple of this.
const CLAIM_SKIPS := 3
## The history text of a claim, with the region's name. Not a choice of the player.
const SEEPED := "Seeped into %s"


static func flow(game: RefCounted) -> void:
	_even_out(game)
	if game.turn % CLAIM_SKIPS == 0:
		_claim(game)


## A held region's population in percent of its cap.
static func fullness(game: RefCounted, sizes: Dictionary, region_id: int) -> int:
	return sizes[region_id] * 100 / game.cap(region_id)


static func _even_out(game: RefCounted) -> void:
	var snapshot: Dictionary = game.populations.duplicate()
	var held: Array = snapshot.keys()
	held.sort()
	for from_id: int in held:
		for to_id: int in _held_neighbours(game, snapshot, from_id):
			var over := fullness(game, snapshot, from_id) - fullness(game, snapshot, to_id)
			if over <= 0:
				continue
			var wanted := PopulationScale.round_down(
				snapshot[from_id] * FLOW_PERCENT / 100.0 * over / 100.0
			)
			var room: int = game.cap(to_id) - game.populations[to_id]
			var spare: int = game.populations[from_id] - PopulationScale.POPULATION_SCALE
			var moving := mini(wanted, mini(room, spare))
			if moving <= 0:
				continue
			game.populations[from_id] -= moving
			game.populations[to_id] += moving


## The held neighbours of the region, lowest id first.
static func _held_neighbours(game: RefCounted, held: Dictionary, region_id: int) -> Array[int]:
	var found: Array[int] = []
	for neighbour: int in game.region_map.regions[region_id]["neighbors"]:
		if held.has(neighbour):
			found.append(neighbour)
	found.sort()
	return found


## Moves SEEP_PERCENT of the fullest-by-size full edge region into its best free neighbour.
static func _claim(game: RefCounted) -> void:
	var blocked := _event_regions(game)
	var source: int = game.NO_REGION
	for region_id: int in game.populations:
		if fullness(game, game.populations, region_id) < FULL_PERCENT:
			continue
		if _best_free(game, region_id, blocked) == game.NO_REGION:
			continue
		if source == game.NO_REGION or _larger(game, region_id, source):
			source = region_id
	if source == game.NO_REGION:
		return
	var target := _best_free(game, source, blocked)
	var moving := maxi(
		PopulationScale.round_down(game.populations[source] * SEEP_PERCENT / 100.0),
		PopulationScale.POPULATION_SCALE
	)
	game._log(game.HISTORY_ACTION, SEEPED % game.biome_name(_biome(game, target)), target)
	game.populations[source] -= moving
	game.populations[target] = moving
	game.last_osmosis_claim = target


## The larger population wins, the lower id on a tie.
static func _larger(game: RefCounted, region_id: int, than_id: int) -> bool:
	var size: int = game.populations[region_id]
	var other: int = game.populations[than_id]
	return size > other or (size == other and region_id < than_id)


## The free neighbour with the highest fit, the lowest id on a tie, or NO_REGION.
static func _best_free(game: RefCounted, region_id: int, blocked: Dictionary) -> int:
	var best: int = game.NO_REGION
	var best_fit := -1
	for neighbour: int in _sorted_neighbours(game, region_id):
		if not _is_free(game, neighbour, blocked):
			continue
		var neighbour_fit: int = game.fit(neighbour)
		if neighbour_fit > best_fit:
			best = neighbour
			best_fit = neighbour_fit
	return best


static func _sorted_neighbours(game: RefCounted, region_id: int) -> Array[int]:
	var found: Array[int] = []
	found.assign(game.region_map.regions[region_id]["neighbors"])
	found.sort()
	return found


static func _is_free(game: RefCounted, region_id: int, blocked: Dictionary) -> bool:
	return (
		game.is_open(region_id)
		and game.rival_at(region_id) == game.NO_RIVAL
		and not game.populations.has(region_id)
		and not blocked.has(region_id)
	)


## The regions of every active and announced event, as the map marks them.
static func _event_regions(game: RefCounted) -> Dictionary:
	var regions := {}
	var events: Array = game.active_at(game.turn) + game.upcoming(game.ANNOUNCE_TURNS)
	for event: Dictionary in events:
		for region_id: int in event["regions"]:
			regions[region_id] = true
	return regions


static func _biome(game: RefCounted, region_id: int) -> String:
	return game.region_map.regions[region_id]["biome"]
