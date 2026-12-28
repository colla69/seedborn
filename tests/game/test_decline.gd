extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const Decline := preload("res://src/game/decline.gd")
const Bond := preload("res://src/game/bond.gd")
const ScriptedPlay := preload("res://tools/scripted_play.gd")
const ThreeTreeGame := preload("res://src/game/three_tree_game.gd")
const ThreeTrees := preload("res://src/evolution/three_trees.gd")

const ICE := "event:ice_age"
const FLARE := "event:solar_flare"
## The turns a played game may take to die out.
const MOST_TURNS := 80


## Seed 6, turn 21 on 23 Dec 2026: births did not replace the old under an Ice Age.
func test_a_fall_from_cut_births_counts_for_the_event_and_nothing_for_age() -> void:
	var decline := Decline.new()
	decline.count_step(3, _change(327_700, 476_000, 4_400), _ids(["ice_age"]))
	assert_eq(decline.last_losses, {3: {ICE: 476_000 - 327_700 + 4_400}})


func test_two_events_share_the_loss_and_the_first_takes_the_remainder() -> void:
	var decline := Decline.new()
	decline.count_step(3, _change(100, 200, 1), _ids(["ice_age", "solar_flare"]))
	assert_eq(decline.last_losses[3], {ICE: 51, FLARE: 50})


func test_two_events_of_one_type_add_up_under_one_key() -> void:
	var decline := Decline.new()
	decline.count_step(3, _change(0, 10, 0), _ids(["ice_age", "ice_age"]))
	assert_eq(decline.last_losses[3], {ICE: 10})


func test_without_an_event_a_shortfall_counts_as_too_few_births() -> void:
	var decline := Decline.new()
	decline.count_step(3, _change(40, 100, 0), _ids([]))
	assert_eq(decline.last_losses[3], {Decline.TOO_FEW_BIRTHS: 60})


func test_a_region_that_grows_has_no_entry() -> void:
	var decline := Decline.new()
	decline.count_step(3, _change(500, 100, 0), _ids(["ice_age"]))
	assert_eq(decline.last_losses, {})


func test_hunger_predators_fights_and_travel_count_under_their_own_key() -> void:
	var decline := Decline.new()
	decline.start_skip(1000, 1)
	var change := _change(100, 100, 0)
	change["deaths"][GameState.DEATH_HUNGER] = 7
	change["deaths"][GameState.DEATH_PREDATORS] = 5
	decline.count_step(3, change, _ids([]))
	var last_deaths := {3: {GameState.DEATH_RIVALS: 11, GameState.DEATH_TRAVEL: 13}}
	decline.finish_skip(last_deaths, 864)
	var losses := {
		GameState.DEATH_HUNGER: 7,
		GameState.DEATH_PREDATORS: 5,
		GameState.DEATH_RIVALS: 11,
		GameState.DEATH_TRAVEL: 13,
	}
	assert_eq(decline.last_losses[3], losses)
	assert_eq(decline.skips, [{"population": 1000, "regions": 1, "end": 864, "losses": losses}])


## Births − all deaths = growth − losses, growth being births above deaths of age, else 0.
func test_every_region_of_a_played_step_adds_up() -> void:
	var game := GameState.new_game(6, true)
	for turn: int in 21:
		ScriptedPlay.play_turn(game)
	assert_true(not game.populations.is_empty(), "still alive")
	var stats := Bond.species_stats(game)
	var hits: Dictionary = game.decline.hits(game.active_at(game.turn))
	for region_id: int in game.populations:
		var decline := Decline.new()
		var change: Dictionary = game._next_size(
			region_id,
			game.populations[region_id],
			game.fit(region_id),
			game.active_ids(),
			stats,
			0,
			game.cap(region_id)
		)
		decline.count_step(region_id, change, hits.get(region_id, [] as Array[String]))
		var died := 0
		for cause: String in change["deaths"]:
			died += change["deaths"][cause]
		var lost := 0
		for key: String in decline.last_losses.get(region_id, {}):
			lost += decline.last_losses[region_id][key]
		var growth := maxi(change["births"] - change["deaths"][GameState.DEATH_AGE], 0)
		assert_eq(change["births"] - died, growth - lost, "region %d" % region_id)


