## The species and the rivals spread a little by themselves at the end of each skip, with
## no tap and no cost: population flows from fuller held regions into emptier held
## neighbours, and every CLAIM_SKIPS skips a full region at the edge seeps a small group
## into its best-fitting free neighbour. For the species, that seep is the SETTLE mood of
## its instinct, see instinct.gd. See research/concept.md, "Osmosis: the species spreads a
## little by itself" and "The rules on the big map". Fully determined by the state, so it
## draws nothing.
##
##   Osmosis.flow(game)  # in Instinct.act(), before the instinct claims
##   Osmosis.claim(game, kept_away, heading_steps)  # the species' seep, in the SETTLE mood
##   Osmosis.flow_rivals(game)  # after the instinct, one rival at a time in index order
extends RefCounted

const PopulationScale := preload("res://src/core/population_scale.gd")
const RivalTurn := preload("res://src/game/rival_turn.gd")
## The share of a source's population that flows per 100 points of fullness it has over
## its neighbour, in percent.
const FLOW_PERCENT := 10
## A held region at least this full, in percent of its cap, may seep into free land.
const FULL_PERCENT := 90
## FULL_PERCENT for the species alone. In played games a hex of the species levels off
## near half its cap, so at FULL_PERCENT the SETTLE mood never claimed (22 Dec 2026).
const SPECIES_FULL_PERCENT := 40
## Added to a free hex's fit when it lies fewer steps from the heading than the hex the
## group leaves. One more than GameState.FIT_MAX, so a hex nearer the heading always wins
## and fit decides among the nearer ones. The instinct uses it too.
const HEADING_BONUS := 101
## The share of the source's population that seeps into the claimed region, in percent.
const SEEP_PERCENT := 5
## Free land is claimed only on a skip whose turn is a multiple of this.
const CLAIM_SKIPS := 3
## The history text of a claim, with the region's name. Not a choice of the player.
const SEEPED := "Seeped into %s"


## The species' even flow between the hexes it holds. It claims no land: its instinct does.
static func flow(game: RefCounted) -> void:
	_even_out(game, _species(game))


## The species' seep, on a skip whose turn is a multiple of CLAIM_SKIPS, never into a hex
## of kept_away, hex id → true. It leans toward the heading by heading_steps, hex id →
## steps to the heading, empty without one. Its claim goes into the history and into
## last_instinct_claims.
static func claim(game: RefCounted, kept_away: Dictionary, heading_steps: Dictionary) -> void:
	if game.turn % CLAIM_SKIPS == 0:
		var owner := _species(game)
		owner.kept_away = kept_away
		owner.heading_steps = heading_steps
		owner.full_percent = SPECIES_FULL_PERCENT
		_claim(game, owner)


## Each rival's osmosis, in index order. A rival's claims are not in the player's history.
static func flow_rivals(game: RefCounted) -> void:
	for index: int in game.rivals.size():
		var owner := Owner.new()
		owner.populations = game.rivals[index]["populations"]
		owner.is_open = func(region_id: int) -> bool:
			return RivalTurn.is_open(game, index, region_id)
		owner.cap = func(region_id: int) -> int: return _rival_cap(game, region_id)
		owner.fit = func(region_id: int) -> int: return game.rival_fit(index, region_id)
		_flow(game, owner)


## A held region's population in percent of the owner's cap there.
static func fullness(owner: Owner, sizes: Dictionary, region_id: int) -> int:
	return sizes[region_id] * 100 / owner.cap.call(region_id)


## One owner of populations and its rules: the regions open to it, its cap and fit per
## region, and what happens when it claims a region.
class Owner:
	extends RefCounted
	## Region id → population, changed in place.
	var populations: Dictionary
	var is_open: Callable
	var cap: Callable
	var fit: Callable
	## Called with the claimed region before the population moves; an empty Callable for
	## an owner whose claims are not noted.
	var claimed: Callable
	## Hex id → true for each hex the owner never claims, besides the events' hexes.
	var kept_away: Dictionary = {}
	## A held region at least this full, in percent of its cap, may seep into free land.
	var full_percent := FULL_PERCENT
	## Hex id → steps to the owner's heading; empty for an owner with no heading.
	var heading_steps: Dictionary = {}


## The regions of every active and announced event, as the map marks them.
static func event_regions(game: RefCounted) -> Dictionary:
	var regions := {}
	var events: Array = game.active_at(game.turn) + game.upcoming(game.ANNOUNCE_TURNS)
	for event: Dictionary in events:
		for region_id: int in event["regions"]:
			regions[region_id] = true
	return regions


static func _species(game: RefCounted) -> Owner:
	var owner := Owner.new()
	owner.populations = game.populations
	owner.is_open = func(region_id: int) -> bool: return game.may_settle(region_id)
	owner.cap = func(region_id: int) -> int: return game.cap(region_id)
	owner.fit = func(region_id: int) -> int: return game.fit(region_id)
	owner.claimed = func(region_id: int) -> void: _note_claim(game, region_id)
	return owner


static func _flow(game: RefCounted, owner: Owner) -> void:
	_even_out(game, owner)
	if game.turn % CLAIM_SKIPS == 0:
		_claim(game, owner)


