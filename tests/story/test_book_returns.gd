extends "res://tests/test_case.gd"

const Narration := preload("res://src/story/narration.gd")
const Book := preload("res://src/story/book.gd")
const GameState := preload("res://src/game/game_state.gd")
const ScriptedPlay := preload("res://tools/scripted_play.gd")
const TestBook := preload("res://tests/story/test_book.gd")
const OpenMap := preload("res://tests/game/open_map.gd")
const TestBookStory := preload("res://tests/story/test_book_story.gd")
const SeedRng := preload("res://src/core/seed_rng.gd")
const Flight := preload("res://src/game/flight.gd")
const PlayedGames := preload("res://tests/played_games.gd")

## The beat of a land they first lived in, which a spread's patch can reach with no choice.
const SETTLED_NEW_LAND := "region_new_kind"


## Seed 42 told "The volcano drove them onto the land next to it. Some of them went on into
## the Plains." though they woke in the Plains, and seed 36 "A few groups set out for the
## Open Sea." right after it fled the Open Sea. A step back into a land they left is told
## as a return, in the book and in the turn text after it. Each game's tree is generated,
## so which of these seeds steps back changes with the trees: the test needs one return.
## Seed 175 was the third seed until the tier prices of #312 changed its path: its turn 31
## return is now told in the book but not in the turn, so seed 176 took its place.
func test_the_returns_of_seeds_42_36_and_176_are_told_with_the_return_line() -> void:
	var data := _book_data()
	var returns := 0
	for seed_value: int in [42, 36, 176]:
		var game := _open_printout_game(seed_value)
		var record: Array[Dictionary] = game.narration.record
		var sentences := Book.sentences(game)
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
	assert_true(returns > 0, "seeds 42, 36 and 176 made no return")


## A return fires for any land the species held before, of any biome. "The Shallows drew
## some of them home again." called a land of another biome home: only the land where life
## began is home, and it has its own {home} slot.
func test_no_return_line_calls_the_land_home() -> void:
	var data := _book_data()
	for choice: String in data["returns"]:
		for line: String in data["returns"][choice]:
			assert_true(not line.to_lower().contains("home"), "%s: %s" % [choice, line])


## A spread or a move into a land the species never held keeps its own line, and the turn
## after it tells no return.
## Seed 36 told "They were not alone in the Open Sea." in place of its return to the Open
## Sea: an open beat of the land on the turn of a return took the return's place. A move
## takes an open beat's line only when it is no return.
func test_an_open_beat_never_takes_the_place_of_a_return() -> void:
	var game := GameState.new_game(36, true)
	for turn: int in 20:
		ScriptedPlay.play_turn(game)
	var narration: RefCounted = game.narration
	var beat := {}
	for entry: Dictionary in narration.record:
		if (
			entry["kind"] == Narration.RECORD_BEAT
			and entry["beat"] == "open"
			and entry["slots"].has("region")
			and Book._is_kept_beat(entry, narration)
		):
			beat = entry.duplicate(true)
			break
	assert_true(not beat.is_empty(), "seed 36 tells an open beat of a land")
	beat["turn"] = 1
	var move := {
		"kind": Narration.RECORD_CHOICE,
		"turn": 1,
		"choice": "move",
		"slots": {"region": beat["slots"]["region"]},
		"returning": false,
	}
	narration.record = [move, beat] as Array[Dictionary]
	assert_eq(Book._opens_told_for_choices(narration), {0: 1}, "a move into a new land")
	move["returning"] = true
	assert_eq(Book._opens_told_for_choices(narration), {}, "a return")


func test_a_step_into_a_land_never_held_keeps_its_own_line() -> void:
	var data := _book_data()
	var new_steps := 0
	var games: Array[RefCounted] = []
	for seed_value: int in TestBook.SEEDS:
		# Old tree: goes with its code
		games.append(PlayedGames.played_old_tree(seed_value))
	for game: RefCounted in games:
		var record: Array[Dictionary] = game.narration.record
		var sentences := Book.sentences(game)
		var held: Array[String] = [record[0]["region"]]
		for entry: Dictionary in record:
			# A spread patch (#410) or osmosis takes land with no choice in the record. A
			# land the story told them gone from or lost was held.
			if Narration.GONE_FACTS.has(entry.get("fact", "")):
				held.append((entry["slots"]["where"] as String).trim_prefix("the "))
			if Narration.REGION_GONE_FACTS.has(entry.get("fact", "")):
				held.append(entry["slots"]["region"])
			# A species can settle a land with no choice of its own, such as with the patch
			# of a spread or by seeping in, flee it and come back: that is a return.
			if entry["kind"] == Narration.RECORD_BEAT and entry["fact"] == SETTLED_NEW_LAND:
				held.append(entry["slots"]["region"])
			if entry["kind"] != Narration.RECORD_CHOICE:
				continue
			# Seed 13 grew into a Highlands on its own, with no choice in the record, and
			# fled it: the land a flee left was held, and a step into that name returns.
			# A flee_nearby names no region: seed 688 fled within the Shallows on turn 14
			# and spread back into one on turn 15, which is a return.
			if Narration.FLEE_CHOICES.has(entry["choice"]):
				held.append((entry["slots"]["where"] as String).trim_prefix("the "))
			if not entry["slots"].has("region"):
				continue
			var region: String = entry["slots"]["region"]
			var label := "seed %d, turn %d" % [game.world_seed, entry["turn"]]
			# Seeping in and spilling are told by no beat: seed 3 seeped into a Plains and
			# fled it, and seed 12's spread spilled into a Highlands. The history logs every
			# land gained.
			var never_held := not held.has(region) and not _gained_before(game, entry).has(region)
			if Narration.MOVE_CHOICES.has(entry["choice"]) and never_held:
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


