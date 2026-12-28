## The "What's happening?" page as data: the most urgent thing right now, a card for each
## land the species lives in with its danger and what would help, what is coming, and the
## way to the Spark of Mind. Every line comes from the game's real state. Plain data, so it
## is tested headless; HintPanel only draws it.
##
##   var page := Happening.page(game)
##   print(page["now"]["text"])  # "Quake hits Tundra in about 2,000 years. ..."
##   for land: Dictionary in page["lands"]:
##       print(land["header"], " / ", land["dangers"], " / ", land["help"].get("text", ""))
##   Happening.answer(game, 3)["title"]  # "Tundra: hunger", the page behind a land card
## A line is {"text", "why", "kind", "target"}. Its target is {} without a tap, {"region"}
## for an answer page, or {"trait", "biome"} for the tree on that trait in that group; a
## "trait" of "" opens the tree as Evolve does.
extends RefCounted

## The order of the land cards: shrinking, then in danger with no answer, then the rest.
enum LandRank { SHRINKING, UNANSWERED, OTHER }

const GameState := preload("res://src/game/game_state.gd")
const TurnHint := preload("res://src/game/turn_hint.gd")
const ThreeTrees := preload("res://src/evolution/three_trees.gd")
const GroupAnswers := preload("res://src/evolution/group_answers.gd")
const Records := preload("res://src/game/records.gd")
const Sparks := preload("res://src/game/sparks.gd")
const StatScore := preload("res://src/game/stat_score.gd")
const Niche := preload("res://src/game/niche.gd")
const TraitStats := preload("res://src/evolution/trait_stats.gd")
const HeldTraits := preload("res://src/evolution/held_traits.gd")
const Bond := preload("res://src/game/bond.gd")
const Decline := preload("res://src/game/decline.gd")
const EndInfo := preload("res://src/game/end_info.gd")
const Remedies := preload("res://src/game/remedies.gd")

const URGENT := "urgent"
const WARNING := "warning"
const GOOD := "good"
const INFO := "info"

const ANSWER_STATS := 3

## The capstone trait of chapter 1 that opens chapter 2, in research/concept.md.
const WAY_OUT_TRAIT := HeldTraits.SPARK_NAME
## The question of How it works whose row opens the Map guide; its answer is empty.
const MARKS_QUESTION := "What do the marks on the map mean?"
const DANGERS_QUESTION := "What are dangers and answers?"
const NOTHING := "Nothing needs doing now."
const GROWING := "growing"
const SHRINKING := "shrinking"
const STEADY := "steady"
const SPARK_NOW := "You can evolve the Spark of Mind."
const COST_WHY := "It costs %d EP, and you hold %d."
const FADE_WHY := "An answer fades once its danger has stayed away for %d skips."
const NO_ANSWER := "No answer yet."
const DANGER_OPEN := "Danger: %s. " + NO_ANSWER
const DANGER_ANSWERED := "Danger: %s. Answered by %s."
const HELPS_FOR := "%s would help · %d EP"
const HELPS_SAVE := "%s would help · needs %d more EP"
const HELPS_CLOSED := "%s would help, but it needs a free step on the %s tree."
const BETTER_NEXT_DOOR := "Better land next door: %s, fit %d%%"
const ANSWER_ROOM := "needs a free step on its tree"
## On the part trees a tree has one place for an answer per level of its height.
const ANSWER_ROOM_PARTS := "needs room on its tree: one place for each level of its height"


## The whole page, as {"now", "lands", "coming", "spark"}: "now" the one line of
## _now_line(), "lands" the cards of lands(), "coming" the lines of what is coming without
## the event that stands in "now", and "spark" the needs of the growth's spark_needs(), empty
## once the Spark is held.
static func page(game: RefCounted) -> Dictionary:
	var names := TurnHint.biome_names()
	# Once for the page: it plays the next skip for every trait it weighs.
	var danger := Remedies.for_species(game)
	var held := TurnHint.held_event(game)
	var shown_event: Dictionary = held.get("event", {}) if danger.is_empty() else {}
	var spark: Array[Dictionary] = []
	if not game.unlocked.has(HeldTraits.SPARK_ID):
		spark = game.three.growth.spark_needs(game.evolution_points)
	return {
		"now": _now_line(game, names, danger, held),
		"lands": lands(game, names),
		"coming": _coming_lines(game, names, shown_event),
		"spark": spark,
	}


