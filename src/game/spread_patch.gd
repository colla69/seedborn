## A spread into a free hex settles a small patch: the group shares itself between the hex
## tapped and up to PATCH_EXTRA free open hexes next to it, the best fitting first. On a
## big map, one hex per tap is too much tapping.
##
##   var died := SpreadPatch.settle(game, from_id, to_id, moving)
extends RefCounted

const PopulationScale := preload("res://src/core/population_scale.gd")
const SituationFit := preload("res://src/game/situation_fit.gd")
const StatScore := preload("res://src/game/stat_score.gd")

const PATCH_EXTRA := 2
## No hex of a patch gets fewer than this, so a small group settles only the hex tapped.
const PATCH_MIN_SHARE := 2 * PopulationScale.POPULATION_SCALE


## Sends moving from from_id into the patch of to_id, each hex its share, and writes one
## History line for to_id with the totals. Returns the number who died on the way. No
## hex of blocked joins the patch.
static func settle(
	game: RefCounted, from_id: int, to_id: int, moving: int, blocked: Dictionary = {}
) -> int:
	var died := 0
	var shares := shares_of(game, to_id, moving, blocked)
	for id: int in shares:
		died += SituationFit.travel(game, from_id, id, shares[id], StatScore.SPREAD)
	var region_name: String = game._region_names[to_id]
	var line := SituationFit.told(game, "Spread", region_name, moving, died)
	game._log(game.HISTORY_ACTION, line, to_id)
	return died


## How many of moving arrive over the whole patch of to_id.
static func arriving(game: RefCounted, to_id: int, moving: int) -> int:
	var arrive := 0
	var shares := shares_of(game, to_id, moving)
	for id: int in shares:
		arrive += SituationFit.species_arriving(game, id, shares[id], StatScore.SPREAD)
	return arrive


## " · into N hexes" when the patch of to_id has more than one hex, else "".
static func into_text(game: RefCounted, to_id: int, moving: int) -> String:
	var size := patch(game, to_id, moving).size()
	return " · into %d hexes" % size if size > 1 else ""


## The hexes a spread of moving into to_id settles: to_id first, then the free extras.
static func patch(
	game: RefCounted, to_id: int, moving: int, blocked: Dictionary = {}
) -> Array[int]:
	var extras: Array[int] = []
	for id: int in game.region_map.regions[to_id]["neighbors"]:
		if _is_free(game, id, to_id) and not blocked.has(id):
			extras.append(id)
	var fits := {}
	for id: int in extras:
		fits[id] = game.fit(id)
	extras.sort_custom(
		func(a: int, b: int) -> bool: return fits[a] > fits[b] or (fits[a] == fits[b] and a < b)
	)
	var hexes: Array[int] = [to_id]
	hexes.append_array(extras.slice(0, PATCH_EXTRA))
	while hexes.size() > 1 and _share(moving, hexes.size()) < PATCH_MIN_SHARE:
		hexes.pop_back()
	return hexes


## Each hex of the patch with its share of moving; the remainder goes to to_id.
static func shares_of(
	game: RefCounted, to_id: int, moving: int, blocked: Dictionary = {}
) -> Dictionary:
	var hexes := patch(game, to_id, moving, blocked)
	var share := _share(moving, hexes.size())
	var shares := {}
	for id: int in hexes:
		shares[id] = share
	shares[to_id] += moving - share * hexes.size()
	return shares


static func _share(moving: int, hexes: int) -> int:
	return PopulationScale.round_down(moving / float(hexes))


static func _is_free(game: RefCounted, id: int, to_id: int) -> bool:
	return (
		id != to_id
		and game.may_settle(id)
		and game.rival_at(id) == game.NO_RIVAL
		and not game.populations.has(id)
	)
