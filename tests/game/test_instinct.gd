# gdlint: disable=max-public-methods
## The instinct: at the end of each skip the species claims land and leaves bad land by
## itself, by its mood, its heading and the kinds of its traits.
extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const Instinct := preload("res://src/game/instinct.gd")
const Osmosis := preload("res://src/game/osmosis.gd")
const FitTraits := preload("res://tests/game/fit_traits.gd")
const PopulationScale := preload("res://src/core/population_scale.gd")
const SetTreesGame := preload("res://tests/game/set_trees_game.gd")
const RivalInstinct := preload("res://src/game/rival_instinct.gd")
const RivalTrees := preload("res://src/game/rival_trees.gd")
const ThreeTrees := preload("res://src/evolution/three_trees.gd")
const PartGrowth := preload("res://src/evolution/part_growth.gd")
## A planet on which every step of Senses and Body is open.
const TREE_SEED := 3

const FULL := GameState.MAX_POPULATION
## A turn on which the SETTLE mood claims land, and one on which it does not.
const CLAIM_TURN := Osmosis.CLAIM_SKIPS * 2
const NO_CLAIM_TURN := CLAIM_TURN + 1
## The fit of every land in _game(), and of the rich land of _make_rich().
const POOR_FIT := SetTreesGame.POOR_FIT
const RICH := SetTreesGame.RICH
## New games that play skips with no tap, and the skips each may take to claim in SETTLE.
const PLAYED_SEEDS: Array[int] = [1, 2, 3]
const PLAYED_SKIPS := 9


func test_a_new_game_settles_with_no_heading() -> void:
	var game := GameState.new_game(3, true)
	assert_eq(game.mood, Instinct.SETTLE)
	assert_eq(game.heading, GameState.NO_REGION)
	game.set_mood(Instinct.EXPAND)
	game.set_heading(5)
	assert_eq(game.mood, Instinct.EXPAND)
	assert_eq(game.heading, 5)


func test_hold_claims_nothing() -> void:
	var game := _game()
	var middle := _busy_region(game)
	game.populations = {middle: FULL}
	game.set_mood(Instinct.HOLD)
	Instinct.act(game)
	assert_eq(game.populations, {middle: FULL})
	assert_eq(game.last_instinct_claims, [] as Array[int])


func test_settle_seeps_into_the_best_fitting_free_neighbour_as_osmosis_did() -> void:
	var game := _game()
	var middle := _busy_region(game)
	_make_rich(game, _neighbours(game, middle)[2])
	game.populations = {middle: FULL}
	var expected := _neighbours(game, middle)[2]
	Instinct.act(game)
	assert_eq(game.last_instinct_claims, [expected] as Array[int])
	assert_eq(game.populations.size(), 2, str(game.populations))
	assert_eq(
		game.populations[expected], PopulationScale.round_down(FULL * Osmosis.SEEP_PERCENT / 100.0)
	)
	assert_eq(game.populations[middle] + game.populations[expected], FULL)
	var last: Dictionary = game.history.back()
	assert_eq(last["kind"], GameState.HISTORY_ACTION)
	assert_eq(last["region"], expected)
	assert_true(last["text"].begins_with("Seeped into "), last["text"])


func test_settle_lets_only_the_largest_full_edge_region_claim() -> void:
	var game := _game()
	var first := _busy_region(game)
	var second := _apart_from(game, first)
	game.populations = {first: FULL - 500, second: FULL}
	Instinct.act(game)
	assert_eq(game.populations.size(), 3, str(game.populations))
	assert_eq(game.last_instinct_claims.size(), 1)
	assert_true(_neighbours(game, second).has(game.last_instinct_claims[0]), "the larger seeps")


func test_settle_claims_land_in_played_skips_of_a_new_game() -> void:
	for seed_value: int in PLAYED_SEEDS:
		var game := GameState.new_game(seed_value, true)
		assert_eq(game.mood, Instinct.SETTLE)
		var claimed := false
		for _skip: int in PLAYED_SKIPS:
			game.end_turn()
			if not game.last_instinct_claims.is_empty():
				claimed = true
				break
		assert_true(claimed, "seed %d claims land in %d skips" % [seed_value, PLAYED_SKIPS])