## A card for each biome the species lives in, as {"biome", "name", "life", "trend",
## "header", "why", "dangers", "help", "region"}: "life" in all its hexes, "trend" GROWING,
## SHRINKING or STEADY from the births and deaths of the last step there, "why" its biggest
## cause while it shrinks, else "", "dangers" a line for each danger of the last skip,
## "help" a line or {}, and "region" its hex with the most life, whose answer a tap opens.
## Shrinking lands first, then those in danger with no answer, then the rest; within each,
## the most life first, then the biome id.
static func lands(game: RefCounted, names: Dictionary) -> Array[Dictionary]:
	var regions_of := {}
	for region_id: int in game.populations:
		var biome: String = game.region_map.regions[region_id]["biome"]
		if not regions_of.has(biome):
			regions_of[biome] = [] as Array[int]
		regions_of[biome].append(region_id)
	var cards: Array[Dictionary] = []
	for biome: String in game.three.held_biomes(game):
		cards.append(_land(game, biome, regions_of.get(biome, [] as Array[int]), names))
	cards.sort_custom(
		func(a: Dictionary, b: Dictionary) -> bool:
			if a["rank"] != b["rank"]:
				return a["rank"] < b["rank"]
			if a["life"] != b["life"]:
				return a["life"] > b["life"]
			return a["biome"] < b["biome"]
	)
	for card: Dictionary in cards:
		card.erase("rank")
	return cards


static func _land(
	game: RefCounted, biome: String, regions: Array[int], names: Dictionary
) -> Dictionary:
	regions.sort()
	var life := 0
	var change := 0
	var main := regions[0]
	for region_id: int in regions:
		var size: int = game.populations[region_id]
		life += size
		change += game.last_births.get(region_id, 0) - _died(game, region_id)
		if size > game.populations[main]:
			main = region_id
	var trend := GROWING if change > 0 else SHRINKING if change < 0 else STEADY
	var name: String = names.get(biome, biome)
	var dangers := _danger_lines(game, biome)
	var rank := LandRank.OTHER
	if trend == SHRINKING:
		rank = LandRank.SHRINKING
	elif dangers.any(func(line: String) -> bool: return line.ends_with(NO_ANSWER)):
		rank = LandRank.UNANSWERED
	return {
		"biome": biome,
		"name": name,
		"life": life,
		"trend": trend,
		"header": "%s · %s · %s" % [name, GameState.grouped(life), trend],
		"why": _shrink_why(game, regions, main, life) if trend == SHRINKING else "",
		"dangers": dangers,
		"help": _help(game, biome, main, trend == SHRINKING, names),
		"region": main,
		"rank": rank,
	}


static func _died(game: RefCounted, region_id: int) -> int:
	var died := 0
	for count: int in game.last_deaths.get(region_id, {}).values():
		died += count
	return died


## The biggest cause of loss over the land's hexes, in the words of a shrinking hex.
static func _shrink_why(game: RefCounted, regions: Array[int], main: int, life: int) -> String:
	var lost_by := {}
	var born := 0
	var fed := 0
	for region_id: int in regions:
		born += game.last_births.get(region_id, 0)
		fed += GameState.food(game.fit(region_id))
		for loss: Dictionary in game.decline.region_causes(region_id):
			lost_by[loss["key"]] = lost_by.get(loss["key"], 0) + loss["count"]
	var cause := Decline.TOO_FEW_BIRTHS
	var lost := 0
	for key: String in lost_by:
		if lost_by[key] > lost:
			cause = key
			lost = lost_by[key]
	if cause == GameState.DEATH_HUNGER:
		return (
			"At %d%% fit the land feeds %s, and %s live there. %s died of hunger."
			% [
				game.fit(main),
				GameState.grouped(fed),
				GameState.grouped(life),
				GameState.grouped(lost)
			]
		)
	return (
		"%s %s, and %s were born."
		% [GameState.grouped(lost), _lost_to(game, cause), GameState.grouped(born)]
	)


## A line for each danger present in the group, with every answer to it the group holds.
static func _danger_lines(game: RefCounted, biome: String) -> Array[String]:
	var lines: Array[String] = []
	for danger: String in Remedies.ThreeTreeGame.dangers_in(game.three, biome):
		var held: Array[String] = []
		for tree: Dictionary in ThreeTrees.trees():
			var level: int = game.three.groups.held_level(biome, danger, tree["id"])
			if level > 0:
				held.append(ThreeTrees.answer(danger, tree["id"], level)["name"])
		if held.is_empty():
			lines.append(DANGER_OPEN % danger)
		else:
			lines.append(DANGER_ANSWERED % [danger, _listed(held)])
	return lines


