extends "res://tests/test_case.gd"

const Passage := preload("res://src/story/passage.gd")


func test_a_line_splits_into_its_sentences() -> void:
	var sentences := Passage.sentences_of("They won. The land was theirs!")
	assert_eq(sentences, ["They won.", "The land was theirs!"])


func test_a_line_that_shares_a_sentence_with_the_passage_is_not_unsaid() -> void:
	var said: Dictionary = {}
	Passage.say("The border flared up again. They won.", said)
	var lines: Array = ["The border flared up again. They lost.", "A new fight began."]
	assert_eq(Passage.unsaid(lines, said), [1])


func test_a_line_says_only_the_sentences_the_passage_has_not_said() -> void:
	var said: Dictionary = {}
	assert_eq(Passage.say("They held. They kept away.", said), "They held. They kept away.")
	assert_eq(Passage.say("They won. They kept away.", said), "They won.")
	assert_eq(Passage.say("They held.", said), "")
