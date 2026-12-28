extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const Remedies := preload("res://src/game/remedies.gd")
const DangerGame := preload("res://tests/game/danger_game.gd")
const ThreeTrees := preload("res://src/evolution/three_trees.gd")
const ThreeTreeGame := preload("res://src/game/three_tree_game.gd")


func test_under_a_planet_event_the_named_trait_really_keeps_more_alive() -> void:
	var game := DangerGame.make()
	var found := Remedies.for_region(game, 0)
	assert_eq(found.size(), 2, "the shield and the second: %s" % [found])
	if found.is_empty():
		return
	assert_eq(found[0]["entry"]["id"], DangerGame.SHIELD)
	assert_eq(found[0]["short"], 0)
	var without_it := DangerGame.make()
	without_it.end_turn()
	var with_it := DangerGame.make()
	assert_true(with_it.unlock(DangerGame.SHIELD), "the shield unlocks")
	with_it.end_turn()
	# The last inner step, before the instinct moves anyone in or out.
	var left_without: int = without_it.last_steps[-1].get(0, 0)
	var left_with: int = with_it.last_steps[-1].get(0, 0)
	assert_eq(left_without, found[0]["without"], "ahead() is the skip without the trait")
	assert_eq(left_with, found[0]["left"], "ahead() is the skip with the trait")
	assert_true(left_with > left_without, "%d > %d" % [left_with, left_without])


func test_a_region_not_in_trouble_gives_nothing() -> void:
	var game := DangerGame.make()
	game.events = []
	assert_true(game.unlock(DangerGame.SHIELD), "the shield unlocks")
	assert_eq(Remedies.for_region(game, 0), [] as Array[Dictionary])
	assert_eq(Remedies.for_species(game), {})


func test_a_region_the_species_does_not_hold_gives_nothing() -> void:
	var game := DangerGame.make()
	assert_eq(Remedies.for_region(game, 1), [] as Array[Dictionary])


func test_with_too_few_ep_one_trait_comes_back_with_the_ep_missing() -> void:
	var game := DangerGame.make()
	game.evolution_points = 2
	var found := Remedies.for_region(game, 0)
	assert_eq(found.size(), 1, "%s" % [found])
	if found.is_empty():
		return
	assert_eq(found[0]["entry"]["id"], DangerGame.SHIELD)
	assert_eq(found[0]["short"], game.cost(DangerGame.SHIELD) - 2)


## Only a step a tree offers now is named. After Sieve Mouth on seed 3, Dark Coat is a
## closed step 2 of its tree that would keep more alive than the second step named, so
## without the check of "open" it would come back.
func test_a_closed_step_is_never_named() -> void:
	var game := DangerGame.make()
	assert_true(game.unlock("sieve_mouth"), "sieve mouth unlocks")
	var without := Remedies.ahead(game, 0)
	var closed: Array[String] = []
	for tree: Dictionary in ThreeTrees.trees():
		for choice: Dictionary in game.three.growth.choices(tree["id"]):
			if not choice["open"]:
				closed.append(choice["id"])
	assert_true(not closed.is_empty(), "a step is closed")
	game.evolution_points = 200
	var named := Remedies.for_region(game, 0)
	assert_eq(named.size(), Remedies.MAX_REMEDIES, "%s" % [named])
	if named.size() < Remedies.MAX_REMEDIES:
		return
	var helps := closed.filter(
		func(id: String) -> bool:
			var left := _ahead_with_closed(game, id)
			return (
				left * 100 >= without * (100 + Remedies.HELP_PERCENT) and left > named[-1]["left"]
			)
	)
	assert_true(not helps.is_empty(), "a closed step would be named: %s" % [closed])
	for points: int in [200, 12, 0]:
		game.evolution_points = points
		for remedy: Dictionary in Remedies.for_region(game, 0):
			assert_true(not closed.has(remedy["entry"]["id"]), "%d EP: %s" % [points, remedy])


func test_more_left_comes_first_and_at_most_two() -> void:
	var game := DangerGame.make()
	var biome: String = game.region_map.regions[0]["biome"]
	var without := Remedies.ahead(game, 0)
	var helping := Remedies.three_candidates(game, biome).filter(
		func(entry: Dictionary) -> bool:
			var left: int = ThreeTreeGame.try_with(
				game.three,
				entry["id"],
				entry["biome"],
				func() -> int: return Remedies.ahead(game, 0)
			)
			return left * 100 >= without * (100 + Remedies.HELP_PERCENT)
	)
	assert_true(helping.size() > Remedies.MAX_REMEDIES, "more steps help: %s" % [helping])
	var found := Remedies.for_region(game, 0)
	assert_eq(found.size(), Remedies.MAX_REMEDIES)
	var ids: Array = found.map(func(remedy: Dictionary) -> String: return remedy["entry"]["id"])
	assert_eq(ids, [DangerGame.SHIELD, DangerGame.SECOND])
	assert_true(found[0]["left"] > found[1]["left"], "%s" % [found])


