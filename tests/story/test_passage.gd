extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const Narration := preload("res://src/story/narration.gd")
const Passage := preload("res://src/story/passage.gd")
const ScriptedPlay := preload("res://tools/scripted_play.gd")

const SEEDS := 20
const TURNS := 40


func test_a_line_splits_into_its_sentences() -> void:
	var sentences := Passage.sentences_of("They won. The land was theirs!")
	assert_eq(sentences, ["They won.", "The land was theirs!"])


func test_a_line_that_shares_a_sentence_with_the_passage_is_not_unsaid() -> void:
	var said: Dictionary = {}
	Passage.say("The border flared up again. They won.", said)
	var lines: Array = ["The border flared up again. They lost.", "A new fight began."]
	assert_eq(Passage.unsaid(lines, said), [1])


func test_a_line_says_only_the_sentences_the_passage_has_not_said() -> void:
	var said: Dictionary = {}
	assert_eq(Passage.say("They held. They kept away.", said), "They held. They kept away.")
	assert_eq(Passage.say("They won. They kept away.", said), "They won.")
	assert_eq(Passage.say("They held.", said), "")


## A line whose sentences the passage said already is not told: its spoken text came out
## empty, as "rival-close-rival_land_ours-1" did in issue #225, and no voice line matched.
func test_a_line_the_passage_said_already_is_not_told() -> void:
	var told: Array = [{"text": "They held the shore.", "spoken": "They held the shore."}]
	var trimmed := {"text": "They held the shore.", "spoken": ""}
	assert_true(not Narration._fits(told, trimmed), "a fully trimmed line was told")
	assert_true(Narration._fits(told, {"text": "Rain came.", "spoken": "Rain came."}))
	for seed_value: int in SEEDS:
		var game := GameState.new_game(seed_value, seed_value % 2 == 0)
		for turn: int in TURNS:
			for beat: Dictionary in game.last_story:
				var label := "seed %d, stretch %d: %s" % [seed_value, turn, beat["text"]]
				assert_true(not str(beat["spoken"]).is_empty(), label)
			if game.populations.is_empty():
				break
			ScriptedPlay.play_turn(game)
