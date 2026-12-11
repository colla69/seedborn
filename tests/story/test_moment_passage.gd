## Issue #266: a passage tells one moment as cause, effect and hook.
extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const Narration := preload("res://src/story/narration.gd")
const MomentPassage := preload("res://src/story/moment_passage.gd")
const ScriptedPlay := preload("res://tools/scripted_play.gd")
const PlayedGames := preload("res://tests/story/played_games.gd")

const SEEDS: Array[int] = [5, 42, 175]
const STRETCHES := 12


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
	var case: Dictionary = narration._kinds["want"]["beats"]["build"][0]
	var slots := {"region": "Highlands", "near": "Plains"}
	var beat := _beat("want", "build")
	beat["fact"] = case["fact"]
	beat["slots"] = slots
	beat["text"] = narration._filled(case["lines"][1], slots)
	beat["line"] = 1
	var lead := _beat("planet_event", "peak")
	# A lead that names the species, so no line of the beat is changed to name it.
	lead["text"] = "The storm hit the %s." % game.species_name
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
