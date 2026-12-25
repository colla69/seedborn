## Issue #266: a passage tells one moment as cause, effect and hook.
extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const Narration := preload("res://src/story/narration.gd")
const MomentPassage := preload("res://src/story/moment_passage.gd")
const MomentBeats := preload("res://src/story/moment_beats.gd")
const ScriptedPlay := preload("res://tools/scripted_play.gd")
const PlayedGames := preload("res://tests/played_games.gd")

const SEEDS: Array[int] = [5, 42, 175]
## Seeds whose played game told a beat in a follows form on the old tree.
const FOLLOWS_SEEDS: Array[int] = [8, 9, 11, 13]
const STRETCHES := 12
## The steps of the three trees have no "does", so the story tells no evolved beat for
## them. The tests that read that beat give the species a made-up trait with a "does"
## every EVOLVE_EVERY stretches, as fight_game.gd gives it made-up traits.
const EVOLVE_EVERY := 3
const MADE_UP_DOES := "to grip the bare rock"


## A bulk rename of an opener once left "After that,some of them" in 72 lines.
func test_every_comma_in_the_story_data_has_a_space_after_it() -> void:
	var text := FileAccess.get_file_as_string("res://data/threads.json")
	var glued := RegEx.create_from_string(",[A-Za-z{]").search_all(text)
	var found: Array = glued.map(func(m: RegExMatch) -> String: return m.get_string())
	assert_eq(found, [], "a comma glued to the next word")


func test_one_skip_never_tells_the_same_line_twice() -> void:
	for seed_value: int in SEEDS:
		var turn := 0
		for beats: Array in PlayedGames.stories(seed_value):
			turn += 1
			var seen := {}
			for beat: Dictionary in beats:
				var label := "seed %d, turn %d: %s" % [seed_value, turn, beat["text"]]
				assert_true(not seen.has(beat["text"]), label)
				seen[beat["text"]] = true


func test_a_trait_evolved_is_named_with_the_species_and_a_passage_has_one_hook_at_most() -> void:
	var evolved := 0
	for seed_value: int in SEEDS:
		var game := GameState.new_game(seed_value, true)
		for turn: int in STRETCHES:
			if turn % EVOLVE_EVERY == 0:
				_evolve_made_up(game, turn)
			ScriptedPlay.play_turn(game)
			for passage: Array[Dictionary] in game.story.last_turn_passages(game):
				var text := Narration.text_of(passage)
				var label := "seed %d, stretch %d: %s" % [seed_value, turn + 1, text]
				var hooks := 0
				for beat: Dictionary in passage:
					if beat["beat"] == MomentPassage.HOOK or beat.has("flee") or beat.has("fight"):
						hooks += 1
					if beat["thread"] == Narration.EVOLVED_THREAD:
						evolved += 1
						assert_true(text.contains(beat["slots"]["trait"]), label)
						assert_true(text.contains(game.species_name), label)
				assert_true(hooks <= 1, label)
	assert_true(evolved > 0, "no trait evolved in the first stretches")


func test_the_lead_comes_first_and_a_choice_last() -> void:
	var game := GameState.new_game(5, true)
	var quiet := _beat("want", "build")
	var numbers := _beat("numbers", "build")
	var event := _beat("planet_event", "peak")
	var choice := _beat("planet_event", "open")
	choice["fact"] = Narration.CHOICE_FACT
	var beats: Array[Dictionary] = [choice, quiet, numbers, event]
	var ordered := MomentPassage._ordered(game.narration, beats)
	assert_eq(ordered, [event, numbers, quiet, choice] as Array[Dictionary])