func test_a_species_hex_near_half_its_cap_seeps_and_a_rivals_does_not() -> void:
	var game := _game()
	var middle := _busy_region(game)
	var half := PopulationScale.round_down(FULL / 2.0)
	game.populations = {middle: half}
	Instinct.act(game)
	assert_eq(game.last_instinct_claims.size(), 1, str(game.populations))
	var rival := _game()
	rival.populations = {}
	rival.rivals[0]["populations"] = {middle: half}
	Osmosis.flow_rivals(rival)
	assert_eq(rival.rivals[0]["populations"].size(), 1, "a rival keeps FULL_PERCENT")


func test_settle_seeps_toward_the_heading_over_a_better_fit_and_clears_it() -> void:
	var game := _game()
	var middle := _busy_region(game)
	var neighbours := _neighbours(game, middle)
	var richer := neighbours[0]
	var heading: int = neighbours.back()
	_make_rich(game, richer)
	game.populations = {middle: FULL}
	game.set_heading(heading)
	Instinct.act(game)
	assert_eq(game.last_instinct_claims, [heading] as Array[int])
	assert_true(not game.populations.has(richer), "the better fit loses to the heading")
	assert_eq(game.heading, GameState.NO_REGION, "reached, so it clears")


func test_settle_seeps_from_the_full_hex_nearer_the_heading() -> void:
	var game := _game()
	var first := _busy_region(game)
	var second := _apart_from(game, first)
	var heading: int = _neighbours(game, second).back()
	game.populations = {first: FULL, second: FULL - 500}
	game.set_heading(heading)
	Instinct.act(game)
	assert_eq(game.last_instinct_claims, [heading] as Array[int])
	assert_eq(game.populations[first], FULL, "the larger hex farther away keeps its group")


func test_the_heading_comes_before_fit_in_expand() -> void:
	assert_eq(Osmosis.HEADING_BONUS, GameState.FIT_MAX + 1)
	var game := _game()
	var middle := _busy_region(game)
	var neighbours := _neighbours(game, middle)
	var richer := neighbours[0]
	var heading: int = neighbours.back()
	_make_rich(game, richer)
	assert_true(game.fit(richer) - game.fit(heading) > 10, "fits far apart")
	game.populations = {middle: FULL}
	game.set_mood(Instinct.EXPAND)
	game.set_heading(heading)
	Instinct.act(game)
	assert_true(game.last_instinct_claims.has(heading), str(game.last_instinct_claims))
	assert_true(not game.populations.has(richer), "the better fit loses to the heading")


func test_settle_claims_nothing_on_a_turn_that_is_not_a_claim_turn() -> void:
	var game := _game()
	var middle := _busy_region(game)
	game.populations = {middle: FULL}
	game.turn = NO_CLAIM_TURN
	Instinct.act(game)
	assert_eq(game.populations, {middle: FULL})
	assert_eq(game.last_instinct_claims, [] as Array[int])


func test_expand_claims_one_hex_a_skip_as_a_spread_of_half() -> void:
	var game := _game()
	var middle := _busy_region(game)
	game.populations = {middle: FULL}
	game.turn = NO_CLAIM_TURN
	game.set_mood(Instinct.EXPAND)
	assert_eq(Instinct.claims_per_skip(game), 1)
	var history_size: int = game.history.size()
	Instinct.act(game)
	assert_eq(_spread_lines(game, history_size).size(), 1, str(game.history))
	assert_eq(game.populations[middle], FULL - PopulationScale.round_down(FULL / 2.0), "half went")
	assert_true(not game.last_instinct_claims.is_empty())
	for id: int in game.last_instinct_claims:
		assert_true(game.populations.has(id), "claimed %d" % id)


## Every BODY_STEPS_PER_CLAIM steps of the Body tree claim one more hex a skip.
func test_body_step_3_claims_two_hexes_a_skip() -> void:
	var game := GameState.new_game(TREE_SEED, true)
	assert_eq(Instinct.claims_per_skip(game), 1)
	_climb(game.three, PartGrowth.BODY, 2)
	_climb(game.three, PartGrowth.SENSES, PartGrowth.MAX_HEIGHT)
	assert_eq(Instinct.claims_per_skip(game), 1, "Body step 2; Senses steps do not count")
	_climb(game.three, PartGrowth.BODY, 1)
	assert_eq(Instinct.claims_per_skip(game), 2, "Body step 3")


