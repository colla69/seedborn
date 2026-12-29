extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const Narration := preload("res://src/story/narration.gd")
const Book := preload("res://src/story/book.gd")
const ScriptedPlay := preload("res://tools/scripted_play.gd")
const SeedRng := preload("res://src/core/seed_rng.gd")
const PrintStories := preload("res://tools/print_stories.gd")
const OpenMap := preload("res://tests/game/open_map.gd")
const PartTraits := preload("res://src/evolution/part_traits.gd")
const PlayedGames := preload("res://tests/played_games.gd")
const ChoiceGame := preload("res://tests/game/choice_game.gd")

const SEEDS := 20
const PLAINS := "plains"
const RICH := 1000
const ThreeTrees := preload("res://src/evolution/three_trees.gd")
## How the history begins the line of a kept mutation, in Mutation.keep().
const KEPT_MUTATION := "Kept a mutation"
const ThreeTreeGame := preload("res://src/game/three_tree_game.gd")
const TURNS := PlayedGames.TURNS
const FitTraits := preload("res://tests/game/fit_traits.gd")
const Instinct := preload("res://src/game/instinct.gd")

static var _printout_cache: Array[RefCounted] = []


func test_the_book_holds_every_choice_and_every_close_in_turn_order() -> void:
	# The words of the second history line of an unlock whose trait took another's place.
	var took_place: String = ThreeTreeGame.TOOK_PLACE.split("%s")[1]
	var choices_seen := 0
	var closes_seen := 0
	for seed_value: int in SEEDS:
		var game := _played(seed_value)
		var label := "seed %d" % seed_value
		var sentences := Book.sentences(game)
		var choices := sentences.filter(
			func(s: Dictionary) -> bool: return s["kind"] == Narration.RECORD_CHOICE
		)
		# The instinct claims and moves with no tap, so its history lines are no choice of the
		# player. A kept mutation is told as a beat, not as a choice. On the part trees, an
		# unlock whose trait takes the place of another logs a second line for the same tap.
		var made: Array = game.history.filter(
			func(h: Dictionary) -> bool:
				return (
					(h["kind"] == GameState.HISTORY_ACTION or h["kind"] == GameState.HISTORY_EVOLVE)
					and not h.get(Instinct.BY_INSTINCT, false)
					and not h["text"].begins_with(KEPT_MUTATION)
					and not h["text"].contains(took_place)
				)
		)
		var noted: Array = game.narration.record.filter(
			func(e: Dictionary) -> bool: return e["kind"] == Narration.RECORD_CHOICE
		)
		assert_eq(_turns_of(noted), _turns_of(_one_per_flee(made)), label)
		var book_text := " ".join(Book.chapter_one(game)).to_lower()
		var plan := Book._plan(game.narration)
		var untold: Dictionary = Book._written(game, Book.DEFAULT_PATH).untold_traits
		# Every trait they grew is in the book, told alone or in a group (issue #185), but
		# for those book_once.gd leaves out or the writer cuts from a full list (issue #574).
		for index: int in game.narration.record.size():
			var entry: Dictionary = game.narration.record[index]
			if entry.get("choice", "") == "unlock" and not plan["once"]["skip"].has(index):
				var trait_name: String = entry["slots"]["trait"]
				assert_true(
					book_text.contains(trait_name.to_lower()) or untold.has(trait_name),
					"%s: %s" % [label, trait_name]
				)
		choices_seen += choices.size()
		# An event's close is told in the words of "event_ends", and a thread left unfinished
		# is left out, so only the closes of the other threads keep their record text.
		var at := 0
		var record: Array[Dictionary] = game.narration.record
		for index: int in record.size():
			var entry: Dictionary = record[index]
			if entry["kind"] != Narration.RECORD_BEAT or entry["beat"] != "close":
				continue
			if (
				Book.DROPPED_THREADS.has(entry["thread"])
				or not game.narration.is_in_book(entry["thread"], "close")
				or plan["texts"].has(index)
				or plan["skip"].has(index)
			):
				continue
			var found := book_text.find((entry["text"] as String).to_lower(), at)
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
			func(sentence: Dictionary) -> String: return (sentence["text"] as String).to_lower()
		)
		# The open beat of a land a flee reached is listed, but the flee line tells it. An
		# event's beats and a fight are told in the book's own words, and an unfinished
		# thread is left out (issue #185).
		var flee_opens := Book._answers_told_twice(game.narration)
		var plan := Book._plan(game.narration)
		flee_opens.merge(plan["skip"])
		flee_opens.merge(plan["texts"])
		# An open beat told in the place of its spread or move is told all the same.
		for told_for_choice: int in plan["told_for_choice"].values():
			flee_opens.erase(told_for_choice)
		var record: Array[Dictionary] = game.narration.record
		# A "book_once" thread, such as a rival's, is told by its first kept beat only.
		var told_once := {}
		for index: int in record.size():
			var entry: Dictionary = record[index]
			if entry["kind"] != Narration.RECORD_BEAT or not listed.has(entry["thread"]):
				continue
			var kept: bool = listed[entry["thread"]].has(entry["beat"])
			assert_eq(game.narration.is_in_book(entry["thread"], entry["beat"]), kept, str(entry))
			var once_key := "%s:%d" % [entry["thread"], entry["subject"]]
			var once: bool = game.narration.is_once_in_book(entry["thread"])
			# A later beat may repeat the first one's text, so the text cannot show it left out.
			if once and told_once.has(once_key):
				continue
			if kept and once:
				told_once[once_key] = true
			var told: bool = kept and not flee_opens.has(index)
			# A lead may come before the text: "Years later, the shard wings ...".
			var text := (entry["text"] as String).to_lower()
			var in_book := sentences.any(func(s: String) -> bool: return s.ends_with(text))
			assert_eq(in_book, told, "seed %d: %s" % [seed_value, entry])
			if not kept:
				left_out += 1
	assert_true(left_out > 0, "no beat was left out of a book")


