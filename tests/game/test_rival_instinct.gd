## A rival's instinct: it claims land by its own traits, flees the kinds of event it lived
## through, keeps away from the owners that beat it, and still fights or shares land when
## it meets the species.
extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const Instinct := preload("res://src/game/instinct.gd")
const InstinctMemory := preload("res://src/game/instinct_memory.gd")
const RivalInstinct := preload("res://src/game/rival_instinct.gd")
const RivalTurn := preload("res://src/game/rival_turn.gd")
const FitTraits := preload("res://tests/game/fit_traits.gd")
const FightGame := preload("res://tests/game/fight_game.gd")

const SetTreesGame := preload("res://tests/game/set_trees_game.gd")

const FULL := GameState.MAX_POPULATION
## The fit of every land in _game(); the rich land of _make_rich() fits better.
const POOR_FIT := SetTreesGame.POOR_FIT
const RICH := SetTreesGame.RICH
const FLOOD := "test_flood"
const QUAKE := "test_quake"
## Lifts three stats that "fits" leaves at zero, so a kind with it lives apart: a neighbour.
const APART := "apart"


func test_a_rival_with_a_sense_trait_claims_land_farther_out() -> void:
	var claimed: Array[bool] = []
	for senses: int in 2:
		var game := _old_game()
		_add_traits(game, "sense", senses)
		var middle := _busy_region(game)
		var good := _at_steps(game, middle, 3)
		_make_rich(game, good)
		_held(game)[middle] = FULL
		RivalInstinct.act(game, 0)
		claimed.append(_held(game).has(good))
	assert_eq(claimed, [false, true] as Array[bool], "claimed with no sense trait, with one")


func test_a_rival_with_more_body_traits_claims_more_hexes_a_skip() -> void:
	var counts: Array[int] = []
	for bodies: int in [0, Instinct.BODY_TRAITS_PER_CLAIM]:
		var game := _old_game()
		_add_traits(game, "body", bodies)
		_held(game)[_busy_region(game)] = FULL
		RivalInstinct.act(game, 0)
		counts.append(_held(game).size())
	assert_eq(counts, [2, 3] as Array[int], "held after a skip, with no body trait and with three")


func test_a_rival_spreads_with_no_random_draw() -> void:
	var held: Array[Dictionary] = []
	for _game_index: int in 2:
		var game := _game()
		_held(game)[_busy_region(game)] = FULL
		for turn: int in 3:
			game.turn = turn
			RivalInstinct.act(game, 0)
		held.append(_held(game))
	assert_eq(held[0], held[1])


func test_a_rival_remembers_an_event_it_lived_through() -> void:
	var game := _game()
	var middle := _busy_region(game)
	_held(game)[middle] = FULL
	game.events = [_event(FLOOD, game.turn, middle)]
	RivalInstinct.play(game, 0)
	# The event's own toll is not what this test looks at: some live on elsewhere.
	_held(game)[_at_steps(game, middle, 4)] = FULL
	RivalInstinct.note_skip_end(game)
	assert_eq(RivalTurn.memory_of(game, 0).events, {FLOOD: true})


func test_a_rival_flees_a_kind_of_event_it_lived_through_and_not_another() -> void:
	for kind: String in [FLOOD, QUAKE]:
		var game := _game()
		var middle := _busy_region(game)
		_held(game)[middle] = FULL
		RivalTurn.memory_of(game, 0).events[FLOOD] = true
		var event := _event(kind, game.turn + GameState.ANNOUNCE_TURNS, middle)
		game.events = [event]
		RivalInstinct.flee(game, [event])
		if kind == FLOOD:
			assert_true(not _held(game).has(middle), "left the remembered flood's path")
			assert_eq(_held(game).size(), 1)
			var refuge: int = _held(game).keys()[0]
			assert_true(_neighbours(game, middle).has(refuge), "into a neighbour")
			assert_eq(_held(game)[refuge], FULL, "all of them")
		else:
			assert_eq(_held(game), {middle: FULL}, "stayed in the path of an unknown kind")


