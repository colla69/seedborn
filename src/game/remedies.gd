## The traits that keep the most alive in a region that is about to lose much of its life,
## such as under a planet event: how many live there after the next skip with each trait
## and without it, by the species' own rules of birth and death. Plain data, so it is
## tested headless; the hints, the answer page and the region info only show it. It does
## not change the game and draws no random number.
##
##   var found := Remedies.for_species(game)  # {} while no region is in trouble
##   found["remedies"][0]  # {"entry": {...}, "left": 2600, "without": 1100, "short": 0}
extends RefCounted

const GameState := preload("res://src/game/game_state.gd")
const Bond := preload("res://src/game/bond.gd")
const ThreeTreeGame := preload("res://src/game/three_tree_game.gd")
const ThreeTrees := preload("res://src/evolution/three_trees.gd")

## A region is in trouble when fewer than this percent of its life would be left after the
## next skip.
const CRISIS_PERCENT := 80
## A trait helps when it leaves at least this percent more alive than without it.
const HELP_PERCENT := 10
const MAX_REMEDIES := 2

## The state for_region() last worked from, and its results by region id. One refresh of
## the map asks from the hint dot, the hints page, the answer page and the region info,
## and each answer plays a skip for every trait: it is worked out once.
static var _state_key := 0
static var _by_region: Dictionary = {}


## The held region with the most life, the lowest id of equals, with its for_region(), as
## {"region_id", "remedies"}; {} when that region is not in trouble or nothing helps.
static func for_species(game: RefCounted) -> Dictionary:
	var biggest := -1
	for region_id: int in game.populations:
		var size: int = game.populations[region_id]
		var most: int = game.populations.get(biggest, -1)
		if size > most or (size == most and region_id < biggest):
			biggest = region_id
	if biggest < 0:
		return {}
	var remedies := for_region(game, biggest)
	return {} if remedies.is_empty() else {"region_id": biggest, "remedies": remedies}


## The traits that help in the region while it is in trouble, as {"entry", "left",
## "without", "short"}: "left" alive after the next skip with the trait, "without" alive
## with none, "short" the EP still missing. At most MAX_REMEDIES the species can unlock
## now, most left first; without one, the best whose only unmet requirement is the EP.
## The array is kept for the next call on the same state: read it, do not change it.
static func for_region(game: RefCounted, region_id: int) -> Array[Dictionary]:
	if not game.populations.has(region_id):
		return []
	var key := _key_of(game)
	if key != _state_key:
		_state_key = key
		_by_region = {}
	if not _by_region.has(region_id):
		_by_region[region_id] = _worked_out(game, region_id)
	return _by_region[region_id]


## What for_region() returns, worked out anew.
static func _worked_out(game: RefCounted, region_id: int) -> Array[Dictionary]:
	var without := ahead(game, region_id)
	if without * 100 > game.populations[region_id] * CRISIS_PERCENT:
		return []
	var ready: Array[Dictionary] = []
	var saving: Array[Dictionary] = []
	if game.three != null:
		_add_three_trees(game, region_id, without, ready, saving)
		return _sorted(ready, MAX_REMEDIES) if not ready.is_empty() else _sorted(saving, 1)
	for entry: Dictionary in game.tree:
		var id: String = entry["id"]
		var state: GameState.NodeState = game.node_state(id)
		var can_buy := state == GameState.NodeState.CAN_UNLOCK
		if not can_buy and not (state == GameState.NodeState.LOCKED and _lacks_only_ep(game, id)):
			continue
		var left := _ahead_with(game, region_id, id)
		if left * 100 < without * (100 + HELP_PERCENT) or left <= without:
			continue
		var short: int = 0 if can_buy else game.cost(id) - game.evolution_points
		if not can_buy and short <= 0:
			continue
		var remedy := {"entry": entry, "left": left, "without": without, "short": short}
		remedy["order"] = ready.size() + saving.size()
		(ready if can_buy else saving).append(remedy)
	return _sorted(ready, MAX_REMEDIES) if not ready.is_empty() else _sorted(saving, 1)


## On the three trees, each open step of the trees and each open offer of the region's
## group, by the same measure as the traits of the old tree.
static func _add_three_trees(
	game: RefCounted,
	region_id: int,
	without: int,
	ready: Array[Dictionary],
	saving: Array[Dictionary],
) -> void:
	var biome: String = game.region_map.regions[region_id]["biome"]
	for entry: Dictionary in three_candidates(game, biome):
		var left: int = ThreeTreeGame.try_with(
			game.three, entry["id"], entry["biome"], func() -> int: return ahead(game, region_id)
		)
		if left * 100 < without * (100 + HELP_PERCENT) or left <= without:
			continue
		var short: int = entry["short"]
		var remedy := {"entry": entry, "left": left, "without": without, "short": short}
		remedy["order"] = ready.size() + saving.size()
		(ready if short == 0 else saving).append(remedy)