## The names of the lands the history logs as gained before the turn of the choice.
static func _gained_before(game: RefCounted, choice: Dictionary) -> Array[String]:
	var names: Array[String] = []
	for line: Dictionary in game.history:
		if line["kind"] == GameState.HISTORY_REGION and line["turn"] < choice["turn"]:
			names.append((line["text"] as String).trim_prefix("Gained "))
	return names


## Seed 175 has two Plains, the one it woke in and one the volcano found empty, so its
## return to the second one needs "returning" over "held": it held a Plains all along.
## Played without rivals, which came later and change how seed 175 plays.
## Each game's tree is generated, so the test looks for such a return over the printout seeds.
func test_a_step_back_into_a_land_of_a_name_still_held_is_a_return() -> void:
	for mild: bool in [true, false]:
		var seeds: Array[int] = (
			TestBook.PrintStories.MILD_SEEDS if mild else TestBook.PrintStories.WILD_SEEDS
		)
		for seed_value: int in seeds:
			if _held_returns(seed_value, mild) > 0:
				return
	assert_true(false, "no printout seed made a return into a name it held")


static func _held_returns(seed_value: int, mild: bool) -> int:
	var game := GameState.new_game(seed_value, mild)
	game.rivals = [] as Array[Dictionary]
	for _turn: int in TestBook.PrintStories.BOOK_TURNS:
		if game.populations.is_empty():
			break
		ScriptedPlay.play_turn(game)
	var returns: Array = game.narration.record.filter(
		func(e: Dictionary) -> bool: return e.get("returning", false) and e["held"]
	)
	return returns.size()


## Return beats were checked only against each other, and the choice beat came after them
## unchecked: two returns and an opening choice told 4 sentences, over MAX_LINES.
func test_returns_leave_room_for_an_opening_choice() -> void:
	var game := GameState.new_game(42, true)
	ScriptedPlay.play_turn(game)
	var narration: RefCounted = game.narration
	for region: String in ["Plains", "Open Sea"]:
		var entry := {
			"kind": Narration.RECORD_CHOICE,
			"turn": game.turn - 1,
			"choice": "spread",
			"slots": {"region": region},
			"held": false,
			"returning": true,
		}
		narration.record.append(entry)
	game.pending_choice = game.events.size() - 1
	var told: Array[Dictionary] = narration.tell(game, game.turn - 1)
	var facts := told.map(func(beat: Dictionary) -> String: return beat["fact"])
	assert_true(facts.has(Narration.CHOICE_FACT), "no choice opened: %s" % [facts])
	assert_true(facts.has(Narration.RETURN_FACT), "no return told: %s" % [facts])
	var sentences: int = Narration._sentences(told)
	assert_true(sentences <= Narration.MAX_LINES, "%d sentences" % sentences)


## Seed 275 told "Some of them found their way back to the Lava Field. The Lava Field had
## become their stronghold.": the stronghold was the other Lava Field, one they never left.
## A passage that tells a return tells no region thread on that name.
func test_a_turn_with_a_return_tells_no_region_thread_on_its_name() -> void:
	var games: Array = TestBook._printout_games()
	games.append(TestBook._printout_game(275, false))
	var returns := 0
	for game: RefCounted in games:
		var record: Array[Dictionary] = game.narration.record
		for back: Dictionary in record:
			if back["kind"] != Narration.RECORD_BEAT or back["thread"] != Narration.RETURN_THREAD:
				continue
			returns += 1
			for beat: Dictionary in record:
				var same: bool = (
					beat["kind"] == Narration.RECORD_BEAT
					and beat["passage"] == back["passage"]
					and beat["thread"] != Narration.RETURN_THREAD
					and beat["slots"] == back["slots"]
				)
				if same:
					var label := "seed %d, turn %d" % [game.world_seed, beat["turn"]]
					assert_true(false, "%s: %s" % [label, beat["text"]])
	assert_true(returns > 0, "no game told a return")


