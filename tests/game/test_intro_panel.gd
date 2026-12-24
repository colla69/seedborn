extends "res://tests/test_case.gd"

const MapScreenScene := preload("res://src/game/map_screen.tscn")
const GameState := preload("res://src/game/game_state.gd")
const IntroPanel := preload("res://src/game/intro_panel.gd")
const MapScreen := preload("res://src/game/map_screen.gd")
const HexBoard := preload("res://src/game/hex_board.gd")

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
	assert_true(text.to_lower().contains("time runs on its own"), text)
	assert_true(not text.to_lower().contains("skip"), text)
	assert_true(not text.contains("{"), text)
	intro.free()


func test_on_the_three_trees_the_evolving_page_tells_the_three_trees_in_four_sentences() -> void:
	var texts: Array[String] = []
	for three_trees: bool in [false, true]:
		var intro: Control = IntroPanel.new()
		intro.settings_path = SETTINGS_PATH
		intro.three_trees = three_trees
		intro.open()
		while (
			intro.page + 1 < IntroPanel.PAGES.size()
			and IntroPanel.PAGES[intro.page]["title"] != "Evolving"
		):
			intro._on_next_pressed()
		texts.append((intro.find_child("IntroText", true, false) as Label).text)
		intro.free()
	assert_true(texts[0].contains("skill tree"), "the old tree keeps its text")
	assert_true(texts[1].contains("three trees"), texts[1])
	assert_true(not texts[1].contains("skill tree"), texts[1])
	assert_true(IntroPanel.THREE_TREES_TEXT.split(". ").size() <= 4, "at most four sentences")


## The tutorial names the buttons the map screen shows, so a renamed button shows here.
func test_the_intro_names_every_mood_and_speed_button_of_the_map() -> void:
	var text := _all_text()
	for mood: Dictionary in MapScreen.MOOD_BUTTONS.values():
		assert_true(text.contains(mood["text"]), "names the mood %s" % mood["text"])
	for speed: Dictionary in MapScreen.SPEED_BUTTONS.values():
		if speed["text"] != "Pause":
			assert_true(text.contains(speed["text"]), "names the speed %s" % speed["text"])


## The start biome is open and time runs on a clock: no page may say otherwise again.
func test_the_intro_speaks_of_no_turns_and_no_closed_home() -> void:
	var turn := RegEx.create_from_string("(?i)\\bturns?\\b")
	for page: Dictionary in IntroPanel.PAGES:
		var text: String = page["text"]
		assert_true(turn.search(text) == null, "%s speaks of turns" % page["title"])
		var closed_home: bool = (
			text.to_lower().contains("closed") and text.contains("every land around it")
		)
		assert_true(not closed_home, "%s says home is closed in" % page["title"])


func test_every_hex_of_the_intro_shows_a_mark_of_the_map_guide() -> void:
	var ids: Array[String] = []
	for mark: Dictionary in HexBoard.MARKS:
		ids.append(mark["id"])
	for page: Dictionary in IntroPanel.PAGES:
		for hex: Dictionary in page["hexes"]:
			assert_true(ids.has(hex["mark"]), "%s is in HexBoard.MARKS" % hex["mark"])


static func _all_text() -> String:
	var text := ""
	for page: Dictionary in IntroPanel.PAGES:
		text += page["text"] + "\n"
	return text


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
