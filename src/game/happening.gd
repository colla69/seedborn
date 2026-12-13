## The "What's happening?" page as data: sections of lines that answer what goes on now,
## why life rises or falls, what is coming and what the player can do. Every line comes from
## the game's real state. Plain data, so it is tested headless; HintPanel only draws it.
##
##   for section: Dictionary in Happening.sections(game):
##       print(section["title"])  # "Right now"
##       for line: Dictionary in section["lines"]:
##           print(line["text"], " / ", line["why"], " ", line["target"])  # {"region": 3}
extends RefCounted

const GameState := preload("res://src/game/game_state.gd")
const TurnHint := preload("res://src/game/turn_hint.gd")
const TraitWorth := preload("res://src/game/trait_worth.gd")
const Records := preload("res://src/game/records.gd")
const Sparks := preload("res://src/game/sparks.gd")
const StatScore := preload("res://src/game/stat_score.gd")
const Niche := preload("res://src/game/niche.gd")

const URGENT := "urgent"
const WARNING := "warning"
const GOOD := "good"
const INFO := "info"

const MAX_WHY_LINES := 3
const MAX_TRAIT_LINES := 2

## The capstone trait of chapter 1 that opens chapter 2, in research/concept.md.
const WAY_OUT_TRAIT := "Spark of Mind"
## The question of How it works whose row opens the Map guide; its answer is empty.
const MARKS_QUESTION := "What do the marks on the map mean?"

## Cause of death → the words a "why" line uses for it.
const CAUSE_WORDS := {
	GameState.DEATH_HUNGER: "hunger",
	GameState.DEATH_EVENTS: "an event",
	GameState.DEATH_PREDATORS: "predators",
	GameState.DEATH_RIVALS: "rivals",
	GameState.DEATH_AGE: "old age",
	GameState.DEATH_TRAVEL: "travel",
}


## The sections in page order, as {"id", "title", "lines"}; a section without lines is
## left out.
static func sections(game: RefCounted) -> Array[Dictionary]:
	var names := TurnHint.biome_names()
	var rising: bool = game.last_population_change >= 0
	var all: Array[Dictionary] = [
		_section("now", "Right now", _now_lines(game, names)),
		_section(
			"why",
			"Why is my life rising?" if rising else "Why is my life falling?",
			_why_lines(game, names)
		),
		_section("coming", "What's coming?", _coming_lines(game, names)),
		_section("do", "What can I do?", _do_lines(game, names)),
	]
	return all.filter(func(section: Dictionary) -> bool: return not section["lines"].is_empty())


## The questions of "How it works" in page order, as {"question", "answer"}: the rules in
## 2 or 3 short sentences, with the numbers of the code and of this game. The last one,
## MARKS_QUESTION, has no answer: its row opens the Map guide.
static func how_it_works(game: RefCounted) -> Array[Dictionary]:
	return [
		_question("What is EP and how do I get more?", _ep_answer(game)),
		_question("What does fit mean?", _fit_answer(game)),
		_question(
			"Why do regions shrink?",
			(
				(
					"Below %d%% fit the land cannot feed everyone, and the hungry die. "
					+ "Events, predators and rivals take their share too."
				)
				% GameState.GROWTH_FIT
			)
		),
		_question("What do rivals want?", _rival_answer()),
		_question(
			"What happens in an event?",
			(
				(
					"You learn of an event %s before it strikes, and where it hits it kills and "
					+ "cuts births. Move away in time, or stay: each region that lives through it "
					+ "pays %d EP."
				)
				% [GameState.years_text(GameState.ANNOUNCE_TURNS), GameState.EVENT_SURVIVAL_POINTS]
			)
		),
		_question(
			"How do I get off this planet?",
			(
				(
					"Evolve the %s, the trait at the top of the tree, after brain and sense traits. "
					+ "It opens chapter 2, where your people build camps and towns and, in the end, "
					+ "leave the planet. It is not in the tree of this early build yet."
				)
				% WAY_OUT_TRAIT
			)
		),
		_question(MARKS_QUESTION, ""),
	]


static func _question(question: String, answer: String) -> Dictionary:
	return {"question": question, "answer": answer}


static func _ep_answer(game: RefCounted) -> String:
	var last_step := 0
	for payment: Dictionary in game.last_step_points:
		last_step += payment["amount"]
	return (
		(
			"Every %s pays %d EP, 1 more for each region you hold, and more where the fit is "
			+ "below %d%%. A region that lives through an event pays %d, a population record "
			+ "%d, and a spark %d, or %d where you barely fit. Last step you earned %d."
		)
		% [
			GameState.years_text(1),
			GameState.BASE_POINTS,
			GameState.GROWTH_FIT,
			GameState.EVENT_SURVIVAL_POINTS,
			Records.POINTS,
			Sparks.POINTS,
			Sparks.HARSH_POINTS,
			last_step
		]
	)


