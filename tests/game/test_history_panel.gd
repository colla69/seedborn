extends "res://tests/test_case.gd"

const MapScreenScene := preload("res://src/game/map_screen.tscn")
const GameState := preload("res://src/game/game_state.gd")
const HistoryPanel := preload("res://src/game/history_panel.gd")
const FullScreenSheet := preload("res://src/ui/full_screen_sheet.gd")
const Narration := preload("res://src/story/narration.gd")
const HomeLands := preload("res://src/story/home_lands.gd")
const TraitLands := preload("res://src/story/trait_lands.gd")
const ScriptedPlay := preload("res://tools/scripted_play.gd")
const DragInput := preload("res://tests/ui/drag_input.gd")
const Phone := preload("res://tests/ui/phone.gd")
const OpenMap := preload("res://tests/game/open_map.gd")

const STORY_TURNS := 20
## Enough story to scroll in the wide headless window.
const LONG_TURNS := 60
const PLENTY_OF_POINTS := 1000


## The narrator's beats and the evolved traits, in the order of the narrator's record.
func test_the_panel_holds_every_turns_story_in_order_and_nothing_else() -> void:
	var game := GameState.new_game(42, true)
	for turn: int in STORY_TURNS:
		ScriptedPlay.play_turn(game)
	var told: Array[String] = []
	var told_turns := {}
	var first_line := HistoryPanel.first_unlock_line(game.world_seed)
	var unlocks := 0
	for entry: Dictionary in game.narration.record:
		if entry["kind"] == Narration.RECORD_BEAT:
			told.append(entry.get("told", entry["text"]))
		elif entry["kind"] == Narration.RECORD_CHOICE and entry["choice"] == "unlock":
			var slots := HistoryPanel.told_slots(game.narration.record, entry)
			told.append(HistoryPanel.unlock_line(slots, first_line + unlocks))
			unlocks += 1
		else:
			continue
		told_turns[entry["turn"]] = true
	assert_true(unlocks > 0, "the scripted play evolves traits")
	var screen := await _open_history(game)
	var shown: Array[String] = []
	for node: Node in _list(screen).get_children():
		assert_true(node is RichTextLabel, "only story paragraphs: %s" % node)
		shown.append((node as RichTextLabel).get_parsed_text())
	assert_eq(" ".join(shown), " ".join(told))
	# The turns as the narrator's record, and so the book, files them.
	assert_eq(shown.size(), told_turns.size(), "one paragraph for each turn")
	screen.free()


func test_the_first_unlock_line_comes_from_the_seed() -> void:
	var firsts := {}
	for world_seed: int in 20:
		var first := HistoryPanel.first_unlock_line(world_seed)
		assert_eq(first, HistoryPanel.first_unlock_line(world_seed), "the same seed, the same line")
		firsts[first % 3] = true
	assert_true(firsts.size() > 1, "games do not all start on one line")


## Most games evolve more than three traits: six lines keep them from repeating soon.
func test_six_unlocks_in_a_row_tell_six_different_lines() -> void:
	for lands: String in ["", "the Deep Caves"]:
		var lines := {}
		for index: int in 6:
			lines[HistoryPanel.unlock_line({"trait": "Glow Eyes", "lands": lands}, index)] = true
		assert_eq(lines.size(), 6, "lands: '%s'" % lands)