## "A", "A and B", "A, B and C".
static func _listed(items: Array[String]) -> String:
	if items.size() == 1:
		return items[0]
	return "%s and %s" % [", ".join(items.slice(0, -1)), items[-1]]


## The one line of what would help the land, or {}: the first remedy of its hex with the
## most life, else the cheapest open offer for a danger there, else, while it shrinks, a
## better free land next door; without any, the first closed offer and its reason, or on
## the part trees _parts_help().
static func _help(
	game: RefCounted, biome: String, main: int, shrinking: bool, names: Dictionary
) -> Dictionary:
	var remedies := Remedies.for_region(game, main)
	if not remedies.is_empty():
		var entry: Dictionary = remedies[0]["entry"]
		if remedies[0].has("way"):
			var way := Remedies.answer_line(remedies[0])
			return _line(way["text"], way["why"], GOOD, {"trait": entry["id"], "biome": biome})
		return _help_line(game, entry["id"], biome, entry["cost"], remedies[0]["short"])
	var present := Remedies.ThreeTreeGame.dangers_in(game.three, biome)
	var cheapest := {}
	var closed := {}
	for offer: Dictionary in game.three.groups.offers(biome):
		if not offer["open"]:
			if closed.is_empty():
				closed = offer
		elif present.has(offer["danger"]):
			if cheapest.is_empty() or offer["cost"] < cheapest["cost"]:
				cheapest = offer
	if not cheapest.is_empty():
		var short := maxi(int(cheapest["cost"]) - game.evolution_points, 0)
		return _help_line(game, cheapest["trait"], biome, cheapest["cost"], short)
	if shrinking:
		var next_door := _neighbor_helps(game, main, names)
		if not next_door.is_empty():
			var there: int = next_door[0]["target"]["region"]
			var text := (
				BETTER_NEXT_DOOR % [TurnHint.region_name(game, there, names), game.fit(there)]
			)
			return _line(text, "", GOOD, {"region": there})
	if Remedies.ThreeTreeGame.has_parts(game.three):
		return _parts_help(game, biome)
	if closed.is_empty():
		return {}
	var text := HELPS_CLOSED % [game.three.name_of(closed["trait"]), _tree_name(closed["tree"])]
	return _line(text, "", INFO, {})


## On the part trees, while the group cannot live in its land, what lets it live there
## by Remedies.helps(): an answer or trait to evolve, or the way to grow; else {}.
static func _parts_help(game: RefCounted, biome: String) -> Dictionary:
	if game.three.lives_in(game, biome):
		return {}
	var help := Remedies.helps(game, ThreeTrees.land(biome).get("live", []), biome)
	if help["ids"].is_empty():
		return {}
	var first: String = help["ids"][0]
	if help["way"]:
		var text := Remedies.way_text(help["names"]) + "."
		return _line(text, "", GOOD, {"trait": first, "biome": biome})
	var cost: int = game.three.cost(first)
	return _help_line(game, first, biome, cost, maxi(cost - game.evolution_points, 0))


static func _help_line(
	game: RefCounted, trait_id: String, biome: String, cost: int, short: int
) -> Dictionary:
	var trait_name: String = game.three.name_of(trait_id)
	var text := HELPS_FOR % [trait_name, cost]
	if short > 0:
		text = HELPS_SAVE % [trait_name, short]
	return _line(text, "", GOOD, {"trait": trait_id, "biome": biome})


static func _tree_name(tree_id: String) -> String:
	for tree: Dictionary in ThreeTrees.trees():
		if tree["id"] == tree_id:
			return tree["name"]
	return tree_id


## The questions of "How it works" in page order, as {"question", "answer"}: the rules in
## 2 or 3 short sentences, with the numbers of the code and of this game. The last one,
## MARKS_QUESTION, has no answer: its row opens the Map guide.
static func how_it_works(game: RefCounted) -> Array[Dictionary]:
	return [
		_question("What is EP and how do I get more?", _ep_answer(game)),
		_question("What does fit mean?", _fit_answer(game)),
		_question(DANGERS_QUESTION, _dangers_answer(game)),
		_question(
			"Why do regions shrink?",
			(
				(
					"Below %d%% fit the land cannot feed everyone, and the hungry die. "
					+ "Events, predators and rivals take their share too. In a land too "
					+ "harsh to raise young in, nobody is born, so the numbers there only fall."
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
					"Evolve the %s on the tree's Spark tab. %s For now it ends chapter 1 "
					+ "and opens your book: chapter 2, where your people build towns and leave "
					+ "the planet, comes later."
				)
				% [WAY_OUT_TRAIT, game.three.growth.spark_how()]
			)
		),
		_question(MARKS_QUESTION, ""),
	]


