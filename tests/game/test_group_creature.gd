## The new creature of a group, read from a game on the three trees.
extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const GroupCreature := preload("res://src/game/group_creature.gd")
const CreatureBuild := preload("res://src/render/creature_build.gd")
const CreatureForm := preload("res://src/evolution/creature_form.gd")
const ThreeTrees := preload("res://src/evolution/three_trees.gd")

const RICH := 1000


func test_the_look_holds_the_seed_and_the_traits_of_the_trees() -> void:
	var game := GameState.new_game(3, true, true)
	var home := _home(game)
	_grow_one_step(game)
	var look := GroupCreature.look(game, home)
	var seed_form: RefCounted = CreatureForm.of(game.world_seed, game.planet, [])
	assert_eq(look["plan"], seed_form.plan)
	assert_eq(look["thickness"], seed_form.thickness)
	assert_eq(look["length"], seed_form.length)
	assert_eq(look["eyes"], seed_form.eyes)
	assert_eq(look["traits"], game.three.growth.held())


func test_two_groups_with_different_answers_give_different_creatures() -> void:
	var game := GameState.new_game(3, true, true)
	var home := _home(game)
	var other := _settle_elsewhere(game)
	var answer := _free_answer(game, home)
	game.three.give(home, answer)
	assert_true(GroupCreature.look(game, home)["traits"].has(answer))
	assert_true(not GroupCreature.look(game, other)["traits"].has(answer))
	var at_home := GroupCreature.of(game, home)
	var away := GroupCreature.of(game, other)
	assert_true(
		at_home["primitives"] != away["primitives"] or at_home["features"] != away["features"]
	)
	assert_eq(GroupCreature.of(game, home), at_home, "the same input gives the same creature")


func test_the_land_comes_from_the_group_biome() -> void:
	var game := GameState.new_game(3, true, true)
	var home := _home(game)
	var other := _settle_elsewhere(game)
	assert_eq(
		GroupCreature.of(game, other)["land"], CreatureBuild.colours(game.planet, other)["land"]
	)
	assert_true(GroupCreature.of(game, other)["land"] != GroupCreature.of(game, home)["land"])


func test_the_whole_species_shows_the_home_group_or_else_the_first() -> void:
	var game := GameState.new_game(3, true, true)
	var home := _home(game)
	var other := _settle_elsewhere(game)
	assert_eq(GroupCreature.shown_biome(game), home)
	game.populations.erase(game.start_region)
	for region: Dictionary in game.region_map.regions:
		if region["biome"] == home:
			game.populations.erase(region["id"])
	assert_eq(GroupCreature.shown_biome(game), other, "no group at home")
	game.populations.clear()
	assert_eq(GroupCreature.shown_biome(game), home, "no group at all")


## The map plays the evolution moment when the creature holds the kept trait, and on the
## three trees neither a step nor an answer goes into game.unlocked.
func test_the_creature_holds_a_new_step_and_a_new_answer_of_its_group() -> void:
	var game := GameState.new_game(3, true, true)
	var home := _home(game)
	var other := _settle_elsewhere(game)
	var step := _grow_one_step(game)
	assert_true(GroupCreature.holds(game, home, step), "a step, at home")
	assert_true(GroupCreature.holds(game, other, step), "a step, in every group")
	assert_true(GroupCreature.holds(game, "", step), "a step, in the shown group")
	assert_true(not game.unlocked.has(step))
	var answer := _free_answer(game, home)
	assert_true(not GroupCreature.holds(game, home, answer), "not before it is given")
	game.three.give(home, answer)
	assert_true(GroupCreature.holds(game, home, answer), "an answer, in its group")
	assert_true(not GroupCreature.holds(game, other, answer), "and not in another")
	assert_true(not game.unlocked.has(answer))


func test_only_a_game_on_the_three_trees_has_the_new_creature() -> void:
	assert_true(GroupCreature.is_new(GameState.new_game(3, true)))
	# Old tree: goes with its code
	assert_true(not GroupCreature.is_new(GameState.new_game(3, true, false)))


func _home(game: RefCounted) -> String:
	return game.region_map.regions[game.start_region]["biome"]


## Takes the first path step the species can take now and gives its id.
func _grow_one_step(game: RefCounted) -> String:
	game.evolution_points = RICH
	for offer: Dictionary in game.three.open_now(game):
		if ThreeTrees.trait_by_id(offer["id"]).has("path"):
			assert_true(game.unlock(offer["id"], offer["biome"]), offer["id"])
			return offer["id"]
	return ""


## A level 1 answer a mutation could give the group in biome, once the trees have grown
## enough steps to give it a place.
func _free_answer(game: RefCounted, biome: String) -> String:
	for _try: int in 10:
		var free: Array[String] = game.three.groups.free_answers(biome)
		if not free.is_empty():
			return free[0]
		_grow_one_step(game)
	assert_true(false, "no free answer in %s" % biome)
	return ""


## Puts some of the species in a region of another biome and settles its group there.
func _settle_elsewhere(game: RefCounted) -> String:
	var home := _home(game)
	for region: Dictionary in game.region_map.regions:
		if region["biome"] != home:
			game.populations[region["id"]] = 100
			game.three.groups.settle(region["biome"])
			return region["biome"]
	return home