## Four seeds, mild and wild, since a game of 40 turns takes about two seconds:
## test_narration checks the same of the turn texts on all of SEEDS.
func test_the_same_seed_and_actions_give_the_same_book() -> void:
	for seed_value: int in 4:
		assert_eq(
			Book.chapter_one(_played(seed_value)),
			Book.chapter_one(PlayedGames.play(seed_value)),
			"seed %d" % seed_value
		)


## The book may grow with the game, but it never tells the same thing twice. A join, such
## as "Seasons went by.", comes from a short list and may come back in a long book.
func test_the_book_tells_no_sentence_twice() -> void:
	for game: RefCounted in _printout_games():
		var told: Array[String] = []
		for sentence: Dictionary in Book.sentences(game):
			if sentence["kind"] == Book.JOIN:
				continue
			var text: String = sentence["text"]
			assert_true(not told.has(text), "seed %d: told twice: %s" % [game.world_seed, text])
			told.append(text)


## Seed 42 grew Sulfur Tail to reach the Deep Caves and fled into them on the turn it woke,
## and its book then told "they could reach the edge of the Deep Caves, and no further":
## the trait was told before the flee's warning, and the closed land after it. A land the
## book told open is never told closed after it, unless the species lost a trait that
## opened it: wild seed 688 grew Fins, then Stubby Legs in their place, and lost the Open
## Sea again.
func test_no_land_is_told_closed_after_the_traits_that_opened_it() -> void:
	for game: RefCounted in _printout_games():
		var opened: Array[String] = []
		var held: Array[String] = game.three.growth.held()
		for sentence: Dictionary in Book.sentences(game):
			var text: String = sentence["text"]
			if sentence.has("opened_land") and not _all_lost(_named_part_traits(text), held):
				opened.append(sentence["opened_land"])
			var closed: String = sentence.get("closed_land", "")
			assert_true(not opened.has(closed), "seed %d: %s" % [game.world_seed, text])


## The ids of the part traits the text names, the longest names first, so that "Skate
## Fins" is not also read as "Fins".
static func _named_part_traits(text: String) -> Array[String]:
	var entries: Array = PartTraits.all().duplicate()
	entries.sort_custom(
		func(a: Dictionary, b: Dictionary) -> bool:
			return String(a["name"]).length() > String(b["name"]).length()
	)
	var rest := text
	var ids: Array[String] = []
	for entry: Dictionary in entries:
		if rest.contains(entry["name"]):
			ids.append(entry["id"])
			rest = rest.replace(entry["name"], "|")
	return ids


## Whether the text named traits and the species holds none of them at the end.
static func _all_lost(ids: Array[String], held: Array[String]) -> bool:
	return not ids.is_empty() and not ids.any(held.has)


