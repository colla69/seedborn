extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const Narration := preload("res://src/story/narration.gd")
const Book := preload("res://src/story/book.gd")
const ScriptedPlay := preload("res://tools/scripted_play.gd")
const SeedRng := preload("res://src/core/seed_rng.gd")
const PrintStories := preload("res://tools/print_stories.gd")

const SEEDS := 20
const TURNS := 40
## About two minutes of reading.
const MAX_WORDS := 400
const NEVER := {"id": "never", "name": "Never", "tier": 1, "requires": {"light": {"min": 9}}}


func test_the_book_holds_every_choice_and_every_close_in_turn_order() -> void:
	var choices_seen := 0
	var closes_seen := 0
	for seed_value: int in SEEDS:
		var game := _played(seed_value)
		var label := "seed %d" % seed_value
		var sentences := Book.sentences(game)
		var choices := sentences.filter(
			func(s: Dictionary) -> bool: return s["kind"] == Narration.RECORD_CHOICE
		)
		# A Flee or Stay answer is told by the event thread's beats, not as a choice line.
		var made: Array = game.history.filter(
			func(h: Dictionary) -> bool:
				if h["kind"] == GameState.HISTORY_EVOLVE:
					return true
				var text: String = h["text"]
				return (
					h["kind"] == GameState.HISTORY_ACTION
					and not text.begins_with("Fled ")
					and not text.begins_with("Stayed ")
				)
		)
		# Every unlock is in the book, and a spread or a move only when it names a new region.
		var unlocked: Array = made.filter(
			func(h: Dictionary) -> bool: return h["kind"] == GameState.HISTORY_EVOLVE
		)
		var turns := _turns_of(choices)
		for turn: int in _turns_of(unlocked):
			assert_true(turns.has(turn), "%s: the unlock of turn %d is missing" % [label, turn])
		var made_turns := _turns_of(made)
		for turn: int in turns:
			assert_true(made_turns.has(turn), "%s: no choice made on turn %d" % [label, turn])
		choices_seen += choices.size()
		var book_text := " ".join(Book.chapter_one(game))
		var at := 0
		for entry: Dictionary in game.narration.record:
			if entry["kind"] != Narration.RECORD_BEAT or entry["beat"] != "close":
				continue
			if (
				Book.DROPPED_THREADS.has(entry["thread"])
				or not game.narration.is_in_book(entry["thread"], "close")
			):
				continue
			var found := book_text.find(entry["text"], at)
			assert_true(
				found >= 0, "%s: close missing or out of order: %s" % [label, entry["text"]]
			)
			at = maxi(found, at)
			closes_seen += 1
		var last_turn := 0
		for sentence: Dictionary in sentences:
			assert_true(sentence["turn"] >= last_turn, "%s: %s" % [label, sentence])
			last_turn = sentence["turn"]
	assert_true(choices_seen > 0, "no seed made a choice")
	assert_true(closes_seen > 0, "no seed closed a thread")


func test_the_book_leaves_out_the_build_beats() -> void:
	var game := _played(42)
	var book_text := " ".join(Book.chapter_one(game))
	var builds := 0
	for entry: Dictionary in game.narration.record:
		if entry["kind"] == Narration.RECORD_BEAT and entry["beat"] == "build":
			builds += 1
			assert_true(not book_text.contains(entry["text"]), entry["text"])
	assert_true(builds > 0, "seed 42 told no build beat")


## A quiet turn has nothing to keep; the joins already mark the time that passes.
func test_the_book_leaves_out_the_quiet_lines() -> void:
	var quiet := 0
	for seed_value: int in SEEDS:
		var game := _played(seed_value)
		var sentences: Array = Book.sentences(game).map(
			func(sentence: Dictionary) -> String: return sentence["text"]
		)
		for entry: Dictionary in game.narration.record:
			if entry["kind"] == Narration.RECORD_BEAT and entry["thread"] == Narration.QUIET_THREAD:
				quiet += 1
				assert_true(not sentences.has(entry["text"]), "seed %d: %s" % [seed_value, entry])
	assert_true(quiet > 0, "no seed told a quiet line")


## A small moment, such as a thriving region, lists no beat for the book, so it does not
## push the book past its length.
func test_the_book_keeps_only_the_beats_a_thread_lists() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Narration.DEFAULT_PATH))
	var listed := {}
	for kind: Dictionary in data["threads"]:
		if kind.has("book"):
			listed[kind["id"]] = kind["book"]
	assert_true(listed.has("thriving"), "thriving has no book list")
	var left_out := 0
	for seed_value: int in SEEDS:
		var game := _played(seed_value)
		var sentences: Array = Book.sentences(game).map(
			func(sentence: Dictionary) -> String: return sentence["text"]
		)
		for entry: Dictionary in game.narration.record:
			if entry["kind"] != Narration.RECORD_BEAT or not listed.has(entry["thread"]):
				continue
			var kept: bool = listed[entry["thread"]].has(entry["beat"])
			assert_eq(game.narration.is_in_book(entry["thread"], entry["beat"]), kept, str(entry))
			assert_eq(sentences.has(entry["text"]), kept, "seed %d: %s" % [seed_value, entry])
			if not kept:
				left_out += 1
	assert_true(left_out > 0, "no beat was left out of a book")


