extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const Narration := preload("res://src/story/narration.gd")
const EventCatalog := preload("res://src/world/event_catalog.gd")
const ScriptedPlay := preload("res://tools/scripted_play.gd")
const OpenMap := preload("res://tests/game/open_map.gd")

const SEEDS := 20
const TURNS := 30
## Turns played by the checks of quiet turns, spoken forms and the phone's limits.
const STORY_TURNS := 40
## Turns of play after TURNS in which the threads open at TURNS must close.
const CLOSING_TURNS := 15
const SENTENCE_END := "[.!?](\\s|$)"
## The slots a thread's lines may use, by its subject.
const SLOTS := {
	Narration.EVENT: ["event", "where"], Narration.REGION: ["region"], Narration.SPECIES: []
}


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
		for turn: int in STORY_TURNS:
			ScriptedPlay.play_turn(game)
			var texts := [Narration.text_of(game.last_story), Narration.spoken_of(game.last_story)]
			for text: String in texts:
				var label := "seed %d, turn %d: %s" % [seed_value, turn + 1, text]
				assert_true(sentence.search_all(text).size() <= 3, label)
				assert_true(text.length() <= 240, label)
				assert_true(not text.contains("{") and not text.contains("}"), label)


## The voice reads the story on every turn, so a turn where no thread moves tells a
## quiet line.
func test_every_turn_tells_at_least_one_sentence() -> void:
	var sentence := RegEx.create_from_string(SENTENCE_END)
	var quiet := 0
	for seed_value: int in SEEDS:
		var game := GameState.new_game(seed_value, seed_value % 2 == 0)
		for turn: int in STORY_TURNS:
			if game.narration.has_ended():
				break
			ScriptedPlay.play_turn(game)
			var label := "seed %d, turn %d" % [seed_value, turn + 1]
			assert_true(sentence.search_all(Narration.text_of(game.last_story)).size() >= 1, label)
			assert_true(
				sentence.search_all(Narration.spoken_of(game.last_story)).size() >= 1, label
			)
			if game.last_story.any(_is_quiet):
				quiet += 1
				assert_eq(game.last_story.size(), 1, "%s: a quiet line told with others" % label)
	assert_true(quiet > 0, "no turn was quiet")


## A quiet line such as "Nothing new came to them for a time." must not follow a turn
## where the player spread, moved or unlocked a trait.
func test_a_quiet_turn_after_a_choice_does_not_say_nothing_happened() -> void:
	var after_choice := 0
	for seed_value: int in SEEDS:
		var game := GameState.new_game(seed_value, seed_value % 2 == 0)
		for turn: int in STORY_TURNS:
			if game.narration.has_ended():
				break
			var ended_turn: int = game.turn
			ScriptedPlay.play_turn(game)
			var chose: bool = game.narration.record.any(
				func(entry: Dictionary) -> bool:
					return entry["kind"] == Narration.RECORD_CHOICE and entry["turn"] == ended_turn
			)
			for beat: Dictionary in game.last_story.filter(_is_quiet):
				var label := "seed %d, turn %d: %s" % [seed_value, ended_turn, beat["text"]]
				var expected := Narration.QUIET_AFTER_CHOICE_FACT if chose else Narration.QUIET_FACT
				assert_eq(beat["fact"], expected, label)
				if chose:
					after_choice += 1
	assert_true(after_choice > 0, "no quiet turn came after a choice")


## The opening tell comes before any time has passed, so a quiet line there, such as
## "Seasons passed, and little changed.", would be false.
func test_the_opening_story_has_no_quiet_line() -> void:
	# 100, 175 and 326 are the seeds the review found opening with a quiet line.
	var seeds: Array = range(SEEDS) + [100, 175, 326]
	for seed_value: int in seeds:
		for mild: bool in [true, false]:
			var game := GameState.new_game(seed_value, mild)
			assert_true(not game.last_story.any(_is_quiet), "seed %d: %s" % [seed_value, mild])


## A thread marked "single" in the data, such as a thriving region, is open on one subject
## at most, or it would crowd the story with one line per region.
func test_a_single_thread_is_open_on_one_subject_at_most() -> void:
	var singles: Array = _data()["threads"].filter(
		func(kind: Dictionary) -> bool: return kind.get("single", false)
	)
	assert_true(not singles.is_empty(), "no thread is single")
	for seed_value: int in SEEDS:
		var game := GameState.new_game(seed_value, seed_value % 2 == 0)
		var open := {}
		for turn: int in STORY_TURNS:
			ScriptedPlay.play_turn(game)
			for beat: Dictionary in game.last_story:
				var key := "%s:%d" % [beat["thread"], beat["subject"]]
				if beat["beat"] == "open":
					open[key] = beat["thread"]
				elif beat["beat"] == "close":
					open.erase(key)
			for kind: Dictionary in singles:
				var label := "seed %d, turn %d: %s" % [seed_value, turn + 1, open]
				assert_true(open.values().count(kind["id"]) <= 1, label)