func test_a_beat_after_the_lead_is_told_in_its_follows_form() -> void:
	var game := GameState.new_game(5, true)
	var narration: RefCounted = game.narration
	var case: Dictionary = _want_case(narration, "peak", "region_opened")
	var slots := {"region": "Highlands", "near": "Plains"}
	var beat := _beat("want", "peak")
	beat["fact"] = case["fact"]
	beat["slots"] = slots
	beat["text"] = narration._filled(case["lines"][1], slots)
	beat["line"] = 1
	var lead := _beat(Narration.EVOLVED_THREAD, "close")
	lead["slots"] = {"trait": "Gale Limbs", "region": "Highlands"}
	# A lead that names the species, so no line of the beat is changed to name it.
	lead["text"] = "The %s grew Gale Limbs." % game.species_name
	var told := MomentPassage.told(narration, game, [beat, lead] as Array[Dictionary])
	assert_eq(told[0], lead)
	assert_eq(told[1]["text"], narration._filled(case["follows"][1], slots))
	assert_eq(told[1]["alone"], narration._filled(case["lines"][1], slots))


func test_a_passage_with_no_name_names_the_species_once() -> void:
	var game := GameState.new_game(5, true)
	var first := _beat("numbers", "build")
	first["text"] = "Their numbers rose. They ate well."
	var second := _beat("want", "build")
	second["text"] = "They waited."
	var told := MomentPassage.told(game.narration, game, [first, second] as Array[Dictionary])
	assert_eq(told[0]["text"], "Their numbers rose. The %s ate well." % game.species_name)
	assert_eq(told[1]["text"], "They waited.")
	assert_eq(told[0]["alone"], "Their numbers rose. They ate well.")


## Review of #274: "The radiation storm broke over the Open Sea… Because of it, many were
## born in the Volcanic Vents." A cause opener on a beat the game did not link to the lead.
func test_a_beat_not_linked_to_the_lead_keeps_its_own_line() -> void:
	var game := GameState.new_game(5, true)
	var narration: RefCounted = game.narration
	var case: Dictionary = _want_case(narration, "peak", "region_opened")
	var slots := {"region": "Highlands", "near": "Plains"}
	var beat := _beat("want", "peak")
	beat["fact"] = case["fact"]
	beat["slots"] = slots
	beat["text"] = narration._filled(case["lines"][1], slots)
	beat["line"] = 1
	var lead := _beat("planet_event", "peak")
	lead["slots"] = {"event": "volcano", "where": "the Open Sea"}
	lead["text"] = "The storm hit the %s." % game.species_name
	var told := MomentPassage.told(narration, game, [beat, lead] as Array[Dictionary])
	assert_eq(told[1]["text"], narration._filled(case["lines"][1], slots))


## Review of #274: "The border went to the Ilurune… Because of it, the Crystal Spires could
## hold them now", and "The wait was over: the volcano had come. With that, the Braskvex
## grew to a great crowd in the Plains." A follows form opens with a cause, so it comes only
## after a trait evolved, on the want or the predators the trait answered, with nothing
## unlinked between the two. With passages of two sentences (issue #338) a follows form is
## rare, and on the three trees no played game of these seeds tells one (issue #633), so
## the test checks every follows form told, if any, and that its cause is told.
func test_over_the_story_seeds_a_follows_form_comes_only_right_after_its_cause() -> void:
	var answered := 0
	for seed_value: int in SEEDS + FOLLOWS_SEEDS:
		var game := GameState.new_game(seed_value, seed_value % 2 == 0)
		for turn: int in STRETCHES:
			if turn % EVOLVE_EVERY == 0:
				_evolve_made_up(game, turn)
			ScriptedPlay.play_turn(game)
		for passage: Array in _passages_of(game):
			if passage[0].get("fact", "") == MomentBeats.HUNTERS:
				answered += 1
			for index: int in range(1, passage.size()):
				var entry: Dictionary = passage[index]
				if not entry.has("told") or entry["beat"] == MomentPassage.HOOK:
					continue
				var own: String = entry["told"]
				own = own.replace("The %s" % game.species_name, "They")
				own = own.replace("the %s" % game.species_name, "they")
				if own == entry["text"]:
					continue
				var label := "seed %d: %s" % [seed_value, entry["told"]]
				assert_eq(passage[0]["thread"], Narration.EVOLVED_THREAD, label)
				for before: int in range(1, index + 1):
					assert_true(MomentPassage.is_linked(passage[0], passage[before]), label)
	# On the three trees the predator thread closes warded in a later passage than the trait
	# evolved, so no played game tells a follows form yet (issue #633). The test checks every
	# follows form that is told, and that the trait is told with the hunters it answered, the
	# cause a follows form links to. The form itself is checked in
	# test_a_beat_after_the_lead_is_told_in_its_follows_form.
	assert_true(answered > 0, "no trait evolved was told with the hunters it answered")