func test_the_same_seed_and_actions_give_the_same_book() -> void:
	for seed_value: int in SEEDS:
		assert_eq(
			Book.chapter_one(_played(seed_value)),
			Book.chapter_one(_played(seed_value)),
			"seed %d" % seed_value
		)


func test_the_book_of_40_turns_reads_in_about_two_minutes() -> void:
	for seed_value: int in SEEDS:
		var book := Book.chapter_one(_played(seed_value))
		var words := Book.word_count(book)
		assert_true(words <= MAX_WORDS, "seed %d: %d words" % [seed_value, words])
	# The seeds the review reads, which the first loop missed: seed 175 (mild) ran long.
	for mild: bool in [true, false]:
		var seeds: Array[int] = PrintStories.MILD_SEEDS if mild else PrintStories.WILD_SEEDS
		for seed_value: int in seeds:
			var words := Book.word_count(PrintStories.book_of(seed_value, mild))
			var label := "seed %d (mild %s): %d words" % [seed_value, mild, words]
			assert_true(words <= MAX_WORDS, label)


func test_the_book_opens_with_the_arrival_and_closes_when_the_species_dies_out() -> void:
	var game := GameState.new_game(42, true)
	var sentences := Book.sentences(game)
	assert_eq(sentences[0]["kind"], Narration.RECORD_ARRIVAL)
	# new_game() also tells the beats of an event announced before the first turn.
	for sentence: Dictionary in sentences.slice(1):
		assert_eq(sentence["kind"], Narration.RECORD_BEAT, "before the first turn: %s" % sentence)
	var text: String = sentences[0]["text"]
	assert_true(not text.contains("{") and not text.contains("}"), text)
	assert_true(text.contains(game.chemistry["name"].to_lower()), text)
	game.tree = [NEVER]
	game.unlocked = ["never"] as Array[String]
	game.populations = {game.populations.keys()[0]: 1}
	game.end_turn()
	sentences = Book.sentences(game)
	assert_eq(sentences[-1]["kind"], Book.CLOSING)
	var kinds: Array = sentences.map(func(s: Dictionary) -> String: return s["kind"])
	assert_eq(kinds.count(Book.CLOSING), 1, "one closing line")
	var book_text := " ".join(Book.chapter_one(game))
	var end_beat: Dictionary = game.narration.record[-1]
	assert_eq(end_beat["thread"], Narration.END_THREAD)
	assert_true(not book_text.contains(end_beat["text"]), "the closing line takes its place")


func test_a_choice_names_its_region_or_trait() -> void:
	var game := _played(42)
	var repeats := Book._repeated_moves(game.narration)
	var choices: Array[Dictionary] = []
	var record: Array[Dictionary] = game.narration.record
	for index: int in record.size():
		if record[index]["kind"] == Narration.RECORD_CHOICE and not repeats.has(index):
			choices.append(record[index])
	var sentences := Book.sentences(game).filter(
		func(s: Dictionary) -> bool: return s["kind"] == Narration.RECORD_CHOICE
	)
	assert_eq(sentences.size(), choices.size())
	for i: int in choices.size():
		var name: String = choices[i]["slots"].values()[0]
		assert_true(sentences[i]["text"].contains(name), "%s: %s" % [name, sentences[i]["text"]])


## Seed 175 told "Some of them spread into the Plains." six times, the Plains being where
## the seed woke, and its book ran past its length. A spread or a move names a region the
## book has not named before, unless the species had left every land of that name, or the
## book told them gone from it.
func test_the_book_tells_a_spread_or_move_into_a_region_once() -> void:
	var dropped := 0
	for seed_value: int in SEEDS:
		var game := _played(seed_value)
		var named: Array[String] = []
		var left: Array[String] = []
		for entry: Dictionary in game.narration.record:
			if entry["kind"] == Narration.RECORD_ARRIVAL:
				named.append(entry["region"])
		var repeats := Book._repeated_moves(game.narration)
		var record: Array[Dictionary] = game.narration.record
		for index: int in record.size():
			var entry: Dictionary = record[index]
			if (
				entry["kind"] == Narration.RECORD_BEAT
				and Book.GONE_FACTS.has(entry["fact"])
				and Book._is_kept_beat(entry, game.narration)
			):
				left.append(entry["slots"]["where"])
			if entry["kind"] != Narration.RECORD_CHOICE or entry["choice"] == "unlock":
				continue
			if repeats.has(index):
				dropped += 1
				continue
			var region: String = entry["slots"]["region"]
			var again: bool = named.has(region) and entry["held"]
			again = again and not left.has("the %s" % region)
			left.erase("the %s" % region)
			assert_true(not again, "seed %d: %s named again" % [seed_value, region])
			named.append(region)
	assert_true(dropped > 0, "no spread or move was left out")