## Each step of the Senses tree reaches one hex further.
func test_each_senses_step_reaches_one_hex_further() -> void:
	var game := GameState.new_game(TREE_SEED, true)
	assert_eq(Instinct.sense_reach(game), 2)
	_climb(game.three, PartGrowth.BODY, PartGrowth.MAX_HEIGHT)
	assert_eq(Instinct.sense_reach(game), 2, "Body steps do not count")
	_climb(game.three, PartGrowth.SENSES, 1)
	assert_eq(Instinct.sense_reach(game), 3)
	_climb(game.three, PartGrowth.SENSES, 2)
	assert_eq(Instinct.sense_reach(game), 5)


## An answer belongs to one group, not to the species, so it does not count.
func test_an_answer_changes_neither_reach_nor_claims() -> void:
	var game := GameState.new_game(TREE_SEED, true)
	_climb(game.three, PartGrowth.SENSES, 1)
	_climb(game.three, PartGrowth.BODY, 2)
	var biome: String = game.three.held_biomes(game)[0]
	var given := 0
	for answer_id: String in game.three.groups.free_answers(biome):
		var found := ThreeTrees.trait_by_id(answer_id)
		if found["tree"] == PartGrowth.SENSES or found["tree"] == PartGrowth.BODY:
			game.three.give(biome, answer_id)
			given += 1
	assert_true(given > 0, "the group holds answers of Senses or Body")
	assert_eq(Instinct.sense_reach(game), 3)
	assert_eq(Instinct.claims_per_skip(game), 1)


## A rival senses by its own Senses tree: one more level claims a rich hex one step past
## its reach, and the species' Senses levels do not lend it the reach.
func test_a_rivals_reach_follows_its_own_trees() -> void:
	for rival_senses: int in [0, 1]:
		var game := _game()
		var middle := _busy_region(game)
		game.populations = {}
		game.rivals[0]["populations"] = {middle: FULL}
		_climb(game.three, PartGrowth.SENSES, PartGrowth.MAX_HEIGHT)
		var rival_trees := RivalTrees.of(game, 0)
		var start := Instinct.reach_of(rival_trees.growth.height(PartGrowth.SENSES))
		var good := _at_steps(game, middle, start + 1)
		_make_rich(game, good)
		_climb(rival_trees, PartGrowth.SENSES, rival_senses)
		RivalInstinct.act(game, 0)
		assert_eq(
			game.rivals[0]["populations"].has(good),
			rival_senses == 1,
			"rival with %d Senses steps" % rival_senses
		)


## A small edge hex sends no group, but the species senses from it all the same.
func test_reach_counts_from_held_land_too_small_to_send_a_group() -> void:
	var game := _game()
	var middle := _busy_region(game)
	var good := _at_steps(game, middle, 3)
	var edge := (
		_neighbours(game, middle).filter(func(id: int) -> bool: return _steps(game, id, good) == 2)[0]
		as int
	)
	_make_rich(game, good)
	game.populations = {middle: FULL, edge: GameState.SPREAD_MIN_POPULATION - 1}
	game.set_mood(Instinct.EXPAND)
	Instinct.act(game)
	assert_true(game.last_instinct_claims.has(good), str(game.last_instinct_claims))


func test_sense_reach_stops_at_its_most() -> void:
	assert_eq(Instinct.reach_of(Instinct.SENSE_REACH_MAX + 2), Instinct.SENSE_REACH_MAX)


func test_a_heading_draws_the_claim_and_clears_once_reached() -> void:
	var game := _game()
	var middle := _busy_region(game)
	var far := _at_steps(game, middle, 3)
	game.populations = {middle: FULL}
	game.set_mood(Instinct.EXPAND)
	game.set_heading(far)
	Instinct.act(game)
	var target: int = game.history.back()["region"]
	assert_true(
		_steps(game, far, target) < _steps(game, far, middle), "%d is toward %d" % [target, far]
	)
	assert_eq(game.heading, far, "not reached yet")
	var reached := _game()
	reached.populations = {middle: FULL}
	reached.set_mood(Instinct.EXPAND)
	var next: int = _neighbours(reached, middle).back()
	reached.set_heading(next)
	Instinct.act(reached)
	assert_true(reached.last_instinct_claims.has(next), str(reached.last_instinct_claims))
	assert_eq(reached.heading, GameState.NO_REGION, "reached, so it clears")


