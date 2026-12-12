extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const TurnHint := preload("res://src/game/turn_hint.gd")
const FitTraits := preload("res://tests/game/fit_traits.gd")


func test_can_evolve_with_enough_ep_for_a_tier_1_trait() -> void:
	var game := _game_with_a_spare_trait()
	game.evolution_points = 12
	assert_true(TurnHint.can_evolve(game), "12 EP pays for the spare trait")


func test_cannot_evolve_with_0_ep() -> void:
	var game := _game_with_a_spare_trait()
	game.evolution_points = 0
	assert_true(not TurnHint.can_evolve(game), "0 EP pays for nothing")


## A game on seed 3 whose species holds one trait, with one tier 1 trait left to unlock.
func _game_with_a_spare_trait() -> RefCounted:
	var game := FitTraits.level_lands(GameState.new_game(3, true))
	var entry := FitTraits.full()
	entry.merge({"id": "fixture", "name": "Fixture", "tier": 1})
	game.tree = [entry, {"id": "spare", "name": "Spare", "tier": 1, "requires": {}}]
	game.unlocked = ["fixture"] as Array[String]
	return game


func test_way_out_names_no_trait_the_species_cannot_pay_for() -> void:
	var game := GameState.new_game(42, true)
	var start: int = game.start_region
	assert_true(not TurnHint.way_out(game, start).is_empty(), "the start pays for an opener")
	game.evolution_points = 0
	assert_eq(TurnHint.way_out(game, start), {})
