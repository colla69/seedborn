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
		var made: Array = game.history.filter(
			func(h: Dictionary) -> bool:
				return (
					h["kind"] == GameState.HISTORY_ACTION or h["kind"] == GameState.HISTORY_EVOLVE
				)
		)
		var noted: Array = game.narration.record.filter(
			func(e: Dictionary) -> bool: return e["kind"] == Narration.RECORD_CHOICE
		)
		assert_eq(_turns_of(choices), _turns_of(noted), label)
		assert_eq(_turns_of(noted), _turns_of(_one_per_flee(made)), label)
		choices_seen += choices.size()
		var book_text := " ".join(Book.chapter_one(game))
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
			at = found + (entry["text"] as String).length()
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
	for sentence: Dictionary in sentences.slice(1):
		assert_eq(sentence["kind"], Narration.RECORD_BEAT, "only beats follow the arrival")
		assert_eq(sentence["turn"], sentences[0]["turn"], "a beat told before turn 1 is in it")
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
	var choices: Array[Dictionary] = []
	for entry: Dictionary in game.narration.record:
		if entry["kind"] == Narration.RECORD_CHOICE:
			choices.append(entry)
	var sentences := Book.sentences(game).filter(
		func(s: Dictionary) -> bool: return s["kind"] == Narration.RECORD_CHOICE
	)
	assert_eq(sentences.size(), choices.size())
	for i: int in choices.size():
		var name: String = choices[i]["slots"].values()[0]
		assert_true(sentences[i]["text"].contains(name), "%s: %s" % [name, sentences[i]["text"]])


func test_the_answer_to_an_events_choice_is_a_choice_in_the_book() -> void:
	for answer: String in ["flee", "stay"]:
		var game := GameState.new_game(42, true)
		assert_true(game.pending_choice != game.NO_CHOICE, "seed 42 hands a choice at once")
		var event_name: String = game._event_name(game.events[game.pending_choice]).to_lower()
		var answered: bool = game.flee() if answer == "flee" else game.stay()
		assert_true(answered, answer)
		var last: Dictionary = Book.sentences(game)[-1]
		assert_eq(last["kind"], Narration.RECORD_CHOICE, answer)
		assert_true((last["text"] as String).contains(event_name), last["text"])


## "They fled ahead of the volcano. They took more ground in the Plains." read as if they
## walked back into danger: a flee line names the refuge, the region most of them reached.
func test_a_flee_line_names_its_refuge() -> void:
	var game := _fleeing_at_once(false)
	assert_true(game != null, "no seed flees at once into land of another name")
	assert_true(game.flee(), "the game flees")
	var refuges: Array[String] = []
	for entry: Dictionary in game.history:
		var text: String = entry["text"]
		if text.begins_with("Fled"):
			refuges.append(text.get_slice(" to ", 1).get_slice(":", 0))
	assert_true(not refuges.is_empty(), "the flee logs its refuges")
	var last: String = Book.sentences(game)[-1]["text"]
	assert_true(refuges.any(func(name: String) -> bool: return last.contains(name)), last)


## Region names come from the kind of land, so a refuge can share the name of the region
## it was fled from: "Over the Plains, a coming volcano began to show. The volcano drove
## them into the Plains." reads as a flight into the event. Such a flee line names no region.
func test_a_flee_into_land_of_the_same_name_does_not_name_it() -> void:
	var game := _fleeing_at_once(true)
	assert_true(game != null, "no seed flees at once into land of the same name")
	var event: Dictionary = game.events[game.pending_choice]
	var left: Array = event["regions"].filter(
		func(id: int) -> bool: return game.populations.has(id)
	)
	var name: String = game._region_names[left[0]]
	assert_true(game.flee(), "the game flees")
	var last: String = Book.sentences(game)[-1]["text"]
	assert_true(not last.contains(name), last)
	assert_true(not last.contains("{"), last)


## The first new game, of seeds 0 to 199, that can flee at once and whose every refuge has
## the name of the land it is fled from (same_name) or a name of its own (not same_name).
static func _fleeing_at_once(same_name: bool) -> RefCounted:
	for seed_value: int in 200:
		var game := GameState.new_game(seed_value, seed_value % 2 == 0)
		if not game.can_flee():
			continue
		var event: Dictionary = game.events[game.pending_choice]
		var all_match := true
		for region_id: int in event["regions"]:
			if game.populations.has(region_id):
				var refuge: int = game._refuge(region_id, event)
				var same: bool = game._region_names[refuge] == game._region_names[region_id]
				all_match = all_match and same == same_name
		if all_match:
			return game
	return null


