extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const Narration := preload("res://src/story/narration.gd")
const MomentPassage := preload("res://src/story/moment_passage.gd")
const EventCatalog := preload("res://src/world/event_catalog.gd")
const ScriptedPlay := preload("res://tools/scripted_play.gd")
const OpenMap := preload("res://tests/game/open_map.gd")
const ChoiceGame := preload("res://tests/game/choice_game.gd")
const EnemyFacts := preload("res://src/story/enemy_facts.gd")
const MomentBeats := preload("res://src/story/moment_beats.gd")
const ThreeTrees := preload("res://src/evolution/three_trees.gd")

const SEEDS := 20
const PlayedGames := preload("res://tests/played_games.gd")
const TURNS := 30
## Turns played by the checks of spoken forms and the phone's limits.
const STORY_TURNS := 40
## Turns of play after TURNS in which the threads open at TURNS must close.
const CLOSING_TURNS := 15
const SENTENCE_END := "[.!?](\\s|$)"
## The slots a thread's lines may use, by its subject, and those a thread flag adds.
const SLOTS := {
	Narration.EVENT: ["event", "where"],
	Narration.REGION: ["region"],
	Narration.SPECIES: [],
	Narration.RIVAL: ["rival"],
}
const FLAG_SLOTS := {"home": "home", "near": "near", "hunted": "predators"}
## The seeds and stretches of issue #138's check of passages.
const FIRST_STRETCH_SEEDS: Array[int] = [5, 42, 175]
const FIRST_STRETCHES := 10

static var _kinds_by_id: Dictionary = {}


func test_the_same_seed_and_play_give_the_same_text() -> void:
	var told := 0
	for seed_value: int in SEEDS:
		var first := _texts(seed_value, 20)
		var shared: Array[String] = []
		for passages: Array in PlayedGames.passages_of(seed_value).slice(0, 20):
			for passage: Array[Dictionary] in passages:
				shared.append(Narration.text_of(passage))
		assert_eq(shared, first, "seed %d" % seed_value)
		told += first.filter(func(text: String) -> bool: return not text.is_empty()).size()
	assert_true(told > 0, "no seed told anything")


## A choice that silences an older thread on its names ends that thread too.
func test_every_thread_that_opens_closes_or_the_game_ends() -> void:
	for seed_value: int in SEEDS:
		var stories := PlayedGames.stories(seed_value)
		var open := {}
		var slots_of := {}
		for turn: int in TURNS + CLOSING_TURNS:
			for beat: Dictionary in stories[turn]:
				var key := "%s:%d" % [beat["thread"], beat["subject"]]
				if beat["fact"] == Narration.CHOICE_FACT:
					for other: String in open.keys():
						if slots_of[other] == beat["slots"]:
							open.erase(other)
				if beat["beat"] == "open" and turn >= TURNS:
					continue
				_follow(beat, open, turn + 1)
				if beat["beat"] == "open":
					slots_of[key] = beat["slots"]
			if turn == PlayedGames.died_on(seed_value):
				open.clear()
				break
		# A want and the first life close only when they get past it, which may never be.
		for key: String in open.keys():
			if key.begins_with("want:") or key.begins_with("first_life:"):
				open.erase(key)
		assert_eq(open, {}, "seed %d: threads opened on these turns never closed" % seed_value)


## A passage holds two sentences, or three when a new thread opens in it (13 Dec 2026).
func test_no_turn_text_is_over_the_phone_limits_or_has_an_empty_slot() -> void:
	var sentence := RegEx.create_from_string(SENTENCE_END)
	for seed_value: int in SEEDS:
		var turns := PlayedGames.passages_of(seed_value)
		for turn: int in STORY_TURNS:
			for passage: Array[Dictionary] in turns[turn]:
				var texts := [Narration.text_of(passage), Narration.spoken_of(passage)]
				var opens := passage.any(
					func(beat: Dictionary) -> bool: return beat["beat"] == "open"
				)
				var lines := MomentPassage.OPENING_LINES if opens else Narration.MAX_LINES
				var chars := MomentPassage.OPENING_CHARS if opens else Narration.MAX_CHARS
				for text: String in texts:
					var label := "seed %d, turn %d: %s" % [seed_value, turn + 1, text]
					assert_true(sentence.search_all(text).size() <= lines, label)
					assert_true(text.length() <= chars, label)
					assert_true(not text.contains("{") and not text.contains("}"), label)


