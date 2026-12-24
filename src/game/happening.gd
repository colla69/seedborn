## The "What's happening?" page as data: sections of lines that answer what goes on now,
## why life rises or falls, what is coming and what the player can do. Every line comes from
## the game's real state. Plain data, so it is tested headless; HintPanel only draws it.
##
##   for section: Dictionary in Happening.sections(game):
##       print(section["title"])  # "Right now"
##       for line: Dictionary in section["lines"]:
##           print(line["text"], " / ", line["why"], " ", line["target"])  # {"region": 3}
##   Happening.answer(game, 3)["title"]  # "Tundra: hunger", the page behind a region line
extends RefCounted

const GameState := preload("res://src/game/game_state.gd")
const TurnHint := preload("res://src/game/turn_hint.gd")
const TraitWorth := preload("res://src/game/trait_worth.gd")
const Records := preload("res://src/game/records.gd")
const Sparks := preload("res://src/game/sparks.gd")
const StatScore := preload("res://src/game/stat_score.gd")
const Niche := preload("res://src/game/niche.gd")
const TraitStats := preload("res://src/evolution/trait_stats.gd")
const TraitCatalog := preload("res://src/evolution/trait_catalog.gd")
const Bond := preload("res://src/game/bond.gd")
const Decline := preload("res://src/game/decline.gd")
const EndInfo := preload("res://src/game/end_info.gd")
const Remedies := preload("res://src/game/remedies.gd")

const URGENT := "urgent"
const WARNING := "warning"
const GOOD := "good"
const INFO := "info"

const MAX_WHY_LINES := 3
const MAX_TRAIT_LINES := 2
const ANSWER_STATS := 3

## The capstone trait of chapter 1 that opens chapter 2, in research/concept.md.
const WAY_OUT_TRAIT := TraitCatalog.SPARK_NAME
## The question of How it works whose row opens the Map guide; its answer is empty.
const MARKS_QUESTION := "What do the marks on the map mean?"


## The sections in page order, as {"id", "title", "lines"}; a section without lines is
## left out.
static func sections(game: RefCounted) -> Array[Dictionary]:
	var names := TurnHint.biome_names()
	var rising: bool = game.last_population_change >= 0
	# Once for the page: it plays the next skip for every trait it weighs.
	var danger := Remedies.for_species(game)
	var all: Array[Dictionary] = [
		_section("now", "Right now", _now_lines(game, names, danger)),
		_section(
			"why",
			"Why is my life rising?" if rising else "Why is my life falling?",
			_why_lines(game, names)
		),
		_section("coming", "What's coming?", _coming_lines(game, names)),
		_section("do", "What can I do?", _do_lines(game, names, danger)),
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
					+ "cuts births. Move away in time, or stay: if some of you live through it, "
					+ "it pays %d EP."
				)
				% [GameState.years_text(GameState.ANNOUNCE_TURNS), GameState.EVENT_SURVIVAL_POINTS]
			)
		),
		_question(
			"How do I get off this planet?",
			(
				(
					"Evolve the %s at the top of the tree. It needs a tier 5 trait and 2 sense "
					+ "traits of tier 3 or higher. For now it ends chapter 1 and opens your book: "
					+ "chapter 2, where your people build towns and leave the planet, comes later."
				)
				% WAY_OUT_TRAIT
			)
		),
		_question(MARKS_QUESTION, ""),
	]


static func _question(question: String, reply: String) -> Dictionary:
	return {"question": question, "answer": reply}


static func _ep_answer(game: RefCounted) -> String:
	var last_step := 0
	for payment: Dictionary in game.last_step_points:
		last_step += payment["amount"]
	return (
		(
			"Every %s pays %d EP, 1 more for every %d hexes you hold, and more where the fit "
			+ "is below %d%%, in the %d hexes that earn the most. Each event you live through pays %d, a "
			+ "population record %d, and a spark %d, or %d where you barely fit. "
			+ "Last step you earned %d."
		)
		% [
			GameState.years_text(1),
			GameState.BASE_POINTS,
			GameState.SkipEnd.HEXES_PER_BASE_POINT,
			GameState.GROWTH_FIT,
			GameState.SkipEnd.PRESSURE_HEXES,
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
			+ "Each rival spreads by an instinct like yours, shaped by its own traits, "
			+ "and keeps away from what beat it."
		)
		% [Niche.NEIGHBOUR_MAX_SHARED + 1, Niche.SIZE]
	)


