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


func test_the_same_seed_and_play_give_the_same_text() -> void:
	var told := 0
	for seed_value: int in SEEDS:
		var first := _texts(seed_value, 20)
		assert_eq(_texts(seed_value, 20), first, "seed %d" % seed_value)
		told += first.filter(func(text: String) -> bool: return not text.is_empty()).size()
	assert_true(told > 0, "no seed told anything")


## A choice that silences an older thread on its names ends that thread too.
func test_every_thread_that_opens_closes_or_the_game_ends() -> void:
	for seed_value: int in SEEDS:
		var game := GameState.new_game(seed_value, seed_value % 2 == 0)
		var open := {}
		var slots_of := {}
		for turn: int in TURNS + CLOSING_TURNS:
			ScriptedPlay.play_turn(game)
			for beat: Dictionary in game.last_story:
				var key := "%s:%d" % [beat["thread"], beat["subject"]]
				if beat["fact"] == Narration.CHOICE_FACT:
					for other: String in open.keys():
						if slots_of[other] == beat["slots"]:
							open.erase(other)
				if beat["beat"] == "open" and turn < TURNS:
					open[key] = turn + 1
					slots_of[key] = beat["slots"]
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
## A choice must open, since the game hands it, so it silences an older thread on its
## names instead.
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
					if beat["fact"] == Narration.CHOICE_FACT:
						for other: String in taken.keys():
							if taken[other] == beat["slots"]:
								open.erase(other)
								taken.erase(other)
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
	# "a {event}" reads wrong for a name that starts with a vowel, such as "a ice age".
	var article := RegEx.create_from_string("(?i)\\ban? \\{event\\}")
	# "in {where}" reads wrong when {where} is "the whole planet".
	var in_where := RegEx.create_from_string("(?i)\\bin \\{where\\}")
	for case: Dictionary in cases:
		assert_true(Narration.FACTS.has(case["fact"]), "unknown fact %s" % case["fact"])
		assert_true(case["lines"].size() >= 1, "%s has no lines" % case["fact"])
		for line: String in case["lines"]:
			assert_eq(sentence.search_all(line).size(), 1, line)
			assert_true(article.search(line) == null, "%s: article before {event}" % line)
			assert_true(in_where.search(line) == null, "%s: in before {where}" % line)
			for found: RegExMatch in slot.search_all(line):
				assert_true(slots_of.get(case, []).has(found.get_string(1)), "%s: slot" % line)


## The scripted play never tells thin_ground, so a made-up state does: no traits, so
## every region fits below GROWTH_FIT, and the shrinking region's biome is already held,
## so new_ground does not open on it first.
func test_thin_ground_opens_where_a_population_shrinks_and_closes_when_it_holds() -> void:
	var setup := _thin_ground_setup()
	var game: RefCounted = setup["game"]
	var narration: RefCounted = setup["narration"]
	var facts: Array[String] = []
	for size: int in [15, 12, 12, 12]:
		game.populations[0] = size
		facts.append_array(_thin_ground_facts(narration.tell(game)))
	var expected: Array[String] = [
		"open:region_barely_fits", "build:region_shrank", "peak:region_held", "close:region_held"
	]
	assert_eq(facts, expected)


func test_thin_ground_closes_when_the_region_is_lost() -> void:
	var setup := _thin_ground_setup()
	var game: RefCounted = setup["game"]
	var narration: RefCounted = setup["narration"]
	game.populations[0] = 15
	var facts := _thin_ground_facts(narration.tell(game))
	game.populations.erase(0)
	facts.append_array(_thin_ground_facts(narration.tell(game)))
	assert_eq(facts, ["open:region_barely_fits", "close:region_lost"] as Array[String])


## A game with no events, so no choice, and no traits that holds regions 0 and 1, 20 each, and its
## narration created on that state. Region 0 is the one that shrinks.
func _thin_ground_setup() -> Dictionary:
	var game := GameState.new_game(42, true)
	game.events = []
	game.pending_choice = GameState.NO_CHOICE
	game.unlocked = [] as Array[String]
	game.populations = {0: 20, 1: 20}
	assert_true(game.fit(0) < GameState.GROWTH_FIT, "region 0 fits too well")
	var narration := Narration.create(game, GameState.GROWTH_FIT, GameState.ANNOUNCE_TURNS)
	return {"game": game, "narration": narration}


static func _thin_ground_facts(beats: Array[Dictionary]) -> Array[String]:
	var facts: Array[String] = []
	for beat: Dictionary in beats:
		if beat["thread"] == "thin_ground" and beat["subject"] == 0:
			facts.append("%s:%s" % [beat["beat"], beat["fact"]])
	return facts


## On seed 42 the first turns tell one thread from start to end: the volcano announced
## on turn 1 opens, with its choice, builds and strikes, in that order. A second volcano's
## choice over the Plains then silences it before it closes.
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
	assert_eq(beats, ["open", "build", "peak"] as Array[String])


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
				return coming and answer == GameState.FLED and not hits_held
			"event_stayed":
				return coming and answer == GameState.STAYED and hits_held
			"event_struck_fled":
				return not coming and answer == GameState.FLED and not hits_held
			"event_struck_stayed":
				return not coming and answer == GameState.STAYED and hits_held
			"event_over_fled":
				var over: bool = event["end_turn"] < game.turn
				return over and answer == GameState.FLED and not hits_held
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
