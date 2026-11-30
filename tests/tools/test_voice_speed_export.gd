extends "res://tests/test_case.gd"

# A release web build refuses a scene path on its command line, so the voice speed
# test export can start its scene only as the main scene, through a feature tag.

const SCENE := "res://tools/voice_speed/voice_speed_test.tscn"
const FEATURE := "voice_speed_test"


func test_the_voice_speed_preset_starts_the_test_scene() -> void:
	var presets := _presets()
	var section := _section_named(presets, "Voice speed test (web)")
	assert_true(section != "", "no voice speed preset")
	var features: String = presets.get_value(section, "custom_features", "")
	assert_true(FEATURE in features.split(","), "preset features: '%s'" % features)
	var main_scene: String = _main_scene_for(FEATURE)
	assert_eq(main_scene, SCENE)


func test_the_game_presets_keep_the_game_scene() -> void:
	var presets := _presets()
	for name: String in ["Web", "Android"]:
		var section := _section_named(presets, name)
		assert_true(section != "", "no %s preset" % name)
		var features: String = presets.get_value(section, "custom_features", "")
		assert_true(not (FEATURE in features.split(",")), "%s has feature %s" % [name, FEATURE])


func _presets() -> ConfigFile:
	var presets := ConfigFile.new()
	assert_eq(presets.load("res://export_presets.cfg"), OK)
	return presets


func _section_named(presets: ConfigFile, name: String) -> String:
	for section: String in presets.get_sections():
		if presets.get_value(section, "name", "") == name:
			return section
	return ""


func _main_scene_for(feature: String) -> String:
	var project := ConfigFile.new()
	assert_eq(project.load("res://project.godot"), OK)
	return project.get_value("application", "run/main_scene.%s" % feature, "")