## Two events of one kind over one land once told the same words, and the book dropped the
## second warning: seed 2's second radiation storm over the Open Sea struck with none. Each
## event the book ends follows its own warning, in the same paragraph (issue #185).
func test_every_kept_event_beat_follows_the_warning_of_its_own_event() -> void:
	var ends := 0
	for game: RefCounted in _printout_games():
		var opened := {}
		var paragraph := 0
		for sentence: Dictionary in Book.sentences(game):
			if sentence["starts"]:
				paragraph += 1
			if sentence.has("event_open"):
				opened[sentence["event_open"]] = paragraph
			if not sentence.has("event_end"):
				continue
			ends += 1
			var label := "seed %d: %s" % [game.world_seed, sentence["text"]]
			assert_eq(opened.get(sentence["event_end"], -1), paragraph, label)
	assert_true(ends > 0, "no book told an event's end")


func test_the_book_opens_with_the_arrival_and_closes_when_the_species_dies_out() -> void:
	var game := GameState.new_game(42, true)
	var sentences := Book.sentences(game)
	assert_eq(sentences[0]["kind"], Narration.RECORD_ARRIVAL)
	# new_game() also tells the beats of an event announced before the first turn.
	for sentence: Dictionary in sentences.slice(1):
		assert_eq(sentence["kind"], Narration.RECORD_BEAT, "only beats follow the arrival")
		assert_eq(sentence["turn"], sentences[0]["turn"], "a beat told before turn 1 is in it")
	var text: String = sentences[0]["text"]
	assert_true(not text.contains("{") and not text.contains("}"), text)
	assert_true(text.contains(game.chemistry["name"].to_lower()), text)
	game.trait_entries = [FitTraits.none().merged({"id": "never", "name": "Never", "tier": 1})]
	game.unlocked = ["never"] as Array[String]
	game.three._changed()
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


## Seed 175 told "Some of them spread into the Plains." six times, the Plains being where
## the seed woke, and its book ran past its length. A spread or a move names a region the
## book has not named before, unless the species had left every land of that name, or the
## book told them gone from it. A return the story tells ("returning") may name the land
## again: seed 4 fled a quake into an Open Sea and two turns later spread back into the
## quake-struck one. That is a return in "went back into the Open Sea" words, not a repeat.
func test_the_book_tells_a_spread_or_move_into_a_region_once() -> void:
	var dropped := 0
	for seed_value: int in SEEDS:
		var game := _played(seed_value)
		var named: Array[String] = []
		var left: Array[String] = []
		for entry: Dictionary in game.narration.record:
			if entry["kind"] == Narration.RECORD_ARRIVAL:
				named.append(entry["region"])
		var repeats := _repeats_of(game)
		var opens := Book._opens_told_for_choices(game.narration)
		var record: Array[Dictionary] = game.narration.record
		for index: int in record.size():
			var entry: Dictionary = record[index]
			if (
				entry["kind"] == Narration.RECORD_BEAT
				and Narration.GONE_FACTS.has(entry["fact"])
				and Book._is_kept_beat(entry, game.narration)
			):
				left.append(entry["slots"]["where"])
			if entry["kind"] != Narration.RECORD_CHOICE:
				continue
			if Narration.FLEE_CHOICES.has(entry["choice"]):
				left.append(entry["slots"]["where"])
			if not Narration.MOVE_CHOICES.has(entry["choice"]):
				continue
			if repeats.has(index):
				dropped += 1
				continue
			var region: String = entry["slots"]["region"]
			# A choice told by its region's open beat says the land is new to them.
			if opens.has(index):
				named.append(region)
				left.erase("the %s" % region)
				continue
			var again: bool = named.has(region) and entry["held"] and not entry["returning"]
			again = again and not left.has("the %s" % region)
			left.erase("the %s" % region)
			assert_true(not again, "seed %d: %s named again" % [seed_value, region])
			named.append(region)
	assert_true(dropped > 0, "no spread or move was left out")


