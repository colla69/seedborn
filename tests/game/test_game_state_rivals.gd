## Rivals in GameState: they live by the species' rules, spread, and fight it for land.
extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const ScriptedPlay := preload("res://tools/scripted_play.gd")

const NEVER_MET := {"light": {"min": 5}}
## Region 1 of the 6-wide map neighbors 0, 2, 6 and 7.
const SPECIES_REGION := 0
const RIVAL_REGION := 1


func test_a_rival_spreads_over_time() -> void:
	for seed_value: int in range(1, 11):
		var game := GameState.new_game(seed_value, seed_value % 2 == 0)
		var most := 0
		for _turn: int in 30:
			game.end_turn()
			for rival: Dictionary in game.rivals:
				most = maxi(most, rival["populations"].size())
		assert_true(most > 1, "seed %d: a rival held %d regions at most" % [seed_value, most])


func test_a_spread_into_a_rival_region_wins_it_when_the_species_fits_better() -> void:
	var game := _game_with_fight(["fits"], ["fits", "never"])
	game.evolution_points = 0
	assert_true(game.spread(SPECIES_REGION, RIVAL_REGION), "a fight needs no points")
	assert_eq(game.populations, {SPECIES_REGION: 10, RIVAL_REGION: 10})
	assert_eq(game.rival_at(RIVAL_REGION), GameState.NO_RIVAL)
	assert_eq(game.evolution_points, 0, "a fight costs no points")


func test_a_spread_into_a_rival_region_loses_when_the_rival_fits_better() -> void:
	var game := _game_with_fight(["fits", "never"], ["fits"])
	assert_true(game.spread(SPECIES_REGION, RIVAL_REGION))
	assert_eq(game.populations.keys(), [SPECIES_REGION])
	assert_eq(game.populations[SPECIES_REGION], 10)
	assert_eq(game.rival_at(RIVAL_REGION), 0)
	game.end_turn()
	assert_eq(game.last_deaths[RIVAL_REGION][GameState.DEATH_RIVALS], 10, "the attackers died")
	assert_eq(game.last_deaths[SPECIES_REGION][GameState.DEATH_RIVALS], 0)


func test_on_a_tie_the_holder_keeps_the_region() -> void:
	assert_true(not GameState.attacker_wins(50, 50))
	assert_true(GameState.attacker_wins(51, 50))
	assert_true(not GameState.attacker_wins(49, 50))


func test_a_rival_that_fits_better_takes_a_species_region_and_the_deaths_are_its_own() -> void:
	var game := _game_with_fight(["fits", "never"], ["fits"])
	game.rivals[0]["populations"][RIVAL_REGION] = 60
	var taken := false
	for _turn: int in 40:
		var before: int = game.populations.get(SPECIES_REGION, 0)
		game.end_turn()
		if not game.populations.has(SPECIES_REGION):
			assert_eq(game.last_deaths[SPECIES_REGION][GameState.DEATH_RIVALS], before)
			assert_eq(game.rival_at(SPECIES_REGION), 0)
			taken = true
			break
	assert_true(taken, "the rival took the species' region")


func test_a_move_into_a_rival_region_is_refused() -> void:
	var game := _game_with_fight(["fits"], ["fits"])
	assert_true(not game.can_move(SPECIES_REGION, RIVAL_REGION))


func test_same_seed_and_actions_give_the_same_rivals_and_fights() -> void:
	for seed_value: int in [2, 9, 42]:
		var first := GameState.new_game(seed_value, false)
		var second := GameState.new_game(seed_value, false)
		for _turn: int in 30:
			ScriptedPlay.play_turn(first)
			ScriptedPlay.play_turn(second)
		assert_eq(first.rivals, second.rivals, "seed %d" % seed_value)
		assert_eq(first.history, second.history, "seed %d" % seed_value)
		assert_eq(first.last_deaths, second.last_deaths, "seed %d" % seed_value)


## Predators eat a rival by its own protections, not by the species' traits.
func test_predators_eat_a_rival_by_its_own_protections() -> void:
	var bare := _rival_among_predators(["fits", "plain"])
	var shelled := _rival_among_predators(["fits", "clam_shell"])
	bare.end_turn()
	shelled.end_turn()
	var bare_left: int = bare.rivals[0]["populations"].values().reduce(
		func(sum: int, size: int) -> int: return sum + size
	)
	var shelled_left: int = shelled.rivals[0]["populations"].values().reduce(
		func(sum: int, size: int) -> int: return sum + size
	)
	assert_true(bare_left < shelled_left, "bare %d, shelled %d" % [bare_left, shelled_left])


## The species holds clam_shell, the protection against reef_snapper, and the rival holds
## rival_traits, with 10 reef snappers in the rival's region. "plain" fits as clam_shell
## does, but protects against nothing.
func _rival_among_predators(rival_traits: Array[String]) -> RefCounted:
	var game := _game_with_fight(["fits", "clam_shell"], rival_traits)
	for id: String in ["clam_shell", "plain"]:
		game.tree.append({"id": id, "name": id.capitalize(), "tier": 1, "requires": {}})
	game.rivals[0]["populations"][RIVAL_REGION] = 60
	game.predators = {RIVAL_REGION: {"kind": "reef_snapper", "count": 10}}
	return game


## Species in region 0 with 20, one rival in region 1 with 10. "fits" fits every region,
## "never" none, so the side with more "never" fits worse. Every biome is open to "fits".
func _game_with_fight(species: Array[String], rival: Array[String]) -> RefCounted:
	var game := GameState.new_game(3, true)
	game.tree = [
		{"id": "fits", "name": "Fits", "tier": 1, "requires": {}},
		{"id": "never", "name": "Never", "tier": 1, "requires": NEVER_MET},
	]
	game.unlocked = species.duplicate()
	game.starting_count = species.size()
	game.evolution_points = 10
	for biome: String in game.opened_by:
		game.opened_by[biome] = ["fits"]
	game.populations = {SPECIES_REGION: 20}
	game.rivals = (
		[
			{
				"name": "Testlings",
				"traits": rival,
				"home": RIVAL_REGION,
				"populations": {RIVAL_REGION: 10}
			}
		]
		as Array[Dictionary]
	)
	return game