## Seed 175's book dropped the spread back into the Plains after the species had left them,
## so it told the volcano finding none of them there and then them meeting the next event
## there. A return into a land the book named is told.
func test_the_book_tells_a_return_into_a_land_the_species_had_left() -> void:
	var game := GameState.new_game(42, true)
	var start: int = game.populations.keys()[0]
	var home: String = game.narration._region_names[start]
	var away := -1
	for neighbor: int in game.region_map.regions[start]["neighbors"]:
		if game.narration._region_names[neighbor] != home:
			away = neighbor
			break
	assert_true(away >= 0, "seed 42 has no neighbor of another name")
	game.populations = {start: 40}
	game.evolution_points = 100
	assert_true(game.spread(start, away), "spread away")
	game.populations = {away: 40}
	assert_true(game.spread(away, start), "spread back")
	var choices := Book.sentences(game).filter(
		func(s: Dictionary) -> bool: return s["kind"] == Narration.RECORD_CHOICE
	)
	assert_eq(choices.size(), 2, str(choices))
	assert_true(choices[-1]["text"].contains(home), "the return is missing: %s" % [choices])


## Seed 175's book told "Then the volcano came to the Plains, and found none of them there."
## and then "The volcano was over, and they were still there." It has two Plains: they
## held the one they woke in, so the book dropped their spread back into the struck one as
## a repeat. A book that tells them gone from an event's land tells the step that brings
## them back before the event's close says they are there.
func test_no_event_in_the_book_finds_them_back_without_a_return() -> void:
	var returns := 0
	for game: RefCounted in _printout_games():
		var record: Array[Dictionary] = game.narration.record
		var repeats := Book._repeated_moves(game.narration)
		# Event subject → the land the book last told them gone from, as "the Plains".
		var gone := {}
		for index: int in record.size():
			var entry: Dictionary = record[index]
			if entry["kind"] == Narration.RECORD_CHOICE:
				if repeats.has(index) or not entry["slots"].has("region"):
					continue
				var into := "the %s" % entry["slots"]["region"]
				for subject: int in gone.keys():
					if gone[subject] == into:
						gone.erase(subject)
						returns += 1
			elif (
				entry["kind"] == Narration.RECORD_BEAT
				and entry["slots"].has("where")
				and Book._is_kept_beat(entry, game.narration)
			):
				if Book.GONE_FACTS.has(entry["fact"]):
					gone[entry["subject"]] = entry["slots"]["where"]
				elif entry["fact"] == "event_survived":
					var label := "seed %d, turn %d" % [game.world_seed, entry["turn"]]
					assert_true(
						not gone.has(entry["subject"]),
						"%s: back in %s, no return told" % [label, gone.get(entry["subject"])]
					)
	assert_true(returns > 0, "no book told a return into an event's land")


## A list that starts over could pick the line it just told: "In time, they grew Ground
## Ears. In time, they grew Gut Garden."
func test_no_line_follows_itself_when_its_list_starts_over() -> void:
	var list := ["a", "b", "c"]
	for seed_value: int in SEEDS:
		var lines := Book._Lines.new(SeedRng.new(seed_value))
		var last := ""
		for pick: int in 30:
			var line: String = lines.pick("list", list, {})
			assert_true(line != last, "seed %d, pick %d: %s twice" % [seed_value, pick, line])
			last = line


## TURNS turns of the scripted play, or fewer when the species dies out before.
func _played(seed_value: int) -> RefCounted:
	var game := GameState.new_game(seed_value, seed_value % 2 == 0)
	for turn: int in TURNS:
		if game.populations.is_empty():
			break
		ScriptedPlay.play_turn(game)
	return game


## The games of _played and those of tools/print_stories.gd, played as its books are.
func _printout_games() -> Array[RefCounted]:
	var games: Array[RefCounted] = []
	for seed_value: int in SEEDS:
		games.append(_played(seed_value))
	for mild: bool in [true, false]:
		var seeds: Array[int] = PrintStories.MILD_SEEDS if mild else PrintStories.WILD_SEEDS
		for seed_value: int in seeds:
			var game := GameState.new_game(seed_value, mild)
			for turn: int in PrintStories.BOOK_TURNS:
				if game.populations.is_empty():
					break
				ScriptedPlay.play_turn(game)
			games.append(game)
	return games


static func _turns_of(entries: Array) -> Array[int]:
	var turns: Array[int] = []
	for entry: Dictionary in entries:
		turns.append(entry["turn"])
	return turns
