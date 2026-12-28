## The picture of the creature on top of the Species sheet, on a phone. The rest of the
## sheet's fit is in test_phone_screens.gd, which has no room left under the line limit.
extends "res://tests/test_case.gd"

const Phone := preload("res://tests/ui/phone.gd")
const DragInput := preload("res://tests/ui/drag_input.gd")
const GameState := preload("res://src/game/game_state.gd")
const MapScreenScene := preload("res://src/game/map_screen.tscn")
const PartTreeScene := preload("res://src/game/part_tree_screen.tscn")
const FullScreenSheet := preload("res://src/ui/full_screen_sheet.gd")
const SpeciesSheet := preload("res://src/game/species_sheet.gd")


## The picture is as wide as the list and 360 px high, the sheet scrolls only up and down,
## and a drag that starts on the picture scrolls it.
func test_the_picture_spans_the_list_and_a_drag_on_it_scrolls_the_sheet() -> void:
	var game := GameState.new_game(42, true)
	var phone := Phone.open(MapScreenScene, func(screen: Control) -> void: screen.start_with(game))
	await Phone.lay_out()
	var screen := Phone.screen_of(phone)
	screen.get_node("%TopBar").stats_pressed.emit()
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
	var full: Control = screen.find_child("CreatureFullView", true, false)
	assert_true(not full.visible, "a drag does not open the creature full screen")
	# The first drag scrolled the picture away: back to the top, once its glide has ended.
	await screen.get_tree().create_timer(1.0).timeout
	scroll.scroll_vertical = 0
	await Phone.lay_out()
	start = picture.get_global_rect().get_center()
	await _drag_out_and_back(phone, start, Vector2(0, -200))
	assert_true(not full.visible, "nor does a drag that comes back to where it went down")
	phone.free()


## A finger that goes out by away, step by step, and lifts where it went down.
func _drag_out_and_back(phone: SubViewport, start: Vector2, away: Vector2) -> void:
	_touch(phone, start, true)
	var path: Array[Vector2] = []
	for step: int in range(1, DragInput.STEPS + 1):
		path.append(start + away * step / DragInput.STEPS)
	var back := path.duplicate()
	back.reverse()
	path.append_array(back.slice(1))
	path.append(start)
	var last := start
	for at: Vector2 in path:
		var drag := InputEventScreenDrag.new()
		drag.index = DragInput.FINGER
		drag.position = at
		drag.relative = at - last
		drag.velocity = (at - last) / DragInput.STEP_SECONDS
		phone.push_input(drag, true)
		var motion := InputEventMouseMotion.new()
		motion.device = InputEvent.DEVICE_ID_EMULATION
		motion.button_mask = MOUSE_BUTTON_MASK_LEFT
		motion.position = at
		motion.global_position = at
		motion.relative = at - last
		phone.push_input(motion, true)
		last = at
		await phone.get_tree().process_frame
	_touch(phone, start, false)


func _touch(phone: SubViewport, at: Vector2, pressed: bool) -> void:
	var touch := InputEventScreenTouch.new()
	touch.index = DragInput.FINGER
	touch.position = at
	touch.pressed = pressed
	phone.push_input(touch, true)
	var click := InputEventMouseButton.new()
	click.device = InputEvent.DEVICE_ID_EMULATION
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = at
	click.global_position = at
	click.pressed = pressed
	phone.push_input(click, true)


