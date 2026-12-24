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
const InstinctMemory := preload("res://src/game/instinct_memory.gd")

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
## A hex shrinks only when its loss over the skip is above this share of its population,
## so a full hex that dips a little over a season stays (the owner's call, 14 Dec 2026).
const SHRINK_SHARE := 0.1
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
	# None of what these read changes during the act, so each is worked out once.
	var fits := {}
	var kept_away := InstinctMemory.kept_away(game)
	var heading_steps := _heading_steps(game)
	_leave_bad_land(game, fits, kept_away, heading_steps)
	if game.mood == EXPAND:
		for _claim: int in claims_per_skip(game):
			if not _claim_one(game, fits, kept_away, heading_steps):
				break
	else:
		Osmosis.claim(game, kept_away, heading_steps)
	if game.heading != game.NO_REGION and game.populations.has(game.heading):
		game.heading = game.NO_REGION


## How many steps over passable land, from any held hex, the instinct
## looks for free land.
static func sense_reach(game: RefCounted) -> int:
	return reach_of(game.species_traits())


## How many hexes the EXPAND mood claims each skip.
static func claims_per_skip(game: RefCounted) -> int:
	return claims_of(game.species_traits())


## sense_reach() of any owner with these traits, as tree entries, such as a rival.
static func reach_of(entries: Array) -> int:
	return mini(SENSE_REACH_BASE + _count_kind(entries, KIND_SENSE), SENSE_REACH_MAX)


## claims_per_skip() of any owner with these traits, as tree entries, such as a rival.
static func claims_of(entries: Array) -> int:
	return 1 + floori(_count_kind(entries, KIND_BODY) / float(BODY_TRAITS_PER_CLAIM))


static func _count_kind(entries: Array, kind: String) -> int:
	return (
		entries.filter(func(entry: Dictionary) -> bool: return entry.get("kind", "") == kind).size()
	)


## Sends half of the nearest source's population into the best free hex in reach, as a
## spread settles it. Returns false when there is no such hex.
static func _claim_one(
	game: RefCounted, fits: Dictionary, kept_away: Dictionary, heading_steps: Dictionary
) -> bool:
	var held: Array[int] = []
	var sources: Array[int] = []
	for region_id: int in game.populations:
		held.append(region_id)
		if game.populations[region_id] >= game.SPREAD_MIN_POPULATION:
			sources.append(region_id)
	held.sort()
	sources.sort()
	var blocked := _blocked(game, kept_away)
	var passable := remembered(func(id: int) -> bool: return _passable(game, id))
	# Reach counts from all held land; the group leaves from the nearest hex that can send one.
	var free := {}
	for id: int in walk(game, held, sense_reach(game), passable):
		if _is_free(game, id, blocked):
			free[id] = true
	var near := walk_to(game, sources, free, passable)
	var target: int = game.NO_REGION
	var best_score := 0
	var ids: Array = free.keys()
	ids.sort()
	for id: int in ids:
		if not near.has(id):
			continue
		var score := _score(game, fits, id, near[id].y, heading_steps)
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
## better. A hex shrinks when its loss is above SHRINK_SHARE of its population; a hex at
## its cap never moves out. The next shrinking hex tries when that one has nowhere better
## to go. At most one move.
static func _leave_bad_land(
	game: RefCounted, fits: Dictionary, kept_away: Dictionary, heading_steps: Dictionary
) -> void:
	var losses := {}
	for region_id: int in game.populations:
		var population: int = game.populations[region_id]
		var loss := _loss(game, region_id)
		if population < game.cap(region_id) and loss > population * SHRINK_SHARE:
			losses[region_id] = loss
	if losses.is_empty():
		return
	var shrinking: Array = losses.keys()
	shrinking.sort_custom(
		func(a: int, b: int) -> bool:
			return losses[a] > losses[b] or (losses[a] == losses[b] and a < b)
	)
	var blocked := _blocked(game, kept_away)
	for from_id: int in shrinking:
		var to_id := _best_move(game, fits, from_id, blocked, heading_steps)
		if to_id != game.NO_REGION:
			_move(game, from_id, to_id)
			return


