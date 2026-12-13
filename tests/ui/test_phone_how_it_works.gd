## "How it works" on the What's happening? page, as a phone shows it. Beside
## test_phone_screens.gd, which is at the line limit lint allows.
extends "res://tests/test_case.gd"

const Phone := preload("res://tests/ui/phone.gd")
const GameState := preload("res://src/game/game_state.gd")
const MapScreenScene := preload("res://src/game/map_screen.tscn")

const SEEDS: Array[int] = [42, 3]


## With the longest answer, the first, open: nothing reaches past the screen at either end
## of the scroll, nothing scrolls sideways, and every button is tall enough to tap.
func test_how_it_works_with_an_answer_open_fits_a_phone() -> void:
	for seed_value: int in SEEDS:
		var game := GameState.new_game(seed_value, seed_value % 2 == 0)
		game.end_turn()
		var phone := Phone.open(
			MapScreenScene, func(screen: Control) -> void: screen.start_with(game)
		)
		await Phone.lay_out()
		var screen := Phone.screen_of(phone)
		screen.get_node("%HintButton").pressed.emit()
		var page: Control = screen.get_node("HintPanel")
		page.show_how_it_works_page()
		page.toggle_answer(page.questions()[0])
		var scroll: ScrollContainer = page.find_child("HowScroll", true, false)
		assert_eq(scroll.horizontal_scroll_mode, ScrollContainer.SCROLL_MODE_DISABLED)
		await Phone.lay_out()
		for end: String in ["top", "bottom"]:
			if end == "bottom":
				scroll.scroll_vertical = int(scroll.get_v_scroll_bar().max_value)
				await Phone.lay_out()
			var found := Phone.problems(phone)
			assert_true(
				found.is_empty(), "seed %d %s: %s" % [seed_value, end, "; ".join(found.slice(0, 3))]
			)
		var back: Button = page.find_child("HowBackButton", true, false)
		assert_true(back.is_visible_in_tree(), "‹ back shows")
		assert_true(back.size.y >= Phone.tap_height(back), "back is %d px high" % back.size.y)
		var last: Control = page.find_child("HowItWorks", true, false).get_children().back()
		assert_true(
			scroll.get_global_rect().grow(Phone.SLACK).encloses(last.get_global_rect()),
			"seed %d: the last question can be scrolled into view" % seed_value
		)
		phone.free()
