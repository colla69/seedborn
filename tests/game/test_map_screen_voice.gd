## The voice speaks only at 1×: 5× or 10× fades the line that plays, and no new line starts
## until the clock runs at 1× again. The clock never waits for the voice.
extends "res://tests/test_case.gd"

const MapScreenScene := preload("res://src/game/map_screen.tscn")
const GameState := preload("res://src/game/game_state.gd")
const GameClock := preload("res://src/game/game_clock.gd")
const VoiceTestAudio := preload("res://tests/audio/voice_test_audio.gd")
const MapClock := preload("res://tests/game/map_clock.gd")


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
