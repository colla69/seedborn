## The map screen's top bar with its six icon buttons, and the Hints popup, on a phone.
## test_phone_screens.gd has the rest of the screens; it is at gdlint's length limit.
extends "res://tests/test_case.gd"

const Phone := preload("res://tests/ui/phone.gd")
const GameState := preload("res://src/game/game_state.gd")
const MapScreenScene := preload("res://src/game/map_screen.tscn")
const MapClock := preload("res://tests/game/map_clock.gd")


## The six icon buttons stand in a column on the right edge, the values panel top left is
## only as wide as its text and never reaches under the rail.
func test_six_rail_buttons_stand_right_of_the_values() -> void:
	var phone := _map_after_a_turn()
	await Phone.lay_out()
	var screen := Phone.screen_of(phone)
	var icons: Array[Node] = screen.get_node("%Rail").get_children()
	assert_eq(icons.size(), 6, "six icon buttons")
	var values: Rect2 = (screen.get_node("%ValuesPanel") as Control).get_global_rect()
	var column_x: float = (icons[0] as Control).get_global_rect().position.x
	for icon: Control in icons:
		var rect := icon.get_global_rect()
		assert_true(icon.visible, icon.name)
		assert_eq(rect.position.x, column_x, "%s in the column" % icon.name)
		assert_true(rect.position.x > values.end.x, "%s right of the values" % icon.name)
		assert_true(rect.end.x <= Phone.SIZE.x + Phone.SLACK, "%s on the screen" % icon.name)
	var text: float = (screen.get_node("%TopBar") as Control).get_combined_minimum_size().x
	assert_true(values.size.x <= text + 40.0, "the values panel is as wide as its text")
	assert_eq(Phone.problems(phone), [] as Array[String])
	phone.free()


## The Hints popup with the hints of seed 42 after a turn fits, at its top and its end.
func test_the_hints_popup_fits_a_phone() -> void:
	var phone := _map_after_a_turn()
	var screen := Phone.screen_of(phone)
	screen.get_node("%HintButton").pressed.emit()
	var panel: Control = screen.get_node("HintPanel")
	assert_true(panel.visible, "open")
	assert_true(panel.lines()[0] != panel.NOTHING, "a hint to show")
	var scroll: ScrollContainer = panel.find_child("HintScroll", true, false)
	await Phone.lay_out()
	for end: String in ["top", "bottom"]:
		if end == "bottom":
			scroll.scroll_vertical = int(scroll.get_v_scroll_bar().max_value)
			await Phone.lay_out()
		var found := Phone.problems(phone)
		assert_true(found.is_empty(), "%s: %s" % [end, "; ".join(found.slice(0, 3))])
	phone.free()


## Seed 42 on the map screen after its first turn, which has a hint.
func _map_after_a_turn() -> SubViewport:
	var game := GameState.new_game(42, true)
	var phone := Phone.open(MapScreenScene, func(screen: Control) -> void: screen.start_with(game))
	MapClock.run_skip(Phone.screen_of(phone))
	return phone