## Issue #138: a stretch of time is told in a passage, not in a filler line such as
## "Seasons passed, and little changed." Since 12 Dec 2026 (issue #338) a passage is one
## or two sentences, so the first ten stretches of seeds 5, 42 and 175 each tell at least
## one sentence, written and spoken.
func test_the_first_stretches_tell_a_passage_not_a_filler_line() -> void:
	var sentence := RegEx.create_from_string(SENTENCE_END)
	assert_true(not _data().has("quiet"), "the data still has filler lines")
	for seed_value: int in FIRST_STRETCH_SEEDS:
		var game := PlayedGames.new_game(seed_value, true)
		for turn: int in FIRST_STRETCHES:
			ScriptedPlay.play_turn(game)
			for passage: Array[Dictionary] in game.story.last_turn_passages(game):
				var text := Narration.text_of(passage)
				var label := "seed %d, stretch %d: %s" % [seed_value, turn + 1, text]
				assert_true(sentence.search_all(text).size() >= 1, label)
				var spoken := Narration.spoken_of(passage)
				assert_true(sentence.search_all(spoken).size() >= 1, label)


## The narrator's review of issue #138 found seed 117 telling "Next to the Volcanic Vents
## lay the Volcanic Vents, and it was closed to them." and then the same passage from its
## 13th stretch to its 20th, as its open threads went on by their "again" lines.
func test_a_want_names_another_land_and_a_passage_does_not_repeat_the_last() -> void:
	for seed_value: int in [117, 226]:
		var game := GameState.new_game(seed_value, true)
		var last := ""
		for turn: int in 20:
			for passage: Array[Dictionary] in game.story.last_turn_passages(game):
				for beat: Dictionary in passage:
					if beat["thread"] == "want" and beat["beat"] == "open":
						var names: Dictionary = beat["slots"]
						assert_true(
							names["near"] != names["region"], "seed %d: %s" % [seed_value, names]
						)
				var text := Narration.text_of(passage)
				assert_true(text != last, "seed %d, stretch %d: %s" % [seed_value, turn, text])
				last = text
			ScriptedPlay.play_turn(game)


## A passage speaks of stretches of time, never of the game's turns.
func test_no_line_in_the_data_says_turn() -> void:
	var turn_word := RegEx.create_from_string("(?i)\\bturns?\\b")
	var found := turn_word.search(FileAccess.get_file_as_string(Narration.DEFAULT_PATH))
	assert_true(found == null, "the data says turn: %s" % (found.get_string() if found else ""))


## Issue #138: a closed land next to the species opens a want thread, and it closes when a
## step opens the land and the species crosses into it. On the three trees seed 1 opens a
## want in its first story. Its rival's choice would
## silence the want, so the game has no rivals.
func test_a_want_opens_on_a_closed_neighbour_and_closes_when_they_cross() -> void:
	var game := GameState.new_game(1, true)
	game.rivals = [] as Array[Dictionary]
	game.events = []
	game.pending_choice = GameState.NO_CHOICE
	var wanted := -1
	for turn: int in 6:
		for beat: Dictionary in game.last_story:
			if beat["thread"] == "want" and beat["beat"] == "open":
				wanted = beat["subject"]
		if wanted >= 0:
			break
		game.end_turn()
	assert_true(wanted >= 0, "no want opened")
	if wanted < 0:
		return
	assert_true(not game.is_open(wanted), "the want opened on an open land")
	_open_land(game, wanted)
	assert_true(game.is_open(wanted), "no step opened the wanted land")
	game.populations[wanted] = 5
	var facts: Array[String] = []
	for turn: int in 3:
		game.end_turn()
		for beat: Dictionary in game.last_story:
			if beat["thread"] == "want" and beat["subject"] == wanted:
				facts.append("%s:%s" % [beat["beat"], beat["fact"]])
	assert_true(facts.has("close:region_held"), str(facts))