func test_a_shrinking_hex_moves_to_better_land_except_in_hold() -> void:
	for mood: String in Instinct.MOODS:
		var game := _game()
		var bad := _busy_region(game)
		var good := _at_steps(game, bad, 2)
		_make_rich(game, good)
		game.populations = {bad: 5000}
		game.last_births = {bad: 100}
		game.last_deaths = {bad: {GameState.DEATH_HUNGER: 700}}
		game.turn = NO_CLAIM_TURN
		game.set_mood(mood)
		Instinct.act(game)
		if mood == Instinct.HOLD:
			assert_eq(game.populations, {bad: 5000}, "it holds")
			continue
		assert_true(not game.populations.has(bad), "%s: left %s" % [mood, game.populations])
		assert_true(game.populations.has(good), "%s: moved to the better land" % mood)
		var moves: Array = game.history.filter(
			func(entry: Dictionary) -> bool: return entry["text"].begins_with("Moved to ")
		)
		assert_eq(moves.size(), 1, "%s: one move, in the history" % mood)
		assert_true(moves[0].get(Instinct.BY_INSTINCT, false), "%s: marked, no tap" % mood)


## The hex that shrank most already sits on the best land, so the next one moves.
func test_the_next_shrinking_hex_moves_when_the_worst_has_nowhere_better() -> void:
	var game := _game()
	var poor := _busy_region(game)
	var good := _at_steps(game, poor, 2)
	var rich: int = _neighbours(game, poor)[0]
	_make_rich(game, good)
	_make_rich(game, rich)
	game.populations = {poor: 5000, rich: 5000}
	game.last_births = {poor: 100, rich: 100}
	game.last_deaths = {poor: {GameState.DEATH_HUNGER: 700}, rich: {GameState.DEATH_HUNGER: 900}}
	game.turn = NO_CLAIM_TURN
	Instinct.act(game)
	assert_true(not game.populations.has(poor), "the poor hex left: %s" % game.populations)
	assert_true(game.populations.has(good), str(game.populations))
	assert_eq(game.populations[rich], 5000, "the worst stays")


func test_a_hex_that_grew_stays() -> void:
	var game := _game()
	var middle := _busy_region(game)
	_make_rich(game, _at_steps(game, middle, 2))
	game.populations = {middle: 5000}
	game.last_births = {middle: 600}
	game.last_deaths = {middle: {GameState.DEATH_HUNGER: 100}}
	game.turn = NO_CLAIM_TURN
	Instinct.act(game)
	assert_eq(game.populations, {middle: 5000})


## Seed 117 emptied a full Plains on turn 15 because a seasonal dip counted as shrinking.
func test_a_full_hex_that_dips_a_little_stays() -> void:
	var game := _game()
	var home := _busy_region(game)
	_make_rich(game, _at_steps(game, home, 2))
	var full: int = game.cap(home)
	game.populations = {home: full}
	game.last_births = {home: 100}
	game.last_deaths = {home: {GameState.DEATH_HUNGER: 100 + int(full * 0.05)}}
	game.turn = NO_CLAIM_TURN
	Instinct.act(game)
	assert_eq(game.populations, {home: full})


## A loss of no more than SHRINK_SHARE of the hex, or any loss in a hex at its cap, stays.
func test_a_small_loss_or_a_full_hex_stays() -> void:
	var cases: Array[Array] = [[5000, 500], [0, 3000]]
	for case: Array in cases:
		var game := _game()
		var home := _busy_region(game)
		_make_rich(game, _at_steps(game, home, 2))
		var population: int = case[0] if case[0] > 0 else game.cap(home)
		game.populations = {home: population}
		game.last_births = {home: 100}
		game.last_deaths = {home: {GameState.DEATH_HUNGER: 100 + int(case[1])}}
		game.turn = NO_CLAIM_TURN
		Instinct.act(game)
		assert_eq(game.populations, {home: population}, "loss %d of %d" % [case[1], population])


func test_no_claim_into_closed_rival_or_event_land() -> void:
	for mood: String in [Instinct.SETTLE, Instinct.EXPAND]:
		var game := _game()
		var middle := _busy_region(game)
		# The start region is always open, so it cannot stand for a closed one.
		var neighbours := _neighbours(game, middle)
		neighbours.erase(game.start_region)
		var closed := neighbours[0]
		# The home biome is always open, so the closed hex gets a biome of its own.
		SetTreesGame.close(game, closed, "test_closed")
		assert_true(not game.is_open(closed), "closed")
		var rival := neighbours[1]
		game.rivals[0]["populations"] = {rival: 1000}
		var event_id: String = game.event_types.keys()[0]
		var announced := neighbours[2]
		var striking := neighbours[3]
		game.events = [
			_event(event_id, game.turn + 1, announced),
			_event(event_id, game.turn, striking),
		]
		# The open ones fit best, so only the rule keeps the instinct out.
		for id: int in [rival, announced, striking]:
			_make_rich(game, id)
		game.populations = {middle: FULL}
		game.set_mood(mood)
		Instinct.act(game)
		assert_true(not game.last_instinct_claims.is_empty(), "%s claims other land" % mood)
		for id: int in [closed, rival, announced, striking]:
			assert_true(not game.populations.has(id), "%s: no claim of %d" % [mood, id])


