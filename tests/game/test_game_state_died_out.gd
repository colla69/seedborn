## The skill tree of a species that has died out is only for reading.
extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")


func test_a_species_that_died_out_cannot_unlock_and_keeps_its_ep() -> void:
	var game := GameState.new_game(3, true)
	game.tree = [{"id": "root", "name": "Root", "tier": 1, "requires": {}}]
	game.unlocked = [] as Array[String]
	game.evolution_points = 999
	assert_eq(game.node_state("root"), GameState.NodeState.CAN_UNLOCK, "alive, it could")
	game.populations = {}
	assert_eq(game.can_unlock("root"), "Your species has died out.")
	assert_eq(game.node_state("root"), GameState.NodeState.LOCKED)
	assert_true(not game.unlock("root"), "no unlock")
	assert_eq(game.evolution_points, 999)
	assert_eq(game.unlocked, [] as Array[String])