## A thread marked "single" in the data, such as a thriving region, is open on one subject
## at most, or it would crowd the story with one line per region.
func test_a_single_thread_is_open_on_one_subject_at_most() -> void:
	var singles: Array = _data()["threads"].filter(
		func(kind: Dictionary) -> bool: return kind.get("single", false)
	)
	assert_true(not singles.is_empty(), "no thread is single")
	for seed_value: int in SEEDS:
		var stories := PlayedGames.stories(seed_value)
		var open := {}
		for turn: int in STORY_TURNS:
			for beat: Dictionary in stories[turn]:
				_follow(beat, open, beat["thread"])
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
		var stories := PlayedGames.stories(seed_value)
		var opened := {}
		for turn: int in STORY_TURNS:
			for beat: Dictionary in stories[turn]:
				if beat["beat"] != "open" or not onces.has(beat["thread"]):
					continue
				var key := "%s:%s" % [beat["thread"], beat["slots"]]
				assert_true(
					not opened.has(key), "seed %d, turn %d: %s" % [seed_value, turn + 1, key]
				)
				opened[key] = true


## The threads of a population thriving and the widest range each open in some game of
## the scripted play, so none is dead text. test_trait_payoff.gd checks a trait paying off.
func test_the_threads_of_good_times_open_in_some_game() -> void:
	var opened := {}
	for seed_value: int in SEEDS:
		for turn: int in STORY_TURNS:
			for beat: Dictionary in PlayedGames.stories(seed_value)[turn]:
				if beat["beat"] == "open":
					opened[beat["thread"]] = true
	for id: String in ["thriving", "wide_range"]:
		assert_true(opened.has(id), "%s never opened" % id)


## A passage tells its lead moment first and the beats it led to after, by weight (issue
## #266); a choice and a hook come last and are left out here.
func test_a_passage_tells_its_beats_by_the_weight_of_their_moment() -> void:
	var mixed := 0
	for seed_value: int in SEEDS:
		var turns := PlayedGames.passages_of(seed_value)
		for turn: int in TURNS:
			for passage: Array[Dictionary] in turns[turn]:
				var weights: Array[int] = []
				for beat: Dictionary in passage:
					var is_choice := [Narration.CHOICE_FACT, Narration.RIVAL_CHOICE_FACT].has(
						beat["fact"]
					)
					# A beat the lead caused comes right after it, whatever its weight.
					var is_effect := MomentPassage.is_linked(passage[0], beat)
					if not is_choice and not is_effect and beat["beat"] != MomentPassage.HOOK:
						weights.append(MomentPassage.weight_of(beat))
				var sorted := weights.duplicate()
				sorted.sort()
				var label := "seed %d, turn %d: %s" % [seed_value, turn + 1, weights]
				assert_eq(weights, sorted, label)
				if not weights.is_empty() and weights.front() != weights.back():
					mixed += 1
	assert_true(mixed > 0, "no passage mixed moments of different weight")


## Seed 42 announces a second volcano over the Plains while the first still strikes
## there; two threads with the same names would read as one that contradicts itself. A
## thread on a subject already told, or on names closed in the same turn, clashes too.
## A choice must open, since the game hands it, so it silences an older thread on its
## names instead.
func test_no_thread_opens_on_the_names_or_subject_of_another() -> void:
	for seed_value: int in range(SEEDS) + [42]:
		var turns := PlayedGames.passages_of(seed_value)
		var open := {}
		for turn: int in TURNS:
			# Each passage is judged on its own, since it is told at its own moment: a
			# thread closed in one passage may open again in a later one of the same turn.
			for passage: Array[Dictionary] in turns[turn]:
				var taken := open.duplicate()
				for beat: Dictionary in passage:
					var key := "%s:%d" % [beat["thread"], beat["subject"]]
					if beat["beat"] == "open":
						var label := "seed %d, turn %d: %s" % [seed_value, turn + 1, key]
						# A want's {near} is not what it is about, so a want and a thriving
						# Highlands clash although their slots differ.
						var names := Narration.subject_names(beat["slots"])
						assert_true(not taken.has(key), label)
						if beat["fact"] == Narration.CHOICE_FACT:
							for other: String in taken.keys():
								if taken[other] == names:
									open.erase(other)
									taken.erase(other)
						# Two threads that name nothing, such as the range and the
						# generations, share no names.
						if not names.is_empty():
							assert_true(not taken.values().has(names), label)
						open[key] = names
						taken[key] = names
					else:
						# Seed 5: leaving one Plains closed its numbers thread untold, and a
						# boom in the other Plains was then taken for a clash with it.
						_follow(beat, open, {})


