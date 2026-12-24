## The book tells each happening once (issue #574): a trait gained once and lost once,
## lists of at most three, one list a paragraph, each kind of hunter met once, and an
## event sat out told again only when it ended differently.
extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const Narration := preload("res://src/story/narration.gd")
const Book := preload("res://src/story/book.gd")
const BookOnce := preload("res://src/story/book_once.gd")
const ScriptedPlay := preload("res://tools/scripted_play.gd")
const SeedRng := preload("res://src/core/seed_rng.gd")
const TraitCatalog := preload("res://src/evolution/trait_catalog.gd")

const SEEDS: Array[int] = [5, 38, 42]
const TURNS := 100

static var _games: Dictionary = {}
static var _old_games: Dictionary = {}


func test_no_trait_is_told_gained_twice_or_lost_twice() -> void:
	for seed_value: int in SEEDS:
		var game := _game(seed_value)
		var told := Book.sentences(game)
		for trait_name: String in _traits_of(game):
			var gains := _told_in(told, trait_name, Book.TRAITS)
			var losses := _told_in(told, trait_name, Narration.RECORD_CHOICE)
			var label := "seed %d: %s" % [seed_value, trait_name]
			assert_true(gains.size() <= 1, "%s gained %s" % [label, gains])
			assert_true(losses.size() <= 1, "%s lost %s" % [label, losses])


func test_a_trait_told_lost_is_gone_at_the_end_and_was_told_gained_before() -> void:
	var losses := 0
	for seed_value: int in SEEDS:
		var game := _old_game(seed_value)
		var told := Book.sentences(game)
		var held := _held_names(game)
		for trait_name: String in _traits_of(game):
			var lost := _told_in(told, trait_name, Narration.RECORD_CHOICE)
			if lost.is_empty():
				continue
			losses += 1
			var label := "seed %d: %s" % [seed_value, trait_name]
			assert_true(not held.has(trait_name), "%s is held" % label)
			var gained := _told_in(told, trait_name, Book.TRAITS)
			assert_true(not gained.is_empty() and gained[0] < lost[0], label)
	assert_true(losses > 0, "no book told a loss")


func test_no_sentence_names_more_than_three_gained_traits() -> void:
	for seed_value: int in SEEDS:
		var game := _game(seed_value)
		var traits := _traits_of(game)
		for sentence: Dictionary in Book.sentences(game):
			if sentence["kind"] != Book.TRAITS:
				continue
			var named := traits.filter(
				func(name: String) -> bool: return (sentence["text"] as String).contains(name)
			)
			assert_true(named.size() <= BookOnce.MAX_NAMES, sentence["text"])


## A plain trait sentence is found by its words, from "unlock" or "unlocks_grouped", so
## the test does not lean on the writer's own "plain" flag. The Spark of Mind does not count.
func test_no_paragraph_has_two_plain_trait_sentences() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Book.DEFAULT_PATH))
	var lines: Array = (data["choices"]["unlock"] as Array) + (data["unlocks_grouped"] as Array)
	var patterns: Array[RegEx] = []
	for line: String in lines:
		var words := _escaped(line.substr(1)).replace("\\{trait\\}", ".+")
		patterns.append(RegEx.create_from_string(words.replace("\\{traits\\}", ".+") + "$"))
	var found := 0
	for seed_value: int in SEEDS:
		var plain := 0
		for sentence: Dictionary in Book.sentences(_old_game(seed_value)):
			if sentence["starts"]:
				plain = 0
			var text: String = sentence["text"]
			if sentence["kind"] != Book.TRAITS or text.contains(TraitCatalog.SPARK_NAME):
				continue
			if patterns.any(func(pattern: RegEx) -> bool: return pattern.search(text) != null):
				found += 1
				plain += 1
				assert_true(plain <= 1, "seed %d: %s" % [seed_value, text])
	assert_true(found > 0, "no book told a plain list")


