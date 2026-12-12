# gdlint: disable=max-public-methods
# One object the screens read and act on; splitting it would scatter its rules.
## One game of chapter 1: the world from a seed, and the species' populations on the
## region map, which are born and die each turn. Plain data, no nodes, and every draw,
## such as a season, comes from the world seed, so the same game and the same choices
## always give the same state.
##
##   var game := GameState.new_game(42, true)
##   if game.pending_choice != GameState.NO_CHOICE:
##       game.stay()
##   game.end_turn()
extends RefCounted

## Where a trait of the tree stands for the species; see node_state().
enum NodeState { UNLOCKED, CAN_UNLOCK, LOCKED, CLOSED, NEEDS_REGION }

const Planet := preload("res://src/world/planet.gd")
const PlanetGenerator := preload("res://src/world/planet_generator.gd")
const RegionMap := preload("res://src/world/region_map.gd")
const ChemistryPicker := preload("res://src/evolution/chemistry_picker.gd")
const TraitPicker := preload("res://src/evolution/trait_picker.gd")
const Conditions := preload("res://src/evolution/conditions.gd")
const SkillTree := preload("res://src/evolution/skill_tree.gd")
const BiomeCatalog := preload("res://src/world/biome_catalog.gd")
const EventCatalog := preload("res://src/world/event_catalog.gd")
const EventSchedule := preload("res://src/world/event_schedule.gd")
const Narration := preload("res://src/story/narration.gd")
const TraitLands := preload("res://src/story/trait_lands.gd")
const SeedRng := preload("res://src/core/seed_rng.gd")
const PredatorMap := preload("res://src/world/predator_map.gd")
const RivalGenerator := preload("res://src/world/rival_generator.gd")
const SpeciesName := preload("res://src/world/species_name.gd")
const RivalTurn := preload("res://src/game/rival_turn.gd")
const SkipEnd := preload("res://src/game/skip_end.gd")
const RivalContact := preload("res://src/game/rival_contact.gd")
const Mutation := preload("res://src/game/mutation.gd")
const TraitDrift := preload("res://src/game/trait_drift.gd")
const TraitEffects := preload("res://src/evolution/trait_effects.gd")
const StoryTiming := preload("res://src/game/story_timing.gd")
const TreeIndex := preload("res://src/evolution/tree_index.gd")
const Bond := preload("res://src/game/bond.gd")
const StatScore := preload("res://src/game/stat_score.gd")
const SituationFit := preload("res://src/game/situation_fit.gd")
const Niche := preload("res://src/game/niche.gd")
const Lifespan := preload("res://src/game/lifespan.gd")
const RivalTies := preload("res://src/game/rival_ties.gd")
const POINTS_REQUIREMENT := "points"

