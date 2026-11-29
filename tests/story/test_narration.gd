extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const Narration := preload("res://src/story/narration.gd")
const EventCatalog := preload("res://src/world/event_catalog.gd")
const ScriptedPlay := preload("res://tools/scripted_play.gd")

const SEEDS := 20
const TURNS := 30
## Turns of play after TURNS in which the threads open at TURNS must close.
const CLOSING_TURNS := 15
const SENTENCE_END := "[.!?](\\s|$)"
const WATER_BIOMES: Array[String] = ["open_sea", "shallows"]
const SeedRng := preload("res://src/core/seed_rng.gd")


func test_the_same_seed_and_play_give_the_same_text() -> void:
	var told := 0
	for seed_value: int in SEEDS:
		var first := _texts(seed_value, 20)
		assert_eq(_texts(seed_value, 20), first, "seed %d" % seed_value)
		told += first.filter(func(text: String) -> bool: return not text.is_empty()).size()
	assert_true(told > 0, "no seed told anything")


func test_every_thread_that_opens_closes_or_the_game_ends() -> void:
	for seed_value: int in SEEDS:
		var game := GameState.new_game(seed_value, seed_value % 2 == 0)
		var open := {}
		for turn: int in TURNS + CLOSING_TURNS:
			ScriptedPlay.play_turn(game)
			for beat: Dictionary in game.last_story:
				var key := "%s:%d" % [beat["thread"], beat["subject"]]
				if beat["beat"] == "open" and turn < TURNS:
					open[key] = turn + 1
				elif beat["beat"] == "close":
					open.erase(key)
			if game.populations.is_empty():
				open.clear()
				break
		assert_eq(open, {}, "seed %d: threads opened on these turns never closed" % seed_value)


func test_no_turn_text_is_over_the_phone_limits_or_has_an_empty_slot() -> void:
	var sentence := RegEx.create_from_string(SENTENCE_END)
	for seed_value: int in SEEDS:
		var game := GameState.new_game(seed_value, seed_value % 2 == 0)
		for turn: int in TURNS:
			ScriptedPlay.play_turn(game)
			var text := Narration.text_of(game.last_story)
			var label := "seed %d, turn %d: %s" % [seed_value, turn + 1, text]
			assert_true(sentence.search_all(text).size() <= 3, label)
			assert_true(text.length() <= 240, label)
			assert_true(not text.contains("{") and not text.contains("}"), label)


## A thread already open tells its beat before a new thread opens.
func test_a_turn_tells_the_open_threads_before_a_new_one() -> void:
	var both := 0
	for seed_value: int in SEEDS:
		var game := GameState.new_game(seed_value, seed_value % 2 == 0)
		for turn: int in TURNS:
			ScriptedPlay.play_turn(game)
			var beats: Array = game.last_story.map(func(b: Dictionary) -> String: return b["beat"])
			if not beats.has("open"):
				continue
			var first_open: int = beats.find("open")
			var label := "seed %d, turn %d: %s" % [seed_value, turn + 1, beats]
			assert_true(
				beats.slice(first_open).all(func(b: String) -> bool: return b == "open"), label
			)
			if first_open > 0:
				both += 1
	assert_true(both > 0, "no turn told an open thread's beat and a new thread")


## Seed 42 announces a second volcano over the Plains while the first still strikes
## there; two threads with the same names would read as one that contradicts itself. A
## thread on a subject already told, or on names closed in the same turn, clashes too.
## A choice is the one exception to the names: the game hands it whatever the story
## tells.
func test_no_thread_opens_on_the_names_or_subject_of_another() -> void:
	for seed_value: int in range(SEEDS) + [42]:
		var game := GameState.new_game(seed_value, seed_value % 2 == 0)
		var open := {}
		for turn: int in TURNS:
			ScriptedPlay.play_turn(game)
			var taken := open.duplicate()
			for beat: Dictionary in game.last_story:
				var key := "%s:%d" % [beat["thread"], beat["subject"]]
				if beat["beat"] == "open":
					var label := "seed %d, turn %d: %s" % [seed_value, turn + 1, key]
					assert_true(not taken.has(key), label)
					if beat["fact"] != Narration.CHOICE_FACT:
						assert_true(not taken.values().has(beat["slots"]), label)
					open[key] = beat["slots"]
					taken[key] = beat["slots"]
				elif beat["beat"] == "close":
					open.erase(key)


## Each beat's fact, checked here against the game state on its own.
func test_every_beat_states_a_fact_the_game_shows() -> void:
	var checked := 0
	for seed_value: int in SEEDS:
		var game := GameState.new_game(seed_value, seed_value % 2 == 0)
		var before: Dictionary = game.populations.duplicate()
		var biomes := _biomes_of(game)
		for turn: int in TURNS:
			ScriptedPlay.play_turn(game)
			for beat: Dictionary in game.last_story:
				var label := "seed %d, turn %d: %s" % [seed_value, turn + 1, beat]
				assert_true(_fact_holds(game, beat, before, biomes), label)
				checked += 1
			before = game.populations.duplicate()
			biomes.merge(_biomes_of(game))
	assert_true(checked > 0, "no beat was told")


