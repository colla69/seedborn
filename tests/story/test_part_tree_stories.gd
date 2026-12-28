## The story of seeds 1, 7 and 42 over 60 turns with "Part trees" on: the narrator's
## passages and the lines of the story strip have no empty slot and say nothing about steps
## or paths of the trees.
extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const Narration := preload("res://src/story/narration.gd")
const ScriptedPlay := preload("res://tools/scripted_play.gd")
const ThreeTreeWords := preload("res://src/story/three_tree_words.gd")
const ThreeTreeStory := preload("res://src/story/three_tree_story.gd")

const SEEDS: Array[int] = [1, 7, 42]
const TURNS := 60
const FEWEST_LINES := 10
## Words of the three trees' steps and paths. "The storm's path" is no path of a tree.
const STEP_WORDS: Array[String] = ["free step", "step on", "steps on", " step ", "paths", "path on"]
const FOR_EVER_WORDS: Array[String] = ["never undone", "for ever", "forever", "for good"]


func test_the_stories_on_the_part_trees_have_no_empty_slot_and_no_steps() -> void:
	for seed_value: int in SEEDS:
		var lines := _story(seed_value)
		assert_true(lines.size() >= FEWEST_LINES, "seed %d tells a story" % seed_value)
		for line: String in lines:
			assert_true(not line.contains("{") and not line.contains("}"), "slot: " + line)
			for word: String in STEP_WORDS:
				assert_true(not line.to_lower().contains(word), "%s: %s" % [word, line])


## A part that holds one trait, such as the gut, can grow the old trait back, so no
## replaced line may say the change lasts.
func test_no_replaced_line_says_the_change_lasts_for_ever() -> void:
	for variant: Dictionary in ThreeTreeWords.variants(ThreeTreeStory.REPLACED):
		for key: String in ["text", "spoken"]:
			var text: String = variant[key]
			for word: String in FOR_EVER_WORDS:
				assert_true(not text.to_lower().contains(word), "%s: %s" % [word, text])


## Each narrator passage and each line of the story strip, as "turn <n>: <text>".
static func _story(seed_value: int) -> Array[String]:
	var game := GameState.new_game(seed_value, seed_value % 2 == 0, true)
	var lines: Array[String] = []
	var strip: Array[Dictionary] = []
	for turn: int in range(1, TURNS + 1):
		ScriptedPlay.play_turn(game)
		for passage: Array[Dictionary] in game.story.last_turn_passages(game):
			var text := Narration.text_of(passage)
			if not text.is_empty():
				lines.append("turn %d: %s" % [turn, text])
		if game.three.lines.told != strip:
			strip = game.three.lines.told
			for told: Dictionary in strip:
				lines.append("turn %d strip %s: %s" % [turn, told["beat"], told["text"]])
	return lines