# First guesses, to tune by play.
## The years one skip of chapter 1 covers. Inside the code a skip is a turn; the player
## only ever sees years.
const SKIP_YEARS := 1000
## How many times the population rules run in one skip, so the numbers change during
## the stretch and the map can play it out. The rates below are per skip, and each step
## takes its share of them, see PopulationScale.step_share(). Births and deaths of age go
## by generations instead, see lifespan.gd.
const SKIP_STEPS := 4
const PopulationScale := preload("res://src/core/population_scale.gd")
const START_POPULATION := 10 * PopulationScale.POPULATION_SCALE
const MAX_POPULATION := 100 * PopulationScale.POPULATION_SCALE
## Where the species and a rival neighbour both live, each grows up to this many.
const SHARED_MAX_POPULATION := 75 * PopulationScale.POPULATION_SCALE
const FIT_MAX := 100
## Below this fit a population lives under pressure and earns pressure points.
const GROWTH_FIT := 50
## The growth score, StatScore.score(), that gives FIT_MAX. Fit scales with it and stops
## at FIT_MAX. Set so a new species of seed 42 fits its start region near GROWTH_FIT.
const FIT_REFERENCE := 160
## A region of full fit feeds this many; see food().
const FOOD_AT_FULL_FIT := 80 * PopulationScale.POPULATION_SCALE
## Growth per generation, in percent of the population, in a region of full fit and an
## average season. It scales with the fit, less LOSS_PERCENT.
const GROWTH_PERCENT_AT_FULL_FIT := 40
## Taken off the growth of every generation, so land the species barely fits shrinks it.
const LOSS_PERCENT := 10
## The season swings growth between these percents of their average, per region and step.
const SEASON_MIN_PERCENT := 50
const SEASON_MAX_PERCENT := 150
## Deaths of hunger per turn, in percent of those above what the region feeds. Split over
## the steps of a skip, a boom that overshoots shrinks back toward the food line.
const HUNGER_DEATH_PERCENT := 150
## Hunger kills at most this percent a turn: where food is gone, a few turns remain to act.
const HUNGER_MAX_PERCENT := 60
## Deaths per turn, in percent of the population, for each planet event that hits the region.
const EVENT_DEATH_PERCENT := 10
## Off each generation's growth for each event in the region; tools/measure_deaths.gd tunes it.
const EVENT_BIRTH_CUT_PERCENT := 27
## The causes of death in last_deaths.
const DEATH_AGE := "age"
const DEATH_HUNGER := "hunger"
const DEATH_EVENTS := "events"
const DEATH_PREDATORS := "predators"
const DEATH_RIVALS := "rivals"
const DEATH_TRAVEL := "travel"
## The chance, in percent, that a rival spreads on a turn.
const RIVAL_SPREAD_PERCENT := 50
## rival_at() of a region no rival holds.
const NO_RIVAL := -1
## Each predator in a region eats this percent of the species there a turn.
const PREDATOR_EAT_PERCENT := 3
## Each protecting trait the species has takes this percent off what predators eat.
const PROTECTION_PERCENT := 50
## Predators eat at most this percent of a population a turn.
const PREDATOR_MAX_SHARE := 60
## A predator is born for every this many of the species the predators of a region ate.
const PREY_PER_PREDATOR_BIRTH := 2 * PopulationScale.POPULATION_SCALE
## Predators that starve each turn, in percent of their number, rounded up.
const PREDATOR_DEATH_PERCENT := 25
## A region of predators never drops below this many, nor goes above PREDATOR_MAX: they
## live on other prey too, and wait for the species.
const PREDATOR_MIN := 1
const PREDATOR_MAX := 20
## Each turn adds BASE_POINTS plus one point for each region held as a base.
const BASE_POINTS := 2
## Each turn, a population below GROWTH_FIT that survives its loss adds
## size * (GROWTH_FIT - fit) / 100 / PRESSURE_DIVISOR / POPULATION_SCALE pressure points.
const PRESSURE_DIVISOR := 3
## A region needs at least this population to send half of it to a neighbor.
const SPREAD_MIN_POPULATION := 4 * PopulationScale.POPULATION_SCALE
## Tier → base price of a trait of that tier: what its first TIER_FREE_COUNT traits cost.
const TIER_COSTS := {1: 5, 2: 10, 3: 20}
## Evolution points of a new game: the price of a tier 1 trait, so the first act is a choice.
const START_POINTS: int = TIER_COSTS[1]
## How many traits of a tier cost only its base price, so the start is quick.
const TIER_FREE_COUNT := 3
## Tier → how much more each further trait of that tier costs than the one before, so a
## large species with a high income still has to choose.
const TIER_STEP_COSTS := {1: 2, 2: 4, 3: 8}
## Turns of planet events new_game() schedules.
const SCHEDULE_TURNS := 200
## How many turns before its start the player learns of an event.
const ANNOUNCE_TURNS := 3
## Evolution points of each region an event hit that still has a population at its end.
const EVENT_SURVIVAL_POINTS := 4
## The kinds of history entries.
const HISTORY_EVENT := "event"
const HISTORY_REGION := "region"
const HISTORY_ACTION := "action"
const HISTORY_EVOLVE := "evolve"
const HISTORY_POINTS := "points"
## Where an entry of last_step_points came from.
const POINTS_BASE := SkipEnd.POINTS_BASE
const POINTS_PRESSURE := SkipEnd.POINTS_PRESSURE
const POINTS_EVENT := SkipEnd.POINTS_EVENT
const POINTS_TRAIT := SkipEnd.POINTS_TRAIT
## The region of a history entry that is not about one region.
const NO_REGION := -1
## pending_choice when no choice waits for the player.
const NO_CHOICE := -1
## The answers to an event's choice, as choices stores them.
const FLED := "fled"
const STAYED := "stayed"

var world_seed: int
var mild: bool
var planet: Planet
var region_map: RefCounted
var chemistry: Dictionary
## This game's skill tree, in catalog order.
var tree: Array = []
var tree_index: RefCounted = TreeIndex.new()
## Ids of the traits the species has: the starting ones first, then in unlock order.
var unlocked: Array[String] = []
var starting_count: int = 0
var turn: int = 1
var evolution_points: int = 0
## What the last end_turn() added, so the player can learn the rule.
var last_base_points: int = 0
var last_regions_held: int = 0
var last_pressure_points: int = 0
var last_survival_points: int = 0
var last_trait_points: int = 0
## The payments of the last inner step, {"region": int, "amount": int, "source": POINTS_},
## region NO_REGION for points of no region.
var last_step_points: Array[Dictionary] = []
## total_population() after the last end_turn() minus that before it.
var last_population_change: int = 0
## Region id → births in the last end_turn(), for each region that had a population.
var last_births: Dictionary = {}
## Region id → {cause: deaths} in the last end_turn(), one entry for each DEATH_ cause,
## for each region that had a population, also one that died out.
var last_deaths: Dictionary = {}
## Region id → the species' deaths on the way of a spread or move since the last skip.
var travel_deaths: Dictionary = {}
## The populations after each inner step of the last end_turn(), SKIP_STEPS of them in
## order, so the map can play the skip out. The last one equals populations before any
## move or spread.
var last_steps: Array[Dictionary] = []
## The planet events of event_schedule.gd, in start order.
var events: Array = []
## Event id → that event's entry in data/events.json, with its name, description and
## level dial modifiers.
var event_types: Dictionary = {}
## Region id → population size.
var populations: Dictionary = {}
## Region id → {"kind": String, "count": int}, for each region with predators.
var predators: Dictionary = {}
## Predator kind id → that kind's entry in data/predators.json.
var predator_kinds: Dictionary = {}
## What happened, oldest first, for the player to look back on. Each entry is
## {"turn": int, "kind": String, "text": String, "region": int}, kind one of the HISTORY_
## constants, region NO_REGION when the entry is not about one region.
var history: Array[Dictionary] = []
## The narrator's threads, and the last passage it told, as Narration.tell() returns it.
## A passage comes after a moment and now and then, see story_timing.gd, so a skip can
## tell several or none. Every passage is in narration.record.
var narration: RefCounted
var last_story: Array[Dictionary] = []
var story := StoryTiming.new()
## The index in events of the announced event whose choice waits for the player: flee()
## or stay(). At most one opens a turn: the first event announced on it that hits a
## region the species holds.
var pending_choice: int = NO_CHOICE
## Event index → FLED or STAYED, the answers the player gave.
var choices: Dictionary = {}
## The region where life began, the only one open before a trait opens more.
var start_region: int = 0
## Biome id → the ids of the traits that open its regions, from data/biomes.json.
var opened_by: Dictionary = {}
## Biome id → stat id → its weight in that land, from data/biomes.json.
var land_weights: Dictionary = {}
## The native rival species, as RivalGenerator.generate() makes them. Their populations
## change each turn by the species' rules. A region holds at most one rival, and the species
## lives beside it only when they are neighbours, see niche.gd.
var rivals: Array[Dictionary] = []
## The name of the player's species, as SpeciesName.of() makes it.
var species_name: String = ""
## The choice of a rival met, fight or move away, and every fight with the rivals.
var contact: RefCounted = RivalContact.new()
## The trait a skip offers now and then: keep it or let it go.
var mutation: RefCounted = Mutation.new()
var drift: RefCounted = TraitDrift.new()
var bond: RefCounted = Bond.new()
var ties: RefCounted = RivalTies.new()
## Region id → the name of its biome, for the history texts.
var _region_names: Dictionary = {}
## Biome id → its name.
var _biome_names_by_id: Dictionary = {}
## total_population() when the running skip started, for last_population_change.
var _total_before_skip: int = 0


