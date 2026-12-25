## Issue #668: the story tells the steps of the three trees again, a step only while the
## species holds it, and an answer once, by its answer_taken line.
extends "res://tests/test_case.gd"

const Narration := preload("res://src/story/narration.gd")
const ThreeTrees := preload("res://src/evolution/three_trees.gd")
const ThreeTreeStory := preload("res://src/story/three_tree_story.gd")
const ThreeTreeWords := preload("res://src/story/three_tree_words.gd")
const Games := preload("res://tests/game/three_tree_screen_games.gd")


func test_a_step_taken_is_named_in_the_next_passage() -> void:
	var game := Games.fresh()
	game.evolution_points = Games.RICH
	var step := _first_step(game)
	var name: String = game.three.name_of(step)
	assert_true(game.unlock(step), step)
	game.end_turn()
	var evolved := _evolved_beats(game)
	assert_eq(evolved.size(), 1)
	assert_eq(evolved[0]["slots"]["trait"], name)
	assert_eq(evolved[0]["slots"]["trait_does"], ThreeTreeWords.to(step))
	var text := ""
	for passage: Array[Dictionary] in game.story.last_turn_passages(game):
		text += Narration.text_of(passage)
	assert_true(text.contains(name), text)


func test_a_step_shed_before_the_passage_is_not_told() -> void:
	var game := Games.fresh()
	game.evolution_points = Games.RICH
	var step := _first_step(game)
	assert_true(game.unlock(step), step)
	assert_true(game.three.shed(game, step, ""), step)
	game.end_turn()
	assert_eq(_evolved_beats(game), [] as Array[Dictionary])


func test_an_answer_is_told_once_by_its_answer_taken_line() -> void:
	var game := Games.offered()
	var home := Games.home_biome(game)
	var answer := ThreeTrees.answer("hunters", "body", 1)
	assert_true(game.unlock(answer["id"], home), answer["id"])
	var lines: Array[Dictionary] = game.three.lines.told
	assert_eq(lines.size(), 1)
	assert_eq(lines[0]["beat"], ThreeTreeStory.ANSWER_TAKEN)
	game.end_turn()
	# Only the step on the body tree that offered() took is told as evolved.
	var told: Array = _evolved_beats(game).map(
		func(beat: Dictionary) -> String: return beat["slots"]["trait"]
	)
	assert_eq(told, [game.three.name_of(game.three.growth.held()[0])])


static func _first_step(game: RefCounted) -> String:
	for choice: Dictionary in game.three.growth.choices("body"):
		if choice["open"]:
			return choice["id"]
	return ""


static func _evolved_beats(game: RefCounted) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for entry: Dictionary in game.narration.record:
		if entry["kind"] == Narration.RECORD_BEAT and entry["thread"] == Narration.EVOLVED_THREAD:
			found.append(entry)
	return found
