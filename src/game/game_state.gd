# gdlint: disable=max-public-methods
# The game is one object the screens read and act on; splitting it only to stay under the
# limit would scatter its rules.
## One game of chapter 1: the world from a seed, and the species' populations on the
## region map, which grow or shrink each turn. Plain data, no nodes, no randomness after
## new_game(), so the same game and the same choices always give the same state.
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

# First guesses, to tune by play.
const START_POPULATION := 10
const MAX_POPULATION := 100
const FIT_MAX := 100
## At this fit or above a population grows, below it shrinks.
const GROWTH_FIT := 50
## Growth per turn is size * (fit - GROWTH_OFFSET) / 100.
const GROWTH_OFFSET := 40
## Shrinkage per turn is size * (SHRINK_OFFSET - fit) / 100.
const SHRINK_OFFSET := 60
const MIN_CHANGE := 1
## Each turn adds BASE_POINTS plus one point for each region held as a base.
const BASE_POINTS := 2
## Each turn, a population below GROWTH_FIT that survives its loss adds
## size * (GROWTH_FIT - fit) / 100 / PRESSURE_DIVISOR pressure points.
const PRESSURE_DIVISOR := 3
## Evolution points one spread costs.
const SPREAD_COST := 3
## Evolution points one move costs.
const MOVE_COST := 1
## A region needs at least this population to send half of it to a neighbor.
const SPREAD_MIN_POPULATION := 4
## Tier → evolution points to unlock a trait of that tier, before COST_PER_UNLOCK.
const TIER_COSTS := {1: 5, 2: 10, 3: 20}
## Evolution points of a new game: the price of a tier 1 trait, so the first act is a choice.
const START_POINTS: int = TIER_COSTS[1]
## Each trait unlocked after the starting ones makes every later trait cost this much more,
## so a large species with a high income still has to choose.
const COST_PER_UNLOCK := 1
## Turns of planet events new_game() schedules.
const SCHEDULE_TURNS := 200
## How many turns before its start the player learns of an event.
const ANNOUNCE_TURNS := 3
## Evolution points each region hit by an event gives when it still has a population
## at the event's end.
const EVENT_SURVIVAL_POINTS := 4
## The kinds of history entries.
const HISTORY_EVENT := "event"
const HISTORY_REGION := "region"
const HISTORY_ACTION := "action"
const HISTORY_EVOLVE := "evolve"
const HISTORY_POINTS := "points"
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
## total_population() after the last end_turn() minus that before it.
var last_population_change: int = 0
## The planet events of event_schedule.gd, in start order.
var events: Array = []
## Event id → that event's entry in data/events.json, with its name, description and
## level dial modifiers.
var event_types: Dictionary = {}
## Region id → population size.
var populations: Dictionary = {}
## What happened, oldest first, for the player to look back on. Each entry is
## {"turn": int, "kind": String, "text": String, "region": int}, kind one of the HISTORY_
## constants, region NO_REGION when the entry is not about one region.
var history: Array[Dictionary] = []
## The narrator's threads, and the beats it told at the last end_turn(), as
## Narration.tell() returns them.
var narration: RefCounted
var last_story: Array[Dictionary] = []
## Every beat the narrator told this game, oldest first: each turn's last_story in turn.
var story: Array[Dictionary] = []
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
## Region id → the name of its biome, for the history texts.
var _region_names: Dictionary = {}
## Biome id → its name.
var _biome_names_by_id: Dictionary = {}


static func new_game(seed_value: int, is_mild: bool) -> RefCounted:
	var game: RefCounted = load("res://src/game/game_state.gd").new()
	game.world_seed = seed_value
	game.mild = is_mild
	game.planet = PlanetGenerator.generate(seed_value, is_mild)
	game.region_map = RegionMap.generate(seed_value, game.planet)
	game.chemistry = ChemistryPicker.chemistry(seed_value, game.planet)
	game.tree = SkillTree.build(game.planet, game.chemistry["id"], game.region_map)
	for entry: Dictionary in TraitPicker.starting_traits(game.tree):
		game.unlocked.append(entry["id"])
	game.starting_count = game.unlocked.size()
	game.evolution_points = START_POINTS
	game.start_region = RegionMap.start_region(seed_value, game.planet, game.region_map)
	game.populations[game.start_region] = START_POPULATION
	game.events = EventSchedule.schedule(seed_value, game.planet, game.region_map, SCHEDULE_TURNS)
	for event: Dictionary in EventCatalog.load_file(EventCatalog.DEFAULT_PATH).events:
		game.event_types[event["id"]] = event
	for biome: Dictionary in BiomeCatalog.load_file(BiomeCatalog.DEFAULT_PATH).biomes:
		game._biome_names_by_id[biome["id"]] = biome["name"]
		game.opened_by[biome["id"]] = biome["opened_by"]
	for region: Dictionary in game.region_map.regions:
		game._region_names[region["id"]] = game._biome_name(region["biome"])
	var announced: Array = game.upcoming(ANNOUNCE_TURNS)
	for event: Dictionary in announced:
		game._log_announcement(event)
	game._open_choice(announced)
	game.narration = Narration.create(game, GROWTH_FIT, ANNOUNCE_TURNS)
	# An event can be announced before the first turn, and its choice must show then.
	game._tell_story()
	return game