static func new_game(seed_value: int, is_mild: bool) -> RefCounted:
	var game: RefCounted = load("res://src/game/game_state.gd").new()
	game.world_seed = seed_value
	game.mild = is_mild
	game.planet = PlanetGenerator.generate(seed_value, is_mild)
	game.region_map = RegionMap.generate(seed_value, game.planet)
	game.chemistry = ChemistryPicker.chemistry(seed_value, game.planet)
	game.tree = SkillTree.build(seed_value, game.planet, game.region_map)
	for entry: Dictionary in TraitPicker.starting_traits(game.tree):
		game.unlocked.append(entry["id"])
	game.starting_count = game.unlocked.size()
	game.evolution_points = START_POINTS
	game.start_region = RegionMap.start_region(seed_value, game.planet, game.region_map)
	game.populations[game.start_region] = START_POPULATION
	var kinds := PredatorMap.load_kinds(PredatorMap.DEFAULT_PATH)
	for kind: Dictionary in kinds:
		game.predator_kinds[kind["id"]] = kind
	game.predators = PredatorMap.place(seed_value, game.region_map, game.start_region, kinds)
	game.events = EventSchedule.schedule(seed_value, game.planet, game.region_map, SCHEDULE_TURNS)
	for event: Dictionary in EventCatalog.load_file(EventCatalog.DEFAULT_PATH).events:
		game.event_types[event["id"]] = event
	for biome: Dictionary in BiomeCatalog.load_file(BiomeCatalog.DEFAULT_PATH).biomes:
		game._biome_names_by_id[biome["id"]] = biome["name"]
		game.opened_by[biome["id"]] = biome["opened_by"]
		game.land_weights[biome["id"]] = biome.get("weights", {})
	for region: Dictionary in game.region_map.regions:
		game._region_names[region["id"]] = game.biome_name(region["biome"])
	game.rivals = RivalGenerator.generate(
		seed_value, game.tree, game.region_map, game.start_region, game.opened_by
	)
	var rival_names: Array[String] = []
	for rival: Dictionary in game.rivals:
		rival_names.append(rival["name"])
	game.species_name = SpeciesName.of(seed_value, rival_names)
	var announced: Array = game.upcoming(ANNOUNCE_TURNS)
	for event: Dictionary in announced:
		game._log_announcement(event)
	game._open_choice(announced)
	game.contact.open(game)
	game.narration = Narration.create(game, GROWTH_FIT, ANNOUNCE_TURNS)
	# An event can be announced before the first turn, and its choice must show then.
	game.story.tell(game, game.turn)
	return game


## One skip of SKIP_YEARS, in SKIP_STEPS inner steps. A choice still waiting is answered
## with stay(). The map screen holds the clock until the player picks.
## game_clock.gd runs the same parts one at a time, on real time.
func end_turn() -> void:
	start_skip()
	for step: int in SKIP_STEPS:
		run_step(step)
	finish_skip()


func start_skip() -> void:
	if pending_choice != NO_CHOICE:
		stay()
	# Before the steps, so the skip's passages tell a drift before it can be evolved back.
	drift.count_skip(self)
	_total_before_skip = total_population()
	last_births = {}
	last_deaths = {}
	# Before the rivals' turns, so a turn to competitors is told before the fight it starts.
	ties.check(self)
	# Before the species' own births and deaths, so a region lost in a fight has none.
	for index: int in rivals.size():
		RivalTurn.play(self, index)
	last_steps = []
	SkipEnd.clear_points(self)


func run_step(step: int) -> void:
	_live_step(step)
	SkipEnd.pay_step(self, step)
	last_steps.append(populations.duplicate())
	story.after_step(self, step)


