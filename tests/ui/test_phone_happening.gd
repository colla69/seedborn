## The answer page of "What's happening?" as a phone shows it. It lives beside
## test_phone_screens.gd, which is at its limit of lines.
extends "res://tests/test_case.gd"

const Phone := preload("res://tests/ui/phone.gd")
const GameState := preload("res://src/game/game_state.gd")
const MapScreenScene := preload("res://src/game/map_screen.tscn")
const MapClock := preload("res://tests/game/map_clock.gd")

const SEEDS := 6


## The answer after a turn, on each seed's first held region, at its top and its end: it
## fits 720 x 1280, scrolls only up and down, and ‹ and its two buttons are tall enough.
func test_the_answer_page_fits_a_phone() -> void:
	var checked := 0
	for seed_value: int in range(SEEDS) + [42]:
		var game := GameState.new_game(seed_value, seed_value % 2 == 0)
		game.evolution_points = 100
		var phone := Phone.open(
			MapScreenScene, func(screen: Control) -> void: screen.start_with(game)
		)
		var screen := Phone.screen_of(phone)
		MapClock.run_skip(screen)
		if not game.populations.is_empty():
			checked += 1
			await _expect_answer_fits(phone, screen, game.populations.keys()[0])
		phone.free()
	assert_true(checked >= SEEDS, "seeds checked: %d" % checked)


func _expect_answer_fits(phone: SubViewport, screen: Control, region_id: int) -> void:
	screen.get_node("%HintButton").pressed.emit()
	var panel: Control = screen.get_node("HintPanel")
	panel.show_answer(region_id)
	var scroll: ScrollContainer = panel.find_child("AnswerScroll", true, false)
	assert_true(scroll.visible, "the answer shows")
	for button_name: String in ["BackButton", "ShowOnMapButton", "OpenTreeButton"]:
		var button: Control = panel.find_child(button_name, true, false)
		assert_true(button.is_visible_in_tree(), button_name)
	await Phone.lay_out()
	for end: String in ["top", "bottom"]:
		if end == "bottom":
			scroll.scroll_vertical = int(scroll.get_v_scroll_bar().max_value)
			await Phone.lay_out()
		var found := Phone.problems(phone)
		assert_true(found.is_empty(), "%s: %s" % [end, "; ".join(found.slice(0, 3))])
