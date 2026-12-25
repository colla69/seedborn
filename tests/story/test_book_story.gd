## The book reads as a story, not a list (issue #185): traits told together or as the
## answer to what they answered, an event in two sentences, a fight in one, and no thread
## left halfway.
extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const Narration := preload("res://src/story/narration.gd")
const Book := preload("res://src/story/book.gd")
const ScriptedPlay := preload("res://tools/scripted_play.gd")
const SeedRng := preload("res://src/core/seed_rng.gd")
const BookOnce := preload("res://src/story/book_once.gd")
const UnlockReasons := preload("res://src/story/unlock_reasons.gd")
const PlayedGames := preload("res://tests/played_games.gd")
const PlainsGame := preload("res://tests/story/plains_game.gd")

const SEEDS := 20
const TURNS := 40


## "Now they carried Fin Tail. Soon all of them carried Echo Horn." read as a list: the
## unlocks held for a paragraph are told in one sentence, and one alone keeps its line.
func test_unlocks_held_together_are_told_in_one_sentence() -> void:
	var data := _data()
	var writer := Book._Writer.new(data, Book.BookLines.new(SeedRng.new(1)), BookOnce.plan([], []))
	writer.add(Book._sentence(Narration.RECORD_ARRIVAL, 0, "A seed fell."))
	writer.hold("Fin Tail", 1)
	writer.hold("Echo Horn", 1)
	writer.hold("Sun Sail", 2)
	writer.flush()
	# A paragraph tells one group of plain unlocks (issue #574), so the next starts one.
	writer.add(Book._sentence(Narration.RECORD_BEAT, 2 + Book.JOIN_TURNS, "A storm came."))
	writer.hold("Glow Eyes", 6)
	writer.flush()
	assert_eq(writer.told.size(), 4)
	var grouped: String = writer.told[1]["text"]
	assert_true(grouped.contains("Fin Tail, Echo Horn and Sun Sail"), grouped)
	assert_eq(writer.told[1]["kind"], Book.TRAITS)
	var alone: String = writer.told[3]["text"]
	var unlock_lines: Array = data["choices"]["unlock"].map(
		func(line: String) -> String: return line.replace("{trait}", "Glow Eyes")
	)
	assert_true(unlock_lines.has(alone), alone)


## A trait whose reason is an event is told before the event's end; a trait for the land it
## opens is told before the sentence that takes them there.
func test_an_unlock_is_told_before_what_it_answered() -> void:
	var event := {
		"thread": Book.EVENT_THREAD,
		"subject": 2,
		"slots": {"event": "volcano"},
		"end": 10,
		"answer": -1,
		"open": 3,
		"close": 10,
		"peak": 8,
	}
	var instances: Array[Dictionary] = [event]
	var group := Book._answered_by({"event": 2}, 5, instances, null, {})
	assert_eq(group["target"], 10)
	assert_eq(group["list"], "unlocks_for_event")
	assert_eq(group["slots"], {"event": "volcano"})
	assert_eq(Book._answered_by({"event": 2}, 11, instances, null, {}), {}, "after the end")
	assert_eq(Book._answered_by({"event": 3}, 5, instances, null, {}), {}, "another event")
	# Built by hand: a step that walks opens the Plains next door, and they go into it.
	var game := PlainsGame.make()
	game.unlock(PlainsGame.walk(game))
	for turn: int in TURNS:
		if game.populations.has(PlainsGame.plains(game)) or game.populations.is_empty():
			break
		ScriptedPlay.play_turn(game)
	assert_true(game.populations.has(PlainsGame.plains(game)), "they went into the Plains")
	var sentences := Book.sentences(game)
	var lands := 0
	for entry: Dictionary in game.narration.record:
		var land_id: int = entry.get("why", {}).get("opens", Narration.NO_REGION)
		if land_id == Narration.NO_REGION:
			continue
		var land: String = entry["why"]["opens_name"]
		var trait_name: String = entry["slots"]["trait"]
		var at := _index_of(sentences, trait_name)
		var label := "seed %d: %s" % [game.world_seed, trait_name]
		assert_true(at >= 0, label)
		var told: String = sentences[at]["text"]
		if not told.contains(land):
			continue
		lands += 1
		# The trait's sentence names the land, and the next one goes into it. The next one
		# names it as every line but a want does: "Volcanic Vents", not "other Volcanic Vents".
		var region_name: String = game._region_names[land_id]
		assert_true(at + 1 < sentences.size(), label)
		assert_true((sentences[at + 1]["text"] as String).contains(region_name), label)
	assert_true(lands > 0, "the book did not tell the step with the land it opened")


