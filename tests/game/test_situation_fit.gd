## Predators, planet events and travel by the species' stats (research/concept.md, "Decided
## on 10 Dec 2026"): stealth hides from predators, hardiness endures events, speed carries
## more of those who leave to where they go.
extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const SituationFit := preload("res://src/game/situation_fit.gd")
const SpreadPatch := preload("res://src/game/spread_patch.gd")
const FitTraits := preload("res://tests/game/fit_traits.gd")
const OpenMap := preload("res://tests/game/open_map.gd")
const Bond := preload("res://src/game/bond.gd")
const StatScore := preload("res://src/game/stat_score.gd")
const TraitStats := preload("res://src/evolution/trait_stats.gd")

const KIND := "reef_snapper"
const BONDS := 20
const LOW := -4
const HIGH := 10


func test_softened_keeps_all_at_fit_0_and_half_at_fit_100() -> void:
	assert_eq(SituationFit.softened(10, 0), 10.0)
	assert_eq(SituationFit.softened(10, 100), 5.0)


func test_arriving_is_half_at_fit_0_and_all_at_fit_100() -> void:
	assert_eq(SituationFit.arriving(2000, 0), 1000)
	assert_eq(SituationFit.arriving(2000, 100), 2000)


func test_higher_stealth_means_fewer_eaten() -> void:
	var hidden := _game_with({"stealth": HIGH})
	var seen := _game_with({"stealth": LOW})
	for game: RefCounted in [hidden, seen]:
		game.predators = {0: {"kind": KIND, "count": 10}}
	var shares := "%d%% vs %d%%" % [hidden.predator_share(0), seen.predator_share(0)]
	assert_true(hidden.predator_share(0) < seen.predator_share(0), shares)
	assert_true(_eaten(hidden) < _eaten(seen), "%d vs %d" % [_eaten(hidden), _eaten(seen)])


func test_higher_hardiness_means_fewer_event_deaths() -> void:
	var hardy := _game_with({"hardiness": HIGH})
	var frail := _game_with({"hardiness": LOW})
	for game: RefCounted in [hardy, frail]:
		game.events = [{"event_id": "quake", "start_turn": 1, "end_turn": 3, "regions": [0]}]
	var hardy_deaths := _event_deaths(hardy)
	var frail_deaths := _event_deaths(frail)
	assert_true(hardy_deaths < frail_deaths, "%d hardy, %d frail" % [hardy_deaths, frail_deaths])


func test_higher_speed_means_more_arrive() -> void:
	var fast := _game_with({"speed": HIGH})
	var slow := _game_with({"speed": LOW})
	for game: RefCounted in [fast, slow]:
		game.populations = {0: 4000}
	var near: Array = fast.region_map.regions[0]["neighbors"]
	assert_true(fast.spread(0, near[0]))
	assert_true(slow.spread(0, near[0]))
	assert_eq(fast.populations[0], 2000, "a spread still takes half")
	assert_eq(slow.populations[0], 2000)
	var told := "%s vs %s" % [fast.populations, slow.populations]
	assert_true(fast.populations[near[0]] > slow.populations[near[0]], told)
	assert_true(fast.move(0, near[1]))
	assert_true(slow.move(0, near[1]))
	told = "%s vs %s" % [fast.populations, slow.populations]
	assert_true(fast.populations[near[1]] > slow.populations[near[1]], told)


func test_travel_deaths_count_as_travel_and_add_up_with_the_other_causes() -> void:
	var game := _game_with({"speed": LOW})
	game.populations = {0: 4000}
	var target: int = game.region_map.regions[0]["neighbors"][0]
	var patch := SpreadPatch.patch(game, target, 2000)
	assert_true(game.spread(0, target))
	var died := 2000
	for id: int in patch:
		died -= game.populations[id]
	assert_true(died > 0, "some died on the way")
	var line: String = game.history.back()["text"]
	assert_true(line.ends_with("%d died on the way" % died), line)
	var before: int = game.total_population()
	game.end_turn()
	var counted := 0
	for causes: Dictionary in game.last_deaths.values():
		for cause: String in causes:
			counted += causes[cause]
	var born := 0
	for births: int in game.last_births.values():
		born += births
	var counted_travel := 0
	for id: int in patch:
		counted_travel += game.last_deaths[id][GameState.DEATH_TRAVEL]
	assert_eq(counted_travel, died)
	assert_eq(game.last_deaths[0][GameState.DEATH_TRAVEL], 0)
	# The travel deaths came before the skip, so the skip's own change leaves them out.
	assert_eq(game.total_population() - before, born - (counted - died))