func test_the_same_state_gives_the_same_result() -> void:
	var results: Array[Dictionary] = []
	for _run: int in 2:
		var game := _game()
		var middle := _busy_region(game)
		game.populations = {middle: FULL}
		game.set_mood(Instinct.EXPAND)
		# The three trees give one claim an act, so two acts make an order of claims.
		Instinct.act(game)
		Instinct.act(game)
		results.append(game.populations)
	assert_true(results[0].size() > 2, "more than one claim: %s" % results[0])
	assert_eq(results[0], results[1])


func test_a_skip_runs_the_instinct_and_a_later_skip_clears_its_claims() -> void:
	var game := _game()
	var middle := _busy_region(game)
	# Without the inner steps, so the test sets the population it looks at.
	game.start_skip()
	game.populations = {middle: FULL}
	game.finish_skip()
	assert_eq(game.last_instinct_claims.size(), 1, str(game.populations))
	assert_true(game.populations.has(game.last_instinct_claims[0]))
	game.start_skip()
	assert_eq(game.last_instinct_claims, [] as Array[int], "a new skip clears the claims")


## SetTreesGame on a claim turn: the species fits every land POOR_FIT.
func _game() -> RefCounted:
	var game := SetTreesGame.make()
	game.turn = CLAIM_TURN
	return game


## Takes the first open choices of the tree, for free, until the tree stands steps levels
## higher or at PartGrowth.MAX_HEIGHT.
func _climb(trees: RefCounted, tree_id: String, steps: int) -> void:
	var goal := mini(trees.growth.height(tree_id) + steps, PartGrowth.MAX_HEIGHT)
	for _try: int in PartGrowth.MAX_HEIGHT * PartGrowth.HELD_PER_LEVEL * 2:
		if trees.growth.height(tree_id) >= goal:
			return
		var held: Array[String] = trees.growth.held()
		var open: Array = trees.growth.choices(tree_id).filter(
			func(choice: Dictionary) -> bool: return choice["open"] and not held.has(choice["id"])
		)
		assert_true(not open.is_empty(), "%s has an open step" % tree_id)
		if open.is_empty():
			return
		trees.growth.take(open[0]["id"], 0, open[0]["part"])
		trees.groups.set_places(trees.places())
		trees._changed()
	assert_true(trees.growth.height(tree_id) >= goal, "%s grew to %d" % [tree_id, goal])


## Puts the hex in a land of its own where the species fits three times as well.
func _make_rich(game: RefCounted, region_id: int) -> void:
	SetTreesGame.make_rich(game, region_id)
	assert_true(game.fit(region_id) > POOR_FIT, "rich land fits better")


func _spread_lines(game: RefCounted, from_index: int) -> Array:
	return game.history.slice(from_index).filter(
		func(entry: Dictionary) -> bool: return entry["text"].begins_with("Spread to ")
	)


## The region with the most neighbours, the lowest id on a tie, not the start region.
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


## The lowest id this many steps from the region, not the start region.
func _at_steps(game: RefCounted, region_id: int, count: int) -> int:
	for region: Dictionary in game.region_map.regions:
		var id: int = region["id"]
		if id != game.start_region and _steps(game, region_id, id) == count:
			return id
	assert_true(false, "a hex %d steps from %d" % [count, region_id])
	return GameState.NO_REGION


## A region that neither is nor touches region_id, nor shares a neighbour with it.
func _apart_from(game: RefCounted, region_id: int) -> int:
	for region: Dictionary in game.region_map.regions:
		var id: int = region["id"]
		if id != game.start_region and _steps(game, region_id, id) > 2:
			return id
	return GameState.NO_REGION


func _event(event_id: String, start_turn: int, region_id: int) -> Dictionary:
	return {
		"event_id": event_id,
		"start_turn": start_turn,
		"end_turn": start_turn,
		"regions": [region_id]
	}