func finish_skip() -> void:
	RivalTurn.count_fight_deaths(self)
	SituationFit.count_travel_deaths(self)
	bond.count_turn(self)
	ties.check(self)
	SkipEnd.feed_predators(self)
	last_population_change = total_population() - _total_before_skip
	last_regions_held = populations.size()
	var gained := last_base_points + last_pressure_points + last_survival_points + last_trait_points
	_log_turn_end(gained)
	turn += 1
	_log_turn_start()
	_open_choice(
		events.filter(
			func(event: Dictionary) -> bool: return event["start_turn"] == turn + ANNOUNCE_TURNS
		)
	)
	contact.open(self)
	mutation.open(self)
	story.check(self, turn - 1)


## One inner step of a skip: each population is born and dies once by the rules above.
## The births and deaths add up in last_births and last_deaths.
func _live_step(step: int) -> void:
	var stats := Bond.species_stats(self)
	for region_id: int in populations.keys():
		var size: int = populations[region_id]
		var region_fit := fit(region_id)
		var change := _next_size(region_id, size, region_fit, unlocked, stats, step, cap(region_id))
		last_births[region_id] = last_births.get(region_id, 0) + change["births"]
		story.count_births(region_id, change["births"])
		var deaths: Dictionary = change["deaths"]
		var counted: Dictionary = last_deaths.get(region_id, {})
		for cause: String in deaths:
			counted[cause] = counted.get(cause, 0) + deaths[cause]
			story.count_deaths(region_id, cause, deaths[cause])
		last_deaths[region_id] = counted
		var next: int = change["next"]
		if next <= 0:
			populations.erase(region_id)
			_log(HISTORY_REGION, "Lost %s" % _region_names[region_id], region_id)
			continue
		populations[region_id] = next


## A region's population after one inner step by the species' rules, as
## {"births": int, "deaths": {cause: int}, "next": int}, next at most most. Rivals live by
## the same rules, each with its own trait ids and their stats with bonds, which also give
## its lifespan in years.
func _next_size(
	region_id: int,
	size: int,
	region_fit: int,
	traits: Array,
	stats: Dictionary,
	step: int,
	most: int
) -> Dictionary:
	var years := Lifespan.years(stats)
	var cut := SituationFit.birth_cut(self, region_id)
	var renewal := _renewal(size, region_fit, _season_percent(region_id, step), years, step, cut)
	var births: int = renewal["births"]
	var deaths := _deaths(region_id, size, region_fit, traits, stats, step)
	deaths[DEATH_AGE] = renewal["age"]
	var next := size + births
	# Each cause takes from those still alive, so the counts add up to the loss.
	for cause: String in deaths:
		deaths[cause] = mini(deaths[cause], next)
		next -= deaths[cause]
	return {"births": births, "deaths": deaths, "next": mini(next, most)}


## The most the species can number in the region: fewer where a rival lives beside it.
func cap(region_id: int) -> int:
	return SHARED_MAX_POPULATION if rival_at(region_id) != NO_RIVAL else MAX_POPULATION


## The index in rivals of the rival that holds the region, or NO_RIVAL.
func rival_at(region_id: int) -> int:
	for index: int in rivals.size():
		if rivals[index]["populations"].has(region_id):
			return index
	return NO_RIVAL


## The rival's traits as tree entries, in its order. Only those in this game's tree count,
## as in _trait_names().
func rival_traits(index: int) -> Array:
	var entries: Array = rivals[index]["traits"].map(
		func(id: String) -> Dictionary: return _tree_entry(id)
	)
	return entries.filter(func(entry: Dictionary) -> bool: return not entry.is_empty())


## fit() for the rival's traits.
func rival_fit(index: int, region_id: int) -> int:
	var stats := Bond.rival_stats(self, index)
	return SituationFit.growth(self, rival_traits(index), stats, region_id)


## Answers the waiting choice with flight: each population in a region the event hits
## moves, as move() does but at no cost, into its neighbor with the best fit that the
## event does not hit, as _refuge() picks it, and what does not fit there into the next
## one. Returns false and changes nothing when can_flee() says no.
func flee() -> bool:
	if not can_flee():
		return false
	var event: Dictionary = events[pending_choice]
	var main_refuge := NO_REGION
	var main_source := NO_REGION
	var most_moved := -1
	var left: Array[String] = []
	for region_id: int in event["regions"]:
		if populations.has(region_id):
			left.append("the %s" % _region_names[region_id])
		# A refuge that fills up sends the rest on to the next one, so only those for whom
		# no neighbor has room stay in the path.
		while populations.has(region_id) and _refuge(region_id, event) != NO_REGION:
			var refuge := _refuge(region_id, event)
			var moved := _relocate(region_id, refuge)
			var text := (
				"Fled the %s to %s: %s went"
				% [_event_name(event), _region_names[refuge], grouped(moved)]
			)
			_log(HISTORY_ACTION, text, refuge)
			if moved > most_moved:
				main_refuge = refuge
				main_source = region_id
				most_moved = moved
	# The book names the refuge most of them reached: without it, a flight followed by a
	# line on the region they left reads as a walk back into danger. A refuge with the name
	# of the land they left would read as a flight into the event, so that one goes unnamed.
	# "where" is the land they left, which the book counts as left, as after a gone beat.
	var slots := {
		"event": _event_name(event).to_lower(), "where": "the %s" % _region_names[main_source]
	}
	if _region_names[main_refuge] == _region_names[main_source]:
		narration.note_choice(self, "flee_nearby", slots)
	else:
		slots["region"] = _region_names[main_refuge]
		narration.note_choice(self, "flee", slots, {"to": main_refuge})
	# Every land they fled counts as left, though "where" names only one.
	for where: String in left:
		narration.note_left(where)
	_answer(FLED)
	story.after_action(self)
	return true


