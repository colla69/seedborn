## Rivals on the three trees: their start, their free step or answer every six skips,
## 60 turns on ten seeds, and the old tree left as it was.
extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const RivalTrees := preload("res://src/game/rival_trees.gd")
const RivalTurn := preload("res://src/game/rival_turn.gd")
const RivalGenerator := preload("res://src/world/rival_generator.gd")
const ThreeTrees := preload("res://src/evolution/three_trees.gd")
const ThreeTreeGame := preload("res://src/game/three_tree_game.gd")
const ScriptedPlay := preload("res://tools/scripted_play.gd")

const TURNS := 60


func test_rivals_grow_over_sixty_turns_on_ten_seeds_the_same_way_twice() -> void:
	for seed_value: int in range(1, 11):
		var game := GameState.new_game(seed_value, seed_value % 2 == 0, true)
		var start: Array[int] = []
		for index: int in game.rivals.size():
			start.append(_held_count(game, index))
		_play(game)
		for index: int in game.rivals.size():
			if game.rivals[index]["populations"].is_empty():
				continue
			var grew := _held_count(game, index) > start[index]
			assert_true(grew, "seed %d rival %d grew" % [seed_value, index])
		if seed_value <= 2:
			var again := GameState.new_game(seed_value, seed_value % 2 == 0, true)
			_play(again)
			assert_eq(_rivals_of(again), _rivals_of(game), "seed %d twice" % seed_value)


func test_a_rival_starts_with_step_one_in_one_or_two_trees_and_its_home_open() -> void:
	var game := GameState.new_game(4, true, true)
	for index: int in game.rivals.size():
		var trees := RivalTrees.of(game, index)
		var steps: int = trees.growth.held().size()
		assert_true(steps >= 1 and steps <= RivalTrees.MOST_START_TREES, "rival %d" % index)
		var home: int = game.rivals[index]["home"]
		assert_true(trees.groups.has_group(_biome(game, home)), "a group at home")
		assert_true(RivalTurn.is_open(game, index, home), "home is open")
		assert_eq(game.rivals[index]["traits"], [ThreeTreeGame.ROOT_ID])


func test_the_rivals_keep_the_names_homes_and_sizes_of_the_generator() -> void:
	var game := GameState.new_game(5, false, true)
	var old := GameState.new_game(5, false, false)
	assert_eq(game.rivals.size(), old.rivals.size())
	for index: int in game.rivals.size():
		for key: String in ["name", "home", "populations"]:
			assert_eq(game.rivals[index][key], old.rivals[index][key], key)


func test_a_rival_with_an_open_offer_takes_an_answer() -> void:
	var game := GameState.new_game(3, true, true)
	var trees := RivalTrees.of(game, 0)
	var biome := _biome(game, game.rivals[0]["home"])
	var came := {}
	for found: Dictionary in ThreeTrees.answers():
		var dangers: Array = came.get_or_add(biome, [])
		if not dangers.has(found["danger"]):
			dangers.append(found["danger"])
	trees.groups.end_stretch({}, came, trees.places(), {})
	assert_true(_has_open_offer(trees, biome), "an offer with a place")
	var steps: int = trees.growth.held().size()
	var taken := RivalTrees.grow(game, 0)
	assert_true(ThreeTrees.trait_by_id(taken).has("level"), "%s is an answer" % taken)
	assert_eq(trees.growth.held().size(), steps, "no step taken")
	var found := ThreeTrees.trait_by_id(taken)
	assert_eq(trees.groups.held_level(biome, found["danger"], found["tree"]), found["level"])


func test_a_rival_without_an_open_offer_takes_a_step() -> void:
	var game := GameState.new_game(3, true, true)
	var trees := RivalTrees.of(game, 0)
	assert_true(not _has_open_offer(trees, _biome(game, game.rivals[0]["home"])), "no offer")
	var steps: int = trees.growth.held().size()
	var taken := RivalTrees.grow(game, 0)
	assert_true(not ThreeTrees.trait_by_id(taken).has("level"), "%s is a step" % taken)
	assert_eq(trees.growth.held().size(), steps + 1)
	assert_true(trees.growth.held().has(taken))


func test_a_step_weighs_at_least_one() -> void:
	var game := GameState.new_game(8, false, true)
	for index: int in game.rivals.size():
		for step_id: String in RivalTrees._open_steps(RivalTrees.of(game, index)):
			assert_true(RivalTrees.weight_of(game, index, step_id) >= 1, step_id)


func test_a_rival_grows_only_on_its_skip() -> void:
	var game := GameState.new_game(1, true, true)
	var seed_value := 1
	while game.rivals.size() < 2:
		seed_value += 1
		game = GameState.new_game(seed_value, true, true)
	var last: int = game.rivals.size() - 1
	assert_true(last >= 1, "two rivals or more")
	var before := _held_count(game, last)
	game.turn = RivalTrees.STEP_SKIPS * 2 - last
	RivalTrees.end_stretch(game)
	assert_eq(_held_count(game, last), before + 1, "(turn + index) % 6 == 0")
	before = _held_count(game, last)
	game.turn += 1
	RivalTrees.end_stretch(game)
	assert_eq(_held_count(game, last), before, "not its skip")


func test_on_the_old_tree_rivals_have_no_trees() -> void:
	var game := GameState.new_game(5, false, false)
	var made: Array = RivalGenerator.generate(
		5, game.tree, game.region_map, game.start_region, game.opened_by
	)
	for index: int in game.rivals.size():
		assert_eq(RivalTrees.of(game, index), null)
		assert_eq(game.rivals[index]["traits"], made[index]["traits"])


func _play(game: GameState) -> void:
	for turn: int in TURNS:
		ScriptedPlay.play_turn(game)
		if game.mutation.waits(game):
			game.mutation.keep(game)


## The steps of the rival's trees and the answer levels its groups hold.
func _held_count(game: GameState, index: int) -> int:
	var trees := RivalTrees.of(game, index)
	var count: int = trees.growth.held().size()
	for biome: String in trees.held_biomes(game):
		for found: Dictionary in ThreeTrees.answers():
			if (
				int(found["level"])
				<= trees.groups.held_level(biome, found["danger"], found["tree"])
			):
				count += 1
	return count


func _rivals_of(game: GameState) -> Array:
	var found: Array = []
	for index: int in game.rivals.size():
		var trees := RivalTrees.of(game, index)
		found.append([trees.growth.held(), game.rivals[index]["populations"].duplicate()])
	return found


func _has_open_offer(trees: RefCounted, biome: String) -> bool:
	for offer: Dictionary in trees.groups.offers(biome):
		if offer["open"]:
			return true
	return false


func _biome(game: GameState, region_id: int) -> String:
	return game.region_map.regions[region_id]["biome"]
