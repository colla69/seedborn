extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const Narration := preload("res://src/story/narration.gd")
const Book := preload("res://src/story/book.gd")


## Seed 5 lost Mist Dome to drift five times, and data/book.json has four drift lines, so
## the book told "Where they lived, nothing asked for Mist Dome, and it was lost." twice.
## A loss with all its lines told is told in the narration's own words, or not at all.
func test_a_trait_lost_more_often_than_its_lines_is_never_told_lost_alike_twice() -> void:
	var game := GameState.new_game(42, true)
	var drift_lines: Array = (
		JSON.parse_string(FileAccess.get_file_as_string(Book.DEFAULT_PATH))["choices"]["drift"]
	)
	var record: Array[Dictionary] = game.narration.record
	for loss: int in drift_lines.size() + 2:
		var turn: int = game.turn + 3 * loss
		var slots := {"trait": "Mist Dome"}
		var choice := {
			"kind": Narration.RECORD_CHOICE, "turn": turn, "choice": "drift", "slots": slots
		}
		var beat := {
			"kind": Narration.RECORD_BEAT,
			"thread": Narration.DRIFT_THREAD,
			"subject": -1,
			"beat": "close",
			"fact": "any",
			"slots": slots,
			"text": "Mist Dome was lost, time %d." % loss,
			"turn": turn,
		}
		record.append_array([choice, beat])
	var told: Array[String] = []
	for sentence: Dictionary in Book.sentences(game):
		var text: String = sentence["text"]
		if text.contains("Mist Dome"):
			assert_true(not told.has(text), "told twice: %s" % text)
			told.append(text)
	assert_eq(told.size(), drift_lines.size() + 2, str(told))
