## The book of a species without the Spark of Mind has no closing line.
extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const Book := preload("res://src/story/book.gd")


func test_a_species_without_the_spark_gets_no_closing_line() -> void:
	var game := GameState.new_game(27, true)
	assert_true(not game.chapter_done(), "chapter 1 goes on")
	var told: Array[Dictionary] = Book.sentences(game)
	assert_true(
		told.all(func(sentence: Dictionary) -> bool: return sentence["kind"] != Book.CLOSING)
	)
