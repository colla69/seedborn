## Predators in GameState.end_turn(): they eat part of the species in their region, less
## for each protecting trait, and rise and fall with their prey.
extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const FitTraits := preload("res://tests/game/fit_traits.gd")
const OpenMap := preload("res://tests/game/open_map.gd")
const PatchGame := preload("res://tests/game/patch_game.gd")
const TraitStats := preload("res://src/evolution/trait_stats.gd")
const StatScore := preload("res://src/game/stat_score.gd")
const GROWS := "fertility"

## A kind from data/predators.json, and the first trait it lists as a protection.
const KIND := "reef_snapper"
const PROTECTION := "clam_shell"
const CYCLE_TURNS := 50
const Lifespan := preload("res://src/game/lifespan.gd")
const LIVES_LONG := "hardiness"
const LIFE_LEAD := 14
const LIFESPAN_FOR_A_CYCLE := 760


func test_a_population_with_predators_loses_part_of_its_number_each_turn() -> void:
	var game := _game_with_predators(5)
	for turn: int in 10:
		var before: int = game.populations[0]
		game.end_turn()
		var eaten: int = game.last_deaths[0][GameState.DEATH_PREDATORS]
		assert_true(eaten > 0, "turn %d: predators ate none of %d" % [turn, before])
		assert_true(
			eaten < before, "turn %d: they ate only a part: %d of %d" % [turn, eaten, before]
		)


func test_a_population_without_predators_loses_none_to_them() -> void:
	var game := _game_with_predators(5)
	game.predators = {}
	game.end_turn()
	assert_eq(game.last_deaths[0][GameState.DEATH_PREDATORS], 0)


func test_more_predators_eat_more() -> void:
	var few := _game_with_predators(2)
	var many := _game_with_predators(8)
	few.end_turn()
	many.end_turn()
	assert_true(
		(
			few.last_deaths[0][GameState.DEATH_PREDATORS]
			< many.last_deaths[0][GameState.DEATH_PREDATORS]
		)
	)


func test_a_protecting_trait_makes_the_loss_smaller() -> void:
	var bare := _game_with_predators(8)
	var shelled := _game_with_predators(8)
	shelled.tree.append({"id": PROTECTION, "name": "Clam Shell", "tier": 1, "requires": {}})
	shelled.unlocked.append(PROTECTION)
	assert_true(shelled.predator_share(0) < bare.predator_share(0))
	bare.end_turn()
	shelled.end_turn()
	var bare_loss: int = bare.last_deaths[0][GameState.DEATH_PREDATORS]
	var shelled_loss: int = shelled.last_deaths[0][GameState.DEATH_PREDATORS]
	assert_true(
		shelled_loss < bare_loss, "%d with the shell, %d without" % [shelled_loss, bare_loss]
	)


func test_protections_name_only_the_traits_of_this_tree() -> void:
	var game := _game_with_predators(3)
	assert_eq(game.protections_against(0), [] as Array[String])
	game.tree.append({"id": PROTECTION, "name": "Clam Shell", "tier": 1, "requires": {}})
	assert_eq(game.protections_against(0), ["Clam Shell"] as Array[String])


## With a species that grows well, lives long and hides badly: one that hides well halves
## what they eat, and the predators starve before a cycle starts.
func test_predators_and_prey_rise_and_fall_in_cycles() -> void:
	var game := _game_with_predators(3)
	game.tree[0]["stats"] = _grows_well_lives_long_hides_badly()
	# A tree does not change during a game: only another array tells the stat sheets.
	game.tree = game.tree.duplicate()
	# Region 0 is home and the only open region, so no one leaves it and the prey counts
	# all there is.
	game.start_region = 0
	for region: Dictionary in game.region_map.regions:
		if region["id"] != 0:
			PatchGame.close(game, region["id"])
	game.three._changed()
	assert_true(game.fit(0) == GameState.FIT_MAX, "fit %d" % game.fit(0))
	assert_true(
		Lifespan.of_species(game) >= LIFESPAN_FOR_A_CYCLE, "lifespan %d" % Lifespan.of_species(game)
	)
	game.populations = {0: 4000}
	var prey: Array[int] = []
	var hunters: Array[int] = []
	for _turn: int in CYCLE_TURNS:
		game.end_turn()
		prey.append(game.populations.get(0, 0))
		hunters.append(game.predators[0]["count"])
	var series := "prey %s, predators %s" % [prey, hunters]
	assert_true(not prey.has(0), "the prey lives on: %s" % series)
	assert_true(_peaks(prey) >= 2, "two prey peaks: %s" % series)
	assert_true(_peaks(hunters) >= 2, "two predator peaks: %s" % series)


func test_predators_starve_down_to_a_few_without_prey() -> void:
	var game := _game_with_predators(10)
	game.populations = {5: 1000}
	for _turn: int in 10:
		game.end_turn()
	assert_eq(game.predators[0]["count"], GameState.PREDATOR_MIN)


func test_same_seed_gives_the_same_predators_and_numbers() -> void:
	var first := GameState.new_game(11, false)
	var second := GameState.new_game(11, false)
	assert_true(not first.predators.is_empty(), "seed 11 has predators")
	assert_eq(first.predators, second.predators)
	for _turn: int in 20:
		first.end_turn()
		second.end_turn()
		assert_eq(first.predators, second.predators)
		assert_eq(first.populations, second.populations)


## A big swing counts as a peak, a season's wobble does not: the series rises at least
## a quarter of its range to the peak and falls as far after it.
static func _peaks(values: Array[int]) -> int:
	var swing: float = maxf((values.max() - values.min()) / 4.0, 1.0)
	var peaks := 0
	var low: int = values[0]
	var high: int = values[0]
	var rising := true
	for value: int in values:
		if rising:
			high = maxi(high, value)
			if high - low >= swing and high - value >= swing:
				peaks += 1
				rising = false
				low = value
		else:
			low = mini(low, value)
			if value - low >= swing:
				rising = true
				high = value
	return peaks


## Stats of only Fertility and Hardiness, which each weigh 3 for growth and 1 against
## predators, enough for full fit in a level land. Hardiness leads by LIFE_LEAD, so the
## species lives about 760 years and grows a few tens of percent a turn. A prey
## that lives a few hundred years or less grows more in a turn than the most predators eat
## (PREDATOR_MAX_SHARE), refills its land, and its predators never run short.
static func _grows_well_lives_long_hides_badly() -> Dictionary:
	var stats := {}
	for id: String in TraitStats.ids():
		stats[id] = -TraitStats.BASE
	var weight := TraitStats.weight_in(GROWS, StatScore.GROWTH)
	var growing := ceili(GameState.FIT_REFERENCE / float(weight))
	var fertility := floori((growing - LIFE_LEAD) / 2.0)
	stats[GROWS] = fertility - TraitStats.BASE
	stats[LIVES_LONG] = growing - fertility - TraitStats.BASE
	return stats


## A game whose species fits region 0 fully, with predators of KIND there.
func _game_with_predators(count: int) -> RefCounted:
	var plain := GameState.new_game(3, true)
	var game := FitTraits.without_drift(FitTraits.level_lands(plain))
	var entry := FitTraits.full()
	entry.merge({"id": "trait_0", "name": "Trait", "tier": 1})
	game.tree = [entry]
	game.unlocked = ["trait_0"] as Array[String]
	game.starting_count = 1
	game.events = []
	game.populations = {0: 6000}
	game.predators = {0: {"kind": KIND, "count": count}}
	return OpenMap.home_everywhere(game)
