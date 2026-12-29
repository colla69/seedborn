extends "res://tests/test_case.gd"

## The words of the traits of data/part_traits.json (issue #684): each trait has its note
## and its "does" line, and the "replaced" lines tell a trait that took another's place.

const ThreeTreeWords := preload("res://src/story/three_tree_words.gd")
const ThreeTreeStory := preload("res://src/story/three_tree_story.gd")
const PartTraits := preload("res://src/evolution/part_traits.gd")
const WordsTest := preload("res://tests/story/test_three_tree_words.gd")

## The names a "replaced" line fills: the trait that went and the one that took its place.
const SLOTS: Array[String] = ["{old}", "{new}"]


func test_every_part_trait_has_a_note_and_a_does_line() -> void:
	var missing: Array[String] = []
	for id: String in _ids():
		if ThreeTreeWords.note(id).is_empty() or ThreeTreeWords.does(id).is_empty():
			missing.append(id)
	assert_eq(missing, [] as Array[String])


## The traits of the three-tree paths keep the "does" line of research/concept.md, which
## test_three_tree_words.gd checks; every other trait takes the one of data/part_traits.json.
func test_a_new_trait_does_what_the_data_says_word_for_word() -> void:
	var concept_ids := {}
	for name: String in WordsTest.PATH_TRAITS.keys() + WordsTest.ANSWERS.keys():
		concept_ids[name.to_lower().replace(" ", "_")] = true
	for entry: Dictionary in PartTraits.all():
		if not concept_ids.has(entry["id"]):
			assert_eq(ThreeTreeWords.does(entry["id"]), entry["does"], entry["id"])


## The story tells a grown trait as "The {species} grew {trait}, {trait_does}." and skips
## a trait without a "to" phrase, as it does an answer.
func test_every_part_trait_has_its_own_to_phrase_of_at_most_40_characters() -> void:
	var seen := {}
	for id: String in _ids():
		var to := ThreeTreeWords.to(id)
		assert_true(to.begins_with("to ") and to.length() <= 40, "%s: %s" % [id, to])
		assert_true(not seen.has(to), "%s repeats %s" % [id, seen.get(to, "")])
		seen[to] = id


func test_no_two_part_trait_notes_are_the_same() -> void:
	var seen := {}
	for id: String in _ids():
		var note := ThreeTreeWords.note(id)
		assert_true(not seen.has(note), "%s repeats %s" % [id, seen.get(note, "")])
		seen[note] = id


func test_no_part_trait_note_names_its_trait_or_a_game_word() -> void:
	for entry: Dictionary in PartTraits.all():
		var note := ThreeTreeWords.note(entry["id"]).to_lower()
		assert_true(not note.contains((entry["name"] as String).to_lower()), note)
		var words := _words_of(note)
		for word: String in WordsTest.GAME_WORDS:
			assert_true(not words.has(word), "%s: %s" % [word, note])


func test_a_part_trait_note_is_one_or_two_sentences_of_at_most_160_characters() -> void:
	var sentence_end := RegEx.create_from_string("[.!?](\\s|$)")
	for id: String in _ids():
		var note := ThreeTreeWords.note(id)
		assert_true(note.length() <= 160, "%s: %d characters" % [id, note.length()])
		var sentences := sentence_end.search_all(note).size()
		assert_true(sentences >= 1 and sentences <= 2, "%s: %d sentences" % [id, sentences])


func test_the_replaced_line_has_six_variants_with_both_names() -> void:
	var variants := ThreeTreeWords.variants(ThreeTreeStory.REPLACED)
	assert_true(variants.size() >= 6, "%d variants" % variants.size())
	for variant: Dictionary in variants:
		for key: String in ["text", "spoken"]:
			var text: String = variant.get(key, "")
			for slot: String in SLOTS:
				assert_true(text.contains(slot), "%s: %s" % [slot, text])
			var words := _words_of(text)
			for word: String in WordsTest.GAME_WORDS:
				assert_true(not words.has(word), "%s: %s" % [word, text])


## Like every line with {trait}, no verb or pronoun may agree with a plural name.
func test_no_replaced_line_makes_a_word_agree_with_a_name() -> void:
	var singular_verb := RegEx.create_from_string("\\{(old|new)\\} (was|is|has|does)\\b")
	var brace := RegEx.create_from_string("\\{[^}]*\\}|[{}]")
	for variant: Dictionary in ThreeTreeWords.variants(ThreeTreeStory.REPLACED):
		for key: String in ["text", "spoken"]:
			var text: String = variant[key]
			assert_eq(singular_verb.search(text), null, text)
			for word: String in ["it", "its"]:
				assert_true(word not in _words_of(text), "%s: %s" % [word, text])
			for found: RegExMatch in brace.search_all(text):
				assert_true(found.get_string() in SLOTS, "%s: %s" % [found.get_string(), text])


func _ids() -> Array[String]:
	var ids: Array[String] = []
	for entry: Dictionary in PartTraits.all():
		ids.append(entry["id"])
	return ids


func _words_of(text: String) -> PackedStringArray:
	var words := PackedStringArray()
	for found: RegExMatch in RegEx.create_from_string("[a-z]+").search_all(text.to_lower()):
		words.append(found.get_string())
	return words
