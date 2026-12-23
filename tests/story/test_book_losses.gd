extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const Narration := preload("res://src/story/narration.gd")
const Book := preload("res://src/story/book.gd")


## Seed 5 lost Mist Dome to drift five times, and data/book.json has four drift lines, so
## the book told "Where they lived, nothing asked for Mist Dome, and it was lost." twice.
## Since issue #574 a trait that fades and returns is not news: the book tells its first
## gain and its last loss, each once.
func test_a_trait_that_fades_and_returns_is_told_gained_once_and_lost_once() -> void:
	var game := GameState.new_game(42, true)
	var record: Array[Dictionary] = game.narration.record
	var slots := {"trait": "Mist Dome", "lands": ""}
	for loss: int in 6:
		var turn: int = game.turn + 10 * loss
		var gain := {"kind": Narration.RECORD_CHOICE, "turn": turn, "choice": "unlock"}
		gain["slots"] = slots
		var drift := {"kind": Narration.RECORD_CHOICE, "turn": turn + 5, "choice": "drift"}
		drift["slots"] = slots
		record.append_array([gain, drift])
	var told: Array[String] = []
	for sentence: Dictionary in Book.sentences(game):
		var text: String = sentence["text"]
		if text.contains("Mist Dome"):
			told.append(text)
	assert_eq(told.size(), 2, str(told))
