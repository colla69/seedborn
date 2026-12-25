## A species that has died out cannot unlock anything.
extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")


func test_a_species_that_died_out_cannot_unlock_and_keeps_its_ep() -> void:
	var game := GameState.new_game(3, true)
	game.trait_entries = [{"id": "root", "name": "Root", "tier": 1, "requires": {}}]
	game.unlocked = [] as Array[String]
	game.evolution_points = 999
	game.populations = {}
	assert_eq(game.can_unlock("root"), "Your species has died out.")
	assert_true(not game.unlock("root"), "no unlock")
	assert_eq(game.evolution_points, 999)
	assert_eq(game.unlocked, [] as Array[String])