## A tap on the picture opens the creature over the whole screen and holds the clock. The X
## leads back to the sheet, scrolled where it was, and the clock runs again.
func test_a_tap_on_the_picture_opens_it_full_screen_and_the_x_leads_back() -> void:
	var game := GameState.new_game(42, true)
	var phone := Phone.open(MapScreenScene, func(screen: Control) -> void: screen.start_with(game))
	await Phone.lay_out()
	var screen := Phone.screen_of(phone)
	# Seed 42 opens on a choice, which holds the clock until it is answered.
	screen.get_node("%StayButton").pressed.emit()
	screen.get_node("%TopBar").stats_pressed.emit()
	await screen.get_tree().create_timer(FullScreenSheet.FADE_SECONDS + 0.1).timeout
	await Phone.lay_out()
	var scroll: ScrollContainer = screen.find_child("SpeciesScroll", true, false)
	scroll.scroll_vertical = 40
	await Phone.lay_out()
	var runs_before: bool = screen.clock_runs()
	assert_true(runs_before, "the clock runs while the sheet is open")
	var picture: Control = scroll.get_child(0).get_node("Creature")
	var at := picture.get_global_rect().get_center()
	await DragInput.drag(at, at, DragInput.FINGER, phone)
	var full: Control = screen.find_child("CreatureFullView", true, false)
	assert_true(full.is_visible_in_tree(), "the tap opened it")
	assert_true(not screen.clock_runs(), "the clock stands still")
	await screen.get_tree().create_timer(FullScreenSheet.FADE_SECONDS + 0.1).timeout
	await Phone.lay_out()
	assert_eq(full.get_global_rect(), Rect2(Vector2.ZERO, Vector2(Phone.SIZE)), "fills the screen")
	var close: Button = full.get_node("CreatureCloseButton")
	var x := close.get_global_rect().get_center()
	await DragInput.drag(x, x, DragInput.FINGER, phone)
	assert_true(not full.visible, "the X closed it")
	assert_true(screen.find_child("SpeciesSheet", true, false).visible, "back on the sheet")
	assert_eq(scroll.scroll_vertical, 40, "scrolled where it was")
	assert_eq(screen.clock_runs(), runs_before, "the clock as before")
	phone.free()


## Every DragScroll under the creature reads each touch before it. One without a cover over
## it took the drag, scrolled its hidden content, and the creature never turned.
func test_a_drag_on_the_full_screen_creature_turns_it_on_the_map() -> void:
	var game := GameState.new_game(42, true)
	var phone := Phone.open(MapScreenScene, func(screen: Control) -> void: screen.start_with(game))
	await Phone.lay_out()
	var screen := Phone.screen_of(phone)
	screen.get_node("%StayButton").pressed.emit()
	# A tapped region fills the info box, which lies under the full view.
	screen.get_node("%Board").region_tapped.emit(game.populations.keys()[0])
	await Phone.lay_out()
	var info: ScrollContainer = screen.get_node("%InfoScroll")
	assert_true(info.size.y > 0.0, "the info box shows")
	await _assert_drags_turn_the_creature(phone, [info.get_global_rect().get_center()])
	phone.free()


func test_a_drag_on_the_full_screen_creature_turns_it_on_the_evolve_screen() -> void:
	var game := GameState.new_game(42, true)
	var phone := Phone.open(PartTreeScene, func(screen: Control) -> void: screen.start_with(game))
	await Phone.lay_out()
	var screen := Phone.screen_of(phone)
	var tiles: ScrollContainer = screen.get_node("%TileScroll")
	var gap: Control = screen.get_node("%Gap")
	var tab: String = screen.tab()
	var starts: Array[Vector2] = [
		tiles.get_global_rect().get_center(), gap.get_global_rect().get_center()
	]
	await _assert_drags_turn_the_creature(phone, starts)
	assert_eq(screen.tab(), tab, "a drag over the sheet changes no tab")
	phone.free()


## Opens the creature from the sheet with a tap, then drags from the middle of the screen
## and from each of also.
func _assert_drags_turn_the_creature(phone: SubViewport, also: Array[Vector2]) -> void:
	var screen := Phone.screen_of(phone)
	screen.get_node("%TopBar").stats_pressed.emit()
	await screen.get_tree().create_timer(FullScreenSheet.FADE_SECONDS + 0.1).timeout
	await Phone.lay_out()
	var scroll: ScrollContainer = screen.find_child("SpeciesScroll", true, false)
	var picture: Control = scroll.get_child(0).get_node("Creature")
	var at := picture.get_global_rect().get_center()
	await DragInput.drag(at, at, DragInput.FINGER, phone)
	var full: Control = screen.find_child("CreatureFullView", true, false)
	assert_true(full.is_visible_in_tree(), "the tap opened it")
	await screen.get_tree().create_timer(FullScreenSheet.FADE_SECONDS + 0.1).timeout
	var starts: Array[Vector2] = [Vector2(Phone.SIZE) / 2.0]
	starts.append_array(also)
	for start: Vector2 in starts:
		var before: Basis = full.turn()
		await DragInput.drag(start, start + Vector2(-200, -200), DragInput.FINGER, phone)
		assert_true(full.turn() != before, "a drag from %s turned the creature" % start)
	assert_eq(scroll.scroll_vertical, 0, "the sheet behind it stays")