## A choice waits, some population is in the event's path, and the neighbors out of it
## have room for all of them, so a flight never leaves some behind.
func can_flee() -> bool:
	if pending_choice == NO_CHOICE:
		return false
	if not _someone_in_path():
		return false
	return _room_for_all(events[pending_choice])


## Answers the waiting choice by staying: nothing changes, and the event strikes as
## announced. Returns false when no choice waits.
func stay() -> bool:
	if pending_choice == NO_CHOICE:
		return false
	# With nobody in the path there is nothing to face, so neither the history nor the book
	# may say they stayed.
	if _someone_in_path():
		var event_name := _event_name(events[pending_choice])
		_log(HISTORY_ACTION, "Stayed for the %s" % event_name)
		narration.note_choice(self, "stay", {"event": event_name.to_lower()})
	_answer(STAYED)
	story.after_action(self)
	return true


func _someone_in_path() -> bool:
	var event: Dictionary = events[pending_choice]
	return event["regions"].any(func(id: int) -> bool: return populations.has(id))


## Moves half of from_id's population, rounded down, into the neighbor to_id, for no
## evolution points. Into a competitor's region the half fights for it, by FightRule.
## Returns false and changes nothing when can_spread() says no.
func spread(from_id: int, to_id: int) -> bool:
	if not can_spread(from_id, to_id):
		return false
	if Niche.competitor_at(self, to_id):
		RivalTurn.species_attack(self, from_id, to_id)
		story.after_action(self)
		return true
	narration.note_choice(self, "spread", {"region": _region_names[to_id]}, {"to": to_id})
	var moving: int = PopulationScale.round_down(populations[from_id] / 2.0)
	var died := SituationFit.travel(self, from_id, to_id, moving, StatScore.SPREAD)
	_log(
		HISTORY_ACTION, SituationFit.told(self, "Spread", _region_names[to_id], moving, died), to_id
	)
	story.after_action(self)
	return true


func can_spread(from_id: int, to_id: int) -> bool:
	return (
		populations.get(from_id, 0) >= SPREAD_MIN_POPULATION
		and region_map.regions[from_id]["neighbors"].has(to_id)
		and is_open(to_id)
	)


## Moves the whole population of from_id into the neighbor to_id, up to cap()
## there, for no evolution points. What does not fit stays behind. Returns false and changes
## nothing when can_move() says no.
func move(from_id: int, to_id: int) -> bool:
	if not can_move(from_id, to_id):
		return false
	narration.note_choice(self, "move", {"region": _region_names[to_id]}, {"to": to_id})
	var moving := mini(populations[from_id], _room_in(to_id))
	var died := SituationFit.travel(self, from_id, to_id, moving, StatScore.MOVE)
	_log(
		HISTORY_ACTION, SituationFit.told(self, "Moved", _region_names[to_id], moving, died), to_id
	)
	story.after_action(self)
	return true


## A move into a full region would move nobody, so it is refused. A competitor's region
## is taken by a spread, not a move.
func can_move(from_id: int, to_id: int) -> bool:
	return (
		populations.get(from_id, 0) > 0
		and _room_in(to_id) > 0
		and not Niche.competitor_at(self, to_id)
		and region_map.regions[from_id]["neighbors"].has(to_id)
		and is_open(to_id)
	)


## The species may enter the region: it is the region where life began, or the species has
## a trait that opens the region's biome.
func is_open(region_id: int) -> bool:
	if region_id == start_region:
		return true
	var biome: String = region_map.regions[region_id]["biome"]
	return unlocked.any(tree_index.opens.bind(biome, tree, opened_by))


## Names of the traits of this game's tree that open the region's biome, in tree order.
func openers_of(region_id: int) -> Array[String]:
	var openers := TraitEffects.openers(tree, opened_by, region_map.regions[region_id]["biome"])
	var names: Array[String] = []
	for entry: Dictionary in tree:
		if openers.has(entry["id"]):
			names.append(entry["name"])
	return names


## Names of the biomes on this map, still closed to the species, that the trait would
## open, in catalog order.
func opens_ground(trait_id: String) -> Array[String]:
	var on_map := {}
	for region: Dictionary in region_map.regions:
		if not is_open(region["id"]):
			on_map[region["biome"]] = true
	var names: Array[String] = []
	for biome_id: String in opened_by:
		if on_map.has(biome_id) and tree_index.opens(trait_id, biome_id, tree, opened_by):
			names.append(biome_name(biome_id))
	return names


## "" when the species can unlock the trait now, or else the reason it cannot, for the
## player to read: the first unmet line of requirements().
func can_unlock(trait_id: String) -> String:
	var entry := _tree_entry(trait_id)
	if entry.is_empty():
		return "This trait is not in this world's skill tree."
	if unlocked.has(trait_id):
		return "%s is already unlocked." % entry["name"]
	for requirement: Dictionary in requirements(trait_id):
		if not requirement["met"]:
			return requirement["text"]
	return ""


