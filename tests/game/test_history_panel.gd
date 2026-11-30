extends "res://tests/test_case.gd"

const MapScreenScene := preload("res://src/game/map_screen.tscn")
const GameState := preload("res://src/game/game_state.gd")
const HistoryPanel := preload("res://src/game/history_panel.gd")
const Narration := preload("res://src/story/narration.gd")
const ScriptedPlay := preload("res://tools/scripted_play.gd")
const DragInput := preload("res://tests/ui/drag_input.gd")
const Phone := preload("res://tests/ui/phone.gd")

const START := 4
const NEIGHBOR := 3
const STORY_TURNS := 20
## Enough story to scroll in the wide headless window.
const LONG_TURNS := 60


func test_the_panel_holds_every_turns_story_in_order_and_nothing_else() -> void:
	var game := GameState.new_game(42, true)
	var told: Array[String] = [Narration.text_of(game.last_story)]
	for turn: int in STORY_TURNS:
		ScriptedPlay.play_turn(game)
		told.append(Narration.text_of(game.last_story))
	var expected := " ".join(told.filter(func(text: String) -> bool: return not text.is_empty()))
	var screen := await _open_history(game)
	var shown: Array[String] = []
	for node: Node in _list(screen).get_children():
		assert_true(node is RichTextLabel, "only story paragraphs: %s" % node)
		shown.append((node as RichTextLabel).get_parsed_text())
	assert_eq(" ".join(shown), expected)
	assert_true(shown.size() > 1, "the story is split into paragraphs")
	screen.free()


func test_the_panel_has_no_turn_headings() -> void:
	var game := GameState.new_game(42, true)
	for turn: int in STORY_TURNS:
		ScriptedPlay.play_turn(game)
	var screen := await _open_history(game)
	var heading := RegEx.create_from_string("^Turn \\d+$")
	for node: Node in screen.get_node("HistoryPanel").find_children("*", "", true, false):
		var text: String = node.get("text") if node.get("text") is String else ""
		assert_true(heading.search(text) == null, "a heading: %s" % text)
	screen.free()


func test_the_panel_opens_at_the_newest_text_at_the_bottom() -> void:
	var game := GameState.new_game(42, true)
	for turn: int in LONG_TURNS:
		ScriptedPlay.play_turn(game)
	var screen := await _open_history(game)
	var scroll := _scroll(screen)
	var bar := scroll.get_v_scroll_bar()
	assert_true(bar.max_value > bar.page, "the story is longer than the panel")
	assert_eq(scroll.scroll_vertical, int(bar.max_value - bar.page))
	screen.free()


func test_a_tap_on_a_region_sentence_closes_the_panel_and_sends_its_region() -> void:
	var game := GameState.new_game(42, true)
	for turn: int in STORY_TURNS:
		ScriptedPlay.play_turn(game)
	var found := _paragraph_opened_by_a_region(game)
	assert_true(not found.is_empty(), "a paragraph starts with a region sentence")
	var screen := await _open_history(game)
	var panel: Control = screen.get_node("HistoryPanel")
	var chosen: Array[int] = []
	panel.region_chosen.connect(func(region_id: int) -> void: chosen.append(region_id))
	var paragraph: Control = _list(screen).get_child(found["paragraph"])
	_scroll(screen).ensure_control_visible(paragraph)
	await DragInput.lay_out()
	# The first word of the paragraph, which belongs to the region sentence.
	DragInput.tap(paragraph.get_global_rect().position + Vector2(12, 12))
	assert_eq(chosen, [found["region"]])
	assert_true(not panel.visible, "the panel closed")
	screen.free()


## An empty region is shown, but a tap on a held neighbor then selects that neighbor and
## opens no menu, since the empty region was never selected.
func test_an_empty_region_chosen_in_the_panel_is_highlighted_without_selecting_it() -> void:
	var game := GameState.new_game(42, true)
	for turn: int in 3:
		game.end_turn()
	game.spread(START, NEIGHBOR)
	game.move(NEIGHBOR, START)
	var screen := await _open_history(game)
	var board: Control = screen.get_node("%Board")
	screen.get_node("HistoryPanel").region_chosen.emit(NEIGHBOR)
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


func test_a_drag_scrolls_the_story_back() -> void:
	var game := GameState.new_game(42, true)
	for turn: int in LONG_TURNS:
		ScriptedPlay.play_turn(game)
	var screen := await _open_history(game)
	var scroll := _scroll(screen)
	var bottom := scroll.scroll_vertical
	var start := scroll.get_global_rect().get_center() - Vector2(0, 200)
	await DragInput.drag(start, start + Vector2(0, 200))
	assert_eq(scroll.scroll_vertical, bottom - 200)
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


## {"paragraph": its index in the panel, "region": int} of the first paragraph that a
## region sentence opens, or empty.
static func _paragraph_opened_by_a_region(game: RefCounted) -> Dictionary:
	var paragraph := -1
	for beat: Dictionary in game.story:
		if paragraph < 0 or Narration.starts_thread(beat):
			paragraph += 1
			var region: int = game.narration.region_of(beat)
			if region != Narration.NO_REGION:
				return {"paragraph": paragraph, "region": region}
	return {}


static func _list(screen: Control) -> Node:
	return screen.get_node("HistoryPanel").find_child("HistoryList", true, false)


static func _scroll(screen: Control) -> ScrollContainer:
	return screen.get_node("HistoryPanel").find_child("HistoryScroll", true, false)
