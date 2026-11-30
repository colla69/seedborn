extends "res://tests/test_case.gd"

const VoicePlayer := preload("res://src/audio/voice_player.gd")
const VoiceLines := preload("res://src/audio/voice_lines.gd")
const VoiceSettings := preload("res://src/audio/voice_settings.gd")
const FakeSpeaker := preload("res://tests/audio/fake_speaker.gd")
const GameState := preload("res://src/game/game_state.gd")

const SETTINGS_PATH := "user://test_voice_player_settings.cfg"


func test_three_turns_ended_while_speaking_keep_their_order_and_cut_nothing() -> void:
	var setup := _player()
	var player: Node = setup[0]
	var speaker: Node = setup[1]
	var game := GameState.new_game(7, true)
	var expected: Array[String] = []
	for turn: int in 3:
		game.end_turn()
		for beat: Dictionary in game.last_story:
			expected.append(VoiceLines.id_of(beat))
		player.say(game.last_story)
	assert_true(expected.size() >= 3, "three turns told at least three lines")
	assert_eq(speaker.spoken.size(), 1, "one line speaks; the others wait")
	while speaker.speaking:
		speaker.finish()
	var ids: Array[String] = []
	for entry: Array in speaker.spoken:
		ids.append(entry[0]["id"])
	assert_eq(ids, expected, "every line, in the order told")
	assert_eq(speaker.stops, 0, "no line was cut")
	assert_true(not player.is_speaking(), "done")
	player.free()


func test_the_same_story_shown_again_is_not_said_twice() -> void:
	var setup := _player()
	var player: Node = setup[0]
	var speaker: Node = setup[1]
	var game := GameState.new_game(7, true)
	game.end_turn()
	player.say(game.last_story)
	player.say(game.last_story)
	while speaker.speaking:
		speaker.finish()
	assert_eq(speaker.spoken.size(), game.last_story.size())
	player.free()


func test_the_speed_setting_reaches_the_speaker_and_survives_a_restart() -> void:
	var setup := _player()
	var player: Node = setup[0]
	var speaker: Node = setup[1]
	player.set_speed(1.25)
	var game := GameState.new_game(7, true)
	game.end_turn()
	player.say(game.last_story)
	assert_eq(speaker.spoken[0][1], 1.25, "the speaker got the speed")
	player.free()
	var restarted: Node = _player(false)[0]
	assert_eq(restarted.settings.speed, 1.25, "the speed after a restart")
	restarted.free()


func test_the_voice_turned_off_stays_off_after_a_restart_and_says_nothing() -> void:
	var player: Node = _player()[0]
	player.set_enabled(false)
	player.free()
	var setup := _player(false)
	var restarted: Node = setup[0]
	var game := GameState.new_game(7, true)
	game.end_turn()
	restarted.say(game.last_story)
	assert_true(not restarted.settings.enabled, "off after a restart")
	assert_eq(setup[1].spoken.size(), 0, "nothing said")
	restarted.free()


func test_a_speed_outside_the_range_is_clamped() -> void:
	var settings := VoiceSettings.load_from(SETTINGS_PATH)
	settings.speed = 3.0
	assert_eq(settings.speed, VoiceSettings.MAX_SPEED)
	settings.speed = 0.5
	assert_eq(settings.speed, VoiceSettings.MIN_SPEED)


## [player, speaker], the player in the tree. fresh deletes the saved settings first.
func _player(fresh: bool = true) -> Array:
	if fresh:
		DirAccess.remove_absolute(SETTINGS_PATH)
	var player: Node = VoicePlayer.new()
	var speaker: Node = FakeSpeaker.new()
	player.settings_path = SETTINGS_PATH
	player.speaker = speaker
	(Engine.get_main_loop() as SceneTree).root.add_child(player)
	return [player, speaker]
