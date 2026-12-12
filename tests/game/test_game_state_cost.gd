## The price of a trait: the base price of its tier for the first three of that tier, then
## one step more for each further one (issue #312).
extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")


func test_the_first_three_tier_one_traits_cost_the_base_price_then_two_more_each() -> void:
	var game := _game_with_tiers()
	var costs: Array[int] = []
	for i: int in 5:
		costs.append(game.cost("t1_%d" % i))
		game.unlocked.append("t1_%d" % i)
	assert_eq(costs, [5, 5, 5, 7, 9] as Array[int])


func test_tier_one_traits_do_not_raise_the_tier_two_cost() -> void:
	var game := _game_with_tiers()
	for i: int in 5:
		game.unlocked.append("t1_%d" % i)
	assert_eq(game.cost("t2_0"), 10)


func test_the_fourth_tier_two_and_tier_three_traits_cost_one_step_more() -> void:
	var game := _game_with_tiers()
	for i: int in 3:
		game.unlocked.append("t2_%d" % i)
		game.unlocked.append("t3_%d" % i)
	assert_eq(game.cost("t2_3"), 14)
	assert_eq(game.cost("t3_3"), 28)


func test_starting_traits_do_not_count_toward_the_tier_price() -> void:
	var game := _game_with_tiers()
	game.unlocked = ["t1_0", "t1_1", "t1_2"] as Array[String]
	game.starting_count = 3
	assert_eq(game.cost("t1_3"), 5)


func test_a_lost_trait_no_longer_raises_the_price() -> void:
	var game := _game_with_tiers()
	for i: int in 4:
		game.unlocked.append("t1_%d" % i)
	assert_eq(game.cost("t1_4"), 9)
	game.unlocked.erase("t1_1")
	assert_eq(game.cost("t1_4"), 7)


## A game with five plain traits in each tier, t<tier>_<n>, and no starting trait.
func _game_with_tiers() -> RefCounted:
	var game := GameState.new_game(3, true)
	game.tree = []
	for tier: int in [1, 2, 3]:
		for i: int in 5:
			var id := "t%d_%d" % [tier, i]
			game.tree.append({"id": id, "name": id, "tier": tier, "requires": {}})
	game.unlocked = [] as Array[String]
	game.starting_count = 0
	return game