## Seed 175's book dropped the spread back into the Plains after the species had left them,
## so it told the volcano finding none of them there and then them meeting the next event
## there. A return into a land the book named is told.
func test_the_book_tells_a_return_into_a_land_the_species_had_left() -> void:
	var game := OpenMap.home_everywhere(OpenMap.all_open(GameState.new_game(42, true)))
	var start: int = game.populations.keys()[0]
	var home: String = game.narration._region_names[start]
	var away := -1
	for neighbor: int in game.region_map.regions[start]["neighbors"]:
		if game.narration._region_names[neighbor] != home:
			away = neighbor
			break
	assert_true(away >= 0, "seed 42 has no neighbor of another name")
	game.populations = {start: 4000}
	game.evolution_points = 100
	assert_true(game.spread(start, away), "spread away")
	game.populations = {away: 4000}
	assert_true(game.spread(away, start), "spread back")
	var choices := Book.sentences(game).filter(
		func(s: Dictionary) -> bool: return s["kind"] == Narration.RECORD_CHOICE
	)
	assert_eq(choices.size(), 2, str(choices))
	assert_true(choices[-1]["text"].contains(home), "the return is missing: %s" % [choices])


## The game of tools/print_stories.gd's book for the seed, shared: a test must only read it.
static func _printout_game(seed_value: int, mild: bool) -> RefCounted:
	return PlayedGames.book_game(seed_value, mild)


## Seed 175's book told "Then the volcano came to the Plains, and found none of them there."
## and then "The volcano was over, and they were still there." It has two Plains: they
## held the one they woke in, so the book dropped their spread back into the struck one as
## a repeat. Once flee was a choice, seed 175's book told "They escaped the volcano into
## the Open Sea." and later "The volcano passed, and their kind still held its ground."
## with no return between. A book that tells them gone from an event's land, by a beat or
## a flee, tells the step that brings them back before the event's close says they are
## there.
func test_no_event_in_the_book_finds_them_back_without_a_return() -> void:
	var returns := 0
	for game: RefCounted in _printout_games():
		_assert_no_fled_event_closes_with_them_still_there(game)
		var record: Array[Dictionary] = game.narration.record
		var repeats := _repeats_of(game)
		# Event subject → {"event", "where"}: the land the book last told them gone from, as
		# "the Plains". By subject, since seed 16 fled one volcano and stayed for a second.
		var gone := {}
		var opened := {}
		for index: int in record.size():
			var entry: Dictionary = record[index]
			if entry["kind"] == Narration.RECORD_CHOICE:
				if Narration.FLEE_CHOICES.has(entry["choice"]):
					if _left_the_path(record, index):
						var fled_event: String = entry["slots"]["event"]
						gone[opened.get(fled_event)] = {
							"event": fled_event, "where": entry["slots"]["where"]
						}
					continue
				if repeats.has(index) or not entry["slots"].has("region"):
					continue
				# A return is a told move into the land they left or another land in the
				# event's path: seed 6 fled a quake in the Volcanic Vents, then spread into
				# an Ice Sheet the quake also struck.
				var into: String = entry["slots"]["region"]
				for subject: Variant in gone.keys():
					var left: Dictionary = gone[subject]
					if (
						left["where"] == "the %s" % into
						or _path_names(game, left["event"]).has(into)
					):
						gone.erase(subject)
						returns += 1
			elif entry["kind"] == Narration.RECORD_BEAT and entry["slots"].has("where"):
				var event: String = entry["slots"]["event"]
				if entry["beat"] == "open":
					opened[event] = entry["subject"]
				if not Book._is_kept_beat(entry, game.narration):
					continue
				if Narration.GONE_FACTS.has(entry["fact"]):
					gone[entry["subject"]] = {"event": event, "where": entry["slots"]["where"]}
				elif entry["fact"] == "event_survived":
					var label := "seed %d, turn %d" % [game.world_seed, entry["turn"]]
					assert_true(
						not gone.has(entry["subject"]),
						"%s: back in %s, no return told" % [label, gone.get(entry["subject"])]
					)
				# Seed 688 has a second radiation storm after the first one is over.
				if entry["beat"] == "close":
					gone.erase(entry["subject"])
	assert_true(returns > 0, "no book told a return into an event's land")