## A trait pays off in a region once: told again, "their changed bodies suited the Shallows
## at last" repeats a turn long past. Two regions of one biome share a name, as on seed
## 100, so the reader cannot tell them apart: the names told count, not the subject.
func test_a_once_thread_opens_on_each_subject_once_a_game() -> void:
	var onces: Array = _data()["threads"].map(
		func(kind: Dictionary) -> String: return kind["id"] if kind.get("once", false) else ""
	)
	assert_true(onces.has("trait_payoff"), "trait_payoff is not once")
	for seed_value: int in range(SEEDS) + [100]:
		var game := GameState.new_game(seed_value, seed_value % 2 == 0)
		var opened := {}
		for turn: int in STORY_TURNS:
			ScriptedPlay.play_turn(game)
			for beat: Dictionary in game.last_story:
				if beat["beat"] != "open" or not onces.has(beat["thread"]):
					continue
				var key := "%s:%s" % [beat["thread"], beat["slots"]]
				assert_true(
					not opened.has(key), "seed %d, turn %d: %s" % [seed_value, turn + 1, key]
				)
				opened[key] = true


## The threads of a population thriving, a trait paying off and the widest range each
## open in some game of the scripted play, so none is dead text.
func test_the_threads_of_good_times_open_in_some_game() -> void:
	var opened := {}
	for seed_value: int in SEEDS:
		var game := GameState.new_game(seed_value, seed_value % 2 == 0)
		for turn: int in STORY_TURNS:
			ScriptedPlay.play_turn(game)
			for beat: Dictionary in game.last_story:
				if beat["beat"] == "open":
					opened[beat["thread"]] = true
	for id: String in ["thriving", "trait_payoff", "wide_range"]:
		assert_true(opened.has(id), "%s never opened" % id)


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
		var before := _seen({}, game)
		for turn: int in TURNS:
			ScriptedPlay.play_turn(game)
			for beat: Dictionary in game.last_story:
				var label := "seed %d, turn %d: %s" % [seed_value, turn + 1, beat]
				assert_true(_fact_holds(game, beat, before), label)
				checked += 1
			before = _seen(before, game)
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
	var data := _data()
	var sentence := RegEx.create_from_string(SENTENCE_END)
	var slot := RegEx.create_from_string("\\{(\\w+)\\}")
	var slots_of := {}
	for kind: Dictionary in data["threads"]:
		var slots: Array = SLOTS[kind["subject"]]
		for beat: String in Narration.BEATS:
			assert_true(not kind["beats"][beat].is_empty(), "%s has no %s" % [kind["id"], beat])
			for case: Dictionary in kind["beats"][beat]:
				slots_of[case] = slots
	for case: Dictionary in data["return"]:
		slots_of[case] = ["region"]
	# "a {event}" reads wrong for a name that starts with a vowel, such as "a ice age".
	var article := RegEx.create_from_string("(?i)\\ban? \\{event\\}")
	# "in {where}" reads wrong when {where} is "the whole planet".
	var in_where := RegEx.create_from_string("(?i)\\bin \\{where\\}")
	# The two-sentence choice_again goes with the cases' lines, but not into the sentence check.
	var checked: Array[Array] = []
	for kind: Dictionary in data["threads"]:
		if kind.has("choice_again"):
			checked.append([kind["choice_again"], SLOTS[kind["subject"]]])
	for case: Dictionary in _cases(data):
		assert_true(Narration.FACTS.has(case["fact"]), "unknown fact %s" % case["fact"])
		assert_true(case["lines"].size() >= 1, "%s has no lines" % case["fact"])
		var lines: Array = case["lines"] + ([case["again"]] if case.has("again") else [])
		for line: String in lines:
			assert_eq(sentence.search_all(line).size(), 1, line)
			checked.append([line, slots_of.get(case, [])])
	for pair: Array in checked:
		var line: String = pair[0]
		assert_true(article.search(line) == null, "%s: article before {event}" % line)
		assert_true(in_where.search(line) == null, "%s: in before {where}" % line)
		for found: RegExMatch in slot.search_all(line):
			assert_true(pair[1].has(found.get_string(1)), "%s: slot" % line)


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