## Every requirement of the trait as {"text": String, "met": bool}, in the order parents,
## region, points (marked POINTS_REQUIREMENT); a trait closed for good has only that line.
func requirements(trait_id: String) -> Array:
	var entry := _tree_entry(trait_id)
	for other: String in entry.get("excludes", []):
		if unlocked.has(other):
			return [_requirement("Closed for good by %s" % _tree_entry(other)["name"], false)]
	var lines: Array = []
	var parents: Array = entry.get("after", [])
	if not parents.is_empty():
		var has_parent := parents.any(func(id: String) -> bool: return unlocked.has(id))
		lines.append(_requirement("After one of: %s" % _trait_names(parents), has_parent))
	var biomes: Array = entry.get("needs_region", [])
	if not biomes.is_empty():
		var region_text := "Live in a region of: %s" % _biome_names(biomes)
		lines.append(_requirement(region_text, _lives_in_any(biomes)))
	var price := cost(trait_id)
	var points_text := "Costs %d evolution points (you have %d)" % [price, evolution_points]
	var points_line := _requirement(points_text, evolution_points >= price)
	lines.append(points_line.merged({POINTS_REQUIREMENT: true}))
	return lines


## Names of the traits, neither unlocked nor closed, whose region requirement a region of
## this biome meets, so the player knows where to go for them.
func traits_evolvable_in(biome_id: String) -> Array[String]:
	var names: Array[String] = []
	for entry: Dictionary in tree:
		var state := node_state(entry["id"])
		if state == NodeState.UNLOCKED or state == NodeState.CLOSED:
			continue
		if entry.get("needs_region", []).has(biome_id):
			names.append(entry["name"])
	return names


## Evolution points to unlock the trait now: its tier's base price, plus its tier's step for
## every trait of that tier the species holds beyond the first TIER_FREE_COUNT - 1. Starting
## traits do not count; kept mutations do, and a trait lost by drift or shedding no longer does.
func cost(trait_id: String) -> int:
	var tier := int(_tree_entry(trait_id)["tier"])
	var in_tier := func(id: String) -> bool: return int(_tree_entry(id)["tier"]) == tier
	var held := unlocked.slice(starting_count).filter(in_tier).size()
	return TIER_COSTS[tier] + maxi(0, held - TIER_FREE_COUNT + 1) * TIER_STEP_COSTS[tier]


## Pays cost() and adds the trait, or returns false when can_unlock() gives a reason.
func unlock(trait_id: String) -> bool:
	if can_unlock(trait_id) != "":
		return false
	var price := cost(trait_id)
	var why: Dictionary = preload("res://src/story/unlock_reasons.gd").of(self, trait_id)
	var slots := {"trait": _tree_entry(trait_id)["name"], "lands": TraitLands.told(self, trait_id)}
	evolution_points -= price
	unlocked.append(trait_id)
	_log(HISTORY_EVOLVE, "Unlocked %s for %d EP" % [slots["trait"], price])
	narration.note_choice(self, "unlock", slots, {"why": why, "id": trait_id})
	story.after_action(self)
	return true


## Where the trait stands for the species, for the skill tree screen to draw.
func node_state(trait_id: String) -> NodeState:
	if unlocked.has(trait_id):
		return NodeState.UNLOCKED
	var entry := _tree_entry(trait_id)
	if entry.get("excludes", []).any(func(id: String) -> bool: return unlocked.has(id)):
		return NodeState.CLOSED
	var biomes: Array = entry.get("needs_region", [])
	if not biomes.is_empty() and not _lives_in_any(biomes):
		return NodeState.NEEDS_REGION
	if can_unlock(trait_id) == "":
		return NodeState.CAN_UNLOCK
	return NodeState.LOCKED


## Names of the traits in this tree that unlocking trait_id would close for good.
func closes(trait_id: String) -> Array[String]:
	var names: Array[String] = []
	for id: String in _tree_entry(trait_id).get("excludes", []):
		var other := _tree_entry(id)
		if not other.is_empty():
			names.append(other["name"])
	return names


## The unlocked traits as tree entries, in unlock order.
func species_traits() -> Array:
	return unlocked.map(func(id: String) -> Dictionary: return _tree_entry(id))


## How well the species grows in the region, from 0 to FIT_MAX: its growth score there,
## by StatScore, scaled by FIT_REFERENCE. A species with no traits fits nowhere.
func fit(region_id: int) -> int:
	return SituationFit.growth(self, species_traits(), Bond.species_stats(self), region_id)


## The stat weights of the region's land.
func weights_of(region_id: int) -> Dictionary:
	return land_weights.get(region_map.regions[region_id]["biome"], {})


## The region's dials with the modifiers of every event that hits it this turn added.
## The modifiers are summed before the clamp to Planet.LEVEL_MIN..LEVEL_MAX, so two
## events on one dial add up.
func dials(region_id: int) -> Dictionary:
	return _dials_with(region_id, active_at(turn))


## dials() with the modifiers of only those events in hitting that hit the region.
func _dials_with(region_id: int, hitting: Array) -> Dictionary:
	var region_dials: Dictionary = region_map.regions[region_id]["dials"].duplicate(true)
	for event: Dictionary in hitting:
		if not event["regions"].has(region_id):
			continue
		var modifiers: Dictionary = event_types[event["event_id"]]["modifiers"]
		for dial: String in modifiers:
			region_dials[dial] = int(region_dials[dial]) + int(modifiers[dial])
	for dial: String in Planet.LEVEL_DIALS:
		region_dials[dial] = clampi(region_dials[dial], Planet.LEVEL_MIN, Planet.LEVEL_MAX)
	return region_dials


## The events, with their regions, that start after this turn and at most turns_ahead
## turns from now, in start order.
func upcoming(turns_ahead: int) -> Array:
	return events.filter(
		func(event: Dictionary) -> bool:
			return turn < event["start_turn"] and event["start_turn"] <= turn + turns_ahead
	)