## Each beat's fact, checked here against the game state on its own.
## A passage is told at a moment inside a skip, so it is judged against the game at that
## moment, and against what the game showed at the passage before.
func test_every_beat_states_a_fact_the_game_shows() -> void:
	var checked: Array[int] = [0]
	for seed_value: int in SEEDS:
		var game := GameState.new_game(seed_value, seed_value % 2 == 0)
		var before: Array[Dictionary] = [_seen({}, game)]
		var judge := func(passage: Array[Dictionary]) -> void:
			for beat: Dictionary in passage:
				var label := "seed %d, turn %d: %s" % [seed_value, game.turn, beat]
				assert_true(_fact_holds(game, beat, before[0]), label)
				checked[0] += 1
			before[0] = _seen(before[0], game)
		game.story.told.connect(judge)
		for turn: int in TURNS:
			ScriptedPlay.play_turn(game)
		# The listener holds the game, and the game holds the listener: a leak unless cut.
		game.story.told.disconnect(judge)
	assert_true(checked[0] > 0, "no beat was told")


func test_a_species_that_dies_out_gets_one_closing_line() -> void:
	var game := GameState.new_game(42, true)
	game.populations = {game.populations.keys()[0]: 1}
	game.unlocked = [] as Array[String]
	game.end_turn()
	assert_eq(game.populations, {})
	assert_eq(game.last_story.size(), 1)
	assert_eq(game.last_story[0]["fact"], "species_gone")
	var told: int = game.story.count
	game.end_turn()
	assert_eq(game.story.count, told, "a passage came after the closing line")


func test_every_line_in_the_data_is_one_to_three_sentences_with_known_slots() -> void:
	var data := _data()
	var sentence := RegEx.create_from_string(SENTENCE_END)
	var slot := RegEx.create_from_string("\\{(\\w+)\\}")
	var slots_of := {}
	for kind: Dictionary in data["threads"]:
		var slots: Array = SLOTS[kind["subject"]].duplicate()
		for flag: String in FLAG_SLOTS:
			if kind.get(flag, false):
				slots.append(FLAG_SLOTS[flag])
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
		var known: bool = Narration.FACTS.has(case["fact"]) or EnemyFacts.FACTS.has(case["fact"])
		assert_true(known, "unknown fact %s" % case["fact"])
		assert_true(case["lines"].size() >= 1, "%s has no lines" % case["fact"])
		var again: Variant = case.get("again", [])
		var lines: Array = case["lines"] + (again if again is Array else [again])
		for line: String in lines:
			var sentences := sentence.search_all(line).size()
			# Up to three, so a moment told alone still makes a passage of several (#219).
			assert_true(sentences >= 1 and sentences <= 3, line)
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
	for size: int in [1500, 1200, 1200, 1200]:
		game.populations[0] = size
		game.turn += 1
		facts.append_array(_thin_ground_facts(narration.tell(game, game.turn)))
	var expected: Array[String] = [
		"open:region_barely_fits", "build:region_shrank", "peak:region_held", "close:region_held"
	]
	assert_eq(facts, expected)


func test_thin_ground_closes_when_the_region_is_lost() -> void:
	var setup := _thin_ground_setup()
	var game: RefCounted = setup["game"]
	var narration: RefCounted = setup["narration"]
	game.populations[0] = 1500
	var facts := _thin_ground_facts(narration.tell(game, game.turn))
	game.populations.erase(0)
	facts.append_array(_thin_ground_facts(narration.tell(game, game.turn)))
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
	var rounds := 0
	while opens.size() <= lines.size() and rounds < 200:
		rounds += 1
		for size: int in [1500, 1200, 1200, 1200]:
			game.populations[0] = size
			# Each tell is a skip of its own: within one skip a closed thread does not open
			# again, and this loop would never end.
			game.turn += 1
			for beat: Dictionary in narration.tell(game, game.turn):
				# Other threads, such as a want that goes on, may tell their again line often.
				if beat["thread"] != "thin_ground":
					continue
				texts.append(beat["text"])
				if beat["beat"] == "open":
					opens.append(beat["text"])
	assert_eq(opens.size(), lines.size() + 1, "thin_ground did not open often enough")
	var filled: String = case["again"].replace("{region}", narration._region_names[0])
	assert_eq(opens.back(), filled)
	var before := texts.slice(0, texts.find(filled))
	for index: int in before.size():
		assert_true(not before.slice(0, index).has(before[index]), "told twice: %s" % before[index])