## Region 0 thins and holds again and again, so thin_ground opens on the same land more
## times than its open case has lines. Each open is told in an untold line until all are
## used, and the next one in the case's "again" line.
func test_an_open_told_in_every_line_is_told_again_in_its_again_line() -> void:
	var setup := _thin_ground_setup()
	var game: RefCounted = setup["game"]
	var narration: RefCounted = setup["narration"]
	var is_thin_ground := func(kind: Dictionary) -> bool: return kind["id"] == "thin_ground"
	var thread: Dictionary = _data()["threads"].filter(is_thin_ground)[0]
	var case: Dictionary = thread["beats"]["open"][0]
	var lines: Array = case["lines"]
	var opens: Array[String] = []
	var texts: Array[String] = []
	while opens.size() <= lines.size() and texts.size() < 200:
		for size: int in [15, 12, 12, 12]:
			game.populations[0] = size
			for beat: Dictionary in narration.tell(game):
				texts.append(beat["text"])
				if beat["thread"] == "thin_ground" and beat["beat"] == "open":
					opens.append(beat["text"])
	assert_eq(opens.size(), lines.size() + 1, "thin_ground did not open often enough")
	var filled: String = case["again"].replace("{region}", narration._region_names[0])
	assert_eq(opens.back(), filled)
	var before := texts.slice(0, texts.find(filled))
	for index: int in before.size():
		assert_true(not before.slice(0, index).has(before[index]), "told twice: %s" % before[index])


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


## The voice reads a line without the names a written line has, so every line has a
## spoken form of as many sentences, with no slot.
func test_every_line_in_the_data_has_a_spoken_form_with_no_slot() -> void:
	var data := _data()
	var sentence := RegEx.create_from_string(SENTENCE_END)
	var pairs: Array[Array] = []
	for case: Dictionary in _cases(data):
		assert_eq(case.get("spoken", []).size(), case["lines"].size(), str(case["lines"]))
		for index: int in mini(case.get("spoken", []).size(), case["lines"].size()):
			pairs.append([case["lines"][index], case["spoken"][index]])
	for option: Dictionary in data["threads"][0]["choice"]:
		pairs.append([option["text"], option.get("spoken", "")])
	for pair: Array in pairs:
		var spoken: String = pair[1]
		assert_true(not spoken.is_empty() and not spoken.contains("{"), "%s: %s" % pair)
		assert_eq(sentence.search_all(spoken).size(), sentence.search_all(pair[0]).size(), spoken)


## On seed 42 the first turns tell one thread from start to end: the volcano announced
## on turn 1 opens, with its choice, builds and strikes, in that order. A second volcano's
## choice over the Plains then silences it before it closes.
func test_seed_42_tells_its_first_volcano_in_order() -> void:
	var game := OpenMap.all_open(GameState.new_game(42, true))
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


static func _data() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(Narration.DEFAULT_PATH))


## Every case of the data: those of each thread's beats, the end's and the quiet turn's.
static func _cases(data: Dictionary) -> Array:
	var cases: Array = data["end"] + data["quiet"] + data["return"]
	for kind: Dictionary in data["threads"]:
		for beat: String in Narration.BEATS:
			cases.append_array(kind["beats"][beat])
	return cases


static func _is_quiet(beat: Dictionary) -> bool:
	return beat["thread"] == Narration.QUIET_THREAD


## What the game showed up to now, from what it showed before: "populations" per region
## and "fits" with no event counted, both as they are now; "biomes" and "most" regions
## held, up to now.
static func _seen(before: Dictionary, game: RefCounted) -> Dictionary:
	var biomes: Dictionary = before.get("biomes", {}).duplicate()
	for region_id: int in game.populations:
		biomes[game.region_map.regions[region_id]["biome"]] = true
	var fits := {}
	for region: Dictionary in game.region_map.regions:
		fits[region["id"]] = game.fit_with(region["id"], [])
	return {
		"populations": game.populations.duplicate(),
		"biomes": biomes,
		"fits": fits,
		"most": maxi(before.get("most", 0), game.populations.size()),
	}


## seen is what _seen() gave after the turn before.
static func _fact_holds(game: RefCounted, beat: Dictionary, seen: Dictionary) -> bool:
	var subject: int = beat["subject"]
	var held: Dictionary = game.populations
	var before: Dictionary = seen["populations"]
	match beat["fact"]:
		"quiet", "quiet_after_choice":
			return beat["thread"] == Narration.QUIET_THREAD
		Narration.RETURN_FACT:
			return beat["thread"] == Narration.RETURN_THREAD
		"species_widest":
			return Narration.WIDE.any(
				func(mark: int) -> bool: return seen["most"] < mark and mark <= held.size()
			)
		"species_spread":
			return held.size() > before.size()
		"species_receded":
			return not held.is_empty() and held.size() < before.size()
		"species_steady":
			return not held.is_empty() and held.size() == before.size()
		"species_alive":
			return not held.is_empty()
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
			"event_over_returned":
				var ended: bool = event["end_turn"] < game.turn
				return ended and answer == GameState.FLED and hits_held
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
			return size > 0 and not seen["biomes"].has(game.region_map.regions[subject]["biome"])
		"region_thriving":
			return (
				game.fit(subject) >= GameState.GROWTH_FIT
				and size >= Narration.THRIVING
				and before.get(subject, 0) < Narration.THRIVING
			)
		"region_came_to_fit":
			return (
				size > 0
				and game.fit(subject) >= GameState.GROWTH_FIT
				and game.fit_with(subject, []) > seen["fits"][subject]
			)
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
