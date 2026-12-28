## The hints the map screen shows behind its Hints button: the problems of the species,
## most urgent first, each with the action that helps. Plain data, so it is tested headless.
##
##   var hints := TurnHint.all(game)  # [] when nothing needs doing
extends RefCounted

const GameState := preload("res://src/game/game_state.gd")
const LandFits := preload("res://src/game/land_fits.gd")
const BiomeCatalog := preload("res://src/world/biome_catalog.gd")
const Remedies := preload("res://src/game/remedies.gd")
const ThreeTrees := preload("res://src/evolution/three_trees.gd")

## On the three trees, the first sentence of the hint when a danger opened answers in a
## group, by danger id, with the land's name.
const DANGER_CAME := {
	"hunters": "Hunters came to the %s.",
	"storm": "Storms came to the %s.",
	"cold": "The cold came to the %s.",
	"heat": "The heat came to the %s.",
	"famine": "Famine came to the %s.",
}
const ANSWER_TEXT := "Your trees have an answer."
const FADING_TEXT := "%s fades in the %s after the next skip: its danger has stayed away."
const EVOLVE_TEXT := "You can evolve: %d EP. Open Evolve."
const EVOLVE_HELPS_TEXT := "You can evolve: %d EP. %s would let them live in the %s."

## The name of each biome by its id, read from the file once.
static var _names_by_biome: Dictionary = {}


## Every hint that applies now, at most one per check, in the order of the checks.
static func all(game: RefCounted) -> Array[String]:
	var names := _biome_names()
	var hints: Array[String] = []
	var checks: Array[Callable] = [
		_danger_check,
		_answer_hint,
		_fading_hint,
		_event_hint,
		_shrink_hint,
		_evolve_hint,
		_neighbor_hint
	]
	for check: Callable in checks:
		var hint: String = check.call(game, names)
		if not hint.is_empty():
			hints.append(hint)
	return hints


## The most urgent hint, or "" when nothing needs doing.
static func text(game: RefCounted) -> String:
	var hints := all(game)
	return "" if hints.is_empty() else hints[0]


## The hint while the species is in danger, for Remedies.for_species() as found; "" for {}.
static func danger_hint(game: RefCounted, found: Dictionary, names: Dictionary) -> String:
	if found.is_empty():
		return ""
	var land := _region_name(game, found["region_id"], names)
	return Remedies.danger_text(found["remedies"][0], land)


## The button of the region info for the selected region, as {"trait", "text"}, or {}: the
## way out while every neighbour is closed, else the first trait of Remedies.for_region().
static func region_hint(game: RefCounted, region_id: int) -> Dictionary:
	if region_id < 0:
		return {}
	var entry := way_out(game, region_id)
	if not entry.is_empty():
		return {
			"trait": entry["id"],
			"text":
			(
				"Your species can't leave here yet. Evolve %s to open a land next to it."
				% entry["name"]
			),
		}
	var remedies := Remedies.for_region(game, region_id)
	if remedies.is_empty():
		return {}
	return {"trait": remedies[0]["entry"]["id"], "text": Remedies.region_text(remedies[0])}


## Whether all() has a hint other than danger_hint(), for a caller that knows can_evolve()
## and Remedies.for_species() already.
static func any(game: RefCounted, evolvable: bool) -> bool:
	return (
		evolvable
		or not open_answer(game).is_empty()
		or not fading_answer(game).is_empty()
		or not held_event(game).is_empty()
		or _shrinking(game) >= 0
		or not better_neighbor(game).is_empty()
	)


## The first open offer of a group, its biomes in id order, as GroupAnswers.offers()
## gives it with the "biome"; {} without one.
static func open_answer(game: RefCounted) -> Dictionary:
	for biome: String in game.three.held_biomes(game):
		for offer: Dictionary in game.three.groups.offers(biome):
			if offer["open"]:
				return offer.merged({"biome": biome})
	return {}


## The first answer that the last skip announced as fading and that its group still
## holds, as {"biome", "danger", "trait"}; {} without one.
static func fading_answer(game: RefCounted) -> Dictionary:
	for entry: Dictionary in game.three.last_stretch.get("fading", []):
		if Remedies.ThreeTreeGame.holds(game.three, entry["trait"], entry["biome"]):
			return entry
	return {}


## True when the species can unlock at least one tree entry now: the badge on Evolve.
static func can_evolve(game: RefCounted) -> bool:
	return not game.three.open_now(game).is_empty()


## While every neighbour of the region is closed: the first step of open_now() that gets
## the species into a neighbour's land. Empty once a neighbour is open, or when no such
## step can be unlocked yet.
static func way_out(game: RefCounted, region_id: int) -> Dictionary:
	var neighbors: Array = game.region_map.regions[region_id]["neighbors"]
	if neighbors.any(game.is_open):
		return {}
	var biomes := {}
	for neighbor: int in neighbors:
		biomes[game.region_map.regions[neighbor]["biome"]] = true
	return _three_way_out(game, biomes.keys())


## The first step of a tree in open_now() that gives an ability the land of one of the
## biomes asks to get there, by ThreeTrees.gives_in() as the region info names them; {}
## without one.
static func _three_way_out(game: RefCounted, biomes: Array) -> Dictionary:
	var growth: RefCounted = game.three.growth
	for offer: Dictionary in game.three.open_now(game):
		if offer["biome"] != Remedies.ThreeTreeGame.NO_BIOME:
			continue
		var gives: Array = growth.trait_of(offer["id"]).get("abilities", [])
		for biome: String in biomes:
			var reach: Array = ThreeTrees.land(biome).get("reach", [])
			if not growth.is_useless_in(offer["id"], biome) and gives.any(reach.has):
				return offer
	return {}


