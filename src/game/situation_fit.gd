## How well a species' stats meet a situation in a region, from 0 to FIT_MAX, and what that
## fit does to predators, planet events and travel. It lives beside GameState and not in
## it, since GameState is at its limit of lines. Stats include the bonus of bonds
## (Bond.species_stats, Bond.rival_stats), so a bond helps in every situation.
##
##   var stats := Bond.species_stats(game)
##   var hide := SituationFit.of(game, game.species_traits(), stats, StatScore.PREDATOR, id)
##   SituationFit.softened(9, hide)  # 9 at fit 0, 4.5 at fit 100
extends RefCounted

const Bond := preload("res://src/game/bond.gd")
const StatScore := preload("res://src/game/stat_score.gd")
const PopulationScale := preload("res://src/core/population_scale.gd")
const SeedRng := preload("res://src/core/seed_rng.gd")
const ThreeTrees := preload("res://src/evolution/three_trees.gd")
const HUNTERS := "hunters"


## The score of stats for the situation in the region's land, by StatScore, scaled by
## FIT_REFERENCE. Traits are the tree entries the stats were summed from; with none, the
## fit is 0.
static func of(
	game: RefCounted, traits: Array, stats: Dictionary, situation: String, region_id: int
) -> int:
	if traits.is_empty():
		return 0
	var score := StatScore.score(stats, situation, game.weights_of(region_id))
	return clampi(floori(score * game.FIT_MAX / float(game.FIT_REFERENCE)), 0, game.FIT_MAX)


## The growth fit, of() for StatScore.GROWTH. Events do not change it.
static func growth(game: RefCounted, traits: Array, stats: Dictionary, region_id: int) -> int:
	return of(game, traits, stats, StatScore.GROWTH, region_id)


## The percent of a region's population that one planet event kills: EVENT_DEATH_PERCENT,
## softened by the event fit of the trait ids, whose stats with bonds are stats.
static func event_percent(game: RefCounted, ids: Array, stats: Dictionary, region_id: int) -> float:
	var fit := of(game, _entries(game, ids), stats, StatScore.EVENT, region_id)
	return softened(game.EVENT_DEATH_PERCENT, fit)


## How many planet events hit the region this turn.
static func events_hitting(game: RefCounted, region_id: int) -> int:
	return (
		game
		. active_at(game.turn)
		. filter(func(event: Dictionary) -> bool: return event["regions"].has(region_id))
		. size()
	)


## The percent the events that hit the region take off each generation's growth:
## EVENT_BIRTH_CUT_PERCENT each, added, at most 100. group is Bond.group_stats() of the
## group there: the answers of the group scale each event's cut by its harm. trees is the
## ThreeTreeGame the group belongs to, the species' when it is null.
static func birth_cut(
	game: RefCounted, region_id: int, group := {}, trees: RefCounted = null
) -> int:
	if group.is_empty():
		return mini(events_hitting(game, region_id) * game.EVENT_BIRTH_CUT_PERCENT, 100)
	var weight := events_weight(game, region_id, group, trees)
	return mini(floori(weight * game.EVENT_BIRTH_CUT_PERCENT), 100)


## events_hitting(), each event counted by the share of its harm that reaches the group
## in the region, from 0 to 1. Without a group, each counts whole.
static func events_weight(
	game: RefCounted, region_id: int, group: Dictionary, trees: RefCounted = null
) -> float:
	if group.is_empty():
		return events_hitting(game, region_id)
	var weight := 0.0
	for event: Dictionary in game.active_at(game.turn):
		if event["regions"].has(region_id):
			var danger: String = ThreeTrees.danger_of_event(event["event_id"])
			weight += _trees_of(game, trees).harm(game, region_id, danger) / 100.0
	return weight


## The percent of a population with the trait ids, whose stats with bonds are stats, that
## the region's predators eat a turn: count × PREDATOR_EAT_PERCENT, less PROTECTION_PERCENT
## a protector, ≤ PREDATOR_MAX_SHARE, softened by the predator fit. With a group, as in
## birth_cut(), its answers to Hunters scale it by their harm.
static func eaten(
	game: RefCounted,
	region_id: int,
	ids: Array,
	stats: Dictionary,
	group := {},
	trees: RefCounted = null
) -> int:
	if not game.predators.has(region_id):
		return 0
	var share: int = game.predators[region_id]["count"] * game.PREDATOR_EAT_PERCENT
	for _guard: int in game.tree_index.protections(ids, game._predator_kind(region_id), game.tree):
		share = floori(share * (100 - game.PROTECTION_PERCENT) / 100.0)
	var fit := of(game, _entries(game, ids), stats, StatScore.PREDATOR, region_id)
	var eats := softened(mini(share, game.PREDATOR_MAX_SHARE), fit)
	if not group.is_empty():
		eats *= _trees_of(game, trees).harm(game, region_id, HUNTERS) / 100.0
	return floori(eats)


