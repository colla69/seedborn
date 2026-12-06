extends "res://tests/test_case.gd"

const VoicePanel := preload("res://src/game/voice_panel.gd")
const VoicePlayer := preload("res://src/audio/voice_player.gd")
const VoiceSettings := preload("res://src/audio/voice_settings.gd")
const FakeSpeaker := preload("res://tests/audio/fake_speaker.gd")

const SETTINGS_PATH := "user://test_voice_panel_settings.cfg"


func test_the_panel_sends_its_changes_to_the_player() -> void:
	var setup := _open()
	var panel: Control = setup[0]
	var player: Node = setup[1]
	(panel.find_child("SpeedSlider", true, false) as HSlider).value = 1.25
	var toggle := panel.find_child("VoiceToggle", true, false) as Button
	toggle.button_pressed = false
	assert_eq(player.settings.speed, 1.25, "speed")
	assert_true(not player.settings.enabled, "off")
	assert_eq(toggle.text, "Off")
	assert_eq((panel.find_child("SpeedLabel", true, false) as Label).text, "Speed: 1.25×")
	panel.free()
	player.free()


func test_the_voice_list_starts_with_default_and_a_pick_is_saved() -> void:
	var setup := _open()
	var panel: Control = setup[0]
	var player: Node = setup[1]
	var list := panel.find_child("VoiceList", true, false) as OptionButton
	assert_eq(list.item_count, 3, "Default and two voices")
	assert_eq(list.get_item_text(0), "Default")
	assert_eq(list.get_item_text(2), "Second")
	assert_eq(list.selected, 0, "Default is picked at first")
	list.select(2)
	list.item_selected.emit(2)
	assert_eq(player.settings.voice, "second", "picked")
	assert_eq(VoiceSettings.load_from(SETTINGS_PATH).voice, "second", "saved")
	list.select(0)
	list.item_selected.emit(0)
	assert_eq(player.settings.voice, VoiceSettings.DEFAULT_VOICE, "back to Default")
	panel.free()
	player.free()


func test_a_saved_voice_shows_as_picked_and_one_no_longer_listed_as_default() -> void:
	var setup := _open()
	var panel: Control = setup[0]
	var player: Node = setup[1]
	var list := panel.find_child("VoiceList", true, false) as OptionButton
	player.settings.voice = "second"
	panel.open(player)
	assert_eq(list.selected, 2, "the saved voice")
	player.settings.voice = "gone"
	panel.open(player)
	assert_eq(list.selected, 0, "Default")
	panel.free()
	player.free()


func test_the_play_button_speaks_the_sample_in_the_chosen_voice() -> void:
	var setup := _open()
	var panel: Control = setup[0]
	var player: Node = setup[1]
	var list := panel.find_child("VoiceList", true, false) as OptionButton
	list.select(2)
	list.item_selected.emit(2)
	var speaker: Node = player.speaker
	speaker.finish()
	(panel.find_child("PlayButton", true, false) as Button).pressed.emit()
	assert_eq(speaker.spoken.size(), 2, "the pick, then Play")
	assert_eq(speaker.spoken[1][0]["text"], VoicePlayer.SAMPLE_TEXT)
	assert_eq(speaker.voice, "second", "in the chosen voice")
	panel.free()
	player.free()


## [panel, player], the panel open on a player with two made-up voices.
func _open() -> Array:
	DirAccess.remove_absolute(SETTINGS_PATH)
	var player: Node = VoicePlayer.new()
	player.settings_path = SETTINGS_PATH
	var speaker: Node = FakeSpeaker.new()
	var voices: Array[Dictionary] = [
		{"id": "first", "name": "First"}, {"id": "second", "name": "Second"}
	]
	speaker.voices = voices
	player.speaker = speaker
	var panel: Control = VoicePanel.new()
	var root := (Engine.get_main_loop() as SceneTree).root
	root.add_child(player)
	root.add_child(panel)
	panel.open(player)
	return [panel, player]