## Seed 688 (wild) went back into the Ice Sheet, and the close of the storm it had fled
## told "some still lived where it had struck": "still" reads as "they never left". Seed 27
## (mild) closed a stayed volcano and a returned storm with one frame, "The {event} faded,
## and some of them still lived in its path." A close after a return names the return.
func test_a_close_after_a_return_shares_no_frame_with_a_survived_close() -> void:
	var told := 0
	for game: RefCounted in TestBook._printout_games():
		for entry: Dictionary in game.narration.record:
			if entry.get("fact", "") != "event_over_returned":
				continue
			told += 1
			var label := "seed %d, turn %d" % [game.world_seed, entry["turn"]]
			var survived := _case_of(game.narration, entry["thread"], "close", "event_survived")
			var lines: Array = survived["lines"] + [survived["again"]]
			var text: String = entry["text"]
			assert_true(not text.contains(" still "), "%s: %s" % [label, text])
			for line: String in lines:
				var other := Narration._filled(line, entry["slots"])
				assert_true(text != other, "%s: %s" % [label, text])
				for clause: String in _clauses(other):
					assert_true(not _clauses(text).has(clause), "%s: %s" % [label, text])
	assert_true(told > 0, "no book closed an event after a return")


## The case of fact in the beat of the thread id, as data/threads.json has it.
static func _case_of(narration: RefCounted, id: String, beat: String, fact: String) -> Dictionary:
	for case: Dictionary in narration._kinds[id]["beats"][beat]:
		if case["fact"] == fact:
			return case
	return {}


## The clauses of a sentence, split at its commas and full stops: "The volcano faded, and
## some of them still lived in its path." has two, and a line that shares either one
## shares its frame.
static func _clauses(text: String) -> Array[String]:
	var clauses: Array[String] = []
	for part: String in text.replace(".", ",").split(",", false):
		clauses.append(part.strip_edges().trim_prefix("and ").trim_prefix("but "))
	return clauses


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


## The printout game of the seed on a map with every region open, as the books were played
## before traits opened the map, so the returns these seeds told stay under test.
static func _open_printout_game(seed_value: int) -> RefCounted:
	# Old tree: goes with its code
	var game := OpenMap.all_open(GameState.new_game(seed_value, true, false))
	for turn: int in TestBook.PrintStories.BOOK_TURNS:
		if game.populations.is_empty():
			break
		ScriptedPlay.play_turn(game)
	return game


static func _book_data() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(Book.DEFAULT_PATH))


## Rivals that osmose changed seed 275's play: it spread back into the Plains a fourth time
## and the book, with three return lines, told one of them twice. A return the book has told
## in every line is still told, with a plain spread line, so the book never jumps from "none
## of them there" to "they were still there".
func test_a_return_past_the_last_return_line_is_still_told() -> void:
	var data := _book_data()
	var lines := Book.BookLines.new(SeedRng.new(1))
	var entry := TestBookStory._spread_into_open_sea(3, true)
	var count: int = data["returns"]["spread"].size()
	for _return: int in count + 1:
		var text := Book._text_of(entry, data, lines, null)
		assert_true(not lines.told.has(text), "told twice: %s" % text)
		assert_true(text.contains("Open Sea"), "a return that does not put them back: %s" % text)
		lines.told[text] = true


## A flight by instinct names its refuge as the player's flee does: "They remembered the
## last storm, and left for the Highlands before it came." The open beat of the Highlands
## on the same turn says it a second time, so the book leaves it out.
func test_the_book_tells_the_refuge_of_a_remembered_flight_once() -> void:
	var game := TestBook._fleeing_at_once(false)
	assert_true(Flight.flee_by_instinct(game), "the instinct could not flee")
	game.end_turn()
	var record: Array[Dictionary] = game.narration.record
	var index := -1
	for i: int in record.size():
		if (
			record[i]["kind"] == Narration.RECORD_CHOICE
			and record[i]["choice"] == Flight.REMEMBERED
		):
			index = i
	assert_true(index >= 0, "no remembered flight was noted")
	var open := TestBook._open_on(game.narration, index)
	assert_true(not open.is_empty(), "the refuge opened no region thread on the turn")
	assert_true(Book._answers_told_twice(game.narration).has(record.find(open)))
	var texts: Array = Book.sentences(game).map(func(s: Dictionary) -> String: return s["text"])
	assert_true(not texts.has(open["text"]), open["text"])