## The page behind a region line: what goes on there and why, as {"title", "summary",
## "fit", "growth_fit", "stats", "causes", "helps"}. "stats" holds the ANSWER_STATS stats
## the land weighs most for growth, each {"id", "name", "short", "color", "value", "max"}:
## "value" is the species' own, "max" the highest of the species and the rivals in this
## game, at least TraitStats.BASE. "causes" holds the losses of decline.gd in the last step,
## as {"cause", "name", "count"}, biggest first. "helps" holds lines as sections() has.
static func answer(game: RefCounted, region_id: int) -> Dictionary:
	var names := TurnHint.biome_names()
	var deaths: Dictionary = game.last_deaths.get(region_id, {})
	var died := 0
	for count: int in deaths.values():
		died += count
	var change: int = game.last_births.get(region_id, 0) - died
	var helps := _remedy_helps(game, region_id)
	if helps.is_empty():
		helps = _trait_helps(game, region_id)
	if game.populations.has(region_id):
		helps.append_array(_neighbor_helps(game, region_id, names))
	var land := TurnHint.region_name(game, region_id, names)
	return {
		"title": "%s: %s" % [land, _state(game, region_id, change)],
		"land": land,
		"summary": _summary(game, region_id, change),
		"fit": game.fit(region_id),
		"growth_fit": GameState.GROWTH_FIT,
		"stats": _answer_stats(game, region_id),
		"causes": _causes(game, region_id),
		"helps": helps,
	}


## A few words on the region, as a line names it: its main cause of death while it
## shrinks, else whether it grows, or who lives there when the species does not.
static func _state(game: RefCounted, region_id: int, change: int) -> String:
	if not game.populations.has(region_id):
		var rival: int = game.rival_at(region_id)
		return "free" if rival < 0 else "the %s live here" % game.rivals[rival]["name"]
	if change < 0:
		return _words(game, _main_cause(game, region_id)["key"])
	return "growing" if change > 0 else "steady"


static func _summary(game: RefCounted, region_id: int, change: int) -> String:
	if not game.populations.has(region_id):
		return "You do not live there yet."
	var how := "no change since the last step"
	if change != 0:
		how = (
			"%s %s since the last step"
			% ["up" if change > 0 else "down", GameState.grouped(absi(change))]
		)
	return "Your life there: %s, %s." % [GameState.grouped(game.populations[region_id]), how]


static func _answer_stats(game: RefCounted, region_id: int) -> Array[Dictionary]:
	var values := Bond.species_stats(game)
	var all_stats := _stats_of_all(game, values)
	var stats: Array[Dictionary] = []
	for stat: Dictionary in StatScore.heaviest(
		StatScore.GROWTH, game.weights_of(region_id), ANSWER_STATS
	):
		var id: String = stat["id"]
		var most := TraitStats.BASE
		for of_one: Dictionary in all_stats:
			most = maxi(most, int(of_one.get(id, 0)))
		var entry := {"id": id, "name": stat["name"], "short": stat["short"]}
		entry.merge({"color": stat["color"], "value": int(values.get(id, 0)), "max": most})
		stats.append(entry)
	return stats


## The stats of the species, then of each rival, each with its bonds.
static func _stats_of_all(game: RefCounted, species: Dictionary) -> Array[Dictionary]:
	var all: Array[Dictionary] = [species]
	for index: int in game.rivals.size():
		all.append(Bond.rival_stats(game, index))
	return all


static func _causes(game: RefCounted, region_id: int) -> Array[Dictionary]:
	var causes: Array[Dictionary] = []
	for loss: Dictionary in game.decline.region_causes(region_id):
		var key: String = loss["key"]
		causes.append({"cause": key, "name": EndInfo.loss_name(game, key), "count": loss["count"]})
	return causes


## The traits of Remedies.for_region() while the region is in trouble, else none.
static func _remedy_helps(game: RefCounted, region_id: int) -> Array[Dictionary]:
	var helps: Array[Dictionary] = []
	for remedy: Dictionary in Remedies.for_region(game, region_id):
		helps.append(_remedy_line(game, remedy, GOOD))
	return helps


static func _remedy_line(game: RefCounted, remedy: Dictionary, kind: String) -> Dictionary:
	var line := Remedies.answer_line(game, remedy)
	return _line(line["text"], line["why"], kind, {"trait": remedy["entry"]["id"]})


## Up to MAX_TRAIT_LINES traits to unlock now that lift the region's fit, the biggest
## lift first, then tree order.
static func _trait_helps(game: RefCounted, region_id: int) -> Array[Dictionary]:
	var now: int = game.fit(region_id)
	var found: Array[Dictionary] = []
	for entry: Dictionary in game.tree:
		if game.node_state(entry["id"]) != GameState.NodeState.CAN_UNLOCK:
			continue
		var with_trait := TraitWorth.fit_with_trait(game, region_id, entry["id"])
		if with_trait > now:
			found.append({"entry": entry, "with": with_trait, "order": found.size()})
	found.sort_custom(
		func(a: Dictionary, b: Dictionary) -> bool:
			if a["with"] != b["with"]:
				return a["with"] > b["with"]
			return a["order"] < b["order"]
	)
	var helps: Array[Dictionary] = []
	for help: Dictionary in found.slice(0, MAX_TRAIT_LINES):
		var entry: Dictionary = help["entry"]
		helps.append(
			_line(
				"Evolve %s." % entry["name"],
				"fit %d%% → %d%%, %d EP" % [now, help["with"], game.cost(entry["id"])],
				GOOD,
				{"trait": entry["id"]}
			)
		)
	return helps


