## The picture of the creature on top of the Species sheet, on a phone. The rest of the
## sheet's fit is in test_phone_screens.gd, which has no room left under the line limit.
extends "res://tests/test_case.gd"

const Phone := preload("res://tests/ui/phone.gd")
const DragInput := preload("res://tests/ui/drag_input.gd")
const GameState := preload("res://src/game/game_state.gd")
const MapScreenScene := preload("res://src/game/map_screen.tscn")
const FullScreenSheet := preload("res://src/ui/full_screen_sheet.gd")
const SpeciesSheet := preload("res://src/game/species_sheet.gd")


## The picture is as wide as the list and 360 px high, the sheet scrolls only up and down,
## and a drag that starts on the picture scrolls it.
func test_the_picture_spans_the_list_and_a_drag_on_it_scrolls_the_sheet() -> void:
	var game := GameState.new_game(42, true)
	var phone := Phone.open(MapScreenScene, func(screen: Control) -> void: screen.start_with(game))
	await Phone.lay_out()
	var screen := Phone.screen_of(phone)
	screen.get_node("%TopBar/%StatsButton").pressed.emit()
	await screen.get_tree().create_timer(FullScreenSheet.FADE_SECONDS + 0.1).timeout
	var scroll: ScrollContainer = screen.find_child("SpeciesScroll", true, false)
	var list: Control = scroll.get_child(0)
	var picture: Control = list.get_node("Creature")
	await Phone.lay_out()
	var shown := picture.get_global_rect()
	assert_eq(shown.size.x, list.get_global_rect().size.x, "as wide as the list")
	assert_eq(shown.size.y, float(SpeciesSheet.CREATURE_HEIGHT), "the picture's height")
	assert_eq(SpeciesSheet.CREATURE_HEIGHT, 360)
	assert_eq(scroll.horizontal_scroll_mode, ScrollContainer.SCROLL_MODE_DISABLED)
	assert_true(list.size.x <= scroll.size.x + Phone.SLACK, "nothing to pan sideways")
	assert_eq(scroll.scroll_vertical, 0, "the sheet starts at its top")
	var start := shown.get_center()
	await DragInput.drag(start, start + Vector2(0, -200), DragInput.FINGER, phone)
	await Phone.lay_out()
	assert_true(scroll.scroll_vertical > 0, "the drag on the picture scrolled the sheet")
	phone.free()