static func _dangers_answer(game: RefCounted) -> String:
	var room := ANSWER_ROOM_PARTS if Remedies.ThreeTreeGame.has_parts(game.three) else ANSWER_ROOM
	return (
		(
			"A danger, such as cold or hunters, opens gold branches on the tree for that land. "
			+ "An answer costs %d EP, or %d for its second level, and %s. Each level cuts the "
			+ "harm by %d%%. An answer fades once its danger has stayed away for %d skips."
		)
		% [
			GroupAnswers.LEVEL_COST[1],
			GroupAnswers.LEVEL_COST[2],
			room,
			GroupAnswers.HARM_PER_LEVEL,
			GroupAnswers.FADE_AFTER,
		]
	)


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
## as {"cause", "name", "count"}, biggest first. "helps" holds lines as _line() makes them.
static func answer(game: RefCounted, region_id: int) -> Dictionary:
	var names := TurnHint.biome_names()
	var deaths: Dictionary = game.last_deaths.get(region_id, {})
	var died := 0
	for count: int in deaths.values():
		died += count
	var change: int = game.last_births.get(region_id, 0) - died
	var helps := _remedy_helps(game, region_id)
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


## The traits of Remedies.for_region() while the region is in trouble, else none. A tap
## opens the tree on the trait in the region's group.
static func _remedy_helps(game: RefCounted, region_id: int) -> Array[Dictionary]:
	var helps: Array[Dictionary] = []
	var biome: String = game.region_map.regions[region_id]["biome"]
	for remedy: Dictionary in Remedies.for_region(game, region_id):
		var line := Remedies.answer_line(remedy)
		var target := {"trait": remedy["entry"]["id"], "biome": biome}
		helps.append(_line(line["text"], line["why"], GOOD, target))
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


static func _line(text: String, why: String, kind: String, target: Dictionary) -> Dictionary:
	return {"text": text, "why": why, "kind": kind, "target": target}


## The first that applies: the species in danger, an event on a held land, an answer that
## fades, the Spark to evolve, anything to evolve, else NOTHING. danger is
## Remedies.for_species() and held TurnHint.held_event().
static func _now_line(
	game: RefCounted, names: Dictionary, danger: Dictionary, held: Dictionary
) -> Dictionary:
	if not danger.is_empty():
		var remedy: Dictionary = danger["remedies"][0]["entry"]
		var remedy_id: String = remedy["id"]
		var biome: String = game.region_map.regions[danger["region_id"]]["biome"]
		return _line(
			TurnHint.danger_hint(game, danger, names),
			COST_WHY % [remedy["cost"], game.evolution_points],
			URGENT,
			{"trait": remedy_id, "biome": biome}
		)
	if not held.is_empty():
		return _line(
			TurnHint.event_hint(game, names),
			(
				"It strikes in about %s."
				% GameState.years_text(held["event"]["start_turn"] - game.turn)
			),
			URGENT,
			{"region": held["region_id"]}
		)
	var fading := TurnHint.fading_answer(game)
	if not fading.is_empty():
		var land: String = names.get(fading["biome"], fading["biome"])
		return _line(
			TurnHint.FADING_TEXT % [game.three.name_of(fading["trait"]), land],
			FADE_WHY % GroupAnswers.FADE_AFTER,
			WARNING,
			{"trait": fading["trait"], "biome": fading["biome"]}
		)
	if game.three.can_unlock(game, HeldTraits.SPARK_ID, Remedies.ThreeTreeGame.NO_BIOME) == "":
		var why := COST_WHY % [game.three.cost(HeldTraits.SPARK_ID), game.evolution_points]
		return _line(SPARK_NOW, why, GOOD, {"trait": HeldTraits.SPARK_ID})
	var evolve := TurnHint.evolve_hint(game)
	if not evolve.is_empty():
		return _line(evolve, "You hold %d EP." % game.evolution_points, GOOD, {"trait": ""})
	return _line(NOTHING, "", INFO, {})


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


## Every announced event on a held region but shown_event, which Right now names already,
## then every rival next to a held region.
static func _coming_lines(
	game: RefCounted, names: Dictionary, shown_event: Dictionary
) -> Array[Dictionary]:
	var lines: Array[Dictionary] = []
	for event: Dictionary in game.upcoming(GameState.ANNOUNCE_TURNS):
		if event == shown_event:
			continue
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