func test_a_move_that_empties_a_region_counts_its_travel_deaths_too() -> void:
	var game := _game_with({"speed": LOW})
	game.populations = {0: 1000}
	var target: int = game.region_map.regions[0]["neighbors"][0]
	assert_true(game.move(0, target))
	assert_true(not game.populations.has(0))
	var died: int = 1000 - game.populations[target]
	assert_true(died > 0, "some died on the way")
	game.end_turn()
	assert_eq(game.last_deaths[target][GameState.DEATH_TRAVEL], died)


## "Every point evolved helps everywhere": the bond's +1 counts for predators, events and
## travel as it does for growth.
func test_bonds_help_against_predators() -> void:
	var game := _game_with({})
	game.predators = {0: {"kind": KIND, "count": 10}}
	var alone: int = game.predator_share(0)
	_bond_many(game, "stealth")
	assert_true(game.predator_share(0) < alone, "%d%% vs %d%%" % [game.predator_share(0), alone])


func test_bonds_help_against_events() -> void:
	var game := _game_with({})
	game.events = [{"event_id": "quake", "start_turn": 1, "end_turn": 3, "regions": [0]}]
	var alone := _event_deaths(game)
	_bond_many(game, "hardiness")
	assert_true(_event_deaths(game) < alone, "%d vs %d" % [_event_deaths(game), alone])


func test_bonds_help_on_the_way() -> void:
	var game := _game_with({})
	var target: int = game.region_map.regions[0]["neighbors"][0]
	var alone := SituationFit.species_arriving(game, target, 1000, StatScore.SPREAD)
	_bond_many(game, "speed")
	var bonded := SituationFit.species_arriving(game, target, 1000, StatScore.SPREAD)
	assert_true(bonded > alone, "%d vs %d" % [bonded, alone])


## BONDS rivals whose highest stat is stat, all bonded with the species, so the species
## has +BONDS in it.
func _bond_many(game: RefCounted, stat: String) -> void:
	var helper_trait := {"id": "helper", "name": "Helper", "tier": 1, "requires": {}}
	helper_trait["stats"] = {stat: 100}
	game.tree.append(helper_trait)
	var helper := {"name": "Helpers", "traits": ["helper"], "home": 0, "populations": {}}
	game.rivals.clear()
	for index: int in BONDS:
		game.rivals.append(helper.duplicate(true))
		game.bond.turns[index] = Bond.BOND_TURNS
	var own: int = TraitStats.of(game.species_traits())[stat]
	assert_eq(Bond.species_stats(game)[stat], own + BONDS, "the bonds raise %s" % stat)


## A game on seed 3 with level lands, no events, predators or rival populations, and one
## trait that adds changes to the base stats.
func _game_with(changes: Dictionary) -> RefCounted:
	# Old tree: goes with its code
	var plain := GameState.new_game(3, true, false)
	var game := FitTraits.level_lands(plain)
	game.tree = [{"id": "trait_0", "name": "Trait", "tier": 1, "requires": {}, "stats": changes}]
	game.unlocked = ["trait_0"] as Array[String]
	game.starting_count = 1
	game.events = []
	game.predators = {}
	game.populations = {0: 6000}
	for rival: Dictionary in game.rivals:
		rival["populations"] = {}
	return OpenMap.all_open(game)


## The species eaten in region 0 on one step of 60, by the rules of end_turn().
static func _eaten(game: RefCounted) -> int:
	var stats := Bond.species_stats(game)
	var deaths: Dictionary = game._deaths(0, 6000, game.fit(0), game.unlocked, stats, 0)
	return deaths[GameState.DEATH_PREDATORS]


## The event deaths in region 0 over the steps of one skip of MAX_POPULATION, by the rules
## of end_turn().
static func _event_deaths(game: RefCounted) -> int:
	var total := 0
	var stats := Bond.species_stats(game)
	for step: int in GameState.SKIP_STEPS:
		var size := GameState.MAX_POPULATION
		var deaths: Dictionary = game._deaths(0, size, game.fit(0), game.unlocked, stats, step)
		total += deaths[GameState.DEATH_EVENTS]
	return total