## The soonest announced event that will hit a held region, as {"event", "region_id"}, or
## {}. Not the event of a waiting choice: the story strip already asks to flee or stay, and
## the phone has no room twice.
static func held_event(game: RefCounted) -> Dictionary:
	for event: Dictionary in game.upcoming(GameState.ANNOUNCE_TURNS):
		if game.events.find(event) == game.pending_choice:
			continue
		for region_id: int in event["regions"]:
			if game.populations.has(region_id):
				return {"event": event, "region_id": region_id}
	return {}


## The free neighbour of a held region that fits better than that region, best first, as
## {"region_id", "from"}, or {}.
static func better_neighbor(game: RefCounted) -> Dictionary:
	var best := {}
	var best_fit := -1
	var fits := LandFits.new(game)
	for region_id: int in game.populations:
		var here := fits.at(region_id)
		for neighbor: int in game.region_map.regions[region_id]["neighbors"]:
			var there := fits.at(neighbor)
			if not game.populations.has(neighbor) and there > here and there > best_fit:
				best = {"region_id": neighbor, "from": region_id}
				best_fit = there
	return best


## The texts of the event, evolve and neighbour checks of all(), "" where none applies.
static func event_hint(game: RefCounted, names: Dictionary) -> String:
	return _event_hint(game, names)


static func evolve_hint(game: RefCounted) -> String:
	return _evolve_hint(game, {})


## The name of the region's land; names comes from biome_names().
static func region_name(game: RefCounted, region_id: int, names: Dictionary) -> String:
	return _region_name(game, region_id, names)


## Biome id → its name, for region_name().
static func biome_names() -> Dictionary:
	return _biome_names()


static func _danger_check(game: RefCounted, names: Dictionary) -> String:
	return danger_hint(game, Remedies.for_species(game), names)


static func _answer_hint(game: RefCounted, names: Dictionary) -> String:
	var offer := open_answer(game)
	if offer.is_empty():
		return ""
	var land: String = names.get(offer["biome"], offer["biome"])
	return DANGER_CAME[offer["danger"]] % land + " " + ANSWER_TEXT


static func _fading_hint(game: RefCounted, names: Dictionary) -> String:
	var entry := fading_answer(game)
	if entry.is_empty():
		return ""
	var land: String = names.get(entry["biome"], entry["biome"])
	return FADING_TEXT % [game.three.name_of(entry["trait"]), land]


static func _event_hint(game: RefCounted, names: Dictionary) -> String:
	var found := held_event(game)
	if found.is_empty():
		return ""
	var event: Dictionary = found["event"]
	var wait: int = event["start_turn"] - game.turn
	return (
		"%s hits %s in about %s. Head for another hex, or stay for survival points."
		% [
			game.event_types[event["event_id"]]["name"],
			_region_name(game, found["region_id"], names),
			GameState.years_text(wait),
		]
	)


## The held region with the lowest fit, when that fit makes it shrink, or -1.
static func _shrinking(game: RefCounted) -> int:
	var worst := -1
	var fits := LandFits.new(game)
	for region_id: int in game.populations:
		if worst < 0 or fits.at(region_id) < fits.at(worst):
			worst = region_id
	return worst if worst >= 0 and fits.at(worst) < GameState.GROWTH_FIT else -1


static func _shrink_hint(game: RefCounted, names: Dictionary) -> String:
	var worst := _shrinking(game)
	if worst < 0:
		return ""
	return (
		"%s shrinks: your species fits it %d%%. Head for a better neighbour, or evolve."
		% [_region_name(game, worst, names), game.fit(worst)]
	)


static func _evolve_hint(game: RefCounted, names: Dictionary) -> String:
	var open: Array[Dictionary] = game.three.open_now(game)
	if open.is_empty():
		return ""
	if Remedies.ThreeTreeGame.has_parts(game.three):
		var helping := helping_now(game, open)
		if not helping.is_empty():
			var land: String = names.get(helping["biome"], game.biome_name(helping["biome"]))
			return EVOLVE_HELPS_TEXT % [game.evolution_points, helping["name"], land]
	return EVOLVE_TEXT % game.evolution_points


## On the part trees, the first of open, as open_now() gives it, that lets a group live in
## a held land it cannot live in, as {"name", "biome"} with that land; {} without one.
static func helping_now(game: RefCounted, open: Array[Dictionary]) -> Dictionary:
	var affordable := {}
	for offer: Dictionary in open:
		affordable[offer["id"]] = true
	for biome: String in game.three.held_biomes(game):
		if game.three.lives_in(game, biome):
			continue
		var help := Remedies.helps(game, ThreeTrees.land(biome).get("live", []), biome)
		if help["way"]:
			continue
		for index: int in help["ids"].size():
			if affordable.has(help["ids"][index]):
				return {"name": help["names"][index], "biome": biome}
	return {}


static func _neighbor_hint(game: RefCounted, names: Dictionary) -> String:
	var found := better_neighbor(game)
	if found.is_empty():
		return ""
	var best: int = found["region_id"]
	return (
		"%s next to you would fit %d%%. Tap it, then press Head here."
		% [_region_name(game, best, names), game.fit(best)]
	)


static func _region_name(game: RefCounted, region_id: int, names: Dictionary) -> String:
	var biome: String = game.region_map.regions[region_id]["biome"]
	return names.get(biome, biome)


static func _biome_names() -> Dictionary:
	if _names_by_biome.is_empty():
		for biome: Dictionary in BiomeCatalog.load_file(BiomeCatalog.DEFAULT_PATH).biomes:
			_names_by_biome[biome["id"]] = biome["name"]
		_names_by_biome.make_read_only()
	return _names_by_biome
