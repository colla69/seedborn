extends "res://tests/test_case.gd"

const Passage := preload("res://src/story/passage.gd")


func test_a_line_splits_into_its_sentences() -> void:
	var sentences := Passage.sentences_of("They won. The land was theirs!")
	assert_eq(sentences, ["They won.", "The land was theirs!"])


func test_a_line_that_shares_a_sentence_with_the_passage_is_not_unsaid() -> void:
	var said: Dictionary = {}
	Passage.note_said("The border flared up again. They won.", said)
	var lines: Array = ["The border flared up again. They lost.", "A new fight began."]
	assert_eq(Passage.unsaid(lines, said), [1])