## The events that strike on turn_number, in start order.
func active_at(turn_number: int) -> Array:
	return events.filter(
		func(event: Dictionary) -> bool:
			return event["start_turn"] <= turn_number and turn_number <= event["end_turn"]
	)


func total_population() -> int:
	var total := 0
	for size: int in populations.values():
		total += size
	return total


## What end_turn() did on this turn: the events that ended, the survivors' points and
## the points gained in all.
func _log_turn_end(gained: int) -> void:
	for event: Dictionary in events:
		if event["end_turn"] == turn:
			_log(HISTORY_EVENT, "%s ends" % _event_name(event))
	if last_survival_points > 0:
		_log(HISTORY_EVENT, "Survivors: +%d EP" % last_survival_points)
	var text := "+%d EP: %d base, %d pressure" % [gained, last_base_points, last_pressure_points]
	if last_survival_points > 0:
		text += ", %d survivors" % last_survival_points
	_log(HISTORY_POINTS, text)


## The events that strike from this turn on, and those announced on it. A global event
## gets one entry, a regional one an entry for each region it hits.
func _log_turn_start() -> void:
	for event: Dictionary in events:
		if event["start_turn"] == turn + ANNOUNCE_TURNS:
			_log_announcement(event)
		if event["start_turn"] != turn:
			continue
		if event_types[event["event_id"]]["scope"] == EventCatalog.GLOBAL:
			_log(HISTORY_EVENT, "%s hits the whole planet" % _event_name(event))
			continue
		for region_id: int in event["regions"]:
			var text := "%s hits %s" % [_event_name(event), _region_names[region_id]]
			_log(HISTORY_EVENT, text, region_id)


func _log_announcement(event: Dictionary) -> void:
	var wait: int = event["start_turn"] - turn
	_log(HISTORY_EVENT, "%s announced: in about %s" % [_event_name(event), years_text(wait)])


## Call before the population arrives in region_id.
func _log_arrival(region_id: int) -> void:
	if not populations.has(region_id):
		_log(HISTORY_REGION, "Gained %s" % _region_names[region_id], region_id)


func _log(kind: String, text: String, region_id: int = NO_REGION) -> void:
	history.append({"turn": turn, "kind": kind, "text": text, "region": region_id})
	if kind != HISTORY_ACTION and kind != HISTORY_POINTS:
		story.moment = true


func _event_name(event: Dictionary) -> String:
	return event_types[event["event_id"]]["name"]


## Moves the whole population of from_id into to_id, up to cap() there, and
## returns how many went. What does not fit stays behind.
func _relocate(from_id: int, to_id: int) -> int:
	var moving := mini(populations[from_id], _room_in(to_id))
	_log_arrival(to_id)
	populations[to_id] = populations.get(to_id, 0) + moving
	populations[from_id] -= moving
	if populations[from_id] == 0:
		populations.erase(from_id)
		_log(HISTORY_REGION, "Left %s" % _region_names[from_id], from_id)
	return moving


## The neighbor of region_id with the best fit, the lowest id on a tie, that is open, that
## has room and that neither the event nor another regional event hits from now until the
## event ends, or NO_REGION when there is none: a flight never runs into another event.
func _refuge(region_id: int, event: Dictionary) -> int:
	return _refuge_in(populations, region_id, event)


## _refuge() as it would be with these sizes, region id → population.
func _refuge_in(sizes: Dictionary, region_id: int, event: Dictionary) -> int:
	var struck := {}
	for other: Dictionary in events:
		# The choice opens before the event starts, so what strikes later counts too.
		if other["end_turn"] < turn or other["start_turn"] > event["end_turn"]:
			continue
		# A global event strikes every neighbor alike, so it cannot set one apart.
		if event_types[other["event_id"]]["scope"] == EventCatalog.GLOBAL:
			continue
		for id: int in other["regions"]:
			struck[id] = true
	var best := NO_REGION
	for neighbor: int in region_map.regions[region_id]["neighbors"]:
		if event["regions"].has(neighbor) or struck.has(neighbor) or not is_open(neighbor):
			continue
		if Niche.competitor_at(self, neighbor) or sizes.get(neighbor, 0) >= cap(neighbor):
			continue
		if best == NO_REGION:
			best = neighbor
			continue
		var better := fit(neighbor) > fit(best)
		if better or (fit(neighbor) == fit(best) and neighbor < best):
			best = neighbor
	return best


## Whether a flight from the event would leave nobody in its path: the refuges, filled
## in the order flee() fills them, have room for all.
func _room_for_all(event: Dictionary) -> bool:
	var sizes := populations.duplicate()
	for region_id: int in event["regions"]:
		while sizes.get(region_id, 0) > 0:
			var refuge := _refuge_in(sizes, region_id, event)
			if refuge == NO_REGION:
				return false
			var moving := mini(sizes[region_id], cap(refuge) - sizes.get(refuge, 0))
			sizes[refuge] = sizes.get(refuge, 0) + moving
			sizes[region_id] -= moving
	return true


## Opens the choice of the first of the announced events that hits a region the species
## holds, if any.
func _open_choice(announced: Array) -> void:
	for event: Dictionary in announced:
		if event["regions"].any(func(id: int) -> bool: return populations.has(id)):
			pending_choice = events.find(event)
			return