## Seed 12 had two lands named Open Sea: Fin Tail opened the other one, but the book told it
## before a line on the one they lived in. The land is matched by id, not by name.
func test_an_unlock_answers_the_land_it_opened_not_one_of_the_same_name() -> void:
	var narration: RefCounted = GameState.new_game(5, true).narration
	narration.record.assign(_fin_tail_record(2))
	var plan := {"answer_open": {}, "skip": {}, "told_for_choice": {}}
	assert_eq(Book._first_into(2, 0, narration, plan), 2, "the spread into the land it opened")
	assert_eq(Book._first_into(3, 0, narration, plan), -1, "no entry into region 3")


## Seed 27 lost the Open Sea to the Quopax again and again, and its book told "Some of them
## spread into the Open Sea." until the words ran out. A spread back into a land they
## spread into before is left out, unless the story tells it as a return or the book told
## them gone from it since.
func test_a_spread_back_into_a_land_lost_untold_is_left_out() -> void:
	var narration: RefCounted = GameState.new_game(5, true).narration
	var record: Array[Dictionary] = [
		_spread_into_open_sea(2, false),
		_spread_into_open_sea(4, false),
		_spread_into_open_sea(6, true),
		{
			"kind": Narration.RECORD_BEAT,
			"turn": 7,
			"thread": "new_ground",
			"subject": 6,
			"beat": "close",
			"fact": "region_lost",
			"text": "No one was left in the Open Sea.",
			"slots": {"region": "Open Sea"},
		},
		_spread_into_open_sea(8, false),
	]
	narration.record.assign(record)
	var repeats := Book._repeated_moves(narration, {})
	assert_eq(repeats.keys(), [1], "only the untold spread back is left out")


static func _spread_into_open_sea(turn: int, returning: bool) -> Dictionary:
	return {
		"kind": Narration.RECORD_CHOICE,
		"turn": turn,
		"choice": "spread",
		"slots": {"region": "Open Sea"},
		"to": 6,
		"held": false,
		"returning": returning,
	}


## Seed 12 told Stubby Legs, grown during the solar flare, after a fight long after it: a
## trait is told as the answer to a land only when they go there soon after.
func test_an_unlock_is_not_told_for_a_land_reached_long_after() -> void:
	var narration: RefCounted = GameState.new_game(5, true).narration
	narration.record.assign(_fin_tail_record(1 + Book.JOIN_TURNS))
	var plan := {"answer_open": {}, "skip": {}, "told_for_choice": {}}
	assert_eq(Book._first_into(2, 0, narration, plan), -1)


## "Long after, the Plains began where the Open Sea ended." read as if the Plains came late:
## a want's open tells the map, so a paragraph it starts takes a join, never a time lead.
func test_a_want_open_takes_no_time_lead() -> void:
	var checked := 0
	for seed_value: int in SEEDS:
		var game := _played(seed_value)
		for sentence: Dictionary in Book.sentences(game):
			if not sentence.get("no_lead", false):
				continue
			checked += 1
			var told: String = sentence["text"]
			var texts: Array = game.narration.record.map(
				func(entry: Dictionary) -> String: return entry.get("text", "")
			)
			assert_true(texts.has(told), "seed %d: %s" % [seed_value, told])
	assert_true(checked > 0, "no book told a want's open")