## Seed 688 (wild) fled a radiation storm, went back into the Ice Sheet, and the book
## closed with "The radiation storm was over, and they were still there.": they had left.
## After a flight that took them out of the path, the close tells them back, not still there.
func _assert_no_fled_event_closes_with_them_still_there(game: RefCounted) -> void:
	var record: Array[Dictionary] = game.narration.record
	# Keyed by the event's thread subject: seed 16 fled one volcano and stayed for a second.
	var fled := {}
	var opened := {}
	for index: int in record.size():
		var entry: Dictionary = record[index]
		if entry["kind"] == Narration.RECORD_CHOICE:
			if Narration.FLEE_CHOICES.has(entry["choice"]) and _left_the_path(record, index):
				fled[opened.get(entry["slots"]["event"])] = true
		elif entry["kind"] == Narration.RECORD_BEAT and entry["slots"].has("event"):
			var event: String = entry["slots"]["event"]
			if entry["beat"] == "open":
				opened[event] = entry["subject"]
			if not Book._is_kept_beat(entry, game.narration):
				continue
			if entry["fact"] == "event_survived":
				var label := "seed %d, turn %d" % [game.world_seed, entry["turn"]]
				assert_true(
					not fled.has(entry["subject"]),
					"%s: the %s fled, told still there" % [label, event]
				)
			if entry["beat"] == "close":
				fled.erase(entry["subject"])


## Seed 175's book ran to 425 words once flee and stay were choices, and told each answer
## twice: "They escaped the volcano into the Open Sea. A few of them reached the Open Sea,
## a land unlike any they knew." and "They stayed to face the ice age. … The ice age struck
## the whole planet, and they took it where they stood." The book tells an answer once.
func test_the_book_tells_an_answer_to_an_event_once() -> void:
	var flee_opens := 0
	var stays_told_by_strike := 0
	var games := _printout_games()
	games.append(_fled_into_new_land())
	for game: RefCounted in games:
		var record: Array[Dictionary] = game.narration.record
		var sentences := Book.sentences(game)
		var texts: Array = sentences.map(func(s: Dictionary) -> String: return s["text"])
		for index: int in record.size():
			var entry: Dictionary = record[index]
			if entry["kind"] != Narration.RECORD_CHOICE:
				continue
			var label := "seed %d, turn %d" % [game.world_seed, entry["turn"]]
			if entry["choice"] == "flee":
				var open := _open_on(game.narration, index)
				# A predator's open beat names the hunters, which the flee line does not.
				if not open.is_empty() and open["thread"] != Book.PREDATOR_THREAD:
					flee_opens += 1
					assert_true(not texts.has(open["text"]), "%s: %s" % [label, open["text"]])
			elif entry["choice"] == "stay":
				var strike := Book._strike_after(game.narration, index, entry["slots"]["event"])
				if strike.get("fact", "") != Book.STAYED_STRIKE:
					continue
				stays_told_by_strike += 1
				var event: String = entry["slots"]["event"]
				for sentence: Dictionary in sentences:
					# A lead such as "Years after the solar flare, " names an earlier event
					# of the same kind, not this stay.
					var stay_told: bool = (
						sentence["kind"] == Narration.RECORD_CHOICE
						and sentence["turn"] == entry["turn"]
						and _without_event_lead(sentence["text"], event).contains(event)
					)
					assert_true(not stay_told, "%s: %s" % [label, sentence["text"]])
	assert_true(flee_opens > 0, "no flee reached a new land")
	assert_true(stays_told_by_strike > 0, "no stay was told by its strike")


## The answer to an event is told with its warning, in one sentence (issue #185).
func test_the_answer_to_an_events_choice_is_told_with_its_warning() -> void:
	for answer: String in ["flee", "stay"]:
		var game := OpenMap.all_open(ChoiceGame.new_game())
		assert_true(game.pending_choice != game.NO_CHOICE, "the game hands a choice at once")
		var event_name: String = game._event_name(game.events[game.pending_choice]).to_lower()
		var answered: bool = game.flee() if answer == "flee" else game.stay()
		assert_true(answered, answer)
		var text := _event_open_line(game)
		assert_true(text.contains(event_name), text)
		var answer_lines: Array = _book_data()["event_opens"][answer]
		var answered_in := answer_lines.any(
			func(line: String) -> bool:
				var tail := line.get_slice("}", line.count("}"))
				return text.begins_with(line.get_slice("{", 0)) and text.ends_with(tail)
		)
		assert_true(answered_in, "%s: %s" % [answer, text])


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
	var last := _event_open_line(game)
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
	var last := _event_open_line(game)
	assert_true(not last.contains(name.trim_prefix("the ")) or last.count(name) == 1, last)
	assert_true(not last.contains("{"), last)


