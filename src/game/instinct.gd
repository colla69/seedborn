## The species' instinct: at the end of each skip it claims land and leaves bad land by
## itself, with no tap. Its traits shape how: sense traits reach farther, body traits claim
## more hexes per skip, and metabolism shapes game.fit(), by which it ranks land. The
## player steers it with a mood, EXPAND, SETTLE or HOLD, and a heading, a hex it leans
## toward. See research/concept.md, "Instinct: the species moves by itself". Fully
## determined by the state, so it draws nothing.
##
##   game.set_mood(Instinct.EXPAND)
##   Instinct.act(game)  # in GameState.finish_skip(), before the rivals' osmosis
extends RefCounted

const Osmosis := preload("res://src/game/osmosis.gd")
const MoveRange := preload("res://src/game/move_range.gd")
const Niche := preload("res://src/game/niche.gd")
const SpreadPatch := preload("res://src/game/spread_patch.gd")
const SituationFit := preload("res://src/game/situation_fit.gd")
const StatScore := preload("res://src/game/stat_score.gd")
const PopulationScale := preload("res://src/core/population_scale.gd")

## Claims claims_per_skip() hexes each skip.
const EXPAND := "expand"
## Seeps into one hex every Osmosis.CLAIM_SKIPS skips, as osmosis did before the instinct.
const SETTLE := "settle"
## Claims nothing and stays on bad land.
const HOLD := "hold"
const MOODS: Array[String] = [EXPAND, SETTLE, HOLD]
## First guesses, to tune by play.
const SENSE_REACH_BASE := 2
const SENSE_REACH_MAX := 8
const BODY_TRAITS_PER_CLAIM := 3
## Added to a hex's fit when it lies closer to the heading than the hex the group leaves.
const HEADING_BONUS := 3
const KIND_SENSE := "sense"
const KIND_BODY := "body"
## Set to true on each history entry the instinct wrote: no tap of the player made it, so
## the narration noted no choice for it.
const BY_INSTINCT := "by_instinct"


static func act(game: RefCounted) -> void:
	Osmosis.flow(game)
	if game.mood == HOLD:
		return
	var logged: int = game.history.size()
	_act(game)
	for at: int in range(logged, game.history.size()):
		game.history[at][BY_INSTINCT] = true


static func _act(game: RefCounted) -> void:
	_leave_bad_land(game)
	if game.mood == EXPAND:
		for _claim: int in claims_per_skip(game):
			if not _claim_one(game):
				break
	else:
		Osmosis.claim(game)
	if game.heading != game.NO_REGION and game.populations.has(game.heading):
		game.heading = game.NO_REGION


## How many steps over passable land, from a hex that can send a group, the instinct
## looks for free land.
static func sense_reach(game: RefCounted) -> int:
	return mini(SENSE_REACH_BASE + _count_kind(game, KIND_SENSE), SENSE_REACH_MAX)


## How many hexes the EXPAND mood claims each skip.
static func claims_per_skip(game: RefCounted) -> int:
	return 1 + floori(_count_kind(game, KIND_BODY) / float(BODY_TRAITS_PER_CLAIM))


static func _count_kind(game: RefCounted, kind: String) -> int:
	return game.species_traits().filter(
		func(entry: Dictionary) -> bool: return entry.get("kind", "") == kind
	).size()


## Sends half of the nearest source's population into the best free hex in reach, as a
## spread settles it. Returns false when there is no such hex.
static func _claim_one(game: RefCounted) -> bool:
	var sources: Array[int] = []
	for region_id: int in game.populations:
		if game.populations[region_id] >= game.SPREAD_MIN_POPULATION:
			sources.append(region_id)
	sources.sort()
	var near := _walk(game, sources, sense_reach(game))
	var blocked := Osmosis.event_regions(game)
	var heading_steps := _heading_steps(game)
	var target: int = game.NO_REGION
	var best_score := 0
	var ids: Array = near.keys()
	ids.sort()
	for id: int in ids:
		if not _is_free(game, id, blocked):
			continue
		var score := _score(game, id, near[id].y, heading_steps)
		if target == game.NO_REGION or score > best_score:
			target = id
			best_score = score
	if target == game.NO_REGION:
		return false
	var source: int = near[target].y
	var moving := PopulationScale.round_down(game.populations[source] / 2.0)
	var patch := SpreadPatch.patch(game, target, moving, blocked)
	SpreadPatch.settle(game, source, target, moving, blocked)
	for id: int in patch:
		if game.populations.has(id):
			game.last_instinct_claims.append(id)
	return true