## The book never claims a reason the game does not support: the land a trait opens is a
## closed neighbour of a land they hold, of a kind the trait opens.
func test_an_unlock_reason_names_only_what_the_game_supports() -> void:
	# Old tree: goes with its code
	var game := GameState.new_game(5, true, false)
	var checked := 0
	for entry: Dictionary in game.tree:
		var trait_id: String = entry["id"]
		var why := UnlockReasons.of(game, trait_id)
		if why.has("opens"):
			checked += 1
			assert_true(_opens_a_held_neighbour(game, trait_id, why["opens"]), trait_id)
		assert_true(not why.has("hunters") or not game.predators.is_empty(), trait_id)
		if why.has("event"):
			assert_true(why["event"] >= 0 and why["event"] < game.events.size(), trait_id)
	assert_true(checked > 0, "no trait of seed 5 opens a land next to home")


## Seed 117 told "To bear the ice age, they grew Bone Shell." though fit ignores events and
## event deaths are flat: no trait unlocked while an event comes or strikes has it as reason.
func test_an_unlock_during_an_event_gets_no_event_reason() -> void:
	var checked := 0
	for seed_value: int in [36, 117, 226]:
		var game := GameState.new_game(seed_value, true)
		for turn: int in TURNS:
			ScriptedPlay.play_turn(game)
		for entry: Dictionary in game.narration.record:
			if not entry.has("why"):
				continue
			checked += 1
			var why: Dictionary = entry["why"]
			assert_true(not why.has("event"), "seed %d: %s" % [seed_value, entry["slots"]])
	assert_true(checked > 0, "no trait was unlocked in these games")


## A drought still to come when the chapter ends, a want never reached and hunters never
## told past their first sight are left out: every event the book warns of, it ends.
func test_the_book_leaves_out_a_thread_it_never_ends() -> void:
	var dropped := 0
	for seed_value: int in SEEDS:
		var game := _played(seed_value)
		var ends := {}
		var opens := {}
		for sentence: Dictionary in Book.sentences(game):
			if sentence.has("event_open"):
				opens[sentence["event_open"]] = true
			if sentence.has("event_end"):
				ends[sentence["event_end"]] = true
		for subject: int in opens:
			assert_true(ends.has(subject), "seed %d: event %d" % [seed_value, subject])
		assert_eq(opens.size(), ends.size(), "seed %d" % seed_value)
		for instance: Dictionary in Book._instances(game.narration):
			var finished: bool = instance["peak"] >= 0 or instance["close"] >= 0
			if Book.UNFINISHED_DROPPED.has(instance["thread"]) and not finished:
				dropped += 1
	assert_true(dropped > 0, "no book left a thread unfinished")


## Seed 5 told "In the Highlands, they learned to live beside the shard wings." of hunters
## the book had never named: a predator's open beat was dropped as a flee's. The want
## thread's close is told too, so a want ends in the book.
func test_a_close_follows_its_own_open() -> void:
	var closes := 0
	for seed_value: int in SEEDS:
		var game := _played(seed_value)
		var texts: Array = Book.sentences(game).map(
			func(s: Dictionary) -> String: return (s["text"] as String).to_lower()
		)
		var instances := Book._instances(game.narration)
		for instance: Dictionary in instances:
			if instance["thread"] not in [Book.PREDATOR_THREAD, Book.WANT_THREAD]:
				continue
			if instance["close"] < 0:
				continue
			var close_at := _told_at(texts, game.narration.record[instance["close"]]["text"])
			if close_at < 0:
				continue
			closes += 1
			# A kind of hunter is introduced once, in the first land it hunts them in (issue
			# #574), so a close follows the open of its kind.
			var open_at := -1
			for other: Dictionary in instances:
				var same: bool = (
					other == instance
					or (
						instance["thread"] == Book.PREDATOR_THREAD
						and other["thread"] == Book.PREDATOR_THREAD
						and other["slots"].get("predators") == instance["slots"].get("predators")
					)
				)
				if same and other["open"] >= 0 and open_at < 0:
					open_at = _told_at(texts, game.narration.record[other["open"]]["text"])
			var label := "seed %d: %s" % [seed_value, texts[close_at]]
			assert_true(open_at >= 0 and open_at < close_at, label)
	assert_true(closes > 0, "no book told a predator's or a want's close")


