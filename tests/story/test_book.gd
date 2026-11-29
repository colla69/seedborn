extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const Narration := preload("res://src/story/narration.gd")
const Book := preload("res://src/story/book.gd")
const ScriptedPlay := preload("res://tools/scripted_play.gd")
const SeedRng := preload("res://src/core/seed_rng.gd")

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
		# A choice can be merged with others or told by the arrival it starts, so the
		# book has a choice line only on a turn with a choice, and names every trait.
		var made_turns := _turns_of(made)
		for turn: int in _turns_of(choices):
			assert_true(made_turns.has(turn), "%s: a choice line on turn %d" % [label, turn])
		choices_seen += choices.size()
		var book_text := " ".join(Book.chapter_one(game))
		for entry: Dictionary in game.narration.record:
			if Book._is_unlock(entry):
				assert_true(book_text.contains(entry["slots"]["trait"]), "%s: %s" % [label, entry])
		var at := 0
		for entry: Dictionary in game.narration.record:
			if entry["kind"] != Narration.RECORD_BEAT or entry["beat"] != "close":
				continue
			if entry["thread"] == Narration.END_THREAD:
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


## Each choice's region or trait is named by a sentence of its turn: its own line, a
## line that merges it with other traits, or the arrival it starts.
func test_a_choice_names_its_region_or_trait() -> void:
	var game := _played(42)
	var sentences := Book.sentences(game)
	var checked := 0
	for entry: Dictionary in game.narration.record:
		if entry["kind"] != Narration.RECORD_CHOICE:
			continue
		var name: String = entry["slots"].values()[0]
		# A merged trait sentence keeps the turn of its first trait.
		var unlock := Book._is_unlock(entry)
		var named: bool = sentences.any(
			func(s: Dictionary) -> bool:
				var on_turn: bool = (
					s["turn"] <= entry["turn"] if unlock else s["turn"] == entry["turn"]
				)
				return (
					on_turn and s["kind"] != Narration.RECORD_ARRIVAL and s["text"].contains(name)
				)
		)
		assert_true(named, "turn %d: %s" % [entry["turn"], name])
		checked += 1
	assert_true(checked > 0, "seed 42 made no choice")


## "Some of them spread into the Plains." on a species that lives in the Plains.
func test_a_spread_into_a_biome_they_hold_goes_further() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Book.DEFAULT_PATH))
	var kinds := {}
	for seed_value: int in SEEDS:
		var game := GameState.new_game(seed_value, true)
		game.evolution_points = 100
		var home: int = game.populations.keys()[0]
		var home_biome: String = game.region_map.regions[home]["biome"]
		for neighbor: int in game.region_map.regions[home]["neighbors"]:
			var same: bool = game.region_map.regions[neighbor]["biome"] == home_biome
			if kinds.has(same):
				continue
			assert_true(game.spread(home, neighbor), "seed %d" % seed_value)
			var choice: String = game.narration.record[-1]["choice"]
			assert_eq(choice, "spread_further" if same else "spread", "seed %d" % seed_value)
			var text: String = Book.sentences(game)[-1]["text"]
			var name: String = game.narration.record[-1]["slots"]["region"]
			var lines: Array = data["choices"][choice].map(
				func(line: String) -> String: return line.replace("{region}", name)
			)
			assert_true(lines.has(text), "seed %d: %s" % [seed_value, text])
			kinds[same] = true
			break
	assert_eq(kinds.size(), 2, "both a spread into the same biome and into a new one")


## "Some of them spread into the Shallows. Some of them crossed into the Shallows, a new
## kind of land."
func test_a_spread_and_the_arrival_it_starts_are_told_once() -> void:
	var told := 0
	for seed_value: int in SEEDS:
		var game := GameState.new_game(seed_value, true)
		game.evolution_points = 100
		var home: int = game.populations.keys()[0]
		var home_biome: String = game.region_map.regions[home]["biome"]
		for neighbor: int in game.region_map.regions[home]["neighbors"]:
			if game.region_map.regions[neighbor]["biome"] == home_biome:
				continue
			var name: String = game.narration._region_names[neighbor]
			game.spread(home, neighbor)
			if game.pending_choice != GameState.NO_CHOICE:
				game.stay()
			game.end_turn()
			var arrived: bool = game.last_story.any(
				func(b: Dictionary) -> bool: return Book.ARRIVAL_FACTS.has(b["fact"])
			)
			if not arrived:
				break
			var arrival_texts: Array = (
				game
				. last_story
				. filter(func(b: Dictionary) -> bool: return Book.ARRIVAL_FACTS.has(b["fact"]))
				. map(func(b: Dictionary) -> String: return b["text"])
			)
			var naming: Array = Book.sentences(game).filter(
				func(s: Dictionary) -> bool:
					return (
						s["text"].contains(name)
						and (s["kind"] == Narration.RECORD_CHOICE or arrival_texts.has(s["text"]))
					)
			)
			assert_eq(naming.size(), 1, "seed %d: %s" % [seed_value, naming])
			told += 1
			break
	assert_true(told > 0, "no spread started an arrival")


## Seed 100: "Before long, they had Magnet Sense. Their young were born with Plated Hide.
## Among them, Rust Lungs took hold. Then came Ironclad."
func test_traits_taken_in_a_row_are_told_in_one_sentence() -> void:
	var game := GameState.new_game(42, true)
	var record: Array[Dictionary] = [game.narration.record[0]]
	for i: int in 4:
		record.append(_unlock(1 + floori(i / 2.0), "Trait %d" % i))
	game.narration.record = record
	var texts: Array = Book.sentences(game).map(func(s: Dictionary) -> String: return s["text"])
	assert_eq(texts.size(), 3, str(texts))
	assert_true(texts[1].contains("Trait 0, Trait 1 and Trait 2"), texts[1])
	assert_true(texts[2].contains("Trait 3"), texts[2])


## Seed 175 told 40 turns in one paragraph of about 480 words.
func test_a_long_paragraph_ends_where_a_turn_does() -> void:
	var game := GameState.new_game(42, true)
	var record: Array[Dictionary] = [game.narration.record[0]]
	for turn: int in 12:
		(
			record
			. append(
				{
					"kind": Narration.RECORD_BEAT,
					"turn": turn,
					"thread": "new_ground",
					"beat": "open",
					"fact": "region_held",
					"slots": {"region": "Region %d" % turn},
					"text": "Line %d." % turn,
				}
			)
		)
	game.narration.record = record
	var paragraphs := Book.chapter_one(game)
	# The arrival and five lines, then the last seven: too few are left for a third.
	var lines: Array = paragraphs.map(func(p: String) -> int: return p.count("Line "))
	assert_eq(lines, [Book.PARAGRAPH_SENTENCES - 1, 7], str(paragraphs))


static func _unlock(turn: int, trait_name: String) -> Dictionary:
	return {
		"kind": Narration.RECORD_CHOICE,
		"turn": turn,
		"choice": Book.UNLOCK,
		"slots": {"trait": trait_name},
	}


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


static func _turns_of(entries: Array) -> Array[int]:
	var turns: Array[int] = []
	for entry: Dictionary in entries:
		turns.append(entry["turn"])
	return turns