## Takes open steps until the land of region_id is open: first a step that gives what its
## biome asks, as TurnHint.way_out() picks one, else the first open step, so the trees grow.
func _open_land(game: RefCounted, region_id: int) -> void:
	var biome: String = game.region_map.regions[region_id]["biome"]
	var reach: Array = ThreeTrees.land(biome).get("reach", [])
	game.evolution_points = 999
	for step: int in 30:
		if game.is_open(region_id):
			return
		var offers: Array[Dictionary] = game.three.open_now(game)
		if offers.is_empty():
			return
		var taken: Dictionary = offers[0]
		for offer: Dictionary in offers:
			if ThreeTrees.gives_in(offer["id"], reach, biome):
				taken = offer
				break
		assert_true(game.unlock(taken["id"], taken["biome"]), "could not unlock %s" % taken["id"])


## A game with no events, so no choice, and no traits that holds regions 0 and 1, 20 each, and its
## narration created on that state. Region 0 is the one that shrinks.
func _thin_ground_setup() -> Dictionary:
	var game := GameState.new_game(42, true)
	game.events = []
	game.pending_choice = GameState.NO_CHOICE
	game.unlocked = [] as Array[String]
	game.populations = {0: 2000, 1: 2000}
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
	var has_choice := func(kind: Dictionary) -> bool: return kind.has("choice")
	for option: Dictionary in data["threads"].filter(has_choice)[0]["choice"]:
		pairs.append([option["text"], option.get("spoken", "")])
	for pair: Array in pairs:
		var spoken: String = pair[1]
		assert_true(not spoken.is_empty() and not spoken.contains("{"), "%s: %s" % pair)
		assert_eq(sentence.search_all(spoken).size(), sentence.search_all(pair[0]).size(), spoken)


## On ChoiceGame's seed the first turns tell one thread: the event announced on turn 1
## opens, with its choice, builds and strikes, in that order. A rival's choice on turn 1
## would silence the event first, so the game has no rivals.
func test_the_first_event_is_told_in_order() -> void:
	var game := OpenMap.all_open(ChoiceGame.new_game())
	var first: int = game.pending_choice
	game.rivals = [] as Array[Dictionary]
	var beats: Array[String] = []
	var told: Array[Dictionary] = game.last_story.duplicate()
	for turn: int in 10:
		ScriptedPlay.play_turn(game)
		told.append_array(game.last_story)
	for beat: Dictionary in told:
		if beat["thread"] == "planet_event" and beat["subject"] == first:
			beats.append(beat["beat"])
	assert_eq(beats.slice(0, 3), ["open", "build", "peak"] as Array[String])


func _texts(seed_value: int, turns: int) -> Array[String]:
	var game := PlayedGames.new_game(seed_value, seed_value % 2 == 0)
	var texts: Array[String] = []
	for turn: int in turns:
		ScriptedPlay.play_turn(game)
		for passage: Array[Dictionary] in game.story.last_turn_passages(game):
			texts.append(Narration.text_of(passage))
	return texts


## Updates open, thread key → value, by the beat: an open adds the key, a close drops it.
## A beat that tells them gone from a region also drops the other threads on that region
## that close early on a gone fact (region_lost, or the predator's predator_left): their
## close is due and tells them gone again, so Narration._is_told_gone() closes them
## without their line. A gone fact holds only while the region is not held, so the beat
## alone decides: the instinct can take the region back later in the same turn, as on
## seed 14.
static func _follow(beat: Dictionary, open: Dictionary, value: Variant) -> void:
	var key := "%s:%d" % [beat["thread"], beat["subject"]]
	if beat["beat"] == "open":
		open[key] = value
	elif beat["beat"] == "close":
		open.erase(key)
	if not Narration.REGION_GONE_FACTS.has(beat["fact"]):
		return
	var kinds := _kinds()
	if kinds.get(beat["thread"], {}).get("subject", "") != Narration.REGION:
		return
	for other: String in open.keys():
		var parts := other.split(":")
		var kind: Dictionary = kinds[parts[0]]
		var on_region: bool = kind["subject"] == Narration.REGION
		if on_region and int(parts[1]) == beat["subject"]:
			var early: Array = kind.get("early_close", [])
			if early.any(func(fact: String) -> bool: return Narration.REGION_GONE_FACTS.has(fact)):
				open.erase(other)


