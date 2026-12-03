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
	# The turns as the narrator's record, and so the book, files the beats.
	var told_turns := {}
	for entry: Dictionary in game.narration.record:
		if entry["kind"] == Narration.RECORD_BEAT:
			told_turns[entry["turn"]] = true
	assert_eq(shown.size(), told_turns.size(), "one paragraph for each turn")
	screen.free()


## Only the region's name is a link, in a color and not underlined, and the lines keep
## the font's own spacing.
func test_only_region_names_are_quiet_links() -> void:
	var game := GameState.new_game(42, true)
	for turn: int in STORY_TURNS:
		ScriptedPlay.play_turn(game)
	var screen := await _open_history(game)
	var link := RegEx.create_from_string(
		"\\[url=(\\d+)\\]\\[color=#\\w+\\](.*?)\\[/color\\]\\[/url\\]"
	)
	var region_names := {}
	for beat: Dictionary in game.story:
		if game.narration.region_of(beat) != Narration.NO_REGION:
			region_names[beat["slots"]["region"]] = true
	var links := 0
	for node: Node in _list(screen).get_children():
		var paragraph := node as RichTextLabel
		assert_true(not paragraph.meta_underlined, "no underline")
		assert_true(not paragraph.has_theme_constant_override("line_separation"), "line gap")
		for found: RegExMatch in link.search_all(paragraph.text):
			links += 1
			assert_true(region_names.has(found.get_string(2)), found.get_string())
	assert_true(links > 0, "the story names a region")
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


func test_a_tap_on_a_region_name_closes_the_panel_and_sends_its_region() -> void:
	var game := GameState.new_game(42, true)
	for turn: int in STORY_TURNS:
		ScriptedPlay.play_turn(game)
	var screen := await _open_history(game)
	var panel: Control = screen.get_node("HistoryPanel")
	var chosen: Array[int] = []
	panel.region_chosen.connect(func(region_id: int) -> void: chosen.append(region_id))
	var paragraph := _paragraph_with_a_link(screen)
	assert_true(paragraph != null, "a paragraph names a region")
	_scroll(screen).ensure_control_visible(paragraph)
	await DragInput.lay_out()
	# Only a name is a link, so tap across the paragraph until a tap lands on one.
	var area := paragraph.get_global_rect()
	var at := area.position + Vector2(4, 4)
	while chosen.is_empty() and at.y < area.end.y:
		DragInput.tap(at)
		at.x += 8
		if at.x > area.end.x:
			at = Vector2(area.position.x + 4, at.y + 8)
	assert_eq(chosen.size(), 1, "a tap on a name sends its region")
	assert_true(paragraph.text.contains("[url=%d]" % chosen[0]), "the tapped region")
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


## The first paragraph that names a region as a link, or null.
static func _paragraph_with_a_link(screen: Control) -> RichTextLabel:
	for node: Node in _list(screen).get_children():
		var paragraph := node as RichTextLabel
		if paragraph.text.contains("[url="):
			return paragraph
	return null


static func _list(screen: Control) -> Node:
	return screen.get_node("HistoryPanel").find_child("HistoryList", true, false)


static func _scroll(screen: Control) -> ScrollContainer:
	return screen.get_node("HistoryPanel").find_child("HistoryScroll", true, false)
