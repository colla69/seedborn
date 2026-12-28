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
const WAY_TEXT := "Grow %s"
const WAY_MORE := "more"
const WAY_DANGER_TEXT := "Your species is in danger. %s, so they can live in the %s."
const WAY_REGION_TEXT := "%s, so they can live here."
const WAY_WHY_TEXT := "%s costs %d EP."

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
	_add_three_trees(game, region_id, without, ready, saving)
	var answers_first := ThreeTreeGame.has_parts(game.three)
	if not ready.is_empty():
		return _sorted(ready, MAX_REMEDIES, answers_first)
	if not saving.is_empty():
		return _sorted(saving, 1, answers_first)
	if answers_first:
		return _way_remedy(game, region_id, without)
	return []


## On the part trees, when no open trait or answer helps a group that cannot live in its
## land: the way to a trait that lets it live there, as one remedy with "way", the names
## to grow in order, and the first of them as its "entry". Its "left" is 0, since the way
## takes more than one skip.
static func _way_remedy(game: RefCounted, region_id: int, without: int) -> Array[Dictionary]:
	var biome: String = game.region_map.regions[region_id]["biome"]
	if game.three.lives_in(game, biome):
		return []
	var help := helps(game, ThreeTrees.land(biome).get("live", []), biome)
	if not help["way"]:
		return []
	var entry := _candidate(game, help["ids"][0], ThreeTreeGame.NO_BIOME, "")
	var short: int = entry["short"]
	return [{"entry": entry, "way": help["names"], "left": 0, "without": without, "short": short}]


## On the part trees, what gives one of the wanted abilities to the group in biome, as
## {"ids", "names", "way"}, in this order: the open answers of the group that do, else
## PartGrowth.giving(): the open traits that do, or the way to the nearest, with "way"
## true. Empty "ids" when nothing does. "names" are the names to read: for a way that goes
## on after the named traits, WAY_MORE comes last, so the text does not promise the end.
static func helps(game: RefCounted, wanted: Array, biome: String) -> Dictionary:
	var ids: Array[String] = []
	for offer: Dictionary in game.three.groups.offers(biome):
		var found := ThreeTrees.answer(offer["danger"], offer["tree"], offer["level"])
		if offer["open"] and (found["abilities"] as Array).any(wanted.has):
			ids.append(found["id"])
	var way := false
	var more := false
	if ids.is_empty():
		var giving: Dictionary = game.three.growth.giving(wanted, biome)
		ids.assign(giving["ids"])
		way = giving["way"]
		more = giving["more"]
	var names: Array[String] = []
	for id: String in ids:
		names.append(game.three.name_of(id))
	if more:
		names.append(WAY_MORE)
	return {"ids": ids, "names": names, "way": way}


## "Grow A, then B, then C", or "Grow A, then B, then C, then more", for the names of a way.
static func way_text(names: Array) -> String:
	return WAY_TEXT % ", then ".join(names)


## Each open step of the trees and each open offer of the region's group that keeps
## enough of the region alive.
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
			game.three,
			entry["id"],
			entry["biome"],
			func() -> int: return ahead(game, region_id),
			entry["part"],
		)
		if left * 100 < without * (100 + HELP_PERCENT) or left <= without:
			continue
		var short: int = entry["short"]
		var remedy := {"entry": entry, "left": left, "without": without, "short": short}
		remedy["order"] = ready.size() + saving.size()
		(ready if short == 0 else saving).append(remedy)


## What could help the group in the biome: each open step of the trees, then each open
## offer of the group, as {"id", "name", "biome", "part", "cost", "short"}, short the EP
## still missing and biome NO_BIOME for a step. Nothing while the species has died out.
static func three_candidates(game: RefCounted, biome: String) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	if game.populations.is_empty():
		return found
	for tree: Dictionary in ThreeTrees.trees():
		for choice: Dictionary in game.three.growth.choices(tree["id"]):
			if choice["open"]:
				var part: String = choice.get("part", "")
				found.append(_candidate(game, choice["id"], ThreeTreeGame.NO_BIOME, part))
	for offer: Dictionary in game.three.groups.offers(biome):
		if offer["open"]:
			found.append(_candidate(game, offer["trait"], biome, ""))
	return found


static func _candidate(
	game: RefCounted, trait_id: String, biome: String, part: String
) -> Dictionary:
	var cost: int = game.three.cost(trait_id, part)
	return {
		"id": trait_id,
		"name": game.three.name_of(trait_id),
		"biome": biome,
		"part": part,
		"cost": cost,
		"short": maxi(cost - game.evolution_points, 0),
	}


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
		game.three.harsh_land(game, region_id, size, change)
		size = change["next"]
	return maxi(size, 0)


## The first line of the hints for for_species(): what to evolve, or save for, and how
## many live through the next skip with it and without it. land names the region.
static func danger_text(remedy: Dictionary, land: String) -> String:
	if remedy.has("way"):
		return WAY_DANGER_TEXT % [way_text(remedy["way"]), land]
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
	if remedy.has("way"):
		return WAY_REGION_TEXT % way_text(remedy["way"])
	return (
		"%s: about %s live on here, not %s."
		% [_action(remedy), GameState.grouped(remedy["left"]), GameState.grouped(remedy["without"])]
	)


## A line of the answer page, "Evolve Basalt Scraps." or "Save 6 more EP for Basalt
## Scraps.", as {"text", "why"}.
static func answer_line(remedy: Dictionary) -> Dictionary:
	if remedy.has("way"):
		var first: Dictionary = remedy["entry"]
		return {
			"text": way_text(remedy["way"]) + ".",
			"why": WAY_WHY_TEXT % [first["name"], first["cost"]],
		}
	var why := (
		"%d EP. In %s about %s live here, not %s."
		% [
			remedy["entry"]["cost"],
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
			game.rivals,
			game.predators,
			game.land_weights,
			game.three.growth.held(),
			# All fields of the groups, since gdlint allows that class no more public methods.
			inst_to_dict(game.three.groups),
		]
	)


## The first count of found, most left first, then tree order, without their "order".
## With answers_first an open answer of the group comes before every trait.
static func _sorted(found: Array[Dictionary], count: int, answers_first: bool) -> Array[Dictionary]:
	found.sort_custom(
		func(a: Dictionary, b: Dictionary) -> bool:
			var a_answer: bool = a["entry"]["biome"] != ThreeTreeGame.NO_BIOME
			var b_answer: bool = b["entry"]["biome"] != ThreeTreeGame.NO_BIOME
			if answers_first and a_answer != b_answer:
				return a_answer
			return a["left"] > b["left"] if a["left"] != b["left"] else a["order"] < b["order"]
	)
	var best := found.slice(0, count)
	for remedy: Dictionary in best:
		remedy.erase("order")
	return best