## The thread kinds of the data by id, loaded once.
static func _kinds() -> Dictionary:
	if _kinds_by_id.is_empty():
		for kind: Dictionary in _data()["threads"]:
			_kinds_by_id[kind["id"]] = kind
	return _kinds_by_id


static func _data() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(Narration.DEFAULT_PATH))


## Every case of the data: those of each thread's beats, the end's and the return's.
static func _cases(data: Dictionary) -> Array:
	var cases: Array = data["end"] + data["return"]
	for kind: Dictionary in data["threads"]:
		for beat: String in Narration.BEATS:
			cases.append_array(kind["beats"][beat])
	return cases


## What the game showed up to now, from what it showed before: "populations" and
## "predators" per region and "fits" with no event counted, all as they are now; "biomes"
## and "most" regions
## held, up to now.
static func _seen(before: Dictionary, game: RefCounted) -> Dictionary:
	var biomes: Dictionary = before.get("biomes", {}).duplicate()
	for region_id: int in game.populations:
		biomes[game.region_map.regions[region_id]["biome"]] = true
	var fits := {}
	for region: Dictionary in game.region_map.regions:
		fits[region["id"]] = game.fit(region["id"])
	var predators := {}
	for region_id: int in game.predators:
		predators[region_id] = game.predators[region_id]["count"]
	return {
		"populations": game.populations.duplicate(),
		"predators": predators,
		"biomes": biomes,
		"fits": fits,
		"most": maxi(before.get("most", 0), game.populations.size()),
	}


## The predator and rival facts, read from the game state as a player would see them.
## The deaths and fights are those since the passage before, as the passage tells them.
static func _enemy_fact_holds(game: RefCounted, beat: Dictionary, seen: Dictionary) -> bool:
	var subject: int = beat["subject"]
	var before: Dictionary = seen["populations"]
	var held: bool = game.populations.has(subject)
	var hunted: bool = held and game.predators.has(subject)
	var eaten: int = game.story.deaths.get(subject, {}).get(GameState.DEATH_PREDATORS, 0)
	var last_stretch: Array[Dictionary] = game.story.fights_since(game)
	var with_rival: Array = game.contact.fights.filter(
		func(fight: Dictionary) -> bool: return fight["rival"] == subject
	)
	var recent: Array = last_stretch.filter(
		func(fight: Dictionary) -> bool: return fight["rival"] == subject
	)
	match beat["fact"]:
		Narration.RIVAL_CHOICE_FACT:
			return game.contact.pending == subject
		"predator_met":
			return hunted
		"predator_ate":
			return hunted and eaten > 0
		"predator_feast":
			return hunted and eaten * 100 >= before.get(subject, 0) * EnemyFacts.FEAST_PERCENT
		"predator_warded":
			if not hunted:
				return false
			var biome: String = game.region_map.regions[subject]["biome"]
			return ThreeTrees.trees().any(
				func(tree: Dictionary) -> bool:
					return game.three.groups.held_level(biome, "hunters", tree["id"]) > 0
			)
		"predator_starved":
			var count: int = game.predators[subject]["count"] if hunted else 0
			var fell: bool = seen["predators"].get(subject, 0) > count
			return hunted and count == GameState.PREDATOR_MIN and fell
		"predator_left":
			return not held
		"rival_borders":
			return not game.contact.borders(game, subject).is_empty()
		"rival_took_land":
			return before.keys().all(
				func(id: int) -> bool:
					return last_stretch.any(
						func(f: Dictionary) -> bool: return not f["won"] and f["region"] == id
					)
			)
		"rival_fight_lost":
			return not recent.is_empty() and not recent.back()["won"]
		"rival_fight_won":
			return not recent.is_empty() and recent.back()["won"]
		"rival_land_theirs":
			return not with_rival.is_empty() and not with_rival.back()["won"]
		"rival_land_ours":
			return not with_rival.is_empty() and with_rival.back()["won"]
		"rival_apart":
			return recent.is_empty() and game.contact.borders(game, subject).is_empty()
	return false