## "They spread across the Shallows. Some of them crossed into the Shallows, a new kind of
## land." The open beat of a region thread is told in the place of the spread or move
## that started it, and once.
func test_a_choice_that_opens_a_region_thread_is_told_by_its_open_beat() -> void:
	var pairs := 0
	for seed_value: int in SEEDS:
		var game := _played(seed_value)
		var record: Array[Dictionary] = game.narration.record
		var sentences := Book.sentences(game)
		var book_text := " ".join(Book.chapter_one(game))
		for i: int in record.size():
			var choice: Dictionary = record[i]
			if choice["kind"] != Narration.RECORD_CHOICE or not choice["slots"].has("region"):
				continue
			var open := _open_on(record, i)
			if open.is_empty():
				continue
			pairs += 1
			var label := "seed %d: %s" % [seed_value, open["text"]]
			assert_eq(book_text.count(open["text"]), 1, label)
			var told := sentences.filter(
				func(s: Dictionary) -> bool:
					return s["kind"] == Narration.RECORD_CHOICE and s["text"] == open["text"]
			)
			assert_eq(told.size(), 1, label)
	assert_true(pairs > 0, "no choice opened a region thread")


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


## The open beat on the region of the choice at index i, told on its turn, or empty.
static func _open_on(record: Array[Dictionary], i: int) -> Dictionary:
	var choice: Dictionary = record[i]
	for entry: Dictionary in record.slice(i + 1):
		if entry["turn"] != choice["turn"]:
			break
		if (
			entry["kind"] == Narration.RECORD_BEAT
			and entry["beat"] == "open"
			and entry["slots"].get("region", "") == choice["slots"]["region"]
		):
			return entry
	return {}


## The history's choices with one entry per flee: a flee logs one action per region that
## fled, but it is one choice.
static func _one_per_flee(made: Array) -> Array:
	var choices: Array = []
	for entry: Dictionary in made:
		var fled: bool = (entry["text"] as String).begins_with("Fled")
		var last: Dictionary = choices[-1] if not choices.is_empty() else {}
		if fled and not last.is_empty() and last["turn"] == entry["turn"]:
			if (last["text"] as String).begins_with("Fled"):
				continue
		choices.append(entry)
	return choices


static func _turns_of(entries: Array) -> Array[int]:
	var turns: Array[int] = []
	for entry: Dictionary in entries:
		turns.append(entry["turn"])
	return turns


## A flight with nobody in the event's path moved nobody, so it had no refuge to name, and
## the book printed "They fled the volcano for the {region}." Such a flight is refused.
func test_nobody_can_flee_once_the_path_is_empty() -> void:
	var game := GameState.new_game(42, true)
	var hit: Array = game.events[game.pending_choice]["regions"]
	var outside: Callable = func(id: int) -> bool: return not hit.has(id)
	var away: int = range(game.region_map.regions.size()).filter(outside)[0]
	game.populations = {away: 20}
	assert_true(not game.can_flee(), "nobody is in the path")
	assert_true(not game.flee(), "the flight is refused")
	assert_true(game.stay(), "staying still answers the choice")
	for sentence: Dictionary in Book.sentences(game):
		assert_true(not (sentence["text"] as String).contains("{"), sentence["text"])


## Once everyone has left the event's path, staying faces nothing, so the book must not say
## "They stayed to face the volcano."
func test_nobody_stays_once_the_path_is_empty() -> void:
	var game := GameState.new_game(42, true)
	var hit: Array = game.events[game.pending_choice]["regions"]
	var outside: Callable = func(id: int) -> bool: return not hit.has(id)
	var away: int = range(game.region_map.regions.size()).filter(outside)[0]
	game.populations = {away: 20}
	assert_true(game.stay(), "staying still answers the choice")
	for entry: Dictionary in game.narration.record:
		var stay_noted: bool = (
			entry["kind"] == Narration.RECORD_CHOICE and entry["choice"] == "stay"
		)
		assert_true(not stay_noted, "a stay with nobody in the path is noted")
	for entry: Dictionary in game.history:
		assert_true(not (entry["text"] as String).begins_with("Stayed"), entry["text"])