func test_a_species_that_dies_out_gets_one_closing_line() -> void:
	var game := GameState.new_game(42, true)
	game.populations = {game.populations.keys()[0]: 1}
	game.unlocked = [] as Array[String]
	game.end_turn()
	assert_eq(game.populations, {})
	assert_eq(game.last_story.size(), 1)
	assert_eq(game.last_story[0]["fact"], "species_gone")
	game.end_turn()
	assert_eq(game.last_story, [] as Array[Dictionary])


func test_every_line_in_the_data_is_one_sentence_with_known_slots() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Narration.DEFAULT_PATH))
	var sentence := RegEx.create_from_string(SENTENCE_END)
	var slot := RegEx.create_from_string("\\{(\\w+)\\}")
	var cases: Array = data["end"].duplicate()
	var slots_of := {}
	for kind: Dictionary in data["threads"]:
		var slots: Array = ["region"] if kind["subject"] == Narration.REGION else ["event", "where"]
		for beat: String in Narration.BEATS:
			assert_true(not kind["beats"][beat].is_empty(), "%s has no %s" % [kind["id"], beat])
			for case: Dictionary in kind["beats"][beat]:
				cases.append(case)
				slots_of[case] = slots
	for case: Dictionary in cases:
		assert_true(Narration.FACTS.has(case["fact"]), "unknown fact %s" % case["fact"])
		assert_true(case["lines"].size() >= 1, "%s has no lines" % case["fact"])
		for line: String in case["lines"]:
			assert_eq(sentence.search_all(line).size(), 1, line)
			for found: RegExMatch in slot.search_all(line):
				assert_true(slots_of.get(case, []).has(found.get_string(1)), "%s: slot" % line)


## On seed 42 the first turns tell one thread from start to end: the volcano announced
## on turn 1 opens, with its choice, builds, strikes and closes, in that order.
func test_seed_42_tells_its_first_volcano_in_order() -> void:
	var game := GameState.new_game(42, true)
	var beats: Array[String] = []
	var told: Array[Dictionary] = game.last_story.duplicate()
	for turn: int in 10:
		ScriptedPlay.play_turn(game)
		told.append_array(game.last_story)
	for beat: Dictionary in told:
		if beat["thread"] == "planet_event" and beat["subject"] == 0:
			beats.append(beat["beat"])
	assert_eq(beats, ["open", "build", "peak", "close"] as Array[String])


## "Some of them crossed into the Open Sea, a new kind of land."
func test_the_species_reaching_new_water_is_not_told_as_land() -> void:
	var water_told := 0
	for seed_value: int in [326] + range(SEEDS):
		var game := GameState.new_game(seed_value, seed_value % 2 == 0)
		for turn: int in TURNS:
			ScriptedPlay.play_turn(game)
			for beat: Dictionary in game.last_story:
				if beat["fact"] != "region_new_kind" and beat["fact"] != "region_new_water":
					continue
				var biome: String = game.region_map.regions[beat["subject"]]["biome"]
				var label := "seed %d, turn %d: %s" % [seed_value, turn + 1, beat["text"]]
				assert_eq(beat["fact"] == "region_new_water", WATER_BIOMES.has(biome), label)
				assert_true(not WATER_BIOMES.has(biome) or not beat["text"].contains("land"), label)
				if WATER_BIOMES.has(biome):
					water_told += 1
	assert_true(water_told > 0, "no seed reached new water")


## A Stay that lost everyone in the event's path closed as if nothing had happened:
## "The volcano passed, and quiet came back to the Plains."
func test_a_stay_that_lost_everyone_in_the_path_closes_on_the_loss() -> void:
	var game := GameState.new_game(42, true)
	var event: Dictionary = game.events[game.pending_choice]
	var close := _close_after_stay(game, event["end_turn"])
	assert_eq(close["fact"], "event_over_stayed", close["text"])


## Staying and then leaving before the event struck is no loss to tell.
func test_a_stay_that_left_before_the_strike_tells_no_loss() -> void:
	var game := GameState.new_game(42, true)
	var event: Dictionary = game.events[game.pending_choice]
	assert_true(game.turn < event["start_turn"], "seed 42's first event is still to come")
	var close := _close_after_stay(game, game.turn)
	assert_true(close["fact"] != "event_over_stayed", close["text"])


