extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const Book := preload("res://src/story/book.gd")
const ScriptedPlay := preload("res://tools/scripted_play.gd")

const SEEDS := 20
const TURNS := 40


## Seed 5's chapter of 20 turns was one block of text on the book screen.
func test_a_chapter_of_more_than_one_turn_has_more_than_one_paragraph() -> void:
	for seed_value: int in SEEDS:
		var game := _played(seed_value)
		var sentences := Book.sentences(game)
		if sentences[0]["turn"] == sentences[-1]["turn"]:
			continue
		var paragraphs := Book.chapter_one(game)
		assert_true(paragraphs.size() > 1, "seed %d: %s" % [seed_value, paragraphs])


## A thread's open beat starts a paragraph, unless a join or another open beat just
## started one: then it follows them, so neither stands alone.
func test_a_thread_that_opens_starts_a_paragraph() -> void:
	var opens := 0
	var shared := 0
	for seed_value: int in SEEDS:
		var game := _played(seed_value)
		var paragraphs := Book.chapter_one(game)
		var sentences := Book.sentences(game)
		for i: int in range(1, sentences.size()):
			if not sentences[i]["opens"]:
				continue
			opens += 1
			var first := i
			while first > 0 and _starts_a_run(sentences[first - 1]):
				first -= 1
			shared += 1 if first < i else 0
			var texts: Array = sentences.slice(first, i + 1).map(
				func(s: Dictionary) -> String: return s["text"]
			)
			var start := " ".join(texts)
			var starts := paragraphs.any(func(p: String) -> bool: return p.begins_with(start))
			assert_true(starts, "seed %d: %s" % [seed_value, start])
	assert_true(opens > 0, "no thread opened in the book")
	assert_true(shared > 0, "no two threads opened together")


static func _starts_a_run(sentence: Dictionary) -> bool:
	return sentence["kind"] == Book.JOIN or sentence["opens"]


static func _played(seed_value: int) -> RefCounted:
	var game := GameState.new_game(seed_value, seed_value % 2 == 0)
	for turn: int in TURNS:
		if game.populations.is_empty():
			break
		ScriptedPlay.play_turn(game)
	return game
