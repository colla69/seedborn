extends "res://tests/test_case.gd"

const MapScreenScene := preload("res://src/game/map_screen.tscn")
const GameState := preload("res://src/game/game_state.gd")
const IntroPanel := preload("res://src/game/intro_panel.gd")

const SETTINGS_PATH := "user://test_intro_settings.cfg"


func test_the_intro_shows_on_a_first_start_and_not_on_the_second() -> void:
	_forget_settings()
	var first := _launch()
	var intro: Control = first.get_node("IntroPanel")
	assert_true(intro.visible, "shown on the first start")
	for page: int in IntroPanel.PAGES.size():
		assert_eq(intro.page, page)
		_press(intro, "IntroNextButton")
	assert_true(not intro.visible, "Next on the last page ends it")
	first.free()
	var second := _launch()
	assert_true(not second.get_node("IntroPanel").visible, "not shown on the second start")
	second.free()
	_forget_settings()


func test_skip_on_the_first_page_goes_straight_to_the_map_and_marks_the_intro_seen() -> void:
	_forget_settings()
	var screen := _launch()
	var intro: Control = screen.get_node("IntroPanel")
	assert_eq(intro.page, 0)
	_press(intro, "IntroSkipButton")
	assert_true(not intro.visible, "the map shows")
	assert_true(IntroPanel.was_seen(SETTINGS_PATH), "marked as seen")
	screen.free()
	_forget_settings()


func test_marking_the_intro_seen_keeps_the_voice_settings() -> void:
	_forget_settings()
	var file := ConfigFile.new()
	file.set_value("voice", "speed", 1.25)
	file.save(SETTINGS_PATH)
	IntroPanel.mark_seen(SETTINGS_PATH)
	file = ConfigFile.new()
	file.load(SETTINGS_PATH)
	assert_eq(file.get_value("voice", "speed"), 1.25)
	_forget_settings()


## A game another screen hands in, such as New game from the book, comes after the first.
func test_the_intro_does_not_show_on_a_game_handed_in() -> void:
	_forget_settings()
	var screen: Control = MapScreenScene.instantiate()
	screen.intro_settings_path = SETTINGS_PATH
	screen.start_with(GameState.new_game(42, true))
	_root().add_child(screen)
	assert_true(not screen.get_node("IntroPanel").visible)
	screen.free()


func test_the_intro_button_opens_the_intro_again_on_its_first_page() -> void:
	_forget_settings()
	IntroPanel.mark_seen(SETTINGS_PATH)
	var screen := _launch()
	var intro: Control = screen.get_node("IntroPanel")
	assert_true(not intro.visible, "seen before")
	screen.get_node("%IntroButton").pressed.emit()
	assert_true(intro.visible, "opened from the map")
	_press(intro, "IntroNextButton")
	_press(intro, "IntroSkipButton")
	screen.get_node("%IntroButton").pressed.emit()
	assert_eq(intro.page, 0, "starts again on the first page")
	screen.free()
	_forget_settings()


func test_the_first_page_tells_that_time_runs_and_speaks_of_no_skip() -> void:
	var intro: Control = IntroPanel.new()
	intro.settings_path = SETTINGS_PATH
	intro.open()
	var text: String = (intro.find_child("IntroText", true, false) as Label).text
	assert_true(text.contains("time runs on its own"), text)
	assert_true(not text.to_lower().contains("skip"), text)
	assert_true(not text.contains("{"), text)
	intro.free()


## The map screen as the app starts it, with no game handed in.
func _launch() -> Control:
	var screen: Control = MapScreenScene.instantiate()
	screen.intro_settings_path = SETTINGS_PATH
	_root().add_child(screen)
	return screen


static func _press(intro: Control, button: String) -> void:
	(intro.find_child(button, true, false) as Button).pressed.emit()


static func _root() -> Window:
	return (Engine.get_main_loop() as SceneTree).root


static func _forget_settings() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SETTINGS_PATH))
