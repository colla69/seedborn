## The species' memory: the kinds of event it lived through, which its instinct then flees
## by itself, and the rivals it lost a fight to, whose land the instinct keeps away from.
extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const Instinct := preload("res://src/game/instinct.gd")
const InstinctMemory := preload("res://src/game/instinct_memory.gd")
const Flight := preload("res://src/game/flight.gd")
const RivalTurn := preload("res://src/game/rival_turn.gd")
const Narration := preload("res://src/story/narration.gd")
const ChoiceGame := preload("res://tests/game/choice_game.gd")
const FightGame := preload("res://tests/game/fight_game.gd")
const FitTraits := preload("res://tests/game/fit_traits.gd")
const OpenMap := preload("res://tests/game/open_map.gd")
const FULL := GameState.MAX_POPULATION
const POOR_FIT := 20
const RICH := "test_rich"


func test_an_event_that_hit_them_and_that_they_lived_through_is_remembered() -> void:
	var game := _game()
	var held := _busy_region(game)
	var other := _neighbours(game, held)[0]
	var event_id: String = game.event_types.keys()[0]
	# Two hexes hit, and the kind is remembered once.
	game.events = [_event(event_id, game.turn, [held, other])]
	game.populations = {held: FULL, other: FULL}
	game.start_skip()
	game.finish_skip()
	assert_eq(game.memory.events, {event_id: true})


func test_an_event_that_missed_them_is_not_remembered() -> void:
	var game := _game()
	var held := _busy_region(game)
	var event_id: String = game.event_types.keys()[0]
	game.events = [_event(event_id, game.turn, [_apart_from(game, held)])]
	game.populations = {held: FULL}
	game.start_skip()
	game.finish_skip()
	assert_eq(game.memory.events, {})


func test_an_event_that_wiped_them_out_is_not_remembered() -> void:
	var game := _game()
	var held := _busy_region(game)
	var event_id: String = game.event_types.keys()[0]
	game.events = [_event(event_id, game.turn, [held])]
	game.populations = {held: FULL}
	game.memory.note_skip_start(game)
	game.populations = {}
	game.memory.note_skip_end(game)
	assert_eq(game.memory.events, {})


func test_an_event_is_remembered_only_once_it_ends() -> void:
	var game := _game()
	var held := _busy_region(game)
	var event_id: String = game.event_types.keys()[0]
	var event := _event(event_id, game.turn, [held])
	event["end_turn"] = game.turn + 1
	game.events = [event]
	game.populations = {held: FULL}
	game.memory.note_skip_start(game)
	game.memory.note_skip_end(game)
	assert_eq(game.memory.events, {}, "still striking")
	game.turn += 1
	game.memory.note_skip_start(game)
	game.memory.note_skip_end(game)
	assert_eq(game.memory.events, {event_id: true})


func test_a_remembered_kind_is_fled_when_announced_with_no_choice() -> void:
	var game := _announcing_game()
	var event: Dictionary = game.events[0]
	var event_name: String = game.event_types[event["event_id"]]["name"]
	game.memory.events[event["event_id"]] = true
	var total: int = game.total_population()
	game.start_skip()
	game.finish_skip()
	assert_eq(game.pending_choice, GameState.NO_CHOICE, "no choice opened")
	assert_eq(game.choices, {0: GameState.FLED})
	for region_id: int in event["regions"]:
		assert_true(not game.populations.has(region_id), "left %d" % region_id)
	var flights: Array = game.history.filter(
		func(entry: Dictionary) -> bool: return entry["text"].begins_with("Fled the ")
	)
	assert_eq(flights.size(), 1, str(flights))
	assert_eq(flights[0]["kind"], GameState.HISTORY_ACTION)
	var went: String = flights[0]["text"].trim_prefix("Fled the %s by instinct: " % event_name)
	assert_true(went != flights[0]["text"], flights[0]["text"])
	assert_true(went.ends_with(" went"), went)
	assert_true(total > 0)
	# The refuge may have the name of the land they left, or another name.
	var told := _choices_told(game, Flight.REMEMBERED)
	told.append_array(_choices_told(game, Flight.REMEMBERED_NEARBY))
	assert_eq(told.size(), 1, "the book tells the flight once")
	assert_eq(told[0]["slots"]["event"], event_name.to_lower())


