extends "res://tests/test_case.gd"

const Narration := preload("res://src/story/narration.gd")
const Book := preload("res://src/story/book.gd")
const TestBook := preload("res://tests/story/test_book.gd")


## Seed 42 told "The volcano drove them onto the land next to it. Some of them went on into
## the Plains." though they woke in the Plains, and seed 36 "A few groups set out for the
## Open Sea." right after it fled the Open Sea. A step back into a land they left is told
## as a return, in the book and in the turn text after it.
func test_seeds_42_36_and_175_tell_their_returns_with_the_return_line() -> void:
	var data := _book_data()
	for seed_value: int in [42, 36, 175]:
		var game := TestBook._printout_game(seed_value, true)
		var record: Array[Dictionary] = game.narration.record
		var sentences := Book.sentences(game)
		var returns := 0
		for entry: Dictionary in record:
			if entry["kind"] != Narration.RECORD_CHOICE or not entry.get("returning", false):
				continue
			returns += 1
			var label := "seed %d, turn %d" % [seed_value, entry["turn"]]
			var lines := _filled_lines(data["returns"][entry["choice"]], entry["slots"])
			var told := sentences.any(
				func(s: Dictionary) -> bool:
					return s["turn"] == entry["turn"] and lines.has(s["text"])
			)
			assert_true(told, "%s: the book tells no return" % label)
			assert_true(_return_told_in_turn(record, entry), "%s: the turn tells no return" % label)
		assert_true(returns > 0, "seed %d made no return" % seed_value)


## A spread or a move into a land the species never held keeps its own line, and the turn
## after it tells no return.
func test_a_step_into_a_land_never_held_keeps_its_own_line() -> void:
	var data := _book_data()
	var new_steps := 0
	for game: RefCounted in TestBook._printout_games():
		var record: Array[Dictionary] = game.narration.record
		var sentences := Book.sentences(game)
		var held: Array[String] = [record[0]["region"]]
		for entry: Dictionary in record:
			if entry["kind"] != Narration.RECORD_CHOICE or not entry["slots"].has("region"):
				continue
			var region: String = entry["slots"]["region"]
			var label := "seed %d, turn %d" % [game.world_seed, entry["turn"]]
			if Narration.MOVE_CHOICES.has(entry["choice"]) and not held.has(region):
				new_steps += 1
				assert_true(not entry["returning"], "%s: %s is no return" % [label, region])
				assert_true(not _return_told_in_turn(record, entry), "%s: return told" % label)
				var backs := _filled_lines(data["returns"][entry["choice"]], entry["slots"])
				for sentence: Dictionary in sentences:
					var back: bool = (
						sentence["turn"] == entry["turn"] and backs.has(sentence["text"])
					)
					assert_true(not back, "%s: %s" % [label, sentence["text"]])
			held.append(region)
	assert_true(new_steps > 0, "no step went into a new land")


## Seed 175 has two Plains, the one it woke in and one the volcano found empty, so its
## return to the second one needs "returning" over "held": it held a Plains all along.
func test_a_step_back_into_a_land_of_a_name_still_held_is_a_return() -> void:
	var game := TestBook._printout_game(175, true)
	var returns: Array = game.narration.record.filter(
		func(e: Dictionary) -> bool: return e.get("returning", false) and e["held"]
	)
	assert_true(not returns.is_empty(), "seed 175 made no return into a name it held")


static func _return_told_in_turn(record: Array[Dictionary], choice: Dictionary) -> bool:
	return record.any(
		func(e: Dictionary) -> bool:
			return (
				e["kind"] == Narration.RECORD_BEAT
				and e["thread"] == Narration.RETURN_THREAD
				and e["turn"] == choice["turn"]
				and e["slots"]["region"] == choice["slots"]["region"]
			)
	)


static func _filled_lines(lines: Array, slots: Dictionary) -> Array[String]:
	var filled: Array[String] = []
	for line: String in lines:
		filled.append(Narration._filled(line, slots))
	return filled


static func _book_data() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(Book.DEFAULT_PATH))