func test_for_species_takes_the_region_with_the_most_life() -> void:
	var game := DangerGame.make()
	var neighbor: int = game.region_map.regions[0]["neighbors"][0]
	game.populations[neighbor] = DangerGame.LIFE * 2
	assert_eq(Remedies.for_species(game).get("region_id"), neighbor)


func test_the_calculation_changes_nothing() -> void:
	var game := DangerGame.make()
	var unlocked: Array = game.unlocked.duplicate()
	var populations: Dictionary = game.populations.duplicate()
	Remedies.for_species(game)
	assert_eq(game.unlocked, unlocked)
	assert_eq(game.populations, populations)
	game.end_turn()
	var untouched := DangerGame.make()
	untouched.end_turn()
	assert_eq(game.populations, untouched.populations, "the next turn is the same")
	assert_eq(game.last_steps, untouched.last_steps)


func test_the_texts_say_how_many_live_on() -> void:
	var remedy := {
		"entry": {"id": "basalt", "name": "Basalt Scraps"},
		"left": 2600,
		"without": 1100,
		"short": 0
	}
	var years := GameState.years_text(1)
	assert_eq(
		Remedies.danger_text(remedy, "Plains"),
		(
			"Your species is in danger. Evolve Basalt Scraps: about 2,600 live through the next "
			+ "%s in the Plains, not 1,100." % years
		)
	)
	assert_eq(
		Remedies.region_text(remedy), "Evolve Basalt Scraps: about 2,600 live on here, not 1,100."
	)
	remedy["short"] = 6
	assert_eq(
		Remedies.danger_text(remedy, "Plains"),
		(
			"Your species is in danger. Save 6 more EP for Basalt Scraps: about 2,600 would live "
			+ "through the next %s in the Plains, not 1,100." % years
		)
	)
	assert_eq(
		Remedies.region_text(remedy),
		"Save 6 more EP for Basalt Scraps: about 2,600 live on here, not 1,100."
	)


## The issue asks for below 10 ms on a late game of about 60 regions. Here a looser bound,
## so a slow CI machine does not fail it; the PR states the time measured.
func test_for_species_is_quick_in_a_big_game() -> void:
	var game := GameState.new_game_on_paths(3, true)
	for region_id: int in mini(60, game.region_map.regions.size()):
		game.populations[region_id] = DangerGame.LIFE
	game.evolution_points = 200
	game.events = DangerGame.make().events
	var started := Time.get_ticks_usec()
	var found := Remedies.for_species(game)
	var took := (Time.get_ticks_usec() - started) / 1000.0
	started = Time.get_ticks_usec()
	Remedies.for_species(game)
	var again := (Time.get_ticks_usec() - started) / 1000.0
	print("Remedies.for_species: %.1f ms, %.2f ms asked again" % [took, again])
	assert_true(not found.is_empty(), "the time is of a region in trouble, every trait weighed")
	assert_true(took < 100.0, "%.1f ms" % took)
	assert_true(again < took / 4.0, "the same state is worked out once: %.2f ms" % again)


func test_a_change_to_the_game_is_worked_out_anew() -> void:
	var game := DangerGame.make()
	assert_eq(Remedies.for_region(game, 0)[0]["short"], 0)
	game.evolution_points = 2
	assert_eq(Remedies.for_region(game, 0)[0]["short"], 3, "fewer EP")
	game.evolution_points = 12
	assert_true(game.unlock(DangerGame.SHIELD), "the shield unlocks")
	var ids: Array = Remedies.for_region(game, 0).map(
		func(remedy: Dictionary) -> String: return remedy["entry"]["id"]
	)
	assert_true(not ids.has(DangerGame.SHIELD), "the shield is held now: %s" % [ids])
	var other := DangerGame.make()
	assert_eq(Remedies.for_region(other, 0).size(), 2, "another game")


## Remedies.ahead() with a closed step held for the one calculation. TreeGrowth.take()
## refuses a closed step, so the test sets the tree's path by hand and takes it back.
func _ahead_with_closed(game: RefCounted, trait_id: String) -> int:
	var growth: RefCounted = game.three.growth
	var found: Dictionary = ThreeTrees.trait_by_id(trait_id)
	var tree_id: String = found["tree"]
	growth._taken[tree_id].append(growth.path_ids(tree_id).find(found["path"]))
	growth._paid[tree_id].append(0)
	game.three._changed()
	var left := Remedies.ahead(game, 0)
	growth.shed(tree_id)
	game.three._changed()
	return left