## As RivalTurn.play() caps a rival: less room beside the species.
static func _rival_cap(game: RefCounted, region_id: int) -> int:
	if game.populations.has(region_id):
		return game.SHARED_MAX_POPULATION
	return game.MAX_POPULATION


static func _note_claim(game: RefCounted, region_id: int) -> void:
	game._log(game.HISTORY_ACTION, SEEPED % game.biome_name(_biome(game, region_id)), region_id)
	game.last_instinct_claims.append(region_id)


static func _even_out(game: RefCounted, owner: Owner) -> void:
	var sizes := owner.populations
	var snapshot: Dictionary = sizes.duplicate()
	var held: Array = snapshot.keys()
	held.sort()
	for from_id: int in held:
		for to_id: int in _held_neighbours(game, snapshot, from_id):
			var over := fullness(owner, snapshot, from_id) - fullness(owner, snapshot, to_id)
			if over <= 0:
				continue
			var wanted := PopulationScale.round_down(
				snapshot[from_id] * FLOW_PERCENT / 100.0 * over / 100.0
			)
			var room: int = owner.cap.call(to_id) - sizes[to_id]
			var spare: int = sizes[from_id] - PopulationScale.POPULATION_SCALE
			var moving := mini(wanted, mini(room, spare))
			if moving <= 0:
				continue
			sizes[from_id] -= moving
			sizes[to_id] += moving


## The held neighbours of the region, lowest id first.
static func _held_neighbours(game: RefCounted, held: Dictionary, region_id: int) -> Array[int]:
	var found: Array[int] = []
	for neighbour: int in game.region_map.regions[region_id]["neighbors"]:
		if held.has(neighbour):
			found.append(neighbour)
	found.sort()
	return found


## Moves SEEP_PERCENT of a full edge region into its best free neighbour. The source is
## the one whose best target lies fewest steps from the heading, then the largest.
static func _claim(game: RefCounted, owner: Owner) -> void:
	var sizes := owner.populations
	var blocked := event_regions(game)
	blocked.merge(owner.kept_away)
	var source: int = game.NO_REGION
	var target: int = game.NO_REGION
	for region_id: int in sizes:
		if fullness(owner, sizes, region_id) < owner.full_percent:
			continue
		var best := _best_free(game, owner, region_id, blocked)
		if best == game.NO_REGION:
			continue
		if source == game.NO_REGION or _better_source(owner, region_id, best, source, target):
			source = region_id
			target = best
	if source == game.NO_REGION:
		return
	var moving := maxi(
		PopulationScale.round_down(sizes[source] * SEEP_PERCENT / 100.0),
		PopulationScale.POPULATION_SCALE
	)
	if owner.claimed.is_valid():
		owner.claimed.call(target)
	sizes[source] -= moving
	sizes[target] = moving


## With a heading, the target fewer steps from it wins; then the larger population.
static func _better_source(
	owner: Owner, region_id: int, target: int, than_id: int, than_target: int
) -> bool:
	if not owner.heading_steps.is_empty():
		var steps: int = owner.heading_steps.get(target, 0)
		var other: int = owner.heading_steps.get(than_target, 0)
		if steps != other:
			return steps < other
	return _larger(owner.populations, region_id, than_id)


## The larger population wins, the lower id on a tie.
static func _larger(sizes: Dictionary, region_id: int, than_id: int) -> bool:
	var size: int = sizes[region_id]
	var other: int = sizes[than_id]
	return size > other or (size == other and region_id < than_id)


## The free neighbour with the highest fit for the owner, plus HEADING_BONUS when it lies
## fewer steps from the heading than region_id, the lowest id on a tie, or NO_REGION.
static func _best_free(game: RefCounted, owner: Owner, region_id: int, blocked: Dictionary) -> int:
	var best: int = game.NO_REGION
	var best_fit := -1
	for neighbour: int in _sorted_neighbours(game, region_id):
		if not _is_free(game, owner, neighbour, blocked):
			continue
		var neighbour_fit: int = owner.fit.call(neighbour)
		if nearer_heading(owner.heading_steps, neighbour, region_id):
			neighbour_fit += HEADING_BONUS
		if neighbour_fit > best_fit:
			best = neighbour
			best_fit = neighbour_fit
	return best


## True when the hex lies fewer steps from the heading than from_id, by heading_steps,
## hex id → steps; false without a heading.
static func nearer_heading(heading_steps: Dictionary, id: int, from_id: int) -> bool:
	return heading_steps.has(id) and heading_steps[id] < heading_steps.get(from_id, 0)


static func _sorted_neighbours(game: RefCounted, region_id: int) -> Array[int]:
	var found: Array[int] = []
	found.assign(game.region_map.regions[region_id]["neighbors"])
	found.sort()
	return found


## Open to the owner, held by neither the species nor any rival, and no event's.
static func _is_free(game: RefCounted, owner: Owner, region_id: int, blocked: Dictionary) -> bool:
	return (
		owner.is_open.call(region_id)
		and game.rival_at(region_id) == game.NO_RIVAL
		and not game.populations.has(region_id)
		and not blocked.has(region_id)
	)


static func _biome(game: RefCounted, region_id: int) -> String:
	return game.region_map.regions[region_id]["biome"]
