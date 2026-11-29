extends "res://tests/test_case.gd"

const MapScreenScene := preload("res://src/game/map_screen.tscn")
const GameState := preload("res://src/game/game_state.gd")
const HistoryPanel := preload("res://src/game/history_panel.gd")
const DragInput := preload("res://tests/ui/drag_input.gd")
const Phone := preload("res://tests/ui/phone.gd")

const START := 4
const NEIGHBOR := 3


func test_the_list_shows_the_newest_turn_first_under_headings() -> void:
	var game := GameState.new_game(42, true)
	game.end_turn()
	game.end_turn()
	var screen := await _open_history(game)
	var texts: Array[String] = []
	for row: Node in (
		screen.get_node("HistoryPanel").find_child("HistoryList", true, false).get_children()
	):
		texts.append(row.text)
	assert_eq(
		texts,
		[
			"Turn 2",
			"+3 EP: 3 base, 0 pressure",
			"Turn 1",
			"+3 EP: 3 base, 0 pressure",
			"Stayed for the Volcano",
			"Volcano announced: in 3 turns",
		]
	)
	screen.free()


func test_a_tap_on_a_region_entry_closes_the_panel_and_selects_the_region() -> void:
	var game := GameState.new_game(42, true)
	for turn: int in 3:
		game.end_turn()
	game.spread(START, NEIGHBOR)
	var screen := await _open_history(game)
	var panel: Control = screen.get_node("HistoryPanel")
	var entry := _button_with_text(panel, "Spread to Deep Caves: 20 went")
	DragInput.tap(entry.get_global_rect().get_center())
	assert_true(not panel.visible, "the panel closed")
	assert_eq(screen.get_node("%Board").selected, NEIGHBOR)
	screen.free()


## An empty region is shown, but a tap on a held neighbor then selects that neighbor and
## opens no menu, since the empty region was never selected.
func test_a_tap_on_an_empty_region_entry_highlights_it_without_selecting_it() -> void:
	var game := GameState.new_game(42, true)
	for turn: int in 3:
		game.end_turn()
	game.spread(START, NEIGHBOR)
	game.move(NEIGHBOR, START)
	var screen := await _open_history(game)
	var board: Control = screen.get_node("%Board")
	var entry := _button_with_text(screen.get_node("HistoryPanel"), "Left Deep Caves")
	DragInput.tap(entry.get_global_rect().get_center())
	assert_eq(board.selected, NEIGHBOR, "drawn as selected")
	board.region_tapped.emit(START)
	assert_eq(board.selected, START)
	assert_true(not screen.get_node("%ActionMenu").visible, "no menu on the held region")
	screen.free()


func test_close_closes_the_panel() -> void:
	var screen := await _open_history(GameState.new_game(42, true))
	var panel: Control = screen.get_node("HistoryPanel")
	var close: Button = panel.find_child("HistoryCloseButton", true, false)
	DragInput.tap(close.get_global_rect().get_center())
	assert_true(not panel.visible)
	screen.free()


func test_a_tap_beside_the_panel_closes_it() -> void:
	var screen := await _open_history(GameState.new_game(42, true))
	var panel: Control = screen.get_node("HistoryPanel")
	var sheet: Control = panel.get_node("Sheet")
	DragInput.tap(Vector2(sheet.get_global_rect().position.x / 2, panel.size.y / 2))
	assert_true(not panel.visible)
	screen.free()


func test_the_panel_covers_most_of_the_width_from_the_right() -> void:
	var game := GameState.new_game(42, true)
	var phone := Phone.open(MapScreenScene, func(screen: Control) -> void: screen.start_with(game))
	await Phone.lay_out()
	var screen := Phone.screen_of(phone)
	screen.get_node("%HistoryButton").pressed.emit()
	await screen.get_tree().create_timer(HistoryPanel.SLIDE_SECONDS + 0.1).timeout
	await Phone.lay_out()
	var panel: Control = screen.get_node("HistoryPanel")
	var sheet: Rect2 = panel.get_node("Sheet").get_global_rect()
	assert_eq(roundi(panel.size.x), Phone.SIZE.x)
	# The slide ends a fraction of a pixel off.
	assert_eq(roundi(sheet.end.x), Phone.SIZE.x)
	assert_eq(roundi(sheet.size.x), roundi(Phone.SIZE.x * HistoryPanel.WIDTH_SHARE))
	phone.free()


func test_a_drag_scrolls_the_list() -> void:
	var game := GameState.new_game(42, true)
	for turn: int in 30:
		game.end_turn()
	var screen := await _open_history(game)
	var scroll: ScrollContainer = screen.get_node("HistoryPanel").find_child(
		"HistoryScroll", true, false
	)
	var start := scroll.get_global_rect().get_center() + Vector2(0, 200)
	await DragInput.drag(start, start + Vector2(0, -200))
	assert_eq(scroll.scroll_vertical, 200)
	screen.free()


func test_the_history_button_is_big_enough_to_tap() -> void:
	var screen := await _open_history(GameState.new_game(42, true))
	assert_true(screen.get_node("%HistoryButton").size.y >= 48)
	screen.free()


## The map screen with the History panel open and slid in.
func _open_history(game: RefCounted) -> Control:
	var screen: Control = MapScreenScene.instantiate()
	screen.start_with(game)
	var tree := Engine.get_main_loop() as SceneTree
	tree.root.add_child(screen)
	await DragInput.lay_out()
	screen.get_node("%HistoryButton").pressed.emit()
	await tree.create_timer(HistoryPanel.SLIDE_SECONDS + 0.1).timeout
	await DragInput.lay_out()
	return screen


static func _button_with_text(panel: Control, text: String) -> Button:
	for node: Node in panel.find_children("*", "Button", true, false):
		if (node as Button).text == text:
			return node as Button
	return null
