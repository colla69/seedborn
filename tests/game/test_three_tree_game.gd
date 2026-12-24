## A game on the three trees, behind the Debug switch "Three trees": its start, its groups,
## the harm of the dangers, the Hunters, the switch, and 60 turns of a simple player.
extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const ThreeTreeGame := preload("res://src/game/three_tree_game.gd")
const ThreeTrees := preload("res://src/evolution/three_trees.gd")
const ClockSettings := preload("res://src/game/clock_settings.gd")
const ScriptedPlay := preload("res://tools/scripted_play.gd")
const SeedRng := preload("res://src/core/seed_rng.gd")
const RegionMap := preload("res://src/world/region_map.gd")
const DebugScene := preload("res://src/main.tscn")
const TraitCatalog := preload("res://src/evolution/trait_catalog.gd")
const GameClock := preload("res://src/game/game_clock.gd")

const SETTINGS_PATH := "user://test_three_trees_settings.cfg"
const TURNS := 60
const RICH := 10000


func test_a_simple_player_plays_sixty_turns_on_ten_seeds_the_same_way_twice() -> void:
	for seed_value: int in range(1, 11):
		var first := _play(seed_value)
		assert_true(first["turn"] > TURNS, "seed %d played %d turns" % [seed_value, TURNS])
		assert_true(not first["taken"].is_empty(), "seed %d took a trait" % seed_value)
		if seed_value <= 2:
			assert_eq(_play(seed_value), first, "seed %d twice" % seed_value)


func test_the_species_starts_with_the_seed_of_life_and_five_points() -> void:
	var game := GameState.new_game(7, true, true)
	assert_eq(game.unlocked, ["seed_of_life"])
	assert_eq(game.evolution_points, ThreeTreeGame.START_POINTS)
	assert_eq(ThreeTreeGame.START_POINTS, 5)
	assert_true(game.region_map.is_inner(game.start_region), "life begins on an inner hex")
	assert_eq(game.start_region, GameState.new_game(7, true, true).start_region, "same seed")
	assert_true(game.three.groups.has_group(_biome(game, game.start_region)), "home group")


func test_the_home_biome_is_drawn_with_its_label() -> void:
	var game := GameState.new_game(11, false, true)
	var biomes: Array[String] = []
	for region: Dictionary in game.region_map.regions:
		if game.region_map.is_inner(region["id"]) and not biomes.has(region["biome"]):
			biomes.append(region["biome"])
	biomes.sort()
	var rng := SeedRng.new(SeedRng.derive(11, ThreeTreeGame.START_BIOME_LABEL))
	var biome: String = rng.pick(biomes)
	assert_eq(game.start_region, RegionMap.start_region_in(11, game.region_map, biome))


func test_the_spark_of_mind_is_evolved_only_once() -> void:
	var game := GameState.new_game(6, true, true)
	game.unlocked.append(TraitCatalog.SPARK_ID)
	game.evolution_points = RICH
	assert_eq(game.can_unlock(TraitCatalog.SPARK_ID), ThreeTreeGame.HAS_SPARK)
	for offer: Dictionary in game.three.open_now(game):
		assert_true(offer["id"] != TraitCatalog.SPARK_ID, "not offered again")


# Old tree: goes with its code
func test_the_old_tree_game_has_no_three_trees() -> void:
	assert_eq(GameState.new_game(7, true, false).three, null)


func test_two_groups_with_different_answers_have_different_stats() -> void:
	var game := GameState.new_game(3, true, true)
	var home := _biome(game, game.start_region)
	var other := _settle_elsewhere(game)
	var answer := _free_answer(game, home)
	assert_eq(game.three.group_stats(game, home), game.three.group_stats(game, other), "alike")
	game.three.give(home, answer)
	assert_true(
		game.three.group_stats(game, home) != game.three.group_stats(game, other),
		"%s makes the home group's stats differ" % answer
	)


func test_an_answer_lowers_the_harm_of_its_own_danger_and_of_no_other() -> void:
	var game := GameState.new_game(5, true, true)
	var home := _biome(game, game.start_region)
	var answer := _free_answer(game, home)
	var before := _harms(game)
	var danger: String = ThreeTrees.trait_by_id(answer)["danger"]
	game.three.give(home, answer)
	var after := _harms(game)
	for other: String in before:
		if other == danger:
			assert_true(after[other] < before[other], "%s lowers %s" % [answer, other])
		else:
			assert_eq(after[other], before[other], "%s leaves %s" % [answer, other])


func test_the_map_forecast_counts_the_group_and_its_answers_as_the_step_does() -> void:
	var game := GameState.new_game(5, true, true)
	var home := _biome(game, game.start_region)
	var clock: RefCounted = GameClock.new(game)
	var step_seconds: float = GameClock.YEARS_PER_STEP / GameClock.YEARS_PER_SECOND
	var misses: Array[String] = []
	clock.advance(step_seconds * 0.5)
	for step: int in GameState.SKIP_STEPS * 3:
		var forecasts := _forecasts(clock, game)
		if step == 1:
			# A kept mutation between two steps must renew the forecast.
			game.three.give(home, _free_answer(game, home))
			forecasts = _forecasts(clock, game)
		var inner: bool = clock._next_step != 0 and clock._next_step != GameState.SKIP_STEPS - 1
		clock.advance(step_seconds)
		# Fights at the start of a skip and the moves at its end are not foreseen.
		if not inner:
			continue
		for region_id: int in forecasts:
			var after: int = game.populations.get(region_id, 0)
			if after != forecasts[region_id]:
				misses.append(
					"step %d region %d: %d, %d" % [step, region_id, forecasts[region_id], after]
				)
	assert_eq(misses, [] as Array[String], "forecast, then the population after the step")