func test_the_fall_begins_at_the_last_skip_with_half_the_peak() -> void:
	var decline := Decline.new()
	# Peaked at 1000, fell to 300, recovered to 800, then fell for good.
	for population: int in [100, 1000, 300, 800, 400, 100]:
		decline.skips.append(
			{
				"population": population,
				"regions": floori(population / 100.0),
				"end": 0,
				"losses": {}
			}
		)
	decline.skips[3]["losses"] = {ICE: 30, GameState.DEATH_HUNGER: 10}
	decline.skips[5]["losses"] = {ICE: 30, Decline.TOO_FEW_BIRTHS: 10}
	decline.skips[1]["losses"] = {GameState.DEATH_PREDATORS: 500}
	var fall := decline.fall()
	assert_eq(fall["skips"], 3)
	assert_eq(fall["population"], 800)
	assert_eq(fall["regions"], 8)
	assert_eq(
		fall["causes"],
		[
			{"key": ICE, "count": 60, "percent": 75},
			{"key": Decline.TOO_FEW_BIRTHS, "count": 10, "percent": 13},
			{"key": GameState.DEATH_HUNGER, "count": 10, "percent": 13},
		]
	)


func test_a_game_without_skips_has_no_fall() -> void:
	assert_eq(Decline.new().fall(), {})


## Seed 6 until 25 Dec 2026: once the scripted play evolved on the three trees, its species
## spent the points that a missed trait needs.
func test_seed_2_dies_out_of_the_ice_age() -> void:
	var game := GameState.new_game_on_paths(2, true)
	for turn: int in MOST_TURNS:
		if game.populations.is_empty():
			break
		ScriptedPlay.play_turn(game)
	assert_true(game.populations.is_empty(), "died out")
	var causes: Array = game.decline.fall()["causes"]
	assert_eq(causes[0]["key"], ICE)
	assert_true(not game.decline.missed(game).is_empty(), "names a trait that could have helped")


## The fall begins at the second skip: the result kept before it counts, the one kept
## before the first skip does not.
func test_missed_names_what_could_be_bought_in_the_fall_once_and_at_most_two() -> void:
	var game := GameState.new_game(42, true)
	var step: Dictionary = game.three.growth.choices(ThreeTrees.trees()[0]["id"])[0]
	var bought: String = step["id"]
	game.evolution_points = 100
	assert_true(game.unlock(bought, ThreeTreeGame.NO_BIOME), "the species takes the step")
	var decline := Decline.new()
	for population: int in [1000, 600, 200]:
		decline.skips.append({"population": population, "regions": 1, "end": 0, "losses": {}})
	decline.remedies[0] = _found(3, [_remedy("before", 0)])
	decline.remedies[1] = _found(4, [_remedy("costly", 6), _remedy("first", 0, 2600)])
	decline.remedies[2] = _found(5, [_remedy(bought, 0), _remedy("first", 0, 900)])
	decline.remedies[3] = _found(6, [_remedy("second", 0), _remedy("third", 0)])
	var missed := decline.missed(game)
	var ids: Array[String] = []
	for remedy: Dictionary in missed:
		ids.append(remedy["entry"]["id"])
	assert_eq(ids, ["first", "second"] as Array[String])
	assert_eq(missed[0]["left"], 2600, "the numbers of its first appearance")
	assert_eq(missed[0]["region_id"], 4)
	assert_eq(missed[1]["region_id"], 6)


func test_a_game_without_skips_misses_nothing() -> void:
	assert_eq(Decline.new().missed(GameState.new_game(42, true)), [] as Array[Dictionary])


static func _found(region_id: int, remedies: Array[Dictionary]) -> Dictionary:
	return {"region_id": region_id, "remedies": remedies}


static func _remedy(id: String, short: int, left: int = 2000) -> Dictionary:
	var entry := {"id": id, "name": id, "biome": ThreeTreeGame.NO_BIOME}
	return {"entry": entry, "left": left, "without": 100, "short": short}


static func _change(births: int, age: int, events: int) -> Dictionary:
	return {
		"births": births,
		"deaths":
		{
			GameState.DEATH_AGE: age,
			GameState.DEATH_HUNGER: 0,
			GameState.DEATH_EVENTS: events,
			GameState.DEATH_PREDATORS: 0,
		},
		"next": 0,
	}


static func _ids(ids: Array) -> Array[String]:
	var typed: Array[String] = []
	typed.assign(ids)
	return typed