func test_the_beats_linked_to_the_lead_come_right_after_it() -> void:
	var game := GameState.new_game(5, true)
	var lead := _beat(Narration.EVOLVED_THREAD, "close")
	lead["slots"] = {"region": "Crystal Spires"}
	var fight := _beat("rival", "peak")
	var peak := _beat("want", "peak")
	peak["fact"] = "region_opened"
	peak["slots"] = {"region": "Crystal Spires"}
	var beats: Array[Dictionary] = [fight, peak, lead]
	var ordered := MomentPassage._ordered(game.narration, beats)
	assert_eq(ordered, [lead, peak, fight] as Array[Dictionary])


## Review of #274: "grew X, enough to keep the frost wisps off. So the frost wisps of the
## Plains feasted." The trait caused the opened land and the warded predators, and nothing
## else in their threads: a land lost or a predator that fed is no effect of it.
func test_only_the_facts_a_trait_causes_are_linked_to_it() -> void:
	var lead := _beat(Narration.EVOLVED_THREAD, "close")
	lead["slots"] = {"region": "Highlands", "predators": "frost wisps"}
	var linked := {
		"want": ["region_opened", "region_held"],
		"predator": ["predator_warded"],
	}
	var unlinked := {
		"want": ["region_closed", "region_out_of_reach"],
		"predator": ["predator_feast", "predator_left", "predator_ate", "predator_met"],
	}
	for facts: Dictionary in [linked, unlinked]:
		for thread: String in facts:
			for fact: String in facts[thread]:
				var beat := _beat(thread, "peak")
				beat["fact"] = fact
				beat["slots"] = lead["slots"]
				assert_eq(MomentPassage.is_linked(lead, beat), facts == linked, fact)


## Review of #274: a "follows" form on a case no trait can cause is never told, or tells a
## false cause. Only the cases in MomentPassage.CAUSES carry one.
func test_only_a_case_a_trait_causes_has_a_follows_form() -> void:
	var game := GameState.new_game(5, true)
	var narration: RefCounted = game.narration
	var found := 0
	for thread: String in narration._kinds:
		for cases: Array in narration._kinds[thread].get("beats", {}).values():
			for case: Dictionary in cases:
				if not case.has("follows"):
					continue
				found += 1
				var causes: Array = MomentPassage.CAUSES.values().filter(
					func(cause: Dictionary) -> bool:
						return cause["thread"] == thread and cause["facts"].has(case["fact"])
				)
				assert_true(not causes.is_empty(), "%s/%s" % [thread, case["fact"]])
	for case: Dictionary in narration._return:
		assert_true(not case.has("follows"), "return/%s" % case["fact"])
	assert_true(found > 0, "no case has a follows form")


## Review of #274: "The wait was over: the volcano had come. With that, the Braskvex grew to
## a great crowd in the Plains." Sharing a land is no cause.
func test_a_beat_in_the_land_of_an_event_is_not_its_effect() -> void:
	var event := _beat("planet_event", "peak")
	event["slots"] = {"event": "volcano", "where": "the Plains", "region": "Plains"}
	var crowd := _beat("numbers", "peak")
	crowd["slots"] = {"region": "Plains"}
	assert_true(not MomentPassage.is_linked(event, crowd))