static func _of_another_biome(region_id: int, game: RefCounted) -> bool:
	var regions: Array = game.region_map.regions
	return regions[region_id]["biome"] != regions[game.start_region]["biome"]


## seen is what _seen() gave after the turn before.
static func _fact_holds(game: RefCounted, beat: Dictionary, seen: Dictionary) -> bool:
	var subject: int = beat["subject"]
	var held: Dictionary = game.populations
	var before: Dictionary = seen["populations"]
	# A hook asks a question about its thread's open beat, told just before it: no new fact.
	if beat["beat"] == MomentPassage.HOOK:
		return true
	if beat["thread"] == Narration.EVOLVED_THREAD:
		return game.three.growth.held().any(
			func(id: String) -> bool: return game.three.name_of(id) == beat["slots"]["trait"]
		)
	# A tie moment is a fact the history shows: it was noted for that rival.
	if beat["thread"] in MomentBeats.TIE_THREADS:
		return game.ties.moments.any(
			func(moment: Dictionary) -> bool:
				return moment["rival"] == subject and moment["fact"] == beat["fact"]
		)
	if beat["thread"] in ["predator", "rival"] or beat["fact"] == "rival_took_land":
		return _enemy_fact_holds(game, beat, seen)
	if beat["thread"] in Narration.DRIFT_THREADS:
		# Announced or held, the trait is still held; lost, it is not.
		var holds: bool = game.species_traits().any(
			func(entry: Dictionary) -> bool: return entry["name"] == beat["slots"]["trait"]
		)
		return holds == (beat["thread"] != Narration.DRIFT_THREAD)
	match beat["fact"]:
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
		"species_aging":
			return game.story.deaths_of(GameState.DEATH_AGE) > 0
		"species_aging_many":
			return game.story.deaths_of(GameState.DEATH_AGE) >= Narration.AGE_MANY
		"life_confined":
			return not held.is_empty() and not held.keys().any(_of_another_biome.bind(game))
		"life_spread_out":
			return held.keys().any(_of_another_biome.bind(game))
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
	var was: int = before.get(subject, 0)
	var deaths: Dictionary = game.story.deaths.get(subject, {})
	var died: int = deaths.values().reduce(func(sum: int, n: int) -> int: return sum + n, 0)
	died -= deaths.get(GameState.DEATH_TRAVEL, 0)
	var births: int = game.story.births.get(subject, 0)
	var aged: int = deaths.get(GameState.DEATH_AGE, 0)
	died -= mini(aged, births)
	var next_to: bool = game.region_map.regions[subject]["neighbors"].any(
		func(id: int) -> bool: return held.has(id)
	)
	match beat["fact"]:
		"region_boom":
			var gained: int = births - aged
			return size > was and was > 0 and gained * 100 >= was * Narration.BOOM_PERCENT
		"region_hungry":
			return size > 0 and deaths.get(GameState.DEATH_HUNGER, 0) > 0
		"region_crashed":
			return size > 0 and was > 0 and died * 100 >= was * Narration.CRASH_PERCENT
		"region_levelled":
			return size > 0 and was > 0 and absi(size - was) <= Narration.LEVEL_BAND
		"region_full":
			var shared: bool = game.rival_at(subject) != game.NO_RIVAL
			return shared and size > 0 and size >= game.cap(subject)
		"region_wanted":
			return size == 0 and next_to and not game.is_open(subject)
		"region_closed":
			return size == 0 and not game.is_open(subject)
		"region_opened":
			return size == 0 and game.is_open(subject)
		"region_out_of_reach":
			return size == 0 and not next_to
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
				and seen["fits"][subject] < GameState.GROWTH_FIT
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
		"region_kept":
			return size > 0 and size >= before.get(subject, 0)
		"region_lost":
			return size == 0
		"species_gone":
			return held.is_empty()
	return false