func test_no_kind_of_hunter_is_introduced_twice() -> void:
	var told_opens := 0
	for seed_value: int in SEEDS:
		var game := _game(seed_value)
		var texts: Array = Book.sentences(game).map(
			func(s: Dictionary) -> String: return (s["text"] as String).to_lower()
		)
		var met := {}
		for instance: Dictionary in Book._instances(game.narration):
			if instance["thread"] != Book.PREDATOR_THREAD or instance["open"] < 0:
				continue
			var open: String = game.narration.record[instance["open"]]["text"]
			if not texts.any(func(text: String) -> bool: return text.contains(open.to_lower())):
				continue
			told_opens += 1
			var kind: String = instance["slots"]["predators"]
			assert_true(not met.has(kind), "seed %d: %s met twice" % [seed_value, kind])
			met[kind] = true
	assert_true(told_opens > 0, "no book told a hunter")


## Rule 5 through a spread: an open left out is not told in the spread's place, and the
## spread keeps its own line.
func test_a_spread_does_not_tell_a_hunter_met_before() -> void:
	var game := GameState.new_game(42, true)
	var record: Array[Dictionary] = game.narration.record
	var turn: int = game.turn + 1
	for land: String in ["Plains", "Open Sea"]:
		var slots := {"region": land, "predators": "reef snappers"}
		(
			record
			. append(
				{
					"kind": Narration.RECORD_CHOICE,
					"turn": turn,
					"choice": "spread",
					"slots": {"region": land},
					"held": false,
					"returning": false,
				}
			)
		)
		record.append(_beat(turn, Book.PREDATOR_THREAD, "open", "predator_met", slots))
		record[-1]["text"] = "The %s had hunters of its own." % land
		record.append(_beat(turn + 1, Book.PREDATOR_THREAD, "close", "predator_warded", slots))
		record[-1]["text"] = "The %s was safe." % land
		turn += 2 * Book.JOIN_TURNS
	var text := " ".join(Book.sentences(game).map(func(s: Dictionary) -> String: return s["text"]))
	assert_true(text.contains("Plains had hunters"), text)
	assert_true(not text.contains("Open Sea had hunters"), "met twice: " + text)
	assert_true(text.contains("Open Sea"), "the spread keeps its line: " + text)


func test_no_two_events_sat_out_of_one_kind_follow_each_other_with_the_same_end() -> void:
	var told_ends := 0
	for seed_value: int in SEEDS:
		var game := _game(seed_value)
		var record: Array[Dictionary] = game.narration.record
		var by_subject := {}
		for instance: Dictionary in Book._instances(game.narration):
			if instance["thread"] == Book.EVENT_THREAD:
				by_subject[instance["subject"]] = instance
		var last := {}
		for sentence: Dictionary in Book.sentences(game):
			if not sentence.has("event_end"):
				continue
			told_ends += 1
			var instance: Dictionary = by_subject[sentence["event_end"]]
			var end: int = instance["close"] if instance["close"] >= 0 else instance["peak"]
			var fled: bool = (
				instance["answer"] >= 0
				and Narration.FLEE_CHOICES.has(record[instance["answer"]]["choice"])
			)
			var ending: String = "fled" if fled else record[end]["fact"]
			var kind: String = instance["slots"]["event"]
			assert_true(
				fled or last.get(kind, "") != ending,
				"seed %d: %s ended %s again" % [seed_value, kind, ending]
			)
			last[kind] = ending
	assert_true(told_ends > 0, "no book told an event")


## Rule 1: a trait's first gain only, also when a later one opened a land.
func test_only_the_first_gain_of_a_trait_is_told() -> void:
	var record: Array[Dictionary] = [
		_choice(1, "unlock", "Fin Tail"),
		_choice(2, "unlock", "Fin Tail", "the Plains"),
	]
	var once := BookOnce.plan(record, [])
	assert_true(not once["skip"].has(0))
	assert_true(once["skip"].has(1))
	assert_true(not once["opens_land"].has("Fin Tail"))