## The ThreeTreeGame whose group answers the dangers: trees, or the species' when null.
static func _trees_of(game: RefCounted, trees: RefCounted) -> RefCounted:
	return game.three if trees == null else trees


## The tree entries of trait ids, leaving out those reshaped away or not in this game's
## tree.
static func _entries(game: RefCounted, ids: Array) -> Array:
	return game.sheets.of(game, ids).known


## A loss, such as a percent eaten or killed, made smaller by the fit: whole at fit 0,
## half at fit 100.
static func softened(loss: float, situation_fit: int) -> float:
	return loss * (100 - situation_fit / 2.0) / 100.0


## Of those who leave on a spread or a move, the number who arrive: half at travel fit 0,
## all at fit 100.
static func arriving(leaving: int, travel_fit: int) -> int:
	return PopulationScale.round_down(leaving * (50 + travel_fit / 2.0) / 100.0)


## arriving() for the species going into to_id, by the travel situation, StatScore.SPREAD
## or StatScore.MOVE.
static func species_arriving(game: RefCounted, to_id: int, leaving: int, situation: String) -> int:
	var stats := Bond.region_stats(game, to_id)
	return arriving(leaving, of(game, game.species_traits(), stats, situation, to_id))


## Sends leaving of the species from from_id toward to_id, whose land weighs the travel by
## situation, StatScore.SPREAD or StatScore.MOVE. Those who arrive join to_id, up to
## game.cap(to_id); the rest die on the way and wait in game.travel_deaths for the next
## skip's count. Returns the number who died.
static func travel(
	game: RefCounted, from_id: int, to_id: int, leaving: int, situation: String
) -> int:
	var arrived := species_arriving(game, to_id, leaving, situation)
	var died := leaving - arrived
	if arrived > 0:
		game._log_arrival(to_id)
		var there: int = game.populations.get(to_id, 0) + arrived
		game.populations[to_id] = mini(there, game.cap(to_id))
	game.populations[from_id] -= leaving
	if game.populations[from_id] <= 0:
		game.populations.erase(from_id)
		game._log(game.HISTORY_REGION, "Left %s" % game._region_names[from_id], from_id)
	if died > 0:
		game.travel_deaths[to_id] = game.travel_deaths.get(to_id, 0) + died
		game.story.count_deaths(to_id, game.DEATH_TRAVEL, died)
	return died


## The History line of a spread or move, such as "Spread to Plains: 1,000 went, 300 died
## on the way".
static func told(
	game: RefCounted, action: String, region_name: String, went: int, died: int
) -> String:
	var text := "%s to %s: %s went" % [action, region_name, game.grouped(went)]
	if died > 0:
		text += ", %s died on the way" % game.grouped(died)
	return text


## Puts the travel deaths since the last skip into game.last_deaths, so every region there
## has a travel count, also one only travel touched. Call after the fight deaths are in.
static func count_travel_deaths(game: RefCounted) -> void:
	for region_id: int in game.travel_deaths:
		if not game.last_deaths.has(region_id):
			game.last_deaths[region_id] = {
				game.DEATH_AGE: 0,
				game.DEATH_HUNGER: 0,
				game.DEATH_EVENTS: 0,
				game.DEATH_PREDATORS: 0,
				game.DEATH_RIVALS: 0,
			}
	for region_id: int in game.last_deaths:
		game.last_deaths[region_id][game.DEATH_TRAVEL] = game.travel_deaths.get(region_id, 0)
	game.travel_deaths = {}


## The season's swing of births in the region on this inner step of the turn, in percent.
## Seeded per region, turn and step, so it does not depend on which regions the species
## holds.
static func season_percent(game: RefCounted, region_id: int, step: int) -> int:
	var seasons_seed := SeedRng.derive(game.world_seed, "seasons")
	var key := "%d:%d:%d" % [region_id, game.turn, step]
	var rng := SeedRng.new(SeedRng.derive(seasons_seed, key))
	return rng.next_range(game.SEASON_MIN_PERCENT, game.SEASON_MAX_PERCENT)
