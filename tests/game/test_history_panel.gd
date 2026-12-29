extends "res://tests/test_case.gd"

const MapScreenScene := preload("res://src/game/map_screen.tscn")
const GameState := preload("res://src/game/game_state.gd")
const HistoryPanel := preload("res://src/game/history_panel.gd")
const FullScreenSheet := preload("res://src/ui/full_screen_sheet.gd")
const Narration := preload("res://src/story/narration.gd")
const ScriptedPlay := preload("res://tools/scripted_play.gd")
const DragInput := preload("res://tests/ui/drag_input.gd")
const Phone := preload("res://tests/ui/phone.gd")
const OpenMap := preload("res://tests/game/open_map.gd")

const Book := preload("res://src/story/book.gd")

const STORY_TURNS := 20
const BOOK_TURNS := 40
## Enough story to scroll in the wide headless window.
const LONG_TURNS := 60
const PLENTY_OF_POINTS := 1000


## History shows the end book written up to now, in the book's paragraphs. Before
## 23 Dec 2026 it told every beat and its own line for each trait, and most traits twice.
func test_the_panel_shows_the_book_so_far() -> void:
	for world_seed: int in [5, 38, 42]:
		var game := GameState.new_game(world_seed, true)
		for turn: int in BOOK_TURNS:
			ScriptedPlay.play_turn(game)
		var panel := _opened_panel(game)
		var shown: Array[String] = []
		for node: Node in panel.find_child("HistoryList", true, false).get_children():
			assert_true(node is RichTextLabel, "only story paragraphs: %s" % node)
			shown.append((node as RichTextLabel).get_parsed_text())
		assert_eq(shown, Book.chapter_one(game), "seed %d" % world_seed)
		panel.free()


func test_a_new_game_shows_its_arrival() -> void:
	var game := GameState.new_game(42, true)
	var panel := _opened_panel(game)
	var paragraphs := panel.find_child("HistoryList", true, false).get_children()
	assert_eq(paragraphs.size(), 1, "one paragraph")
	var text := (paragraphs[0] as RichTextLabel).get_parsed_text()
	assert_true(not text.is_empty(), "the arrival is told")
	assert_eq(text, Book.chapter_one(game)[0])
	panel.free()


func test_only_the_region_name_of_a_sentence_is_a_link() -> void:
	var color := HistoryPanel.LINK_COLOR.to_html(false)
	var sentence := {"text": "They reached the Deep Caves at last.", "region_id": 7}
	sentence["region_name"] = "Deep Caves"
	assert_eq(
		HistoryPanel._sentence(sentence),
		"They reached the [url=7][color=#%s]Deep Caves[/color][/url] at last." % color
	)
	sentence["region_name"] = "Highlands"
	assert_eq(HistoryPanel._sentence(sentence), sentence["text"], "no name, no link")
	assert_eq(HistoryPanel._sentence({"text": "A [b] stays text."}), "A [lb]b] stays text.")


## Seed 5 once read "Over many lives, Brine Tail became part of them. In time, all the
## Kirola were born with Brine Tail.": the panel told the trait a second time.
func test_an_evolved_trait_is_told_once_in_the_newest_paragraph() -> void:
	var game := GameState.new_game(42, true)
	game.evolution_points = PLENTY_OF_POINTS
	var trait_name := _unlock_first(game)
	assert_true(not trait_name.is_empty(), "a trait to evolve")
	game.end_turn()
	var screen := await _open_history(game)
	var paragraphs := _list(screen).get_children()
	var last := (paragraphs.back() as RichTextLabel).get_parsed_text()
	assert_eq(last.count(trait_name), 1, "the trait once: %s" % last)
	for node: Node in paragraphs.slice(0, -1):
		var earlier := (node as RichTextLabel).get_parsed_text()
		assert_true(not earlier.contains(trait_name), "not before: %s" % earlier)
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
	for beat: Dictionary in game.narration.record:
		if beat["kind"] != Narration.RECORD_BEAT:
			continue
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
			var region_id := int(found.get_string(1))
			assert_eq(game._region_names[region_id], found.get_string(2), "the link's region")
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
	var game := _long_story_game()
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
	var game := OpenMap.all_open(GameState.new_game(42, true))
	for turn: int in 3:
		game.end_turn()
	var start: int = game.populations.keys()[0]
	var neighbors: Array = game.region_map.regions[start]["neighbors"]
	var neighbor: int = neighbors.filter(func(id: int) -> bool: return game.can_spread(start, id))[0]
	assert_true(game.spread(start, neighbor), "spread")
	assert_true(game.move(neighbor, start), "and back")
	# A spark would take the tap on the start region.
	game.sparks.clear()
	var screen := await _open_history(game)
	var board: Control = screen.get_node("%Board")
	screen.get_node("HistoryPanel").region_chosen.emit(neighbor)
	assert_eq(board.selected, neighbor, "drawn as selected")
	board.region_tapped.emit(start)
	assert_eq(board.selected, start)
	assert_true(not screen.get_node("%ActionMenu").visible, "no menu on the held region")
	screen.free()


func test_close_closes_the_panel() -> void:
	var screen := await _open_history(GameState.new_game(42, true))
	# Seed 42 opens on a choice, whose popup takes every tap until it is answered.
	screen.get_node("%StayButton").pressed.emit()
	var panel: Control = screen.get_node("HistoryPanel")
	var close: Button = panel.find_child("HistoryCloseButton", true, false)
	DragInput.tap(close.get_global_rect().get_center())
	assert_true(not panel.visible)
	screen.free()


func test_a_drag_scrolls_the_story_back() -> void:
	var game := _long_story_game()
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


## A game on seed 2 that the scripted play played for LONG_TURNS turns, so the story is
## longer than the panel. On the part trees seed 42 dies out first, and since breath moved
## to Metabolism the story of seed 16 is too short for the drag.
static func _long_story_game() -> RefCounted:
	var game := GameState.new_game(2, true)
	for turn: int in LONG_TURNS:
		if game.populations.is_empty():
			break
		ScriptedPlay.play_turn(game)
	return game


## Evolves the first step of the three trees that is open to the whole species, and
## returns its name, or "" when there is none.
static func _unlock_first(game: RefCounted) -> String:
	for offer: Dictionary in game.three.open_now(game):
		if offer["biome"] == "" and game.unlock(offer["id"], ""):
			return game.three.name_of(offer["id"])
	return ""


## A History panel opened on game, in the tree but not laid out on a screen.
func _opened_panel(game: RefCounted) -> Control:
	var panel: Control = HistoryPanel.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(panel)
	panel.open(game)
	return panel


## The map screen with the History panel open and slid in.
func _open_history(game: RefCounted) -> Control:
	var screen: Control = MapScreenScene.instantiate()
	screen.start_with(game)
	var tree := Engine.get_main_loop() as SceneTree
	tree.root.add_child(screen)
	await DragInput.lay_out()
	screen.get_node("%HistoryButton").pressed.emit()
	await tree.create_timer(FullScreenSheet.FADE_SECONDS + 0.1).timeout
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
