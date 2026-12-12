## The map screen's top bar holds the values, Stats, History, Globe, Map guide and a burger
## button. The burger opens a menu with Tutorial, Voice and Debug, so the values keep the room.
extends "res://tests/test_case.gd"

const Phone := preload("res://tests/ui/phone.gd")
const GameState := preload("res://src/game/game_state.gd")
const MapScreenScene := preload("res://src/game/map_screen.tscn")


func test_the_top_bar_holds_the_stats_hints_history_globe_map_guide_and_the_burger() -> void:
	var phone := _open()
	await Phone.lay_out()
	var bar := Phone.screen_of(phone).get_node("Margin/Column/TopBar")
	var names: Array[String] = []
	for child: Node in bar.get_children():
		names.append(child.name)
	var expected: Array[String] = [
		"Values",
		"StatsButton",
		"HintButton",
		"HistoryButton",
		"GlobeButton",
		"LegendButton",
		"BurgerButton",
	]
	assert_eq(names, expected)
	phone.free()


func test_a_tap_on_the_burger_opens_the_menu_and_a_second_tap_closes_it() -> void:
	var phone := _open()
	await Phone.lay_out()
	var screen := Phone.screen_of(phone)
	var menu: Control = screen.get_node("%BurgerMenu")
	_tap_on(phone, screen.get_node("%BurgerButton"))
	await Phone.lay_out()
	assert_true(menu.visible, "the menu opens")
	_tap_on(phone, screen.get_node("%BurgerButton"))
	assert_true(not menu.visible, "a second tap closes it")
	phone.free()


func test_a_tap_outside_the_open_menu_closes_it() -> void:
	var phone := _open()
	await Phone.lay_out()
	var screen := Phone.screen_of(phone)
	var menu: Control = screen.get_node("%BurgerMenu")
	_tap_on(phone, screen.get_node("%BurgerButton"))
	await Phone.lay_out()
	_tap_on(phone, screen.get_node("%TopBar/%Turn"))
	assert_true(not menu.visible, "a tap on the stats closes the menu")
	phone.free()


func test_the_tutorial_entry_replays_the_intro_and_closes_the_menu() -> void:
	var phone := _open()
	var screen := await _open_menu(phone)
	_tap_on(phone, screen.get_node("%IntroButton"))
	assert_true(screen.get_node("IntroPanel").visible, "the intro opens")
	assert_true(not screen.get_node("%BurgerMenu").visible, "the menu closes")
	phone.free()


## The Species sheet moved to the bar's Stats button.
func test_the_menu_has_no_species_entry() -> void:
	var phone := _open()
	assert_true(not Phone.screen_of(phone).has_node("%SpeciesButton"), "no Species entry")
	phone.free()


func test_the_voice_entry_opens_the_voice_panel_and_closes_the_menu() -> void:
	var phone := _open()
	var screen := await _open_menu(phone)
	_tap_on(phone, screen.get_node("%VoiceButton"))
	assert_true(screen.get_node("VoicePanel").visible, "the voice panel opens")
	assert_true(not screen.get_node("%BurgerMenu").visible, "the menu closes")
	phone.free()


func test_the_debug_entry_opens_the_debug_screen_and_closes_the_menu() -> void:
	var phone := _open()
	var screen := await _open_menu(phone)
	_tap_on(phone, screen.get_node("%DebugButton"))
	assert_true(phone.has_node("Main"), "the debug screen opens")
	assert_true(not screen.get_node("%BurgerMenu").visible, "the menu closes")
	phone.free()


func test_each_entry_shows_its_icon_and_its_name() -> void:
	var phone := _open()
	var screen := Phone.screen_of(phone)
	for entry: String in ["%IntroButton", "%VoiceButton", "%DebugButton"]:
		var button: Button = screen.get_node(entry)
		assert_true(button.icon != null and button.text != "", "%s has icon and name" % entry)
	phone.free()


func _open() -> SubViewport:
	var game := GameState.new_game(42, true)
	var phone := Phone.open(MapScreenScene, func(screen: Control) -> void: screen.start_with(game))
	# Seed 42 opens on a choice, whose popup takes every tap until it is answered.
	Phone.screen_of(phone).get_node("%StayButton").pressed.emit()
	return phone


func _open_menu(phone: SubViewport) -> Control:
	await Phone.lay_out()
	var screen := Phone.screen_of(phone)
	_tap_on(phone, screen.get_node("%BurgerButton"))
	await Phone.lay_out()
	assert_true(screen.get_node("%BurgerMenu").visible, "the menu opens")
	return screen


static func _tap_on(phone: SubViewport, control: Control) -> void:
	var at := control.get_global_rect().get_center()
	for pressed: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.position = at
		click.global_position = at
		click.pressed = pressed
		phone.push_input(click, true)