## Answers seed 42's first choice with Stay, plays until its event is over, and moves the
## whole species out of the event's path on turn empty_turn. The close of its thread.
func _close_after_stay(game: RefCounted, empty_turn: int) -> Dictionary:
	var subject: int = game.pending_choice
	assert_true(subject != GameState.NO_CHOICE, "seed 42 starts with a choice")
	game.stay()
	var event: Dictionary = game.events[subject]
	var outside := func(id: int) -> bool: return not event["regions"].has(id)
	var safe: int = range(game.region_map.regions.size()).filter(outside)[0]
	var closes: Array[Dictionary] = []
	while game.turn <= event["end_turn"] + 2:
		if game.turn == empty_turn:
			game.populations = {safe: GameState.MAX_POPULATION}
		if game.pending_choice != GameState.NO_CHOICE:
			game.stay()
		game.end_turn()
		for beat: Dictionary in game.last_story:
			if beat["thread"] == "planet_event" and beat["subject"] == subject:
				if beat["beat"] == "close":
					closes.append(beat)
	assert_eq(closes.size(), 1, "the event's thread closes once")
	return closes[0] if not closes.is_empty() else {"fact": "", "text": ""}


## The turn lines picked the way book.gd did before it was fixed, so a list that started
## over could tell the line it had just told.
func test_no_turn_line_follows_itself_when_its_list_starts_over() -> void:
	var game := GameState.new_game(42, true)
	var narration: RefCounted = game.narration
	var thread := {"id": "test", "subject": 0, "slots": {}}
	var case := {"fact": "test", "lines": ["A.", "B.", "C."]}
	for seed_value: int in SEEDS:
		narration._rng = SeedRng.new(seed_value)
		var last := ""
		for pick: int in 30:
			var text: String = narration._beat(thread, case, Narration.OPEN)["text"]
			assert_true(text != last, "seed %d, pick %d: %s twice" % [seed_value, pick, text])
			last = text


func _texts(seed_value: int, turns: int) -> Array[String]:
	var game := GameState.new_game(seed_value, seed_value % 2 == 0)
	var texts: Array[String] = []
	for turn: int in turns:
		ScriptedPlay.play_turn(game)
		texts.append(Narration.text_of(game.last_story))
	return texts


static func _biomes_of(game: RefCounted) -> Dictionary:
	var found := {}
	for region_id: int in game.populations:
		found[game.region_map.regions[region_id]["biome"]] = true
	return found


## before is the population per region and biomes the biomes held, both as they were
## after the turn before.
static func _fact_holds(
	game: RefCounted, beat: Dictionary, before: Dictionary, biomes: Dictionary
) -> bool:
	var subject: int = beat["subject"]
	var held: Dictionary = game.populations
	if beat["thread"] == "planet_event":
		var event: Dictionary = game.events[subject]
		var hits_held: bool = event["regions"].any(func(id: int) -> bool: return held.has(id))
		var is_global: bool = game.event_types[event["event_id"]]["scope"] == EventCatalog.GLOBAL
		var answer: String = game.choices.get(subject, "")
		var coming: bool = game.turn < event["start_turn"]
		match beat["fact"]:
			Narration.CHOICE_FACT:
				return game.pending_choice == subject and hits_held
			"event_fled":
				return coming and answer == GameState.FLED
			"event_stayed":
				return coming and answer == GameState.STAYED
			"event_struck_fled":
				return not coming and answer == GameState.FLED
			"event_struck_stayed":
				return not coming and answer == GameState.STAYED
			"event_over_fled":
				return event["end_turn"] < game.turn and answer == GameState.FLED
			"event_over_stayed":
				return (
					event["end_turn"] < game.turn and answer == GameState.STAYED and not hits_held
				)
			"event_announced":
				var ahead: int = event["start_turn"] - game.turn
				return 0 < ahead and ahead <= GameState.ANNOUNCE_TURNS and (is_global or hits_held)
			"event_coming":
				return game.turn < event["start_turn"]
			"event_struck":
				return event["start_turn"] <= game.turn
			"event_survived":
				return event["end_turn"] < game.turn and hits_held
			"event_over":
				return event["end_turn"] < game.turn
		return false
	var size: int = held.get(subject, 0)
	match beat["fact"]:
		"region_new_kind":
			return size > 0 and not biomes.has(game.region_map.regions[subject]["biome"])
		"region_new_water":
			var biome: String = game.region_map.regions[subject]["biome"]
			return size > 0 and not biomes.has(biome) and WATER_BIOMES.has(biome)
		"region_barely_fits":
			return (
				size > 0
				and size < before.get(subject, 0)
				and game.fit(subject) < GameState.GROWTH_FIT
			)
		"region_grew":
			return size > before.get(subject, 0)
		"region_shrank":
			return size > 0 and size < before.get(subject, 0)
		"region_few":
			return size > 0 and size < Narration.FEW
		"region_held":
			return size > 0
		"region_lost":
			return size == 0
		"species_gone":
			return held.is_empty()
	return false
