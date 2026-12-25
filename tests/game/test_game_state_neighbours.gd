## Rivals that live differently share the land: a neighbour, see niche.gd, lives in a region
## beside the species without a fight, each with less room, until a trait makes them
## competitors.
extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const FightGame := preload("res://tests/game/fight_game.gd")
const FitTraits := preload("res://tests/game/fit_traits.gd")
const RivalTurn := preload("res://src/game/rival_turn.gd")
const RivalInstinct := preload("res://src/game/rival_instinct.gd")
const FightRule := preload("res://src/game/fight_rule.gd")
const Niche := preload("res://src/game/niche.gd")

const SPECIES_REGION := FightGame.SPECIES_REGION
const RIVAL_REGION := FightGame.RIVAL_REGION
## Lifts three stats that "fits" leaves at zero, so a kind with it has another niche than
## a kind with only "fits".
const APART := "apart"


func test_the_rival_of_apart_is_a_neighbour_and_one_of_fits_a_competitor() -> void:
	assert_true(Niche.is_neighbour(_game(["fits"], ["fits", APART]), 0))
	assert_true(not Niche.is_neighbour(_game(["fits"], ["fits"]), 0))


func test_a_neighbours_spread_settles_beside_the_species_with_no_fight() -> void:
	var game := FightGame.box_in(_game(["fits"], ["fits", APART]))
	var held: Dictionary = game.rivals[0]["populations"]
	held[RIVAL_REGION] = 6000
	RivalInstinct.act(game, 0)
	assert_eq(held.get(SPECIES_REGION, 0), 3000, "half of the 6,000 settled in the species' region")
	assert_eq(game.populations[SPECIES_REGION], 2000, "the species lost nobody")
	assert_eq(game.contact.fights.size(), 0, "no fight was noted")


func test_the_species_spreads_into_a_neighbours_region_without_a_fight() -> void:
	var game := _game(["fits"], ["fits", APART])
	assert_true(game.can_spread(SPECIES_REGION, RIVAL_REGION))
	assert_true(game.spread(SPECIES_REGION, RIVAL_REGION))
	# The 1,000 who go settle the neighbour's region and the free hexes beside it.
	assert_eq(game.populations[SPECIES_REGION], 1000)
	assert_eq(game.total_population(), 2000)
	assert_true(game.populations.has(RIVAL_REGION), "settled beside the neighbour")
	assert_eq(game.rivals[0]["populations"], {RIVAL_REGION: 1000}, "the rival stays")
	assert_eq(game.contact.fights.size(), 0)
	assert_true(game.can_move(SPECIES_REGION, RIVAL_REGION), "a neighbour's region takes a move")


func test_the_species_only_fights_for_a_competitors_region() -> void:
	var game := _game(["fits"], ["fits"])
	assert_true(not game.can_move(SPECIES_REGION, RIVAL_REGION))
	assert_true(game.spread(SPECIES_REGION, RIVAL_REGION))
	assert_eq(game.contact.fights.size(), 1, "the spread was a fight")
	assert_true(
		(
			not game.rivals[0]["populations"].has(RIVAL_REGION)
			or not game.populations.has(RIVAL_REGION)
		)
	)


func test_a_spread_and_a_move_stop_at_the_shared_cap() -> void:
	var game := _game(["fits"], ["fits", APART])
	game.populations = {SPECIES_REGION: 10000, RIVAL_REGION: 6000}
	assert_true(game.spread(SPECIES_REGION, RIVAL_REGION))
	assert_eq(game.populations[RIVAL_REGION], GameState.SHARED_MAX_POPULATION)
	game.populations = {SPECIES_REGION: 4000, RIVAL_REGION: 6000}
	assert_true(game.move(SPECIES_REGION, RIVAL_REGION))
	assert_eq(game.populations[RIVAL_REGION], GameState.SHARED_MAX_POPULATION)
	assert_eq(game.populations[SPECIES_REGION], 2500, "what did not fit stayed")


## Both start above the shared cap in a region they both hold, and both shrink to it.
## The rival has only APART, so no land but its home is open to it and it cannot spread away.
func test_both_sides_shrink_to_the_shared_cap_when_they_grow() -> void:
	var game := _game(["fits"], [APART])
	game.populations = {RIVAL_REGION: 9000}
	game.rivals[0]["populations"] = {RIVAL_REGION: 9000}
	RivalTurn.play(game, 0)
	var rival_size: int = game.rivals[0]["populations"][RIVAL_REGION]
	assert_true(rival_size <= GameState.SHARED_MAX_POPULATION, "the rival has %d" % rival_size)
	game.run_step(0)
	assert_eq(game.populations[RIVAL_REGION], GameState.SHARED_MAX_POPULATION)