## The free neighbour that fits best, if it fits the species better than the region.
static func _neighbor_helps(
	game: RefCounted, region_id: int, names: Dictionary
) -> Array[Dictionary]:
	var helps: Array[Dictionary] = []
	var best := -1
	var best_fit: int = game.fit(region_id)
	for neighbor: int in game.region_map.regions[region_id]["neighbors"]:
		var there: int = game.fit(neighbor)
		if _is_free(game, neighbor) and there > best_fit:
			best = neighbor
			best_fit = there
	if best >= 0:
		helps.append(
			_line(
				"Spread to %s." % TurnHint.region_name(game, best, names),
				"fit %d%% there" % best_fit,
				GOOD,
				{"region": best}
			)
		)
	return helps


static func _is_free(game: RefCounted, region_id: int) -> bool:
	return not game.populations.has(region_id) and game.rival_at(region_id) < 0


static func _section(id: String, title: String, lines: Array[Dictionary]) -> Dictionary:
	return {"id": id, "title": title, "lines": lines}


static func _line(text: String, why: String, kind: String, target: Dictionary) -> Dictionary:
	return {"text": text, "why": why, "kind": kind, "target": target}


## The danger of Remedies.for_species() first, then the event and the evolve hint.
static func _now_lines(
	game: RefCounted, names: Dictionary, danger: Dictionary
) -> Array[Dictionary]:
	var lines: Array[Dictionary] = []
	if not danger.is_empty():
		var remedy: Dictionary = danger["remedies"][0]
		lines.append(
			_line(
				TurnHint.danger_hint(game, danger, names),
				(
					"It costs %d EP, and you hold %d."
					% [game.cost(remedy["entry"]["id"]), game.evolution_points]
				),
				URGENT,
				{"trait": remedy["entry"]["id"]}
			)
		)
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
			changes.append({"region_id": region_id, "born": born, "died": died})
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
	var main := _main_cause(game, region_id)
	var cause: String = main["key"]
	var lost: int = main["count"]
	var why := (
		"%s %s, and %s were born."
		% [GameState.grouped(lost), _lost_to(game, cause), GameState.grouped(change["born"])]
	)
	if cause == GameState.DEATH_HUNGER:
		var fit: int = game.fit(region_id)
		why = (
			"At %d%% fit the land feeds %s, and %s live there. %s died of hunger."
			% [
				fit,
				GameState.grouped(GameState.food(fit)),
				GameState.grouped(game.populations.get(region_id, 0)),
				GameState.grouped(lost)
			]
		)
	var kind := URGENT if cause == GameState.DEATH_HUNGER else WARNING
	return _line("%s shrinks: %s." % [region, _words(game, cause)], why, kind, target)


## The biggest loss of decline.gd in the region, as {"key", "count"}; too few births when
## it has none. Old age is never one: births replace the old, as in ShrinkInfo.
static func _main_cause(game: RefCounted, region_id: int) -> Dictionary:
	var causes: Array[Dictionary] = game.decline.region_causes(region_id)
	return causes[0] if not causes.is_empty() else {"key": Decline.TOO_FEW_BIRTHS, "count": 0}


## A cause in a line's words: an event by its name, "Ice Age", any other cause in small
## letters, "too few births".
static func _words(game: RefCounted, key: String) -> String:
	var name := EndInfo.loss_name(game, key)
	return name if key.begins_with(Decline.EVENT_PREFIX) else name.to_lower()


## "lost to the Ice Age", "lost to predators", "lost on the way".
static func _lost_to(game: RefCounted, key: String) -> String:
	if key == GameState.DEATH_TRAVEL:
		return _words(game, key)
	if key == GameState.DEATH_LAND:
		return "lost to the harsh land"
	if key.begins_with(Decline.EVENT_PREFIX):
		return "lost to the %s" % _words(game, key)
	return "lost to %s" % _words(game, key)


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


## The better neighbour, then the traits of the danger, then the traits to unlock now that
## lift the fit most: each trait once, MAX_TRAIT_LINES of them in all.
static func _do_lines(game: RefCounted, names: Dictionary, danger: Dictionary) -> Array[Dictionary]:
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
	var named := {}
	for remedy: Dictionary in danger.get("remedies", []):
		if named.size() < MAX_TRAIT_LINES:
			named[remedy["entry"]["id"]] = true
			lines.append(_remedy_line(game, remedy, GOOD))
	for gain: Dictionary in _trait_gains(game):
		if named.size() >= MAX_TRAIT_LINES:
			break
		if not named.has(gain["entry"]["id"]):
			named[gain["entry"]["id"]] = true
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