static func _best_move(
	game: RefCounted, fits: Dictionary, from_id: int, blocked: Dictionary, heading_steps: Dictionary
) -> int:
	var best: int = game.NO_REGION
	var best_score := 0
	var own_fit := _fit(game, fits, from_id)
	for id: int in MoveRange.reachable(game, from_id):
		if not _is_free(game, id, blocked) or _fit(game, fits, id) <= own_fit:
			continue
		var score := _score(game, fits, id, from_id, heading_steps)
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


## The hex's fit, plus Osmosis.HEADING_BONUS when it is fewer steps from the heading than
## from_id, so the heading comes before fit.
static func _score(
	game: RefCounted, fits: Dictionary, id: int, from_id: int, heading_steps: Dictionary
) -> int:
	var score := _fit(game, fits, id)
	if Osmosis.nearer_heading(heading_steps, id, from_id):
		score += Osmosis.HEADING_BONUS
	return score


## game.fit(id), worked out once per act into fits.
static func _fit(game: RefCounted, fits: Dictionary, id: int) -> int:
	if not fits.has(id):
		fits[id] = game.fit(id)
	return fits[id]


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
## the land that passable, called with a hex id, lets through. Of starts equally near,
## the lowest id.
static func walk(
	game: RefCounted, starts: Array[int], steps: int, passable: Callable
) -> Dictionary:
	var found := _starts(starts)
	var frontier: Array[int] = starts
	for step: int in range(1, steps + 1):
		frontier = _walk_step(game, found, frontier, step, passable)
	return found


## As walk() with no limit on the steps, but it stops once it has found every hex of
## wanted, a dictionary by hex id, so it does not cross the whole planet for a hex nearby.
static func walk_to(
	game: RefCounted, starts: Array[int], wanted: Dictionary, passable: Callable
) -> Dictionary:
	var found := _starts(starts)
	var frontier: Array[int] = starts
	var missing := wanted.size() - _count_in(starts, wanted)
	var step := 0
	while missing > 0 and not frontier.is_empty():
		step += 1
		frontier = _walk_step(game, found, frontier, step, passable)
		missing -= _count_in(frontier, wanted)
	return found


## The rule passable, called with a hex id, asked once per hex however often a walk
## meets the hex.
static func remembered(passable: Callable) -> Callable:
	var known := {}
	return func(id: int) -> bool:
		if not known.has(id):
			known[id] = passable.call(id)
		return known[id]


static func _starts(starts: Array[int]) -> Dictionary:
	var found := {}
	for id: int in starts:
		found[id] = Vector2i(0, id)
	return found


## Adds the hexes one step past the frontier to found and returns them.
static func _walk_step(
	game: RefCounted, found: Dictionary, frontier: Array[int], step: int, passable: Callable
) -> Array[int]:
	var next: Array[int] = []
	for id: int in frontier:
		var origin: int = found[id].y
		for neighbour: int in game.region_map.regions[id]["neighbors"]:
			if not found.has(neighbour):
				if passable.call(neighbour):
					found[neighbour] = Vector2i(step, origin)
					next.append(neighbour)
			elif found[neighbour].x == step and origin < found[neighbour].y:
				found[neighbour] = Vector2i(step, origin)
	return next


static func _count_in(ids: Array[int], wanted: Dictionary) -> int:
	var count := 0
	for id: int in ids:
		if wanted.has(id):
			count += 1
	return count


static func _passable(game: RefCounted, region_id: int) -> bool:
	return game.is_open(region_id) and not Niche.competitor_at(game, region_id)


## The hexes of every active and announced event, as Osmosis.event_regions() has them, and
## the hexes InstinctMemory keeps the species away from. A heading does not open them.
static func _blocked(game: RefCounted, kept_away: Dictionary) -> Dictionary:
	var blocked := Osmosis.event_regions(game)
	blocked.merge(kept_away)
	return blocked


## Land the species may settle on its own, held by neither it nor any rival, and not
## blocked.
static func _is_free(game: RefCounted, region_id: int, blocked: Dictionary) -> bool:
	return (
		game.may_settle(region_id)
		and game.rival_at(region_id) == game.NO_RIVAL
		and not game.populations.has(region_id)
		and not blocked.has(region_id)
	)