func test_hunters_come_after_three_skips_of_eating_and_need_a_skip_off_to_come_again() -> void:
	var game := GameState.new_game(9, true, true)
	var home := _biome(game, game.start_region)
	var seen: Array[bool] = []
	for eats: bool in [true, true, true, true, false, true, true, true]:
		game.last_deaths = {game.start_region: {"predators": 1 if eats else 0}}
		game.three.end_stretch(game)
		seen.append(game.three._present.get(home, []).has(ThreeTreeGame.HUNTERS))
	assert_eq(seen, [false, false, true, true, false, false, false, true])


func test_the_switch_is_saved_and_a_running_game_keeps_its_kind() -> void:
	DirAccess.remove_absolute(SETTINGS_PATH)
	assert_true(ClockSettings.three_trees(SETTINGS_PATH), "on by default")
	var debug := _debug()
	var toggle: CheckButton = debug.find_child("ThreeTreesToggle", true, false)
	assert_true(toggle.button_pressed, "the toggle starts on")
	toggle.button_pressed = false
	assert_true(not ClockSettings.three_trees(SETTINGS_PATH), "off is saved")
	var map := _back(debug)
	var old_game: RefCounted = map.get("_game")
	assert_true(old_game.three == null, "the next new game plays the old tree")
	map.free()
	var game := GameState.new_game(42, true, true)
	var again := _debug()
	again.keep_game(game)
	map = _back(again)
	assert_true(map.get("_game") == game and game.three != null, "the running game keeps it")
	map.free()
	DirAccess.remove_absolute(SETTINGS_PATH)


func test_a_value_saved_under_the_old_key_is_ignored() -> void:
	DirAccess.remove_absolute(SETTINGS_PATH)
	var file := ConfigFile.new()
	file.set_value("clock", "three_trees", false)
	file.save(SETTINGS_PATH)
	assert_true(ClockSettings.three_trees(SETTINGS_PATH), "the old key does not switch it off")
	DirAccess.remove_absolute(SETTINGS_PATH)


func test_debug_keeps_the_switch_and_has_no_testing_list() -> void:
	var game := GameState.new_game(42, true, true)
	var debug: Control = DebugScene.instantiate()
	debug.clock_settings_path = SETTINGS_PATH
	debug.start_with(42, true)
	debug.keep_game(game)
	(Engine.get_main_loop() as SceneTree).root.add_child(debug)
	assert_true(debug.find_child("ThreeTreesToggle", true, false) != null, "the switch stays")
	assert_true(
		debug.find_child("ThreeTreesList", true, false) == null, "the tree screen took over"
	)
	debug.free()


## Plays the turns as ScriptedPlay does, keeping each mutation and taking the cheapest
## open trait or answer, and returns what the game ended with.
func _play(seed_value: int) -> Dictionary:
	var game := GameState.new_game(seed_value, seed_value % 2 == 0, true)
	var taken: Array[String] = []
	for turn: int in TURNS:
		ScriptedPlay.play_turn(game)
		if game.mutation.waits(game):
			game.mutation.keep(game)
		var cheapest := {}
		for offer: Dictionary in game.three.open_now(game):
			if cheapest.is_empty() or offer["cost"] < cheapest["cost"]:
				cheapest = offer
		if not cheapest.is_empty():
			assert_true(game.unlock(cheapest["id"], cheapest["biome"]), cheapest["id"])
			taken.append(cheapest["id"])
	var places: Dictionary = game.populations.duplicate()
	return {
		"turn": game.turn,
		"taken": taken,
		"points": game.evolution_points,
		"unlocked": game.unlocked.duplicate(),
		"populations": places,
		"stats": game.three.species_stats(game),
	}


## A level 1 answer a mutation could give the group in biome, once the trees have grown
## enough steps to give it a place.
func _free_answer(game: RefCounted, biome: String) -> String:
	game.evolution_points = RICH
	for i: int in 10:
		var free: Array[String] = game.three.groups.free_answers(biome)
		if not free.is_empty():
			return free[0]
		for offer: Dictionary in game.three.open_now(game):
			if ThreeTrees.trait_by_id(offer["id"]).has("path"):
				game.unlock(offer["id"], offer["biome"])
				break
	assert_true(false, "no free answer in %s" % biome)
	return ""


## Region → the population the map shows it heading for at the next step.
func _forecasts(clock: RefCounted, game: RefCounted) -> Dictionary:
	var forecasts := {}
	for region_id: int in game.populations:
		forecasts[region_id] = clock._next_population(region_id, game.populations[region_id])
	return forecasts


func _harms(game: RefCounted) -> Dictionary:
	var harms := {}
	for danger: String in ["hunters", "storm", "cold", "heat", "famine"]:
		harms[danger] = game.three.harm(game, game.start_region, danger)
	return harms


## Puts some of the species in a region of another biome and settles its group there.
func _settle_elsewhere(game: RefCounted) -> String:
	var home := _biome(game, game.start_region)
	for region: Dictionary in game.region_map.regions:
		if region["biome"] != home:
			game.populations[region["id"]] = 100
			game.three.groups.settle(region["biome"])
			return region["biome"]
	return home


func _biome(game: RefCounted, region_id: int) -> String:
	return game.region_map.regions[region_id]["biome"]


func _debug() -> Control:
	var debug: Control = DebugScene.instantiate()
	debug.clock_settings_path = SETTINGS_PATH
	debug.start_with(42, true)
	(Engine.get_main_loop() as SceneTree).root.add_child(debug)
	return debug


func _back(debug: Control) -> Control:
	var root := (Engine.get_main_loop() as SceneTree).root
	debug.get_node("%BackButton").pressed.emit()
	if is_instance_valid(debug) and debug.is_inside_tree():
		debug.free()
	return root.get_child(root.get_child_count() - 1)