## A choice still waiting is answered with stay(). The map screen holds End turn until
## the player picks.
func end_turn() -> void:
	if pending_choice != NO_CHOICE:
		stay()
	var pressure := 0
	var total_before := total_population()
	for region_id: int in populations.keys():
		var size: int = populations[region_id]
		var region_fit := fit(region_id)
		var next := mini(size + _change(size, region_fit), MAX_POPULATION)
		if next <= 0:
			populations.erase(region_id)
			_log(HISTORY_REGION, "Lost %s" % _region_names[region_id], region_id)
			continue
		populations[region_id] = next
		if region_fit < GROWTH_FIT:
			pressure += floori(_percent(next, GROWTH_FIT - region_fit) / float(PRESSURE_DIVISOR))
	last_population_change = total_population() - total_before
	last_regions_held = populations.size()
	last_base_points = BASE_POINTS + last_regions_held
	last_pressure_points = pressure
	last_survival_points = _survival_points()
	var gained := last_base_points + last_pressure_points + last_survival_points
	evolution_points += gained
	_log_turn_end(gained)
	turn += 1
	_log_turn_start()
	_open_choice(
		events.filter(
			func(event: Dictionary) -> bool: return event["start_turn"] == turn + ANNOUNCE_TURNS
		)
	)
	_tell_story()


func _tell_story() -> void:
	last_story = narration.tell(self)
	story.append_array(last_story)