## Rule 2: a loss only when it is the trait's last entry and its gain was told.
func test_only_a_last_loss_of_a_trait_told_gained_is_told() -> void:
	var record: Array[Dictionary] = [
		_choice(1, "unlock", "Fin Tail"),
		_choice(2, "drift", "Fin Tail"),
		_choice(3, "unlock", "Fin Tail"),
		_choice(4, "shed", "Fin Tail"),
		_choice(5, "unlock", "Echo Horn"),
		_choice(6, "drift", "Echo Horn"),
		_choice(7, "unlock", "Echo Horn"),
		_choice(8, "drift", "Sun Sail"),
	]
	var once := BookOnce.plan(record, [])
	var skipped: Array = once["skip"].keys()
	skipped.sort()
	assert_eq(skipped, [1, 2, 5, 6, 7])
	assert_eq(once["lost_told"].keys(), ["Fin Tail"])


## Rule 3: lost later first, then opened a land, then the earliest, in the order gained.
func test_a_list_keeps_three_names_by_what_they_did() -> void:
	var once := {"lost_told": {"E": true}, "opens_land": {"D": true}}
	assert_eq(BookOnce.kept_names(["A", "B", "C", "D", "E"], once), ["A", "D", "E"])
	assert_eq(BookOnce.kept_names(["A", "B"], once), ["A", "B"])


## Rule 3 in the book: the cut names are not told, and their losses neither.
func test_a_cut_name_is_not_told_lost() -> void:
	var game := GameState.new_game(42, true)
	var record: Array[Dictionary] = game.narration.record
	var turn: int = game.turn + 1
	var names: Array[String] = ["Aa Fin", "Bb Fin", "Cc Fin", "Dd Fin"]
	for trait_name: String in names:
		record.append(_choice(turn, "unlock", trait_name))
	# All four are lost later, so the three gained first are kept and Dd Fin is cut.
	for trait_name: String in names:
		record.append(_choice(turn + 10, "drift", trait_name))
	var told := Book.sentences(game)
	var text := " ".join(told.map(func(s: Dictionary) -> String: return s["text"]))
	for trait_name: String in names.slice(0, 3):
		var lost := _told_in(told, trait_name, Narration.RECORD_CHOICE)
		assert_eq(lost.size(), 1, "%s is told lost: %s" % [trait_name, text])
	assert_true(not text.contains("Dd Fin"), "Dd Fin is cut, its loss too: " + text)


## Rule 4: one plain list a paragraph; the rest waits for the next, or is not told.
func test_a_paragraph_tells_one_plain_list() -> void:
	var writer := _writer()
	writer.add(Book._sentence(Narration.RECORD_ARRIVAL, 0, "A seed fell."))
	writer.hold("Fin Tail", 1)
	writer.flush()
	writer.hold("Echo Horn", 1)
	writer.flush()
	assert_eq(writer.told.size(), 2)
	writer.tell_alone(TraitCatalog.SPARK_NAME, 1)
	assert_eq(writer.told.size(), 3, "the Spark of Mind is always told")
	writer.add(Book._sentence(Narration.RECORD_BEAT, 1 + Book.JOIN_TURNS, "A storm came."))
	writer.flush()
	assert_true((writer.told[-1]["text"] as String).contains("Echo Horn"))
	writer.hold("Sun Sail", 6)
	writer.flush()
	writer.drop_held()
	assert_true(writer.untold_traits.has("Sun Sail"))


## Rule 5: each beat once per kind of hunter, and never "both stayed".
func test_a_kind_of_hunter_is_met_once() -> void:
	var record: Array[Dictionary] = [
		_beat(1, "predator", "open", "predator_met", {"predators": "reef snappers"}),
		_beat(2, "predator", "close", "predator_met", {"predators": "reef snappers"}),
		_beat(3, "predator", "open", "predator_met", {"predators": "reef snappers"}),
		_beat(4, "predator", "close", "predator_warded", {"predators": "reef snappers"}),
		_beat(5, "predator", "open", "predator_met", {"predators": "dune stalkers"}),
	]
	var instances: Array[Dictionary] = [
		_instance("predator", [0, 1], 0, -1, 1),
		_instance("predator", [2, 3], 2, -1, 3),
		_instance("predator", [4], 4, -1, -1),
	]
	var skipped: Array = BookOnce.plan(record, instances)["skip"].keys()
	skipped.sort()
	assert_eq(skipped, [1, 2])


