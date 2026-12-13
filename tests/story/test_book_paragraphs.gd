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
		if sentences[0]["turn"] == sentences[-1]["turn"] or _one_event_long(sentences):
			continue
		var paragraphs := Book.chapter_one(game)
		assert_true(paragraphs.size() > 1, "seed %d: %s" % [seed_value, paragraphs])


## Whether the chapter is its opening and one event, warned right after it and ending the
## chapter: seed 0 braced for a dust storm and died out in it. The warning follows the
## opening, and an event stays in one paragraph, so the chapter has one.
static func _one_event_long(sentences: Array[Dictionary]) -> bool:
	if sentences.size() < 2 or not sentences[1].has("event_open"):
		return false
	for index: int in range(2, sentences.size()):
		if sentences[index].has("event_end"):
			var end_turn: int = sentences[index]["turn"]
			return sentences.slice(index).all(
				func(sentence: Dictionary) -> bool: return sentence["turn"] == end_turn
			)
	return true


## A thread's open beat starts a paragraph, unless a sentence that started one or another
## open beat comes just before it, so neither stands alone, or an event told in the
## paragraph has not ended yet: an event's warning and its end stay together (issue #185).
func test_a_thread_that_opens_starts_a_paragraph() -> void:
	var opens := 0
	var shared := 0
	for seed_value: int in SEEDS:
		var sentences := Book.sentences(_played(seed_value))
		var going := {}
		for i: int in range(1, sentences.size()):
			var sentence: Dictionary = sentences[i]
			var before: Dictionary = sentences[i - 1]
			if sentence["opens"] and going.is_empty():
				opens += 1
				var follows: bool = before["starts"] or before["opens"]
				shared += 1 if follows and not sentence["starts"] else 0
				assert_true(
					sentence["starts"] or follows, "seed %d: %s" % [seed_value, sentence["text"]]
				)
			if sentence.has("event_open"):
				going[sentence["event_open"]] = true
			going.erase(sentence.get("event_end", -1))
	assert_true(opens > 0, "no thread opened in the book")
	assert_true(shared > 0, "no two threads opened together")


## "Years after the fight with the Quopax, ..." Each paragraph after the first starts with
## a lead tied to the one before, or with a join when its first word keeps its capital.
func test_every_paragraph_after_the_first_starts_with_a_lead_or_a_join() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Book.DEFAULT_PATH))
	var starts: Array[String] = []
	for key: String in data["leads"]:
		for lead: String in data["leads"][key]:
			starts.append(lead.get_slice("{", 0))
	starts.append_array(data["joins"])
	var leads := 0
	for seed_value: int in SEEDS:
		var paragraphs := Book.chapter_one(_played(seed_value))
		for paragraph: String in paragraphs.slice(1):
			var led := starts.any(func(s: String) -> bool: return paragraph.begins_with(s))
			assert_true(led, "seed %d: %s" % [seed_value, paragraph])
			leads += 1 if not data["joins"].any(paragraph.begins_with) else 0
	assert_true(leads > 0, "no paragraph started with a lead")


static func _played(seed_value: int) -> RefCounted:
	return preload("res://tests/played_games.gd").played(seed_value)