func test_a_lone_population_still_grows_to_the_full_cap() -> void:
	var game := _game(["fits"], ["fits", APART])
	assert_eq(game.cap(SPECIES_REGION), GameState.MAX_POPULATION)
	assert_eq(game.cap(RIVAL_REGION), GameState.SHARED_MAX_POPULATION)


func test_a_neighbour_opens_no_meeting_until_it_becomes_a_competitor() -> void:
	var game := _game(["fits"], ["fits", APART])
	game.pending_choice = GameState.NO_CHOICE
	game.contact.open(game)
	assert_eq(game.contact.pending, GameState.NO_RIVAL)
	assert_true(game.contact.answers.is_empty(), "no answer is stored for a neighbour")
	game.unlocked.append(APART)
	FightGame.changed(game)
	game.contact.open(game)
	assert_eq(game.contact.pending, 0, "the competitor's choice opens as a first meeting")


func test_a_shared_region_becomes_a_fight_once_a_trait_makes_them_competitors() -> void:
	var game := _game(["fits"], ["fits", APART])
	game.populations = {RIVAL_REGION: 2000}
	game.rivals[0]["populations"] = {RIVAL_REGION: 1000}
	RivalTurn.play(game, 0)
	assert_eq(game.contact.fights.size(), 0, "neighbours do not fight")
	game.populations = {RIVAL_REGION: 2000}
	game.rivals[0]["populations"] = {RIVAL_REGION: 1000}
	game.unlocked.append(APART)
	FightGame.changed(game)
	var rival_wins := FightRule.rival_wins(game, 0, RIVAL_REGION)
	RivalTurn.play(game, 0)
	assert_eq(game.contact.fights.size(), 1)
	var fight: Dictionary = game.contact.fights[0]
	assert_eq(fight["region"], RIVAL_REGION)
	assert_eq(fight["by_species"], false)
	assert_eq(fight["won"], not rival_wins)
	if rival_wins:
		assert_true(not game.populations.has(RIVAL_REGION), "the species there died")
		assert_eq(game.contact.fight_deaths[RIVAL_REGION], 2000)
		assert_eq(game.rival_at(RIVAL_REGION), 0)
	else:
		assert_eq(game.populations[RIVAL_REGION], 2000)
		assert_eq(game.rival_at(RIVAL_REGION), GameState.NO_RIVAL, "the rival there died")


## A shared region where the species is weaker: the rival wins and the species there dies.
func test_a_competitor_wins_a_shared_region_from_a_weaker_species() -> void:
	var game := _game(["fits", "never"], ["fits", APART])
	game.populations = {RIVAL_REGION: 2000}
	game.rivals[0]["populations"] = {RIVAL_REGION: 1000}
	game.unlocked.append(APART)
	FightGame.changed(game)
	assert_true(FightRule.rival_wins(game, 0, RIVAL_REGION), "the setup gives the rival the win")
	RivalTurn.play(game, 0)
	assert_true(not game.populations.has(RIVAL_REGION))
	assert_eq(game.contact.fight_deaths[RIVAL_REGION], 2000)
	assert_eq(game.rival_at(RIVAL_REGION), 0)


## The species holds a shared region and wins its attack there: those who came join those
## who were there, and the region does not drop to only the ones who came.
func test_a_won_attack_on_a_shared_region_adds_to_those_there() -> void:
	var game := _game(["fits", APART], ["fits", "never"])
	game.populations = {SPECIES_REGION: 4000, RIVAL_REGION: 3000}
	game.rivals[0]["populations"] = {RIVAL_REGION: 1000}
	assert_true(FightRule.species_wins(game, RIVAL_REGION), "the setup gives the species the win")
	assert_true(RivalTurn.attack(game, SPECIES_REGION, RIVAL_REGION))
	assert_eq(game.populations[RIVAL_REGION], 5000, "3,000 were there and 2,000 came")
	assert_eq(game.populations[SPECIES_REGION], 2000)


static func _game(species: Array[String], rival: Array[String]) -> RefCounted:
	var game := FitTraits.without_drift(FightGame.make(species, rival))
	var apart := {"id": APART, "name": "Apart", "tier": 1, "requires": {}}
	apart["stats"] = {"stealth": 300, "senses": 300, "speed": 300}
	game.tree.append(apart)
	FightGame.changed(game)
	return game