## The want thread's beat in the same stretch already tells the land as opened, so the
## trait's line leaves the land out; in another stretch it names it.
func test_a_land_the_stretch_tells_as_opened_is_not_told_twice() -> void:
	var unlock := {
		"kind": Narration.RECORD_CHOICE,
		"turn": 5,
		"choice": "unlock",
		"slots": {"trait": "Burrow Claws", "lands": "the Deep Caves and the Open Sea"},
	}
	for fact: String in HistoryPanel.LAND_OPENED_FACTS:
		var beat := {
			"kind": Narration.RECORD_BEAT,
			"turn": 5,
			"fact": fact,
			"slots": {"region": "Deep Caves"}
		}
		var told := HistoryPanel.told_slots([unlock, beat], unlock)
		assert_eq(told, {"trait": "Burrow Claws"}, fact)
		assert_true(HistoryPanel.unlock_line(told, 0).contains("Burrow Claws"))
		assert_true(not HistoryPanel.unlock_line(told, 0).contains("Deep Caves"), fact)
		beat["turn"] = 6
		assert_eq(HistoryPanel.told_slots([unlock, beat], unlock), unlock["slots"], "next stretch")
	var other_land := {
		"kind": Narration.RECORD_BEAT,
		"turn": 5,
		"fact": "region_opened",
		"slots": {"region": "Highlands"},
	}
	assert_eq(HistoryPanel.told_slots([unlock, other_land], unlock), unlock["slots"])
	# A want on another land of the start region's biome names it "other Deep Caves", while
	# the trait's lands name it "the Deep Caves" (issue #224).
	var home_biome_land := other_land.duplicate(true)
	home_biome_land["slots"]["region"] = HomeLands.OTHER + "Deep Caves"
	assert_eq(HistoryPanel.told_slots([unlock, home_biome_land], unlock), {"trait": "Burrow Claws"})


## Before this, the History told only the narrator's beats, and an evolved trait was
## in the book alone.
func test_an_evolved_trait_is_told_in_the_stretch_it_was_chosen() -> void:
	var game := GameState.new_game(42, true)
	game.evolution_points = PLENTY_OF_POINTS
	var trait_name := _unlock_first(game, func(_id: String) -> bool: return true)
	assert_true(not trait_name.is_empty(), "a trait to evolve")
	game.end_turn()
	var stretch_text := Narration.text_of(game.last_story)
	assert_true(not stretch_text.is_empty(), "the stretch told something")
	var screen := await _open_history(game)
	var paragraphs := _list(screen).get_children()
	var last := (paragraphs.back() as RichTextLabel).get_parsed_text()
	assert_true(last.contains(trait_name), "the trait in its stretch: %s" % last)
	assert_true(last.ends_with(stretch_text), "with the stretch's story: %s" % last)
	for node: Node in paragraphs.slice(0, -1):
		var earlier := (node as RichTextLabel).get_parsed_text()
		assert_true(not earlier.contains(trait_name), "not before: %s" % earlier)
	screen.free()


func test_a_trait_that_opens_a_land_names_it() -> void:
	var game := GameState.new_game(42, true)
	game.evolution_points = PLENTY_OF_POINTS
	var lands: Array[String] = []
	var opens_land := func(trait_id: String) -> bool:
		lands.assign(TraitLands.names(game, trait_id))
		return not lands.is_empty()
	var trait_name := _unlock_first(game, opens_land)
	assert_true(not trait_name.is_empty(), "a trait that opens a land")
	# Before the stretch is told, nothing else in the paragraph names the land.
	var screen := await _open_history(game)
	var text := (_list(screen).get_children().back() as RichTextLabel).get_parsed_text()
	var at := text.find(trait_name)
	assert_true(at >= 0, "the trait is told: %s" % text)
	var sentence := text.substr(at).get_slice(".", 0)
	for land: String in lands:
		assert_true(sentence.contains(land), "%s in: %s" % [land, sentence])
	screen.free()
	# After it, the land is still told in the paragraph, by the trait or by the narrator.
	game.end_turn()
	screen = await _open_history(game)
	text = (_list(screen).get_children().back() as RichTextLabel).get_parsed_text()
	for land: String in lands:
		assert_true(text.contains(land), "%s in: %s" % [land, text])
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


## Unlocks the first trait of the tree that can be unlocked and that wanted accepts, and
## returns its name, or "" when there is none.
static func _unlock_first(game: RefCounted, wanted: Callable) -> String:
	for entry: Dictionary in game.tree:
		if game.can_unlock(entry["id"]) == "" and wanted.call(entry["id"]):
			game.unlock(entry["id"])
			return entry["name"]
	return ""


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
