extends "res://tests/test_case.gd"

const VoicePlayer := preload("res://src/audio/voice_player.gd")
const VoiceLines := preload("res://src/audio/voice_lines.gd")
const VoiceSettings := preload("res://src/audio/voice_settings.gd")
const FakeSpeaker := preload("res://tests/audio/fake_speaker.gd")
const VoiceTestAudio := preload("res://tests/audio/voice_test_audio.gd")
const GameState := preload("res://src/game/game_state.gd")
const OfferMutation := preload("res://tests/game/offer_mutation.gd")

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


## Back from the tree, the map shows the story and the mutation's line again: the voice
## said both already and says neither twice.
func test_a_story_and_a_mutation_shown_again_are_not_said_twice() -> void:
	var setup := _player()
	var player: Node = setup[0]
	var speaker: Node = setup[1]
	# Old tree: goes with its code
	var game := GameState.new_game(42, true, false)
	game.stay()
	game.end_turn()
	OfferMutation.offer(game)
	for shown: int in 2:
		player.say(game.last_story)
		player.say(game.mutation.told)
	while speaker.speaking:
		speaker.finish()
	assert_eq(speaker.spoken.size(), game.last_story.size() + 1)
	assert_eq(speaker.spoken[-1][0]["text"], game.mutation.told[0]["spoken"])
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


func test_lines_with_audio_hold_the_game_until_the_last_one_ends() -> void:
	var setup := _player()
	var player: Node = setup[0]
	var speaker: Node = setup[1]
	VoiceTestAudio.give_every_line_audio(player)
	var quiet := [0]
	player.quiet.connect(func() -> void: quiet[0] += 1)
	var game := GameState.new_game(7, true)
	var lines := 0
	for turn: int in 2:
		game.end_turn()
		lines += game.last_story.size()
		player.say(game.last_story)
	assert_true(lines >= 2, "two lines or more")
	assert_eq(speaker.spoken[0][0]["audio"], VoiceTestAudio.PATH, "the speaker got the file")
	for line: int in lines - 1:
		speaker.finish()
		assert_true(player.holds_game(), "line %d ended, the rest still holds" % line)
	assert_eq(quiet[0], 0, "not quiet while lines remain")
	speaker.finish()
	assert_true(not player.holds_game(), "free after the last line")
	assert_eq(quiet[0], 1, "quiet once the last line ended")
	player.free()


func test_skip_rest_stops_the_voice_and_lets_the_game_go_on() -> void:
	var setup := _player()
	var player: Node = setup[0]
	var speaker: Node = setup[1]
	VoiceTestAudio.give_every_line_audio(player)
	var quiet := [0]
	player.quiet.connect(func() -> void: quiet[0] += 1)
	var game := GameState.new_game(7, true)
	game.end_turn()
	player.say(game.last_story)
	player.skip_rest()
	assert_eq(speaker.stops, 1, "the line was stopped")
	assert_true(not player.holds_game(), "free")
	assert_eq(player.waiting_lines(), 0, "the rest was dropped")
	assert_eq(quiet[0], 1, "quiet")
	player.free()


func test_fade_out_fades_the_line_and_drops_the_rest() -> void:
	var setup := _player()
	var player: Node = setup[0]
	var speaker: Node = setup[1]
	VoiceTestAudio.give_every_line_audio(player)
	var game := GameState.new_game(7, true)
	game.end_turn()
	player.say(game.last_story)
	player.fade_out()
	assert_eq(speaker.fades, 1, "the line fades")
	assert_true(not speaker.speaking, "silent")
	assert_eq(player.waiting_lines(), 0, "the rest was dropped")
	assert_true(not player.holds_game(), "free")
	player.free()


func test_lines_without_audio_never_hold_the_game() -> void:
	var setup := _player()
	var player: Node = setup[0]
	VoiceTestAudio.take_away_audio(player)
	var game := GameState.new_game(7, true)
	game.end_turn()
	player.say(game.last_story)
	assert_true(setup[1].speaking, "the line is read without a file")
	assert_true(not player.holds_game())
	player.free()


func test_a_speed_outside_the_range_is_clamped() -> void:
	var settings := VoiceSettings.load_from(SETTINGS_PATH)
	settings.speed = 3.0
	assert_eq(settings.speed, VoiceSettings.MAX_SPEED)
	settings.speed = 0.5
	assert_eq(settings.speed, VoiceSettings.MIN_SPEED)


func test_a_saved_voice_loads_again_and_a_file_without_one_gives_default() -> void:
	DirAccess.remove_absolute(SETTINGS_PATH)
	var old := ConfigFile.new()
	old.set_value(VoiceSettings.SECTION, "speed", 1.25)
	old.save(SETTINGS_PATH)
	var settings := VoiceSettings.load_from(SETTINGS_PATH)
	assert_eq(settings.voice, VoiceSettings.DEFAULT_VOICE, "no voice saved")
	settings.voice = "made-up-voice"
	settings.save()
	assert_eq(VoiceSettings.load_from(SETTINGS_PATH).voice, "made-up-voice")
	DirAccess.remove_absolute(SETTINGS_PATH)


func test_a_picked_voice_is_saved_set_on_the_speaker_and_speaks_a_sample() -> void:
	var setup := _player()
	var player: Node = setup[0]
	var speaker: Node = setup[1]
	player.set_voice("made-up-voice")
	assert_eq(speaker.voice, "made-up-voice", "the speaker")
	assert_eq(VoiceSettings.load_from(SETTINGS_PATH).voice, "made-up-voice", "saved")
	assert_eq(speaker.spoken.size(), 1, "a sample")
	assert_eq(speaker.spoken[0][0]["text"], player.SAMPLE_TEXT)
	assert_true(not player.holds_game(), "the sample does not hold the game")
	player.free()
	var again: Node = _player(false)[0]
	assert_eq(again.speaker.voice, "made-up-voice", "set again after a restart")
	again.free()


func test_the_first_tap_unlocks_speech_once_before_any_line() -> void:
	var setup := _player()
	var player: Node = setup[0]
	var speaker: Node = setup[1]
	var root := (Engine.get_main_loop() as SceneTree).root
	var press := InputEventScreenTouch.new()
	press.pressed = true
	root.push_input(press)
	assert_eq(speaker.unlocks, 0, "a touch counts as a tap when it ends, as on the web")
	var release := InputEventScreenTouch.new()
	root.push_input(release)
	assert_eq(speaker.unlocks, 1, "the first tap unlocks")
	assert_eq(speaker.lines_before_unlock, 0, "before any line")
	var game := GameState.new_game(7, true)
	game.end_turn()
	player.say(game.last_story)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	root.push_input(click)
	click.pressed = false
	root.push_input(click)
	root.push_input(release)
	assert_eq(speaker.unlocks, 1, "only once")
	player.free()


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
