## A rival's instinct, by the species' rules in instinct.gd, shaped by the rival's own
## trees and memory: its Senses steps reach farther, its Body steps claim more hexes per
## skip, and it ranks land by game.rival_fit(). A rival has no player, so its mood is always
## EXPAND and it has no heading. It keeps away from the owners it lost a fight to, and it
## flees an announced event of a kind it lived through. See research/concept.md, "Instinct:
## the species moves by itself". Fully determined by the state, so it draws nothing.
##
##   RivalInstinct.play(game, 0)  # in GameState.start_skip(): rival 0 lives, then claims
##   RivalInstinct.note_skip_end(game)  # beside game.memory.note_skip_end()
##   RivalInstinct.flee(game, announced)  # once the turn's events are announced
extends RefCounted

const Instinct := preload("res://src/game/instinct.gd")
const RivalTurn := preload("res://src/game/rival_turn.gd")
const Niche := preload("res://src/game/niche.gd")
const Osmosis := preload("res://src/game/osmosis.gd")
const PopulationScale := preload("res://src/core/population_scale.gd")
const RivalTrees := preload("res://src/game/rival_trees.gd")
const TreeGrowth := preload("res://src/evolution/tree_growth.gd")


## One rival's turn: notes the events that start with it in their path, lives by
## RivalTurn.play(), then claims land.
static func play(game: RefCounted, index: int) -> void:
	RivalTurn.memory_of(game, index).note_skip_start(game)
	RivalTurn.play(game, index)
	act(game, index)


## Claims Instinct.claims_of() its Body tree hexes, one at a time, while it finds one.
static func act(game: RefCounted, index: int) -> void:
	var trees := RivalTrees.of(game, index)
	var reach := Instinct.reach_of(_height(trees, TreeGrowth.SENSES))
	# game.rival_fit() works out the rival's stats on each call, and they do not change here.
	var fits := {}
	for _claim: int in Instinct.claims_of(_height(trees, TreeGrowth.BODY)):
		if not _claim_one(game, index, reach, fits):
			break


## The height of the rival's tree, 0 for a rival with no trees, which has no steps.
static func _height(trees: RefCounted, tree_id: String) -> int:
	return 0 if trees == null else trees.growth.height(tree_id)


## Remembers, for each rival, the kinds of the events that end on this skip.
static func note_skip_end(game: RefCounted) -> void:
	for index: int in game.rivals.size():
		RivalTurn.memory_of(game, index).note_skip_end(game)


## Moves each rival's populations out of the path of each announced event of a kind it
## lived through, each into its free neighbour with the best fit that no event hits, if
## there is one. A rival has no choice to open.
static func flee(game: RefCounted, announced: Array) -> void:
	for index: int in game.rivals.size():
		var memory: RefCounted = RivalTurn.memory_of(game, index)
		for event: Dictionary in announced:
			if memory.events.has(event["event_id"]):
				_flee(game, index, event, _blocked(game, memory))


static func _flee(game: RefCounted, index: int, event: Dictionary, blocked: Dictionary) -> void:
	var held: Dictionary = game.rivals[index]["populations"]
	var fits := {}
	for region_id: int in event["regions"]:
		if not held.has(region_id):
			continue
		var free: Array[int] = []
		for neighbour: int in game.region_map.regions[region_id]["neighbors"]:
			if _is_free(game, index, neighbour, blocked):
				free.append(neighbour)
		var refuge := _best(game, index, fits, free)
		if refuge != game.NO_REGION:
			held[refuge] = held[region_id]
			held.erase(region_id)