## Rule 6: an event sat out is told in full once; a later one of its kind in one
## sentence when it ended differently, else not at all, and not before it ended.
func test_an_event_sat_out_is_told_again_only_when_it_ended_differently() -> void:
	var record: Array[Dictionary] = []
	var instances: Array[Dictionary] = []
	for fact: String in ["event_survived", "event_over", "event_over", "event_survived"]:
		instances.append(_event(record, fact, "stay"))
	instances.append(_event(record, "", "stay"))
	var once := BookOnce.plan(record, instances)
	assert_true(not instances[0].has("again") and not instances[0].has("dropped"))
	assert_true(instances[1].get("again", false))
	assert_true(instances[2].get("dropped", false), "the same end as the last told")
	assert_true(instances[3].get("again", false))
	assert_true(instances[4].get("dropped", false), "not ended yet")
	var close: int = instances[1]["close"]
	assert_eq(once["again"].keys(), [close, instances[3]["close"]])
	for index: int in instances[1]["beats"] + [instances[1]["answer"]]:
		assert_eq(once["skip"].has(index), index != close, str(index))


## Rule 6: an event they fled from, or died of, is always told in full.
func test_an_event_fled_or_died_of_is_always_told_in_full() -> void:
	var record: Array[Dictionary] = []
	var instances: Array[Dictionary] = []
	instances.append(_event(record, "event_survived", "stay"))
	instances.append(_event(record, "event_over_fled", "flee"))
	instances.append(_event(record, "event_over_fled", "flee"))
	instances.append(_event(record, "event_survived", "stay"))
	# The same end as the last one told, so only the death keeps it whole.
	instances.append(_event(record, "event_survived", "stay"))
	record.append(_beat(record[-1]["turn"], Narration.END_THREAD, "close", "species_gone", {}))
	var once := BookOnce.plan(record, instances)
	for at: int in [1, 2, 4]:
		var instance: Dictionary = instances[at]
		assert_true(not instance.has("again") and not instance.has("dropped"), str(at))
	assert_eq(once["again"].keys(), [instances[3]["close"]])


## Every end an event told again can have has lines enough to tell four of a kind.
func test_event_again_has_four_lines_for_each_end_it_tells() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Book.DEFAULT_PATH))
	for fact: String in ["event_survived", "event_over"]:
		assert_true((data["event_again"][fact] as Array).size() >= 4, fact)
		for line: String in data["event_again"][fact]:
			assert_true(line.contains("{event}") and line.contains("{where}"), line)


## An event told again after one of its kind does not take the lead that names it: the
## sentence names its event once.
func test_an_event_told_again_names_its_event_once() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Book.DEFAULT_PATH))
	for fact: String in data["event_again"]:
		for line: String in data["event_again"][fact]:
			var writer := _writer()
			var before := Book._sentence(Narration.RECORD_BEAT, 1, "The drought ended.")
			before["lead"] = {"key": "event", "slots": {"event": "drought"}}
			writer.add(before)
			var text := line.format({"event": "drought", "where": "the Plains"})
			var again := Book._sentence(Narration.RECORD_BEAT, 1 + Book.JOIN_TURNS, text)
			again["again_event"] = "drought"
			writer.add(again)
			var told: String = writer.told[-1]["text"]
			assert_eq(told.count("drought"), 1, told)


static func _game(seed_value: int) -> RefCounted:
	if not _games.has(seed_value):
		_games[seed_value] = _played(seed_value, true)
	return _games[seed_value]