## The three stats the land of the best held region weighs most; the start region when the
## species holds none.
static func _fit_answer(game: RefCounted) -> String:
	var best: int = game.start_region
	for region_id: int in game.populations:
		if not game.populations.has(best) or game.fit(region_id) > game.fit(best):
			best = region_id
	var values: Array = [
		GameState.FIT_MAX, TurnHint.region_name(game, best, TurnHint.biome_names())
	]
	for stat: Dictionary in StatScore.heaviest(StatScore.GROWTH, game.weights_of(best), 3):
		values.append(stat["name"])
	return (
		(
			"Fit runs from 0 to %d: your species' stats, weighed by the land. "
			+ "In %s, your best land, %s, %s and %s weigh most."
		)
		% values
	)


static func _rival_answer() -> String:
	return (
		(
			"Rivals grew from the same seed as you, and they spread and fight for land too. "
			+ "A rival that shares at least %d of its %d highest stats with yours fights you, and the "
			+ "stats decide who wins; one that shares fewer lives beside you. "
			+ "Every %s, each rival spreads into free land with a %d%% chance."
		)
		% [
			Niche.NEIGHBOUR_MAX_SHARED + 1,
			Niche.SIZE,
			GameState.years_text(1),
			GameState.RIVAL_SPREAD_PERCENT
		]
	)


static func _section(id: String, title: String, lines: Array[Dictionary]) -> Dictionary:
	return {"id": id, "title": title, "lines": lines}


static func _line(text: String, why: String, kind: String, target: Dictionary) -> Dictionary:
	return {"text": text, "why": why, "kind": kind, "target": target}


static func _now_lines(game: RefCounted, names: Dictionary) -> Array[Dictionary]:
	var lines: Array[Dictionary] = []
	var found := TurnHint.held_event(game)
	if not found.is_empty():
		var event: Dictionary = found["event"]
		lines.append(
			_line(
				TurnHint.event_hint(game, names),
				"It strikes in about %s." % GameState.years_text(event["start_turn"] - game.turn),
				URGENT,
				{"region": found["region_id"]}
			)
		)
	var evolve := TurnHint.evolve_hint(game)
	if not evolve.is_empty():
		lines.append(_line(evolve, "You hold %d EP." % game.evolution_points, GOOD, {}))
	return lines


## The held regions that changed most in the last step, biggest change first. Not a region
## the species only fought for or passed through: last_deaths counts those too.
static func _why_lines(game: RefCounted, names: Dictionary) -> Array[Dictionary]:
	var changes: Array[Dictionary] = []
	for region_id: int in game.populations:
		var deaths: Dictionary = game.last_deaths.get(region_id, {})
		var died := 0
		for count: int in deaths.values():
			died += count
		var born: int = game.last_births.get(region_id, 0)
		if born != died:
			changes.append({"region_id": region_id, "born": born, "died": died, "deaths": deaths})
	changes.sort_custom(
		func(a: Dictionary, b: Dictionary) -> bool:
			var a_change := absi(a["born"] - a["died"])
			var b_change := absi(b["born"] - b["died"])
			return a_change > b_change if a_change != b_change else a["region_id"] < b["region_id"]
	)
	var lines: Array[Dictionary] = []
	for change: Dictionary in changes.slice(0, MAX_WHY_LINES):
		lines.append(_why_line(game, change, names))
	return lines


static func _why_line(game: RefCounted, change: Dictionary, names: Dictionary) -> Dictionary:
	var region_id: int = change["region_id"]
	var region := TurnHint.region_name(game, region_id, names)
	var target := {"region": region_id}
	if change["born"] > change["died"]:
		return _line(
			"%s is growing well." % region,
			(
				"%s born, %s died. Your species fits it %d%%."
				% [
					GameState.grouped(change["born"]),
					GameState.grouped(change["died"]),
					game.fit(region_id)
				]
			),
			GOOD,
			target
		)
	var cause := _main_cause(change["deaths"])
	var died: int = change["deaths"][cause]
	var why := (
		"%s died of %s, and %s were born."
		% [GameState.grouped(died), CAUSE_WORDS[cause], GameState.grouped(change["born"])]
	)
	if cause == GameState.DEATH_HUNGER:
		var fit: int = game.fit(region_id)
		why = (
			"At %d%% fit the land feeds %s, and %s live there. %s died of hunger."
			% [
				fit,
				GameState.grouped(GameState.food(fit)),
				GameState.grouped(game.populations.get(region_id, 0)),
				GameState.grouped(died)
			]
		)
	var kind := URGENT if cause == GameState.DEATH_HUNGER else WARNING
	return _line("%s shrinks: %s." % [region, CAUSE_WORDS[cause]], why, kind, target)