## Answers the waiting choice with flight: each population in a region the event hits
## moves, as move() does but at no cost, into its neighbor with the best fit that the
## event does not hit. Returns false and changes nothing when can_flee() says no.
func flee() -> bool:
	if not can_flee():
		return false
	var event: Dictionary = events[pending_choice]
	var main_refuge := NO_REGION
	var main_source := NO_REGION
	var most_moved := -1
	for region_id: int in event["regions"]:
		var refuge := _refuge(region_id, event)
		if populations.has(region_id) and refuge != NO_REGION:
			var moved := _relocate(region_id, refuge)
			var text := (
				"Fled the %s to %s: %d went" % [_event_name(event), _region_names[refuge], moved]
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
		narration.note_choice(self, "flee", slots)
	_answer(FLED)
	return true


## A choice waits, some population is in the event's path, and every population the
## event would hit has a neighbor to flee to.
func can_flee() -> bool:
	if pending_choice == NO_CHOICE:
		return false
	if not _someone_in_path():
		return false
	var event: Dictionary = events[pending_choice]
	return event["regions"].all(
		func(id: int) -> bool: return not populations.has(id) or _refuge(id, event) != NO_REGION
	)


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
	return true


func _someone_in_path() -> bool:
	var event: Dictionary = events[pending_choice]
	return event["regions"].any(func(id: int) -> bool: return populations.has(id))


## Moves half of from_id's population, rounded down, into the neighbor to_id and pays
## SPREAD_COST. Returns false and changes nothing when can_spread() says no.
func spread(from_id: int, to_id: int) -> bool:
	if not can_spread(from_id, to_id):
		return false
	narration.note_choice(self, "spread", {"region": _region_names[to_id]})
	var moving: int = floori(populations[from_id] / 2.0)
	_log_arrival(to_id)
	populations[from_id] -= moving
	populations[to_id] = mini(populations.get(to_id, 0) + moving, MAX_POPULATION)
	evolution_points -= SPREAD_COST
	_log(HISTORY_ACTION, "Spread to %s: %d went" % [_region_names[to_id], moving], to_id)
	return true


func can_spread(from_id: int, to_id: int) -> bool:
	return (
		populations.get(from_id, 0) >= SPREAD_MIN_POPULATION
		and evolution_points >= SPREAD_COST
		and region_map.regions[from_id]["neighbors"].has(to_id)
		and is_open(to_id)
	)


## Moves the whole population of from_id into the neighbor to_id, up to MAX_POPULATION
## there, and pays MOVE_COST. What does not fit stays behind. Returns false and changes
## nothing when can_move() says no.
func move(from_id: int, to_id: int) -> bool:
	if not can_move(from_id, to_id):
		return false
	narration.note_choice(self, "move", {"region": _region_names[to_id]})
	var moving := _relocate(from_id, to_id)
	evolution_points -= MOVE_COST
	_log(HISTORY_ACTION, "Moved to %s: %d went" % [_region_names[to_id], moving], to_id)
	return true


## A move into a full region would only cost points, so it is refused.
func can_move(from_id: int, to_id: int) -> bool:
	return (
		populations.get(from_id, 0) > 0
		and evolution_points >= MOVE_COST
		and _room_in(to_id) > 0
		and region_map.regions[from_id]["neighbors"].has(to_id)
		and is_open(to_id)
	)


## The species may enter the region: it is the region where life began, or the species has
## a trait that opens the region's biome.
func is_open(region_id: int) -> bool:
	if region_id == start_region:
		return true
	var openers: Array = opened_by.get(region_map.regions[region_id]["biome"], [])
	return openers.any(func(id: String) -> bool: return unlocked.has(id))


## Names of the traits of this game's tree that open the region's biome, in tree order.
func openers_of(region_id: int) -> Array[String]:
	var openers: Array = opened_by.get(region_map.regions[region_id]["biome"], [])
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
		if on_map.has(biome_id) and opened_by[biome_id].has(trait_id):
			names.append(_biome_name(biome_id))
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
## region, points. A trait that another unlock closed for good gets only the closed line,
## since nothing else can open it.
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
	lines.append(_requirement(points_text, evolution_points >= price))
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


## Evolution points to unlock the trait now: its tier cost plus COST_PER_UNLOCK for every
## trait unlocked after the starting ones.
func cost(trait_id: String) -> int:
	var tier := int(_tree_entry(trait_id)["tier"])
	return TIER_COSTS[tier] + (unlocked.size() - starting_count) * COST_PER_UNLOCK


## Pays cost() and adds the trait. Returns false and changes nothing when can_unlock()
## gives a reason.
func unlock(trait_id: String) -> bool:
	if can_unlock(trait_id) != "":
		return false
	var price := cost(trait_id)
	evolution_points -= price
	unlocked.append(trait_id)
	var trait_name: String = _tree_entry(trait_id)["name"]
	_log(HISTORY_EVOLVE, "Unlocked %s for %d EP" % [trait_name, price])
	narration.note_choice(self, "unlock", {"trait": trait_name})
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


## The share of the species' traits whose requires the region meets, from 0 to FIT_MAX.
## A species with no traits fits nowhere.
func fit(region_id: int) -> int:
	return fit_with(region_id, active_at(turn))


## fit() as it would be if only the events in hitting struck: none of them, for example,
## or those active on the turn an upcoming one starts.
func fit_with(region_id: int, hitting: Array) -> int:
	var traits := species_traits()
	if traits.is_empty():
		return 0
	var region_dials := _dials_with(region_id, hitting)
	region_dials[Conditions.CHEMISTRY_DIAL] = chemistry["id"]
	var met := traits.filter(
		func(entry: Dictionary) -> bool: return Conditions.meets(region_dials, entry["requires"])
	)
	return floori(met.size() * FIT_MAX / float(traits.size()))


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


## EVENT_SURVIVAL_POINTS for each region, of an event that ends this turn, that still
## has a population.
func _survival_points() -> int:
	var points := 0
	for event: Dictionary in events:
		if event["end_turn"] != turn:
			continue
		for region_id: int in event["regions"]:
			if populations.has(region_id):
				points += EVENT_SURVIVAL_POINTS
	return points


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
	_log(HISTORY_EVENT, "%s announced: in %d turns" % [_event_name(event), wait])


## Call before the population arrives in region_id.
func _log_arrival(region_id: int) -> void:
	if not populations.has(region_id):
		_log(HISTORY_REGION, "Gained %s" % _region_names[region_id], region_id)


func _log(kind: String, text: String, region_id: int = NO_REGION) -> void:
	history.append({"turn": turn, "kind": kind, "text": text, "region": region_id})


func _event_name(event: Dictionary) -> String:
	return event_types[event["event_id"]]["name"]


## Moves the whole population of from_id into to_id, up to MAX_POPULATION there, and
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


## The neighbor of region_id with the best fit, the lowest id on a tie, that the event
## does not hit, that has room and that is open, or NO_REGION when there is none.
func _refuge(region_id: int, event: Dictionary) -> int:
	var best := NO_REGION
	for neighbor: int in region_map.regions[region_id]["neighbors"]:
		if event["regions"].has(neighbor) or _room_in(neighbor) <= 0 or not is_open(neighbor):
			continue
		var better := best == NO_REGION or fit(neighbor) > fit(best)
		if better or (fit(neighbor) == fit(best) and neighbor < best):
			best = neighbor
	return best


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
	return MAX_POPULATION - populations.get(region_id, 0)


static func _requirement(text: String, met: bool) -> Dictionary:
	return {"text": text, "met": met}


func _tree_entry(trait_id: String) -> Dictionary:
	for entry: Dictionary in tree:
		if entry["id"] == trait_id:
			return entry
	return {}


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


func _biome_name(biome_id: String) -> String:
	return _biome_names_by_id.get(biome_id, biome_id)


static func _biome_names(ids: Array) -> String:
	var names: Array[String] = []
	for biome: Dictionary in BiomeCatalog.load_file(BiomeCatalog.DEFAULT_PATH).biomes:
		if ids.has(biome["id"]):
			names.append(biome["name"])
	return ", ".join(names)


func _change(size: int, region_fit: int) -> int:
	if region_fit >= GROWTH_FIT:
		return maxi(_percent(size, region_fit - GROWTH_OFFSET), MIN_CHANGE)
	return -maxi(_percent(size, SHRINK_OFFSET - region_fit), MIN_CHANGE)


static func _percent(size: int, percent: int) -> int:
	return floori(size * percent / 100.0)