## The first new game, of seeds 0 to 299, with every land its home, that can flee at once
## and whose every refuge has the name of the land it is fled from (same_name) or a name of
## its own (not same_name). On the three trees no refuge of these seeds has a name of its
## own, so for not same_name the refuges are made by hand into Plains, a new land that asks
## for nothing and that the species walks into.
static func _fleeing_at_once(same_name: bool) -> RefCounted:
	for seed_value: int in 300:
		var game := OpenMap.home_everywhere(GameState.new_game(seed_value, seed_value % 2 == 0))
		if not game.can_flee():
			continue
		if not same_name and not _refuges_made_new_land(game):
			continue
		if _refuges_named_alike(game) == same_name:
			return game
	return null


## Whether every refuge has the name of the region it is fled from (true), or every one a
## name of its own (false). Mixed refuges give neither.
static func _refuges_named_alike(game: RefCounted) -> Variant:
	var event: Dictionary = game.events[game.pending_choice]
	var found := {}
	for region_id: int in event["regions"]:
		if game.populations.has(region_id):
			var refuge: int = game._refuge(region_id, event)
			found[game._region_names[refuge] == game._region_names[region_id]] = true
	return found.keys()[0] if found.size() == 1 else null


## Turns the free land out of the event's path into Plains, with its name, when the home is
## another land. The species evolves a first step that walks, if it needs one to get into
## Plains. Returns whether it could flee there.
static func _refuges_made_new_land(game: RefCounted) -> bool:
	if game.region_map.regions[game.start_region]["biome"] == PLAINS:
		return false
	game.evolution_points = RICH
	for open: Dictionary in game.three.open_now(game):
		var step := ThreeTrees.trait_by_id(open["id"])
		if not game.three.reaches(game, PLAINS) and step["abilities"].has("walk"):
			game.unlock(open["id"])
	if not game.three.reaches(game, PLAINS):
		return false
	var path: Array = game.events[game.pending_choice]["regions"]
	for region: Dictionary in game.region_map.regions:
		var id: int = region["id"]
		if not path.has(id) and not game.populations.has(id):
			region["biome"] = PLAINS
			game._region_names[id] = game.biome_name(PLAINS)
			game.narration._region_names[id] = game.biome_name(PLAINS)
	game.three._changed()
	return game.can_flee()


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
		var told_once_already: Dictionary = Book._plan(game.narration)["once"]["skip"]
		for i: int in record.size():
			var choice: Dictionary = record[i]
			if choice["kind"] != Narration.RECORD_CHOICE:
				continue
			# A return keeps its own line in the book, as Book._opens_told_for_choices() says.
			if not Narration.MOVE_CHOICES.has(choice["choice"]) or choice.get("returning", false):
				continue
			var open := _open_on(game.narration, i)
			# A flee on the same turn into the same land tells it instead.
			if open.is_empty() or Book._answers_told_twice(game.narration).has(record.find(open)):
				continue
			# A hunter met before is told once, and the choice keeps its own line, as
			# Book._plan() says: seed 11 met the reef snappers in the Shallows, then again
			# through its spread into the Open Sea.
			if told_once_already.has(record.find(open)):
				continue
			pairs += 1
			var label := "seed %d: %s" % [seed_value, open["text"]]
			# A lead may come before it: "Years later, in the Shallows, ..." (issue #185).
			var text := (open["text"] as String).to_lower()
			var told := sentences.filter(
				func(s: Dictionary) -> bool:
					return (
						s["kind"] == Narration.RECORD_CHOICE
						and (s["text"] as String).to_lower().ends_with(text)
					)
			)
			assert_eq(book_text.to_lower().count(text), 1, label)
			assert_eq(told.size(), 1, label)
	assert_true(pairs > 0, "no choice opened a region thread")


## A list that starts over could pick the line it just told: "In time, they grew Ground
## Ears. In time, they grew Gut Garden."
func test_no_line_follows_itself_when_its_list_starts_over() -> void:
	var list := ["a", "b", "c"]
	for seed_value: int in SEEDS:
		var lines := Book.BookLines.new(SeedRng.new(seed_value))
		var last := ""
		for pick: int in 30:
			var line: String = lines.pick("list", list, {})
			assert_true(line != last, "seed %d, pick %d: %s twice" % [seed_value, pick, line])
			last = line


## An event's name can start with a vowel, so "a {event}" prints "a ice age". A line puts
## a word such as "coming" or "great" between the article and the name.
func test_no_line_puts_an_article_right_before_an_event() -> void:
	var article := RegEx.create_from_string("(?i)\\ban? \\{event\\}")
	for path: String in [Book.DEFAULT_PATH, Narration.DEFAULT_PATH]:
		var text := FileAccess.get_file_as_string(path)
		var found := article.search(text)
		assert_true(found == null, "%s: %s" % [path, found.get_string() if found else ""])