## A fight is one sentence that says who the rival is: "They went to fight the Quopax. The
## fight with the Quopax went badly." told it twice. Seed 27 told its fights in the old
## words, since "fights" went to a rival's last peak and the book tells only its first.
func test_a_fight_is_told_in_one_sentence() -> void:
	var data := _data()
	var fights := 0
	for seed_value: int in SEEDS:
		var game := _played(seed_value)
		var book_text := " ".join(Book.chapter_one(game)).to_lower()
		for instance: Dictionary in Book._instances(game.narration):
			if instance["thread"] != Book.RIVAL_THREAD or instance["peak"] < 0:
				continue
			var rival: String = instance["slots"]["rival"]
			var said := false
			for fact: String in data["fights"]:
				for line: String in data["fights"][fact]:
					said = said or book_text.contains(line.replace("{rival}", rival).to_lower())
			assert_true(said, "seed %d: the fight with the %s" % [seed_value, rival])
		for entry: Dictionary in game.narration.record:
			if entry["kind"] != Narration.RECORD_CHOICE or entry["choice"] != "fight":
				continue
			fights += 1
			for line: String in data["choices"]["fight"]:
				var told := line.replace("{rival}", entry["slots"]["rival"])
				assert_true(not book_text.contains(told), "seed %d: %s" % [seed_value, told])
	assert_true(fights > 0, "no seed fought")


## Fin Tail unlocked on turn 1 for region 2, then on turn 1 a line on the hunters of region
## 1, which bears the same name, then on spread_turn a spread into region 2.
static func _fin_tail_record(spread_turn: int) -> Array[Dictionary]:
	return [
		{
			"kind": Narration.RECORD_CHOICE,
			"turn": 1,
			"choice": "unlock",
			"slots": {"trait": "Fin Tail"},
			"why": {"opens": 2},
		},
		{
			"kind": Narration.RECORD_BEAT,
			"turn": 1,
			"thread": Book.PREDATOR_THREAD,
			"subject": 1,
			"beat": "open",
			"fact": "",
			"text": "They were not alone in the Open Sea.",
			"slots": {"region": "Open Sea"},
		},
		{
			"kind": Narration.RECORD_CHOICE,
			"turn": spread_turn,
			"choice": "spread",
			"slots": {"region": "Open Sea"},
			"to": 2,
			"held": true,
			"returning": false,
		},
	]


static func _opens_a_held_neighbour(game: RefCounted, trait_id: String, land: int) -> bool:
	for region_id: int in game.populations:
		for neighbor: int in game.region_map.regions[region_id]["neighbors"]:
			var biome: String = game.region_map.regions[neighbor]["biome"]
			if (
				neighbor == land
				and not game.is_open(neighbor)
				and game.tree_index.opens(trait_id, biome, game.tree, game.opened_by)
			):
				return true
	return false


## The index of the first told sentence that ends with text, a lead or not, or -1.
static func _told_at(texts: Array, text: String) -> int:
	for i: int in texts.size():
		if (texts[i] as String).ends_with(text.to_lower()):
			return i
	return -1


static func _index_of(sentences: Array[Dictionary], part: String) -> int:
	for i: int in sentences.size():
		if (sentences[i]["text"] as String).contains(part):
			return i
	return -1


static func _data() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(Book.DEFAULT_PATH))


static func _played(seed_value: int) -> RefCounted:
	return PlayedGames.played(seed_value)