## Sends half of the nearest source's population into the best free hex in reach or, when
## there is none, into the best hex of the species next to a source, where a competitor
## fights and a neighbour, see niche.gd, settles beside the species. Returns false when
## there is no such hex.
static func _claim_one(game: RefCounted, index: int, reach: int, fits: Dictionary) -> bool:
	var held: Dictionary = game.rivals[index]["populations"]
	var starts: Array[int] = []
	var sources: Array[int] = []
	for region_id: int in held:
		starts.append(region_id)
		if held[region_id] >= game.SPREAD_MIN_POPULATION:
			sources.append(region_id)
	starts.sort()
	sources.sort()
	var passable := Instinct.remembered(func(id: int) -> bool: return _passable(game, index, id))
	var blocked := _blocked(game, RivalTurn.memory_of(game, index))
	var free := {}
	for id: int in Instinct.walk(game, starts, reach, passable):
		if _is_free(game, index, id, blocked):
			free[id] = true
	var near := Instinct.walk_to(game, sources, free, passable)
	# Hex id → the source a group leaves from to reach it.
	var targets := {}
	for id: int in free:
		if near.has(id):
			targets[id] = near[id].y
	# As the species' instinct, it takes free land; it meets the species only when boxed in.
	if targets.is_empty():
		for source: int in sources:
			for neighbour: int in _sorted_neighbours(game, source):
				if _meets_species(game, index, neighbour, blocked) and not targets.has(neighbour):
					targets[neighbour] = source
	var ids: Array[int] = []
	ids.assign(targets.keys())
	var target := _best(game, index, fits, ids)
	if target == game.NO_REGION:
		return false
	_settle(game, index, targets[target], target)
	return true


## As the old spread settled: half the source goes, and a hex of the species means a fight
## for a competitor and a shared hex for a neighbour.
static func _settle(game: RefCounted, index: int, source: int, target: int) -> void:
	var held: Dictionary = game.rivals[index]["populations"]
	var moving := PopulationScale.round_down(held[source] / 2.0)
	held[source] -= moving
	if not game.populations.has(target) or Niche.is_neighbour(game, index):
		held[target] = moving
		return
	RivalTurn.fight(game, index, target, moving)


## The hexes of every active and announced event, and those the rival's memory keeps it
## away from.
static func _blocked(game: RefCounted, memory: RefCounted) -> Dictionary:
	var blocked := Osmosis.event_regions(game)
	blocked.merge(memory.avoided(game))
	return blocked


## Land the rival walks over to reach free land: open to it, and held by nobody else.
static func _passable(game: RefCounted, index: int, region_id: int) -> bool:
	var holder: int = game.rival_at(region_id)
	return (
		RivalTurn.is_open(game, index, region_id)
		and (holder == game.NO_RIVAL or holder == index)
		and not game.populations.has(region_id)
	)


## Open to the rival, held by neither it, the species nor any other rival, and not blocked.
static func _is_free(game: RefCounted, index: int, region_id: int, blocked: Dictionary) -> bool:
	return (
		RivalTurn.is_open(game, index, region_id)
		and game.rival_at(region_id) == game.NO_RIVAL
		and not game.populations.has(region_id)
		and not blocked.has(region_id)
	)


## A hex of the species, held by no rival, open to the rival and not blocked.
static func _meets_species(
	game: RefCounted, index: int, region_id: int, blocked: Dictionary
) -> bool:
	return (
		game.populations.has(region_id)
		and game.rival_at(region_id) == game.NO_RIVAL
		and RivalTurn.is_open(game, index, region_id)
		and not blocked.has(region_id)
	)


## The hex of ids with the highest fit for the rival, the lowest id on a tie, or NO_REGION.
static func _best(game: RefCounted, index: int, fits: Dictionary, ids: Array[int]) -> int:
	ids.sort()
	var best: int = game.NO_REGION
	var best_fit := 0
	for id: int in ids:
		var fit := _fit(game, index, fits, id)
		if best == game.NO_REGION or fit > best_fit:
			best = id
			best_fit = fit
	return best


## game.rival_fit(index, id), worked out once per call into fits.
static func _fit(game: RefCounted, index: int, fits: Dictionary, id: int) -> int:
	if not fits.has(id):
		fits[id] = game.rival_fit(index, id)
	return fits[id]


static func _sorted_neighbours(game: RefCounted, region_id: int) -> Array[int]:
	var found: Array[int] = []
	found.assign(game.region_map.regions[region_id]["neighbors"])
	found.sort()
	return found
