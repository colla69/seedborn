## End turn waits while the voice reads a passage that has audio files.
extends "res://tests/test_case.gd"

const MapScreenScene := preload("res://src/game/map_screen.tscn")
const GameState := preload("res://src/game/game_state.gd")
const OpenMap := preload("res://tests/game/open_map.gd")
const RegionMap := preload("res://src/world/region_map.gd")
const VoiceTestAudio := preload("res://tests/audio/voice_test_audio.gd")


func test_end_turn_pressed_while_the_voice_speaks_waits_for_the_last_line() -> void:
	var game := GameState.new_game(7, true)
	var screen := _open_screen(game)
	var voice := _voice_with_test_audio(screen)
	var button: Button = screen.get_node("%EndTurnButton")
	button.pressed.emit()
	assert_true(voice.holds_game(), "the first turn's passage speaks")
	button.pressed.emit()
	assert_eq(game.turn, 2, "the turn waits")
	assert_eq(button.text, screen.WAITING_TEXT, "the button shows that it waits")
	assert_true(button.disabled, "and takes no second press")
	assert_true(screen.get_node("%SkipVoiceButton").visible, "the skip shows")
	for line: int in voice.waiting_lines():
		voice.speaker._finish(voice.speaker._line)
	assert_eq(game.turn, 2, "still waiting while the last line speaks")
	voice.speaker._finish(voice.speaker._line)
	assert_eq(game.turn, 3, "the turn ended with the last line")
	assert_eq(button.text, GameState.skip_text())
	assert_true(not screen.get_node("%SkipVoiceButton").visible, "the skip hides")
	VoiceTestAudio.reset(voice)
	screen.free()


func test_skip_the_rest_stops_the_voice_and_ends_the_waiting_turn() -> void:
	var game := GameState.new_game(7, true)
	var screen := _open_screen(game)
	var voice := _voice_with_test_audio(screen)
	screen.get_node("%EndTurnButton").pressed.emit()
	screen.get_node("%EndTurnButton").pressed.emit()
	assert_eq(game.turn, 2, "waits")
	screen.get_node("%SkipVoiceButton").pressed.emit()
	assert_eq(game.turn, 3, "the turn ended")
	assert_true(not screen.get_node("%SkipVoiceButton").visible, "the skip hides")
	VoiceTestAudio.reset(voice)
	screen.free()


func test_a_spread_while_the_turn_waits_keeps_end_turn_waiting() -> void:
	var game := OpenMap.all_open(GameState.new_game(7, true))
	var screen := _open_screen(game)
	var voice := _voice_with_test_audio(screen)
	var button: Button = screen.get_node("%EndTurnButton")
	button.pressed.emit()
	button.pressed.emit()
	game.pending_choice = GameState.NO_CHOICE
	game.populations = {7: 24}
	game.rivals = [] as Array[Dictionary]
	game.evolution_points = 3
	var board: Control = screen.get_node("%Board")
	board.region_tapped.emit(7)
	board.region_tapped.emit(RegionMap.neighbors_of(7)[0])
	screen.get_node("%SpreadChoice").pressed.emit()
	assert_eq(game.populations.size(), 2, "the spread happened")
	assert_true(button.disabled, "End turn still waits")
	assert_eq(button.text, screen.WAITING_TEXT)
	VoiceTestAudio.reset(voice)
	screen.free()


func test_end_turn_with_no_audio_files_does_not_wait() -> void:
	var game := GameState.new_game(7, true)
	var screen := _open_screen(game)
	var voice := _voice_with_test_audio(screen)
	# Silences the opening line and takes every audio file away.
	VoiceTestAudio.reset(voice)
	screen.get_node("%EndTurnButton").pressed.emit()
	screen.get_node("%EndTurnButton").pressed.emit()
	assert_eq(game.turn, 3, "both turns ended at once")
	screen.free()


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
