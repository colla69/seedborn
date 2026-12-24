## The voice speaks only at 1×: 5× or 10× fades the line that plays, and no new line starts
## until the clock runs at 1× again. The clock never waits for the voice.
extends "res://tests/test_case.gd"

const MapScreenScene := preload("res://src/game/map_screen.tscn")
const GameState := preload("res://src/game/game_state.gd")
const GameClock := preload("res://src/game/game_clock.gd")
const VoiceTestAudio := preload("res://tests/audio/voice_test_audio.gd")
const MapClock := preload("res://tests/game/map_clock.gd")
const ThreeTreeGame := preload("res://src/game/three_tree_game.gd")
const ThreeTreeStory := preload("res://src/story/three_tree_story.gd")
const Mutation := preload("res://src/game/mutation.gd")

const RICH := 10000
const ANSWER_SEEDS := 10
const ANSWER_TURNS := 40


func test_the_clock_runs_on_while_the_voice_speaks() -> void:
	var game := GameState.new_game(7, true)
	var screen := _open_screen(game)
	var voice := _voice_with_test_audio(screen)
	MapClock.run_skip(screen)
	assert_true(voice.holds_game(), "the first story speaks")
	MapClock.run_skip(screen)
	assert_eq(game.turn, 3, "the next 1,000 years passed while it spoke")
	VoiceTestAudio.reset(voice)
	screen.free()


func test_a_faster_speed_fades_the_voice_and_no_line_starts() -> void:
	for speed: int in [GameClock.SPEED_5X, GameClock.SPEED_10X]:
		var game := GameState.new_game(7, true)
		var screen := _open_screen(game)
		var voice := _voice_with_test_audio(screen)
		MapClock.run_skip(screen)
		assert_true(voice.holds_game(), "the first story speaks")
		_press_speed(screen, speed)
		assert_true(not voice.holds_game(), "%d×: the line fades out" % speed)
		for _skip: int in 3:
			MapClock.run_skip(screen)
			assert_true(not voice.holds_game(), "%d×: no new line" % speed)
		assert_eq(game.turn, 5, "%d×: the time ran" % speed)
		VoiceTestAudio.reset(voice)
		screen.free()


func test_back_at_1x_the_next_story_speaks() -> void:
	var game := GameState.new_game(7, true)
	var screen := _open_screen(game)
	var voice := _voice_with_test_audio(screen)
	_press_speed(screen, GameClock.SPEED_10X)
	MapClock.run_skip(screen)
	assert_true(not voice.holds_game(), "silent at 10×")
	_press_speed(screen, GameClock.SPEED_1X)
	assert_true(not voice.holds_game(), "the speed alone starts no line")
	MapClock.run_skip(screen)
	assert_true(voice.holds_game(), "the next story speaks")
	VoiceTestAudio.reset(voice)
	screen.free()


## On the three trees, an answer taken follows the story on the strip and goes to the
## voice, and the next passage no longer shows it.
func test_an_answer_taken_follows_the_story_and_speaks_until_the_next_passage() -> void:
	var game := _game_with_an_open_answer()
	var screen := _open_screen(game)
	var voice := _voice_with_test_audio(screen)
	var answer := _first_open_answer(game)
	game.unlock(answer["id"], answer["biome"])
	screen.call("_show_choice")
	var told: Array[Dictionary] = game.three.lines.told
	assert_eq(told[0]["beat"], ThreeTreeStory.ANSWER_TAKEN, "the answer is told")
	var story: Label = screen.get_node("%Story")
	assert_true(story.text.contains(told[0]["text"]), "the strip: %s" % story.text)
	assert_true(_said(voice, told), "the voice got the line")
	# A passage at an inner step, with no new lines of the three trees.
	game.story.count += 1
	screen.call("_show_story")
	assert_true(not story.text.contains(told[0]["text"]), "stale: %s" % story.text)
	VoiceTestAudio.reset(voice)
	screen.free()


func test_beside_a_mutation_line_only_one_line_of_the_three_trees_follows() -> void:
	var game := GameState.new_game(7, true, true)
	var screen := _open_screen(game)
	var voice := _voice_with_test_audio(screen)
	var mutation_beat := {"thread": "mutation", "text": "A mutation line.", "spoken": ""}
	var mutation_told: Array[Dictionary] = [mutation_beat]
	game.mutation.pending = Mutation.NONE
	game.mutation.told = mutation_told
	game.mutation.set("_answered_at", game.story.count)
	var first := {"thread": ThreeTreeStory.THREAD, "text": "First line.", "spoken": ""}
	var second := {"thread": ThreeTreeStory.THREAD, "text": "Second line.", "spoken": ""}
	var lines: Array[Dictionary] = [first, second]
	game.three.lines.told = lines
	screen.call("_show_mutation")
	var story: Label = screen.get_node("%Story")
	assert_true(story.text.contains("A mutation line. First line."), story.text)
	assert_true(not story.text.contains("Second line."), "one line only: %s" % story.text)
	VoiceTestAudio.reset(voice)
	screen.free()


## A rich game on the three trees, at the first turn of a seed from 1 on where an answer
## for a group is open. The species takes the first open step each turn until then.
func _game_with_an_open_answer() -> RefCounted:
	for world_seed: int in range(1, 1 + ANSWER_SEEDS):
		var game := GameState.new_game(world_seed, true, true)
		for _turn: int in ANSWER_TURNS:
			if game.populations.is_empty():
				break
			game.evolution_points = RICH
			if not _first_open_answer(game).is_empty():
				return game
			var open: Array[Dictionary] = game.three.open_now(game)
			if not open.is_empty():
				game.unlock(open[0]["id"], open[0]["biome"])
			game.end_turn()
	assert_true(false, "no seed has an open answer")
	return GameState.new_game(1, true, true)


func _first_open_answer(game: RefCounted) -> Dictionary:
	for entry: Dictionary in game.three.open_now(game):
		if entry["biome"] != ThreeTreeGame.NO_BIOME:
			return entry
	return {}


func _said(voice: Node, beats: Array[Dictionary]) -> bool:
	var said: Array = voice.get("_said")
	return said.any(func(one: Array) -> bool: return is_same(one, beats))


func _press_speed(screen: Control, speed: int) -> void:
	var button: Button = screen.get("_speed_buttons")[speed]
	button.button_pressed = true
	button.pressed.emit()


## The game's Voice autoload, on, with the test recording as every line's audio.
func _voice_with_test_audio(screen: Control) -> Node:
	var voice := screen.get_tree().root.get_node(screen.VOICE_AUTOLOAD)
	voice.settings.enabled = true
	VoiceTestAudio.give_every_line_audio(voice)
	return voice


func _open_screen(game: RefCounted) -> Control:
	var screen: Control = MapScreenScene.instantiate()
	screen.start_with(game)
	(Engine.get_main_loop() as SceneTree).root.add_child(screen)
	return screen