func _answer(answer: String) -> void:
	choices[pending_choice] = answer
	pending_choice = NO_CHOICE


func _room_in(region_id: int) -> int:
	return cap(region_id) - populations.get(region_id, 0)


static func _requirement(text: String, met: bool) -> Dictionary:
	return {"text": text, "met": met}


func _tree_entry(trait_id: String) -> Dictionary:
	return tree_index.entry(tree, trait_id)


## Only the parents in this game's tree: the others can never be unlocked.
func _trait_names(ids: Array) -> String:
	var names: Array[String] = []
	for id: String in ids:
		var entry := _tree_entry(id)
		if not entry.is_empty():
			names.append(entry["name"])
	return ", ".join(names)


func _lives_in_any(biomes: Array) -> bool:
	return populations.keys().any(
		func(region_id: int) -> bool: return biomes.has(region_map.regions[region_id]["biome"])
	)


## The name of a biome, such as "Deep Caves", for the texts.
func biome_name(biome_id: String) -> String:
	return _biome_names_by_id.get(biome_id, biome_id)


static func _biome_names(ids: Array) -> String:
	var names: Array[String] = []
	for biome: Dictionary in BiomeCatalog.load_file(BiomeCatalog.DEFAULT_PATH).biomes:
		if ids.has(biome["id"]):
			names.append(biome["name"])
	return ", ".join(names)


## The years of this many skips, as the player reads them, such as "3,000 years".
static func years_text(skips: int) -> String:
	var years := skips * SKIP_YEARS
	return "%s %s" % [grouped(years), "year" if years == 1 else "years"]


## A whole number with commas between groups of three digits, such as "12,000".
static func grouped(number: int) -> String:
	var digits := str(absi(number))
	var groups: Array[String] = []
	while digits.length() > 3:
		groups.push_front(digits.right(3))
		digits = digits.left(digits.length() - 3)
	groups.push_front(digits)
	return ("-" if number < 0 else "") + ",".join(groups)


## How many a region of this fit can feed. A population above it goes hungry.
static func food(region_fit: int) -> int:
	return PopulationScale.round_down(FOOD_AT_FULL_FIT * region_fit / float(FIT_MAX))


## Births and deaths of age of one step, cut percent off growth. Near food(), it slows.
static func _renewal(
	size: int, region_fit: int, season: int, years: int, step: int, cut: int
) -> Dictionary:
	var growth := GROWTH_PERCENT_AT_FULL_FIT * region_fit / float(FIT_MAX) * season / 100.0
	var room := PopulationScale.round_down((food(region_fit) - size) * season / 100.0)
	var generations := Lifespan.generations(SKIP_YEARS / float(SKIP_STEPS), years)
	var least := Lifespan.MIN_BIRTHS if step == 0 else 0
	return Lifespan.change(size, growth - LOSS_PERCENT, room, generations, least, cut)


## Deaths of one inner step by cause, in the order they take their share.
func _deaths(
	region_id: int, size: int, region_fit: int, traits: Array, stats: Dictionary, step: int
) -> Dictionary:
	var hungry := maxi(size - food(region_fit), 0)
	var hunger := mini(
		PopulationScale.step_share_up(hungry * HUNGER_DEATH_PERCENT / 100.0, step, SKIP_STEPS),
		PopulationScale.step_share_up(size * HUNGER_MAX_PERCENT / 100.0, step, SKIP_STEPS)
	)
	var hitting := SituationFit.events_hitting(self, region_id)
	var event_percent := SituationFit.event_percent(self, traits, stats, region_id)
	var eaten := SituationFit.eaten(self, region_id, traits, stats)
	return {
		# _renewal() counts the deaths of age; the key keeps their place first.
		DEATH_AGE: 0,
		DEATH_HUNGER: hunger,
		DEATH_EVENTS:
		PopulationScale.step_share(size * event_percent * hitting / 100.0, step, SKIP_STEPS),
		# Rivals kill in fights, which _count_fight_deaths() adds.
		DEATH_PREDATORS: PopulationScale.step_share(size * eaten / 100.0, step, SKIP_STEPS),
	}


## The percent of the species in the region its predators eat a turn: count × PREDATOR_EAT_PERCENT,
## less PROTECTION_PERCENT a protector, ≤ PREDATOR_MAX_SHARE, softened by the predator fit.
func predator_share(region_id: int) -> int:
	return SituationFit.eaten(self, region_id, unlocked, Bond.species_stats(self))


## Names of the traits of this game's tree that protect against the region's predators,
## in the order of data/predators.json. Traits this planet cannot grow are left out.
func protections_against(region_id: int) -> Array[String]:
	var names: Array[String] = []
	for trait_id: String in TraitEffects.protectors(tree, _predator_kind(region_id)):
		var entry := _tree_entry(trait_id)
		if not entry.is_empty():
			names.append(entry["name"])
	return names


func _predator_kind(region_id: int) -> Dictionary:
	return predator_kinds[predators[region_id]["kind"]]


## The season's swing of births in the region on this inner step of the turn, in
## percent. Seeded per region, turn and step, so it does not depend on which regions the
## species holds.
func _season_percent(region_id: int, step: int) -> int:
	var seasons_seed := SeedRng.derive(world_seed, "seasons")
	var key := "%d:%d:%d" % [region_id, turn, step]
	var rng := SeedRng.new(SeedRng.derive(seasons_seed, key))
	return rng.next_range(SEASON_MIN_PERCENT, SEASON_MAX_PERCENT)
