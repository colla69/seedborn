## The handwritten texts of the three trees (issue #627), from data/three_tree_words.json:
## each trait's journal note and its plain "does" line, a step's "to" phrase for the story,
## and the story lines for what happens to a group, three variants each.
##
##   ThreeTreeWords.note("tool_hands")             # "Their hands had nothing left to carry. ..."
##   ThreeTreeWords.does("fins")                   # "Swims to new shores"
##   ThreeTreeWords.to("fins")                     # "to swim to new shores"
##   ThreeTreeWords.variants("danger_came", "cold") # [{"text": ..., "spoken": ...}, ...]
##   ThreeTreeWords.variants("answer_taken")
extends RefCounted

const WORDS_PATH := "res://data/three_tree_words.json"

## The parsed file, loaded once.
static var _words: Dictionary = {}


## Empty for an id the file does not know.
static func note(trait_id: String) -> String:
	return _trait(trait_id).get("note", "")


## Empty for an id the file does not know.
static func does(trait_id: String) -> String:
	return _trait(trait_id).get("does", "")


## What a step of a tree lets them do, for the story's {trait_does}. Empty for an answer,
## which has none, and for an id the file does not know.
static func to(trait_id: String) -> String:
	return _trait(trait_id).get("to", "")


## The variants of a line, each with "text" and "spoken". A line told per danger, such as
## "danger_came", takes the danger's id; the others take none. Empty for an unknown line.
static func variants(line: String, danger: String = "") -> Array[Dictionary]:
	var found: Variant = _loaded()["lines"].get(line, [])
	if found is Dictionary:
		found = (found as Dictionary).get(danger, [])
	var result: Array[Dictionary] = []
	for variant: Dictionary in found:
		result.append(variant)
	return result


static func _trait(trait_id: String) -> Dictionary:
	return _loaded()["traits"].get(trait_id, {})


static func _loaded() -> Dictionary:
	if _words.is_empty():
		_words = JSON.parse_string(FileAccess.get_file_as_string(WORDS_PATH))
	return _words