func test_a_rival_met_on_the_turn_of_a_remembered_flight_opens_its_choice() -> void:
	var game := _announcing_game()
	var event: Dictionary = game.events[0]
	game.memory.events[event["event_id"]] = true
	var held: int = event["regions"].filter(func(id: int) -> bool: return game.populations.has(id))[0]
	var refuge: int = game._refuge(held, event)
	var beside: int = GameState.NO_REGION
	for neighbour: int in _neighbours(game, refuge):
		if not game.populations.has(neighbour) and not event["regions"].has(neighbour):
			beside = neighbour
	game.rivals = game.rivals.slice(0, 1)
	game.rivals[0]["populations"] = {}
	game.start_skip()
	# A competitor, with the same traits as the species, comes beside the refuge only after
	# the rivals' turn, so it fights no one before the meeting.
	game.rivals[0]["traits"] = game.unlocked.duplicate()
	game.rivals[0]["populations"] = {beside: 1000}
	game.finish_skip()
	assert_eq(game.pending_choice, GameState.NO_CHOICE, "the instinct fled")
	assert_true(not game.contact.borders(game, 0).is_empty(), "the rival borders the refuge")
	assert_eq(game.contact.pending, 0, "the meeting is not held back by the fled choice")


func test_an_unremembered_kind_opens_the_choice() -> void:
	var game := _announcing_game()
	game.memory.events[_other_event_id(game, game.events[0]["event_id"])] = true
	game.start_skip()
	game.finish_skip()
	assert_eq(game.pending_choice, 0, "the choice waits for the player")
	assert_eq(game.choices, {})
	assert_eq(_choices_told(game, Flight.REMEMBERED), [])


func test_a_remembered_kind_that_cannot_be_fled_opens_the_choice() -> void:
	var game := _announcing_game()
	game.memory.events[game.events[0]["event_id"]] = true
	# The event covers every held hex and all their neighbours, so no neighbour can take
	# them in.
	var covered := {}
	for region_id: int in game.populations:
		covered[region_id] = true
		for neighbour: int in game.region_map.regions[region_id]["neighbors"]:
			covered[neighbour] = true
	var regions: Array[int] = []
	regions.assign(covered.keys())
	game.events[0]["regions"] = regions
	game.start_skip()
	game.finish_skip()
	assert_eq(game.pending_choice, 0)
	assert_true(not game.can_flee(), "nowhere to flee")


func test_a_lost_attack_is_remembered_for_that_rival_only() -> void:
	var game := _two_rival_fight()
	assert_true(not RivalTurn.attack(game, FightGame.SPECIES_REGION, FightGame.RIVAL_REGION))
	assert_eq(game.memory.rivals, {0: true})


func test_a_lost_defence_is_remembered_for_that_rival_only() -> void:
	var game := _two_rival_fight()
	RivalTurn.fight(game, 0, FightGame.SPECIES_REGION, 1000)
	assert_true(not game.populations.has(FightGame.SPECIES_REGION), "the rival won")
	assert_eq(game.memory.rivals, {0: true})


func test_a_won_fight_is_not_remembered() -> void:
	var game := FightGame.make(["fits"], ["fits", "never"])
	assert_true(RivalTurn.attack(game, FightGame.SPECIES_REGION, FightGame.RIVAL_REGION))
	assert_eq(game.memory.rivals, {})


func test_the_instinct_claims_nothing_near_a_rival_that_beat_them() -> void:
	for mood: String in [Instinct.SETTLE, Instinct.EXPAND]:
		var game := _game()
		var middle := _busy_region(game)
		var rival := _at_steps(game, middle, 2)
		game.rivals[0]["populations"] = {rival: 1000}
		var near: Array[int] = _neighbours(game, middle).filter(
			func(id: int) -> bool: return _steps(game, id, rival) == 1
		)
		for id: int in near:
			_make_rich(game, id)
		game.populations = {middle: FULL}
		game.set_mood(mood)
		var before: Dictionary = game.populations.duplicate()
		Instinct.act(game)
		var claimed: Array = game.last_instinct_claims.duplicate()
		var label := "%s: without the memory, the rich land" % mood
		assert_true(not claimed.is_empty() and near.has(claimed[0]), label)
		game.populations = before
		game.last_instinct_claims.clear()
		game.memory.note_loss(0)
		# The heading draws the instinct toward the rival, and does not open its land.
		game.set_heading(near[0])
		Instinct.act(game)
		assert_true(not game.last_instinct_claims.is_empty(), "%s claims other land" % mood)
		for id: int in game.populations:
			if id != middle:
				assert_true(_steps(game, id, rival) > InstinctMemory.AVOID_REACH, "%d" % id)