## _game() on the old skill tree, for the tests of the trait sentences only it tells.
static func _old_game(seed_value: int) -> RefCounted:
	if not _old_games.has(seed_value):
		# Old tree: goes with its code
		_old_games[seed_value] = _played(seed_value, false)
	return _old_games[seed_value]


static func _played(seed_value: int, three_trees: bool) -> RefCounted:
	var game: RefCounted = GameState.new_game(seed_value, true, three_trees)
	for turn: int in TURNS:
		if game.populations.is_empty():
			break
		ScriptedPlay.play_turn(game)
	return game


## The names of every trait the record gains or loses.
static func _traits_of(game: RefCounted) -> Array[String]:
	var names: Array[String] = []
	for entry: Dictionary in game.narration.record:
		var name: String = entry.get("slots", {}).get("trait", "")
		if entry["kind"] == Narration.RECORD_CHOICE and not name.is_empty():
			if not names.has(name):
				names.append(name)
	return names


static func _held_names(game: RefCounted) -> Array[String]:
	var names: Array[String] = []
	for entry: Dictionary in game.tree:
		if game.unlocked.has(entry["id"]):
			names.append(entry["name"])
	return names


## The indices of the sentences of the kind that name the trait.
static func _told_in(told: Array[Dictionary], trait_name: String, kind: String) -> Array[int]:
	var found: Array[int] = []
	for index: int in told.size():
		var sentence: Dictionary = told[index]
		if sentence["kind"] == kind and (sentence["text"] as String).contains(trait_name):
			found.append(index)
	return found


## The text with every sign a RegEx reads escaped.
static func _escaped(text: String) -> String:
	var escaped := ""
	for letter: String in text:
		escaped += ("\\" + letter) if "\\.^$|?*+()[]{}".contains(letter) else letter
	return escaped


static func _writer() -> RefCounted:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Book.DEFAULT_PATH))
	return Book._Writer.new(data, Book.BookLines.new(SeedRng.new(1)), BookOnce.plan([], []))


static func _choice(
	turn: int, choice: String, trait_name: String, lands: String = ""
) -> Dictionary:
	return {
		"kind": Narration.RECORD_CHOICE,
		"turn": turn,
		"choice": choice,
		"slots": {"trait": trait_name, "lands": lands},
	}


static func _beat(
	turn: int, thread: String, beat: String, fact: String, slots: Dictionary
) -> Dictionary:
	return {
		"kind": Narration.RECORD_BEAT,
		"turn": turn,
		"thread": thread,
		"subject": -1,
		"beat": beat,
		"fact": fact,
		"slots": slots,
		"text": "%s %s" % [thread, beat],
	}


static func _instance(
	thread: String, beats: Array[int], open: int, peak: int, close: int
) -> Dictionary:
	return {
		"thread": thread,
		"subject": -1,
		"slots": {},
		"beats": beats,
		"open": open,
		"peak": peak,
		"close": close,
		"answer": -1,
	}


## Appends a solar flare over the whole planet to record: its open, the answer, its strike
## and, unless end_fact is "", its close. Returns its instance.
static func _event(record: Array[Dictionary], end_fact: String, answer: String) -> Dictionary:
	var slots := {"event": "solar flare", "where": "the whole planet"}
	var turn: int = 10 * record.size()
	var open := record.size()
	record.append(_beat(turn, Book.EVENT_THREAD, "open", "event_choice", slots))
	record.append(
		{"kind": Narration.RECORD_CHOICE, "turn": turn + 1, "choice": answer, "slots": slots}
	)
	record.append(_beat(turn + 2, Book.EVENT_THREAD, "peak", "event_struck", slots))
	var beats: Array[int] = [open, open + 2]
	var close := -1
	if not end_fact.is_empty():
		close = record.size()
		record.append(_beat(turn + 3, Book.EVENT_THREAD, "close", end_fact, slots))
		beats.append(close)
	var instance := _instance(Book.EVENT_THREAD, beats, open, open + 2, close)
	instance["slots"] = slots
	instance["answer"] = open + 1
	return instance
