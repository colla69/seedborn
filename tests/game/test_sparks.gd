extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const Sparks := preload("res://src/game/sparks.gd")
const OpenMap := preload("res://tests/game/open_map.gd")
const FitTraits := preload("res://tests/game/fit_traits.gd")

const SIZE := 5000
const STEPS := 40


func test_the_same_seed_and_choices_give_the_same_sparks() -> void:
	var first := _game_with_trait(FitTraits.full())
	var second := _game_with_trait(FitTraits.full())
	var placed := 0
	for index: int in STEPS:
		for game: RefCounted in [first, second]:
			game.turn = 1 + floori(index / float(GameState.SKIP_STEPS))
			Sparks.after_step(game, index % GameState.SKIP_STEPS)
		assert_eq(first.sparks, second.sparks, "step %d" % index)
		placed += first.sparks.values().count(Sparks.LIFE_STEPS)
	# About one in four steps, so 40 steps without one would mean the draw never hits.
	assert_true(placed > 0, "no spark in %d steps" % STEPS)


func test_a_skip_places_sparks_only_on_held_regions() -> void:
	var game := _game_with_trait(FitTraits.full())
	for _skip: int in 3:
		game.end_turn()
		for region_id: int in game.sparks:
			assert_true(game.populations.has(region_id), str(game.sparks))


func test_a_spark_pays_3_on_a_good_region() -> void:
	var game := _game_with_trait(FitTraits.full())
	game.sparks = {0: Sparks.LIFE_STEPS}
	assert_eq(game.collect_spark(0), Sparks.POINTS)
	assert_eq(game.evolution_points, 3)
	assert_eq(game.last_step_points, [{"region": 0, "amount": 3, "source": GameState.POINTS_SPARK}])
	assert_eq(game.history.back()["kind"], GameState.HISTORY_POINTS)


func test_a_spark_pays_5_on_a_harsh_region() -> void:
	var game := _game_with_trait(FitTraits.at(25))
	game.sparks = {0: Sparks.LIFE_STEPS}
	assert_eq(game.collect_spark(0), Sparks.HARSH_POINTS)
	assert_eq(game.evolution_points, 5)


func test_collecting_twice_pays_once() -> void:
	var game := _game_with_trait(FitTraits.full())
	game.sparks = {0: Sparks.LIFE_STEPS}
	game.collect_spark(0)
	assert_eq(game.collect_spark(0), 0)
	assert_eq(game.evolution_points, Sparks.POINTS)
	assert_eq(game.last_step_points.size(), 1)


func test_a_spark_fades_after_4_steps() -> void:
	var game := _game_with_trait(FitTraits.full())
	game.sparks = {0: Sparks.LIFE_STEPS}
	for step: int in Sparks.LIFE_STEPS - 1:
		Sparks.after_step(game, step)
		assert_true(game.sparks.has(0), "faded after %d steps" % (step + 1))
	Sparks.after_step(game, Sparks.LIFE_STEPS - 1)
	assert_true(not game.sparks.has(0), "still there after %d steps" % Sparks.LIFE_STEPS)
	assert_eq(game.collect_spark(0), 0)


func test_a_spark_fades_at_once_when_the_species_leaves() -> void:
	var game := _game_with_trait(FitTraits.full())
	game.sparks = {0: Sparks.LIFE_STEPS}
	game.populations.erase(0)
	assert_eq(Sparks.shown(game), [] as Array[int])
	assert_eq(game.collect_spark(0), 0)
	assert_eq(game.evolution_points, 0)


func _game_with_trait(entry: Dictionary) -> RefCounted:
	# Old tree: goes with its code
	var game := GameState.new_game(3, true, false)
	var made_up: Dictionary = entry.duplicate()
	made_up["id"] = "trait_0"
	made_up["tier"] = 1
	game.tree = [made_up]
	game.unlocked = ["trait_0"] as Array[String]
	game.starting_count = 1
	game.evolution_points = 0
	game.populations = {0: SIZE, 1: SIZE}
	return FitTraits.level_lands(OpenMap.all_open(game))