## The sentence that tells the warning of the game's first event and the answer to it. The
## book leaves out an event that has not struck yet, so this plans the event by hand.
static func _event_open_line(game: RefCounted) -> String:
	var plan := Book._plan(game.narration)
	for instance: Dictionary in Book._instances(game.narration):
		if instance["thread"] == Book.EVENT_THREAD and instance["open"] >= 0:
			Book._plan_event(plan, instance, game.narration)
			var lines := Book.BookLines.new(SeedRng.new(0))
			return Book._picked(plan["texts"][instance["open"]], _book_data(), lines)
	return ""


static func _book_data() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(Book.DEFAULT_PATH))


## text without the lead of data/book.json that names event at its start, if it has one.
static func _without_event_lead(text: String, event: String) -> String:
	for lead: String in _book_data()["leads"]["event"]:
		var named := lead.format({"event": event})
		if text.begins_with(named):
			return text.substr(named.length())
	return text


## TURNS turns of the scripted play, or fewer when the species dies out before, shared
## with the other story tests: a test must only read it.
static func _played(seed_value: int) -> RefCounted:
	return PlayedGames.played(seed_value)


## A game that fled at once into land of another name, and ended its turn. The scripted
## play of seeds 1 to 100 never flees into new land since the instinct claims land by
## itself (issue #427): it holds that land before an event comes.
static func _fled_into_new_land() -> RefCounted:
	var game := _fleeing_at_once(false)
	game.flee()
	game.end_turn()
	return game


## The record indices of the choices and beats the book leaves out as told already.
static func _repeats_of(game: RefCounted) -> Dictionary:
	var repeats := Book._repeated_moves(
		game.narration, Book._opens_told_for_choices(game.narration)
	)
	repeats.merge(Book._answers_told_twice(game.narration))
	return repeats


## The names of the regions in the path of every event of the game named event, as
## "quake": the book's beats and choices name an event only by its name.
static func _path_names(game: RefCounted, event: String) -> Array[String]:
	var names: Array[String] = []
	for each: Dictionary in game.events:
		if (game._event_name(each) as String).to_lower() != event:
			continue
		for region_id: int in each["regions"]:
			names.append(game._region_names[region_id])
	return names


## The games of _played and those of tools/print_stories.gd, played as its books are.
## Played once per run: 40 games of a 50-trait tree take about a minute, and the story
## tests only read them.
static func _printout_games() -> Array[RefCounted]:
	if _printout_cache.is_empty():
		for seed_value: int in SEEDS:
			_printout_cache.append(_played(seed_value))
		for mild: bool in [true, false]:
			var seeds: Array[int] = PrintStories.MILD_SEEDS if mild else PrintStories.WILD_SEEDS
			for seed_value: int in seeds:
				_printout_cache.append(_printout_game(seed_value, mild))
	return _printout_cache.duplicate()


## Whether the flee at index took every one of them out of the event's path: seed 6 fled
## a quake from one Ice Sheet while some of them stayed in another one in its path, so
## the event's beat of that turn told it coming, not them fled, and "they were still
## there" after it needs no return.
static func _left_the_path(record: Array[Dictionary], index: int) -> bool:
	var flee: Dictionary = record[index]
	for entry: Dictionary in record.slice(index + 1):
		if entry["turn"] != flee["turn"]:
			break
		if entry["kind"] == Narration.RECORD_BEAT and entry["slots"].has("where"):
			if entry["slots"]["event"] == flee["slots"]["event"]:
				return entry["fact"] == "event_fled"
	return true


## The open beat the book keeps on the region of the choice at index i, told on its turn,
## or empty.
static func _open_on(narration: RefCounted, i: int) -> Dictionary:
	var record: Array[Dictionary] = narration.record
	var choice: Dictionary = record[i]
	for entry: Dictionary in record.slice(i + 1):
		if entry["turn"] != choice["turn"]:
			break
		if (
			entry["kind"] == Narration.RECORD_BEAT
			and entry["beat"] == "open"
			and entry["slots"].get("region", "") == choice["slots"]["region"]
			and Book._is_kept_beat(entry, narration)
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
	var game := ChoiceGame.new_game()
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
	var game := ChoiceGame.new_game()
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