## What could help the group in the biome: each open step of the trees, then each open
## offer of the group, as {"id", "name", "biome", "short"}, short the EP still missing and
## biome NO_BIOME for a step. Nothing while the species has died out.
static func three_candidates(game: RefCounted, biome: String) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	if game.populations.is_empty():
		return found
	for tree: Dictionary in ThreeTrees.trees():
		for choice: Dictionary in game.three.growth.choices(tree["id"]):
			if choice["open"]:
				found.append(_candidate(game, choice["id"], ThreeTreeGame.NO_BIOME))
	for offer: Dictionary in game.three.groups.offers(biome):
		if offer["open"]:
			found.append(_candidate(game, offer["trait"], biome))
	return found


static func _candidate(game: RefCounted, trait_id: String, biome: String) -> Dictionary:
	var short := maxi(game.three.cost(trait_id) - game.evolution_points, 0)
	return {"id": trait_id, "name": game.three.name_of(trait_id), "biome": biome, "short": short}


## How many live in the region after the next skip if nothing changes: SKIP_STEPS inner
## steps by GameState's rules from the present population, no one moving in or out. The
## group's answers soften the dangers, and a harsh land lets nobody be born, as in a skip.
static func ahead(game: RefCounted, region_id: int) -> int:
	var size: int = game.populations.get(region_id, 0)
	var region_fit: int = game.fit(region_id)
	var traits: Array = game.active_ids()
	var stats := Bond.species_stats(game)
	var group := Bond.group_stats(game, region_id)
	var most: int = game.cap(region_id)
	for step: int in GameState.SKIP_STEPS:
		if size <= 0:
			return 0
		var change: Dictionary = game._next_size(
			region_id, size, region_fit, traits, stats, step, most, group
		)
		if game.three != null:
			game.three.harsh_land(game, region_id, size, change)
		size = change["next"]
	return maxi(size, 0)


## The first line of the hints for for_species(): what to evolve, or save for, and how
## many live through the next skip with it and without it. land names the region.
static func danger_text(remedy: Dictionary, land: String) -> String:
	var would := "" if remedy["short"] == 0 else "would "
	return (
		"Your species is in danger. %s: about %s %slive through the next %s in the %s, not %s."
		% [
			_action(remedy),
			GameState.grouped(remedy["left"]),
			would,
			GameState.years_text(1),
			land,
			GameState.grouped(remedy["without"]),
		]
	)


## The text of the region info's button for the region's first remedy.
static func region_text(remedy: Dictionary) -> String:
	return (
		"%s: about %s live on here, not %s."
		% [_action(remedy), GameState.grouped(remedy["left"]), GameState.grouped(remedy["without"])]
	)


## A line of the answer page, "Evolve Basalt Scraps." or "Save 6 more EP for Basalt
## Scraps.", as {"text", "why"}.
static func answer_line(game: RefCounted, remedy: Dictionary) -> Dictionary:
	var why := (
		"%d EP. In %s about %s live here, not %s."
		% [
			game.cost(remedy["entry"]["id"]),
			GameState.years_text(1),
			GameState.grouped(remedy["left"]),
			GameState.grouped(remedy["without"]),
		]
	)
	return {"text": _action(remedy) + ".", "why": why}


static func _action(remedy: Dictionary) -> String:
	var trait_name: String = remedy["entry"]["name"]
	if remedy["short"] == 0:
		return "Evolve %s" % trait_name
	return "Save %d more EP for %s" % [remedy["short"], trait_name]


## ahead() with the trait unlocked for the one calculation, as TraitWorth.fit_with_trait().
static func _ahead_with(game: RefCounted, region_id: int, trait_id: String) -> int:
	game.unlocked.append(trait_id)
	var left := ahead(game, region_id)
	game.unlocked.pop_back()
	return left


## A hash of everything for_region() reads that a step, an action or a test can change.
static func _key_of(game: RefCounted) -> int:
	return hash(
		[
			game.get_instance_id(),
			game.turn,
			game.last_steps.size(),
			game.evolution_points,
			game.unlocked,
			game.populations,
			game.events,
			game.tree,
			game.rivals,
			game.predators,
			game.opened_by,
			game.land_weights,
			game.split.waits(),
			[] if game.three == null else game.three.growth.held(),
			# All fields of the groups, since gdlint allows that class no more public methods.
			{} if game.three == null else inst_to_dict(game.three.groups),
		]
	)


## True when the EP is the trait's one unmet requirement in GameState.requirements().
static func _lacks_only_ep(game: RefCounted, trait_id: String) -> bool:
	for requirement: Dictionary in game.requirements(trait_id):
		if not requirement["met"] and not requirement.has(GameState.POINTS_REQUIREMENT):
			return false
	return true


## The first count of found, most left first, then tree order, without their "order".
static func _sorted(found: Array[Dictionary], count: int) -> Array[Dictionary]:
	found.sort_custom(
		func(a: Dictionary, b: Dictionary) -> bool:
			return a["left"] > b["left"] if a["left"] != b["left"] else a["order"] < b["order"]
	)
	var best := found.slice(0, count)
	for remedy: Dictionary in best:
		remedy.erase("order")
	return best