## Moves the whole population of the hex that shrank most over the skip, the lower id on a
## tie, as GameState.move() does, into the best free hex a move reaches, when that hex fits
## better. Only that one hex looks: a look costs a walk of MoveRange.MOVE_STEPS and the fit
## of every hex on it, too much to repeat for every shrinking hex each skip.
static func _leave_bad_land(game: RefCounted) -> void:
	var from_id: int = game.NO_REGION
	var most := 0
	for region_id: int in game.populations:
		var loss := _loss(game, region_id)
		if loss > most or (loss == most and loss > 0 and region_id < from_id):
			from_id = region_id
			most = loss
	if from_id == game.NO_REGION:
		return
	var to_id := _best_move(game, from_id, Osmosis.event_regions(game), _heading_steps(game))
	if to_id != game.NO_REGION:
		_move(game, from_id, to_id)


static func _best_move(
	game: RefCounted, from_id: int, blocked: Dictionary, heading_steps: Dictionary
) -> int:
	var best: int = game.NO_REGION
	var best_score := 0
	var own_fit: int = game.fit(from_id)
	for id: int in MoveRange.reachable(game, from_id):
		if not _is_free(game, id, blocked):
			continue
		var score := _score(game, id, from_id, heading_steps)
		if score - HEADING_BONUS <= own_fit and game.fit(id) <= own_fit:
			continue
		if best == game.NO_REGION or score > best_score:
			best = id
			best_score = score
	return best


## As GameState.move() moves, without the narrator's note: the player chose nothing.
static func _move(game: RefCounted, from_id: int, to_id: int) -> void:
	var moving := mini(game.populations[from_id], game._room_in(to_id))
	var died := SituationFit.travel(game, from_id, to_id, moving, StatScore.MOVE)
	var region_name: String = game._region_names[to_id]
	game._log(
		game.HISTORY_ACTION, SituationFit.told(game, "Moved", region_name, moving, died), to_id
	)


## Deaths minus births over the skip, as ShrinkInfo counts them.
static func _loss(game: RefCounted, region_id: int) -> int:
	var died := 0
	var deaths: Dictionary = game.last_deaths.get(region_id, {})
	for cause: String in deaths:
		died += int(deaths[cause])
	return died - int(game.last_births.get(region_id, 0))


## The hex's fit, plus HEADING_BONUS when it is fewer steps from the heading than from_id.
static func _score(game: RefCounted, id: int, from_id: int, heading_steps: Dictionary) -> int:
	var score: int = game.fit(id)
	if heading_steps.has(id) and heading_steps[id] < heading_steps.get(from_id, 0):
		score += HEADING_BONUS
	return score


## Hex id → hex steps to the heading, over the whole map; empty without a heading.
static func _heading_steps(game: RefCounted) -> Dictionary:
	if game.heading == game.NO_REGION:
		return {}
	var steps := {game.heading: 0}
	var frontier: Array[int] = [game.heading]
	while not frontier.is_empty():
		var next: Array[int] = []
		for id: int in frontier:
			for neighbour: int in game.region_map.regions[id]["neighbors"]:
				if not steps.has(neighbour):
					steps[neighbour] = steps[id] + 1
					next.append(neighbour)
		frontier = next
	return steps


## Hex id → Vector2i(steps, nearest start) for every hex within steps of the starts over
## passable land, as MoveRange walks it. Of starts equally near, the lowest id.
static func _walk(game: RefCounted, starts: Array[int], steps: int) -> Dictionary:
	var found := {}
	for id: int in starts:
		found[id] = Vector2i(0, id)
	var frontier: Array[int] = starts.duplicate()
	for step: int in range(1, steps + 1):
		var next: Array[int] = []
		for id: int in frontier:
			var origin: int = found[id].y
			for neighbour: int in game.region_map.regions[id]["neighbors"]:
				if not found.has(neighbour):
					if _passable(game, neighbour):
						found[neighbour] = Vector2i(step, origin)
						next.append(neighbour)
				elif found[neighbour].x == step and origin < found[neighbour].y:
					found[neighbour] = Vector2i(step, origin)
		frontier = next
	return found


static func _passable(game: RefCounted, region_id: int) -> bool:
	return game.is_open(region_id) and not Niche.competitor_at(game, region_id)


## Open to the species, held by neither it nor any rival, and no event's, as osmosis
## counts free land.
static func _is_free(game: RefCounted, region_id: int, blocked: Dictionary) -> bool:
	return (
		game.is_open(region_id)
		and game.rival_at(region_id) == game.NO_RIVAL
		and not game.populations.has(region_id)
		and not blocked.has(region_id)
	)
