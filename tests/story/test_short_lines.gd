## Issue #338 (12 Dec 2026): a passage is one or two vivid sentences, about 25 words at
## most. Every line in data/threads.json and data/mutations.json is one sentence of 25
## words or fewer, short enough to leave room in MAX_CHARS with names filled in.
extends "res://tests/test_case.gd"

const Narration := preload("res://src/story/narration.gd")
const Passage := preload("res://src/story/passage.gd")
const FILES: Array[String] = ["res://data/threads.json", "res://data/mutations.json"]
const LINE_KEYS: Array[String] = ["lines", "spoken", "follows", "again", "text", "choice_again"]
const MAX_WORDS := 25
## The longest line with its names filled: two of them and the species' name in place of
## a "they" fit MAX_CHARS.
const MAX_FILLED := 85
## The room a filled name takes, such as "Volcanic Vents", and that of the long ones.
const NAME_ROOM := 14
const LONG_NAMES := {"{trait_does}": 40, "{where}": 18}


func test_every_line_is_one_sentence_of_25_words_or_fewer() -> void:
	var lines := _all_lines()
	assert_true(lines.size() > 400, "found only %d lines" % lines.size())
	for line: String in lines:
		assert_true(line.split(" ", false).size() <= MAX_WORDS, "too many words: " + line)
		assert_eq(Passage.count(line), 1, "not one sentence: " + line)


## The passages of played games are checked against MAX_CHARS in test_narration.gd.
func test_two_lines_with_their_names_filled_fit_a_passage() -> void:
	assert_true(2 * MAX_FILLED + 1 + 9 <= Narration.MAX_CHARS, "MAX_FILLED is too high")
	for line: String in _all_lines():
		assert_true(_filled_length(line) <= MAX_FILLED, "too long: " + line)


static func _filled_length(line: String) -> int:
	var length := line.length()
	for found: RegExMatch in RegEx.create_from_string("\\{\\w+\\}").search_all(line):
		var name := found.get_string()
		length += LONG_NAMES.get(name, NAME_ROOM) - name.length()
	return length


func _all_lines() -> Array[String]:
	var lines: Array[String] = []
	for path: String in FILES:
		_collect(JSON.parse_string(FileAccess.get_file_as_string(path)), false, lines)
	return lines


static func _collect(value: Variant, is_line: bool, lines: Array[String]) -> void:
	if value is String and is_line:
		lines.append(value)
	elif value is Array:
		for item: Variant in value:
			_collect(item, is_line, lines)
	elif value is Dictionary:
		for key: String in value:
			_collect(value[key], LINE_KEYS.has(key), lines)