func test_kept_away_reaches_two_steps_from_remembered_rivals_only() -> void:
	var game := _game()
	var middle := _busy_region(game)
	game.rivals[0]["populations"] = {middle: 1000}
	assert_eq(InstinctMemory.kept_away(game), {}, "no rival remembered")
	game.memory.note_loss(0)
	var kept := InstinctMemory.kept_away(game)
	for region: Dictionary in game.region_map.regions:
		var id: int = region["id"]
		assert_eq(kept.has(id), _steps(game, middle, id) <= InstinctMemory.AVOID_REACH, "%d" % id)


## A game whose one event, the one ChoiceGame announces, is announced again at the end of
## the next skip. The species holds and does not leave on its own.
func _announcing_game() -> RefCounted:
	var game := OpenMap.all_open(ChoiceGame.new_game())
	var event: Dictionary = game.events[game.pending_choice]
	var length: int = event["end_turn"] - event["start_turn"]
	event["start_turn"] = game.turn + 1 + GameState.ANNOUNCE_TURNS
	event["end_turn"] = event["start_turn"] + length
	game.events = [event]
	game.pending_choice = GameState.NO_CHOICE
	game.set_mood(Instinct.HOLD)
	return game


func _other_event_id(game: RefCounted, event_id: String) -> String:
	for id: String in game.event_types:
		if id != event_id:
			return id
	return ""


func _choices_told(game: RefCounted, choice: String) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for entry: Dictionary in game.narration.record:
		if entry["kind"] == Narration.RECORD_CHOICE and entry["choice"] == choice:
			found.append(entry)
	return found


## FightGame's fight that the species loses, with a second rival far away that it never
## meets.
func _two_rival_fight() -> RefCounted:
	var game := FightGame.make(["fits", "never"], ["fits"])
	var far: Dictionary = game.rivals[0].duplicate(true)
	far["name"] = "Farlings"
	far["populations"] = {_apart_from(game, FightGame.SPECIES_REGION): 1000}
	game.rivals.append(far)
	return game


## As in test_instinct.gd: one trait that fits every land POOR_FIT, every biome open, one
## rival with no land, no events or predators.
func _game() -> RefCounted:
	# Old tree: goes with its code
	var plain := GameState.new_game(3, true, false)
	var game := FitTraits.level_lands(plain)
	game.tree = [FitTraits.at(POOR_FIT).merged({"id": "trait_0", "tier": 1})]
	game.unlocked = ["trait_0"] as Array[String]
	game.starting_count = 1
	for biome_id: String in game.opened_by:
		game.opened_by[biome_id] = ["trait_0"]
	game.rivals = game.rivals.slice(0, 1)
	game.rivals[0]["populations"] = {}
	game.rivals[0]["traits"] = ["trait_0"] as Array[String]
	game.events = []
	game.predators = {}
	game.pending_choice = GameState.NO_CHOICE
	game.turn = 6
	return FitTraits.without_drift(game)


func _make_rich(game: RefCounted, region_id: int) -> void:
	game.region_map.regions[region_id]["biome"] = RICH
	game.opened_by[RICH] = ["trait_0"]
	game.land_weights[RICH] = {FitTraits.CARRIER: 3}


func _busy_region(game: RefCounted) -> int:
	var best := GameState.NO_REGION
	for region: Dictionary in game.region_map.regions:
		if region["id"] == game.start_region:
			continue
		if (
			best == GameState.NO_REGION
			or region["neighbors"].size() > _neighbours(game, best).size()
		):
			best = region["id"]
	return best


func _neighbours(game: RefCounted, region_id: int) -> Array[int]:
	var found: Array[int] = []
	found.assign(game.region_map.regions[region_id]["neighbors"])
	found.sort()
	return found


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


func _at_steps(game: RefCounted, region_id: int, count: int) -> int:
	for region: Dictionary in game.region_map.regions:
		var id: int = region["id"]
		if id != game.start_region and _steps(game, region_id, id) == count:
			return id
	return GameState.NO_REGION


func _apart_from(game: RefCounted, region_id: int) -> int:
	for region: Dictionary in game.region_map.regions:
		var id: int = region["id"]
		if id != game.start_region and _steps(game, region_id, id) > 2:
			return id
	return GameState.NO_REGION


func _event(event_id: String, start_turn: int, regions: Array[int]) -> Dictionary:
	return {
		"event_id": event_id,
		"start_turn": start_turn,
		"end_turn": start_turn,
		"regions": regions,
	}
