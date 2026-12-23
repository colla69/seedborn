## The map screen's top bar with its four icon buttons, and the Hints popup, on a phone.
## test_phone_screens.gd has the rest of the screens; it is at gdlint's length limit.
extends "res://tests/test_case.gd"

const Phone := preload("res://tests/ui/phone.gd")
const GameState := preload("res://src/game/game_state.gd")
const MapScreenScene := preload("res://src/game/map_screen.tscn")
const MapClock := preload("res://tests/game/map_clock.gd")
const FindSpeciesButton := preload("res://src/game/find_species_button.gd")
const LONG_SURVIVAL := "Life: 1,234,567 in 123 regions -1,234,567"


## The four icon buttons stand in a column on the right edge, and the values panel fills
## the top from the left margin to the rail, the gap of %Top between them.
func test_four_rail_buttons_stand_right_of_the_values() -> void:
	var phone := _map_after_a_turn()
	await Phone.lay_out()
	var screen := Phone.screen_of(phone)
	var icons: Array[Node] = screen.get_node("%Rail").get_children()
	assert_eq(icons.size(), 4, "four icon buttons")
	var column_x: float = (icons[0] as Control).get_global_rect().position.x
	for icon: Control in icons:
		var rect := icon.get_global_rect()
		assert_true(icon.visible, icon.name)
		assert_eq(rect.position.x, column_x, "%s in the column" % icon.name)
		assert_true(rect.end.x <= Phone.SIZE.x + Phone.SLACK, "%s on the screen" % icon.name)
	_assert_the_values_fill_the_top(screen, "short text")
	(screen.get_node("%TopBar/%Survival") as Label).text = LONG_SURVIVAL
	await Phone.lay_out()
	_assert_the_values_fill_the_top(screen, "long text")
	assert_eq(Phone.problems(phone), [] as Array[String])
	phone.free()


## The year at the left end of the values, the points at the right end.
func test_the_year_stands_left_and_the_points_right() -> void:
	var phone := _map_after_a_turn()
	await Phone.lay_out()
	var screen := Phone.screen_of(phone)
	var values := (screen.get_node("%TopBar/%Values") as Control).get_global_rect()
	var year := (screen.get_node("%TopBar/%Turn") as Control).get_parent() as Control
	var points := (screen.get_node("%TopBar/%Points") as Control).get_parent() as Control
	assert_eq(roundi(year.get_global_rect().position.x), roundi(values.position.x), "year left")
	assert_eq(roundi(points.get_global_rect().end.x), roundi(values.end.x), "points right")
	phone.free()


func _assert_the_values_fill_the_top(screen: Control, label: String) -> void:
	var values := (screen.get_node("%ValuesPanel") as Control).get_global_rect()
	var rail := (screen.get_node("%Rail") as Control).get_global_rect()
	var margin: int = (screen.get_node("Margin") as Control).get_theme_constant("margin_left")
	var gap: int = (screen.get_node("%Top") as Control).get_theme_constant("separation")
	assert_eq(roundi(values.position.x), margin, "%s: from the left margin" % label)
	assert_eq(roundi(values.end.x), roundi(rail.position.x) - gap, "%s: up to the rail" % label)
	assert_eq(roundi(values.size.y), FindSpeciesButton.SIDE, "%s: as tall as a button" % label)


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