## Review of #274: "With it, the Open Sea beside them lay open at last. Because of it, the
## Open Sea could hold them now."
func test_no_passage_tells_both_the_trait_and_the_peak_that_open_a_land() -> void:
	for seed_value: int in SEEDS:
		for passage: Array in _passages_of(PlayedGames.played(seed_value)):
			var opened: Array = passage.filter(
				func(entry: Dictionary) -> bool:
					return (
						entry["thread"] == Narration.EVOLVED_THREAD
						and entry["fact"] == MomentBeats.OPENS
					)
			)
			for evolved: Dictionary in opened:
				for entry: Dictionary in passage:
					var same_land: bool = (
						entry["thread"] == "want"
						and entry["beat"] == "peak"
						and entry["slots"].get("region", "") == evolved["slots"]["region"]
					)
					assert_true(not same_land, "seed %d: %s" % [seed_value, entry["text"]])


## Review of #274: a rival met is told by its choice, which ends the passage, and its other
## open beats are fights. A rival hook could never be told, yet its spoken lines would go
## on the list to record.
func test_the_rival_thread_has_no_hook() -> void:
	var game := GameState.new_game(5, true)
	assert_true(not game.narration._kinds["rival"].has(MomentPassage.HOOK))


## Review of #274: "The cinder maws were still out there, and the Kirola were still hungry."
func test_the_species_is_not_named_in_a_they_that_means_the_predators() -> void:
	var game := GameState.new_game(5, true)
	var beat := _beat("predator", "open")
	beat["slots"] = {"predators": "cinder maws"}
	beat["text"] = "The cinder maws lived there, and they were hungry. They hid."
	var told := MomentPassage.told(game.narration, game, [beat] as Array[Dictionary])
	assert_eq(
		told[0]["text"],
		"The cinder maws lived there, and they were hungry. The %s hid." % game.species_name
	)


## Review of #274: "Lodestone Claws… Soon all of them used it". A trait's name may be
## plural, so its lines never call it "it".
func test_no_evolved_line_calls_the_trait_it() -> void:
	var game := GameState.new_game(5, true)
	var it := RegEx.create_from_string("\\b[Ii]t\\b")
	for case: Dictionary in game.narration._evolved:
		for line: String in case["lines"]:
			assert_eq(it.search(line), null, line)


static func _passages_of(game: RefCounted) -> Array:
	var passages := {}
	for entry: Dictionary in game.narration.record:
		if entry["kind"] == Narration.RECORD_BEAT:
			if not passages.has(entry["passage"]):
				passages[entry["passage"]] = []
			passages[entry["passage"]].append(entry)
	return passages.values()


## Gives the species a made-up trait with a "does" that wards off every kind of predator,
## and records its unlock as an unlock records it, so the next passage tells it evolved.
## The trait answers the predators of a held region, when there are any, so the warded
## predators can follow it.
static func _evolve_made_up(game: RefCounted, turn: int) -> void:
	var id := "test_grip_%d" % turn
	var name := "Test Grip %d" % turn
	var kinds: Array = []
	for kind: Dictionary in game.predator_kinds.values():
		kinds.append(kind["id"])
	(
		game
		. tree
		. append(
			{
				"id": id,
				"name": name,
				"tier": 1,
				"kind": "test",
				"does": MADE_UP_DOES,
				"protects": kinds,
			}
		)
	)
	game.unlocked.append(id)
	var why := {}
	for region: int in game.populations:
		if game.predators.has(region):
			why["hunters"] = region
			break
	game.narration.note_choice(game, "unlock", {"trait": name}, {"id": id, "why": why})


static func _want_case(narration: RefCounted, beat: String, fact: String) -> Dictionary:
	for case: Dictionary in narration._kinds["want"]["beats"][beat]:
		if case["fact"] == fact:
			return case
	return {}


static func _beat(thread: String, beat: String) -> Dictionary:
	return {
		"thread": thread,
		"subject": 0,
		"beat": beat,
		"fact": "none",
		"slots": {},
		"text": "%s %s." % [thread, beat],
		"spoken": "%s %s." % [thread, beat],
		"line": 0,
	}
