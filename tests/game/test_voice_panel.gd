extends "res://tests/test_case.gd"

const VoicePanel := preload("res://src/game/voice_panel.gd")
const VoicePlayer := preload("res://src/audio/voice_player.gd")
const FakeSpeaker := preload("res://tests/audio/fake_speaker.gd")

const SETTINGS_PATH := "user://test_voice_panel_settings.cfg"


func test_the_panel_sends_its_changes_to_the_player() -> void:
	DirAccess.remove_absolute(SETTINGS_PATH)
	var player: Node = VoicePlayer.new()
	player.settings_path = SETTINGS_PATH
	player.speaker = FakeSpeaker.new()
	var panel: Control = VoicePanel.new()
	var root := (Engine.get_main_loop() as SceneTree).root
	root.add_child(player)
	root.add_child(panel)
	panel.open(player)
	(panel.find_child("SpeedSlider", true, false) as HSlider).value = 1.25
	var toggle := panel.find_child("VoiceToggle", true, false) as Button
	toggle.button_pressed = false
	assert_eq(player.settings.speed, 1.25, "speed")
	assert_true(not player.settings.enabled, "off")
	assert_eq(toggle.text, "Off")
	assert_eq((panel.find_child("SpeedLabel", true, false) as Label).text, "Speed: 1.25×")
	panel.free()
	player.free()