func test_a_rival_keeps_two_steps_away_from_an_owner_it_lost_to() -> void:
	var game := _game()
	var middle := _busy_region(game)
	var rich: int = _neighbours(game, middle)[0]
	var species := _species_hex_near(game, middle, rich)
	_make_rich(game, rich)
	game.populations = {species: FULL}
	_held(game)[middle] = FULL
	var before: Dictionary = _held(game).duplicate()
	RivalInstinct.act(game, 0)
	assert_true(_held(game).has(rich), "without the memory, the rich land")
	game.rivals[0]["populations"] = before
	RivalTurn.memory_of(game, 0).note_loss(InstinctMemory.SPECIES)
	RivalInstinct.act(game, 0)
	assert_eq(_held(game).size(), 2, "claims other land")
	for id: int in _held(game):
		if id != middle:
			assert_true(_steps(game, id, species) > InstinctMemory.AVOID_REACH, "%d" % id)


func test_a_rival_keeps_away_from_another_rival_it_lost_to() -> void:
	var game := _game()
	var middle := _busy_region(game)
	var other := _at_steps(game, middle, 2)
	game.rivals.append({"name": "Others", "traits": [], "home": other, "populations": {}})
	game.rivals[1]["populations"] = {other: 1000}
	RivalTurn.memory_of(game, 0).note_loss(1)
	_held(game)[middle] = FULL
	RivalInstinct.act(game, 0)
	assert_eq(_held(game).size(), 2, "claims other land")
	for id: int in _held(game):
		if id != middle:
			assert_true(_steps(game, id, other) > InstinctMemory.AVOID_REACH, "%d" % id)


func test_a_rival_takes_free_land_before_it_meets_the_species() -> void:
	var game := FightGame.make(["fits", "never"], ["fits"])
	game.rivals[0]["populations"][FightGame.RIVAL_REGION] = 6000
	RivalInstinct.act(game, 0)
	assert_eq(game.contact.fights.size(), 0, "no fight")
	assert_eq(game.populations, {FightGame.SPECIES_REGION: 2000})
	assert_eq(game.rivals[0]["populations"].size(), 2, "it claimed free land")


func test_a_competitor_that_meets_the_species_fights_it() -> void:
	var game := FightGame.box_in(FightGame.make(["fits", "never"], ["fits"]))
	game.rivals[0]["populations"][FightGame.RIVAL_REGION] = 6000
	RivalInstinct.act(game, 0)
	assert_eq(game.contact.fights.size(), 1, "a fight was noted")
	assert_true(not game.populations.has(FightGame.SPECIES_REGION), "the stronger rival won")
	assert_eq(game.rival_at(FightGame.SPECIES_REGION), 0)


func test_a_rival_that_loses_a_fight_remembers_the_species() -> void:
	var game := FightGame.box_in(FightGame.make(["fits"], ["fits", "never"]))
	game.rivals[0]["populations"][FightGame.RIVAL_REGION] = 6000
	RivalInstinct.act(game, 0)
	assert_eq(game.populations.get(FightGame.SPECIES_REGION, 0), 2000, "the species held")
	assert_eq(RivalTurn.memory_of(game, 0).rivals, {InstinctMemory.SPECIES: true})


func test_a_neighbour_that_meets_the_species_shares_its_hex() -> void:
	var game := FightGame.box_in(FitTraits.without_drift(FightGame.make(["fits"], ["fits", APART])))
	var apart := {"id": APART, "name": "Apart", "tier": 1, "requires": {}}
	apart["stats"] = {"stealth": 300, "senses": 300, "speed": 300}
	game.tree.append(apart)
	game.rivals[0]["populations"][FightGame.RIVAL_REGION] = 6000
	RivalInstinct.act(game, 0)
	assert_eq(game.rivals[0]["populations"].get(FightGame.SPECIES_REGION, 0), 3000)
	assert_eq(game.populations[FightGame.SPECIES_REGION], 2000, "the species lost nobody")
	assert_eq(game.contact.fights.size(), 0, "no fight was noted")


## SetTreesGame with the species on no land: the rival fits every land POOR_FIT.
func _game() -> RefCounted:
	var game := SetTreesGame.make()
	game.populations = {}
	return game