## The cause other than age with the most deaths; of equal counts, the first in CAUSE_WORDS.
## Age counts only when nothing else killed: births replace the old, as in ShrinkInfo.
static func _main_cause(deaths: Dictionary) -> String:
	var main := GameState.DEATH_AGE
	for cause: String in CAUSE_WORDS:
		if cause == GameState.DEATH_AGE or deaths.get(cause, 0) <= 0:
			continue
		if main == GameState.DEATH_AGE or deaths.get(cause, 0) > deaths.get(main, 0):
			main = cause
	return main


## Every announced event on a held region, then every rival next to a held region.
static func _coming_lines(game: RefCounted, names: Dictionary) -> Array[Dictionary]:
	var lines: Array[Dictionary] = []
	for event: Dictionary in game.upcoming(GameState.ANNOUNCE_TURNS):
		var held: Array = event["regions"].filter(
			func(region_id: int) -> bool: return game.populations.has(region_id)
		)
		if held.is_empty():
			continue
		lines.append(
			_line(
				(
					"%s is coming to %s."
					% [
						game.event_types[event["event_id"]]["name"],
						TurnHint.region_name(game, held[0], names)
					]
				),
				"It strikes in about %s." % GameState.years_text(event["start_turn"] - game.turn),
				WARNING,
				{"region": held[0]}
			)
		)
	var rival_regions := _rival_regions_next_to_held(game)
	for index: int in rival_regions:
		var region_id: int = rival_regions[index]
		lines.append(
			_line(
				(
					"The %s live next to you, in %s."
					% [game.rivals[index]["name"], TurnHint.region_name(game, region_id, names)]
				),
				(
					"They number %s there."
					% GameState.grouped(game.rivals[index]["populations"][region_id])
				),
				INFO,
				{"region": region_id}
			)
		)
	return lines


## Rival index → its first region, in region order, beside a region the species holds.
static func _rival_regions_next_to_held(game: RefCounted) -> Dictionary:
	var found := {}
	var held: Array = game.populations.keys()
	held.sort()
	for region_id: int in held:
		for neighbor: int in game.region_map.regions[region_id]["neighbors"]:
			var index: int = game.rival_at(neighbor)
			if index >= 0 and not found.has(index):
				found[index] = neighbor
	return found


## The better neighbour, then the traits to unlock now that lift the fit most.
static func _do_lines(game: RefCounted, names: Dictionary) -> Array[Dictionary]:
	var lines: Array[Dictionary] = []
	var neighbor := TurnHint.better_neighbor(game)
	if not neighbor.is_empty():
		lines.append(
			_line(
				TurnHint.neighbor_hint(game, names),
				(
					"%s, where you live now, fits %d%%."
					% [
						TurnHint.region_name(game, neighbor["from"], names),
						game.fit(neighbor["from"])
					]
				),
				GOOD,
				{"region": neighbor["region_id"]}
			)
		)
	for gain: Dictionary in _trait_gains(game).slice(0, MAX_TRAIT_LINES):
		lines.append(_trait_line(game, gain, names))
	return lines


## Each trait the species can unlock now, as {"entry", "change"}: its biggest fit gain in a
## held region, or {} without one. The biggest gain first, then tree order.
static func _trait_gains(game: RefCounted) -> Array[Dictionary]:
	var gains: Array[Dictionary] = []
	for entry: Dictionary in game.tree:
		if game.node_state(entry["id"]) != GameState.NodeState.CAN_UNLOCK:
			continue
		var best := {}
		for change: Dictionary in TraitWorth.fit_changes(game, entry["id"]):
			if change["with"] > change["now"] and (best.is_empty() or _gain(change) > _gain(best)):
				best = change
		gains.append({"entry": entry, "change": best, "order": gains.size()})
	gains.sort_custom(
		func(a: Dictionary, b: Dictionary) -> bool:
			var a_gain := _gain(a["change"])
			var b_gain := _gain(b["change"])
			return a_gain > b_gain if a_gain != b_gain else a["order"] < b["order"]
	)
	return gains


static func _gain(change: Dictionary) -> int:
	return 0 if change.is_empty() else change["with"] - change["now"]


static func _trait_line(game: RefCounted, gain: Dictionary, names: Dictionary) -> Dictionary:
	var entry: Dictionary = gain["entry"]
	var change: Dictionary = gain["change"]
	var price: int = game.cost(entry["id"])
	var why := "It costs %d EP." % price
	if not change.is_empty():
		why = (
			"It costs %d EP and lifts %s from %d%% to %d%% fit."
			% [
				price,
				TurnHint.region_name(game, change["region_id"], names),
				change["now"],
				change["with"]
			]
		)
	return _line("Evolve %s." % entry["name"], why, GOOD, {"trait": entry["id"]})