## _game() on the old tree, for the rule that only it has: sense and body traits, as kinds
## of tree entries, widen the rival's reach and claims. The three trees have no such kinds.
func _old_game() -> RefCounted:
	# Old tree: goes with its code
	var plain := GameState.new_game(3, true, false)
	var game := FitTraits.level_lands(plain)
	game.tree = [FitTraits.at(POOR_FIT).merged({"id": "trait_0", "tier": 1})]
	game.unlocked = ["trait_0"] as Array[String]
	game.starting_count = 1
	for biome_id: String in game.opened_by:
		game.opened_by[biome_id] = ["trait_0"]
	game.opened_by[RICH] = ["trait_0"]
	game.populations = {}
	game.rivals = game.rivals.slice(0, 1)
	game.rivals[0]["populations"] = {}
	game.rivals[0]["traits"] = ["trait_0"] as Array[String]
	game.events = []
	game.predators = {}
	game.pending_choice = GameState.NO_CHOICE
	return FitTraits.without_drift(game)


func _held(game: RefCounted) -> Dictionary:
	return game.rivals[0]["populations"]


## Gives the rival of _old_game() count traits of the kind, with no stats, so its fit
## stays.
func _add_traits(game: RefCounted, kind: String, count: int) -> void:
	for index: int in count:
		var id := "%s_%d" % [kind, index]
		game.tree.append({"id": id, "tier": 1, "kind": kind, "requires": {}, "stats": {}})
		game.rivals[0]["traits"].append(id)


## Puts the hex in a land of its own where the rival fits three times as well.
func _make_rich(game: RefCounted, region_id: int) -> void:
	if game.three == null:
		game.region_map.regions[region_id]["biome"] = RICH
		game.land_weights[RICH] = {FitTraits.CARRIER: SetTreesGame.RICH_WEIGHT}
	else:
		SetTreesGame.make_rich(game, region_id)
	assert_true(game.rival_fit(0, region_id) > POOR_FIT, "rich land fits better")


## A hex AVOID_REACH steps from rich and not next to middle, so the rival does not meet it.
func _species_hex_near(game: RefCounted, middle: int, rich: int) -> int:
	for region: Dictionary in game.region_map.regions:
		var id: int = region["id"]
		if _steps(game, rich, id) == InstinctMemory.AVOID_REACH and _steps(game, middle, id) > 1:
			return id
	assert_true(false, "a hex two steps from %d" % rich)
	return GameState.NO_REGION


## The region with the most neighbours, the lowest id on a tie.
func _busy_region(game: RefCounted) -> int:
	var best := GameState.NO_REGION
	for region: Dictionary in game.region_map.regions:
		if (
			best == GameState.NO_REGION
			or region["neighbors"].size() > _neighbours(game, best).size()
		):
			best = region["id"]
	assert_true(_neighbours(game, best).size() >= 5, "a region with five neighbours")
	return best


func _neighbours(game: RefCounted, region_id: int) -> Array[int]:
	var found: Array[int] = []
	found.assign(game.region_map.regions[region_id]["neighbors"])
	found.sort()
	return found


## Hex steps from one hex to another over the whole map.
func _steps(game: RefCounted, from_id: int, to_id: int) -> int:
	var steps := {from_id: 0}
	var frontier: Array[int] = [from_id]
	while not steps.has(to_id):
		var next: Array[int] = []
		for id: int in frontier:
			for neighbour: int in _neighbours(game, id):
				if not steps.has(neighbour):
					steps[neighbour] = steps[id] + 1
					next.append(neighbour)
		frontier = next
	return steps[to_id]


## The lowest id this many steps from the region.
func _at_steps(game: RefCounted, region_id: int, count: int) -> int:
	for region: Dictionary in game.region_map.regions:
		var id: int = region["id"]
		if _steps(game, region_id, id) == count:
			return id
	assert_true(false, "a hex %d steps from %d" % [count, region_id])
	return GameState.NO_REGION


func _event(event_id: String, start_turn: int, region_id: int) -> Dictionary:
	return {
		"event_id": event_id,
		"start_turn": start_turn,
		"end_turn": start_turn,
		"regions": [region_id]
	}
