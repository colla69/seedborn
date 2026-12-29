extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const MapScreenScene := preload("res://src/game/map_screen.tscn")
const Happening := preload("res://src/game/happening.gd")
const DangerGame := preload("res://tests/game/danger_game.gd")
const ThreeTrees := preload("res://src/evolution/three_trees.gd")
const PartTraits := preload("res://src/evolution/part_traits.gd")
const FullScreenSheet := preload("res://src/ui/full_screen_sheet.gd")
const THREE_TREE_PATH := "res://src/game/part_tree_screen.tscn"


func test_a_tap_on_a_land_card_opens_its_answer_and_back_goes_to_the_list() -> void:
	var game := GameState.new_game(42, true)
	var screen := _open_screen(game)
	var page := _open_page(screen)
	var card := _land_card(page)
	var region: int = card.get_meta("land")["region"]
	_tap(card)
	assert_true(page.visible, "the page stays open")
	assert_eq(page.answer_region(), region)
	var answer: Control = page.find_child("AnswerScroll", true, false)
	assert_true(answer.visible, "the answer shows")
	assert_true(not page.find_child("HintScroll", true, false).visible, "the list hides")
	var title: Label = page.find_child("AnswerTitle", true, false)
	assert_eq(title.text, Happening.answer(game, region)["title"])
	assert_eq(screen.get_node("%Board").selected, -1, "nothing selected on the map yet")
	(page.find_child("BackButton", true, false) as Button).pressed.emit()
	assert_eq(page.answer_region(), -1)
	assert_true(page.find_child("HintScroll", true, false).visible, "back on the list")
	screen.free()


func test_show_on_map_closes_the_page_and_selects_the_region() -> void:
	var game := GameState.new_game(42, true)
	var screen := _open_screen(game)
	var page := _open_page(screen)
	var region: int = game.populations.keys()[0]
	var shown: Array[int] = []
	page.region_shown.connect(func(region_id: int) -> void: shown.append(region_id))
	page.show_answer(region)
	(page.find_child("ShowOnMapButton", true, false) as Button).pressed.emit()
	assert_eq(shown, [region] as Array[int], "the region goes out")
	assert_true(not page.visible, "the page closed")
	assert_eq(screen.get_node("%Board").selected, region)
	screen.free()


func test_open_tree_closes_the_page_and_opens_the_tree() -> void:
	var game := GameState.new_game(42, true)
	var screen := _open_screen(game)
	var page := _open_page(screen)
	page.show_answer(game.populations.keys()[0])
	(page.find_child("OpenTreeButton", true, false) as Button).pressed.emit()
	assert_true(not page.visible, "the page closed")
	var tree: Control = screen.shown_screen()
	assert_true(tree != screen, "the tree opened")
	assert_eq(tree.scene_file_path, THREE_TREE_PATH, "the three trees")
	screen.free()


func test_the_page_opens_again_on_the_list() -> void:
	var game := GameState.new_game(42, true)
	var screen := _open_screen(game)
	var page := _open_page(screen)
	page.show_answer(game.populations.keys()[0])
	screen.get_node("%HintButton").pressed.emit()
	assert_true(not page.visible, "closed")
	_open_page(screen)
	assert_eq(page.answer_region(), -1)
	assert_true(page.find_child("HintScroll", true, false).visible, "the list")
	assert_true(not page.find_child("AnswerScroll", true, false).visible, "no answer")
	screen.free()


## The line names a step of the Senses tree, which is not the tree the screen opens on.
func test_a_line_on_a_trait_closes_the_page_and_opens_the_tree_on_it() -> void:
	var game := GameState.new_game(42, true)
	var screen := _open_screen(game)
	var trait_id: String = game.three.growth.choices("senses")[0]["id"]
	var page := _open_page(screen)
	page.line_chosen.emit(_line({"trait": trait_id}))
	assert_true(not page.visible, "the page closed")
	var tree: Control = screen.shown_screen()
	assert_true(tree != screen, "the tree opened")
	assert_eq(tree.tab(), "senses", "on the tree of %s" % trait_id)
	screen.free()


## The help line is a button of its own: it opens the tree on its trait in that land's
## group, with the trait's card open, and never also the land's answer.
func test_a_tap_on_the_help_line_opens_the_tree_on_that_land_and_trait() -> void:
	var game := DangerGame.make()
	var screen := _open_screen(game)
	var page := _open_page(screen)
	var card := _land_card(page)
	var help: Dictionary = card.get_meta("land")["help"]
	var trait_id: String = help["target"]["trait"]
	var button := card.find_child("HelpButton", true, false) as Button
	assert_eq(button.text, help["text"])
	assert_true(button.custom_minimum_size.y >= FullScreenSheet.ROW_HEIGHT, "as tall as a row")
	button.pressed.emit()
	assert_true(not page.visible, "the page closed")
	assert_eq(page.answer_region(), -1, "no answer opened")
	var tree: Control = screen.shown_screen()
	assert_eq(tree.scene_file_path, THREE_TREE_PATH, "the three trees")
	assert_eq(tree.group(), card.get_meta("land")["biome"], "on the land's group")
	var found := PartTraits.trait_by_id(trait_id)
	if found.is_empty():
		found = ThreeTrees.trait_by_id(trait_id)
	assert_eq(tree.tab(), found["tree"], "on the trait's tree")
	assert_true(tree.get_node("%CardPanel").is_visible_in_tree(), "the trait's card is open")
	var name: String = game.three.name_of(trait_id)
	assert_eq(tree.get_node("%Title").text, name)
	screen.free()


## Time keeps running while the page is open (concept, 12 Dec 2026).
func test_the_clock_runs_while_the_page_is_open() -> void:
	var screen := _open_screen(GameState.new_game(42, true))
	# Seed 42 opens on a choice, which stops the clock until it is answered.
	screen.get_node("%StayButton").pressed.emit()
	assert_true(screen.clock_runs(), "the clock runs before")
	_open_page(screen)
	assert_true(screen.clock_runs(), "the clock runs with the page open")
	screen.free()


func test_how_it_works_opens_one_answer_at_a_time() -> void:
	var game := GameState.new_game(42, true)
	var screen := _open_screen(game)
	var page := _open_how_it_works(screen)
	var questions := Happening.how_it_works(game)
	assert_eq((page.find_child("HowTitle", true, false) as Label).text, "How it works")
	assert_true(page.find_child("HowBackButton", true, false).is_visible_in_tree(), "‹ back")
	assert_true(not page.find_child("HintScroll", true, false).visible, "the list hides")
	assert_eq(page.open_answer(), "", "no answer is open at first")
	_tap(page.find_child("Question0", true, false))
	assert_eq(page.open_answer(), questions[0]["answer"])
	assert_true(_answer_label(page, 0).visible, "the first answer shows")
	_tap(page.find_child("Question1", true, false))
	assert_eq(page.open_answer(), questions[1]["answer"])
	assert_true(not _answer_label(page, 0).visible, "the first answer closed")
	_tap(page.find_child("Question1", true, false))
	assert_eq(page.open_answer(), "", "a second tap closes the answer")
	screen.free()


func test_the_map_marks_question_closes_the_page_and_opens_the_map_guide() -> void:
	var screen := _open_screen(GameState.new_game(42, true))
	var page := _open_how_it_works(screen)
	var last: int = page.questions().size() - 1
	assert_eq(page.questions()[last], Happening.MARKS_QUESTION)
	_tap(page.find_child("Question%d" % last, true, false))
	assert_true(not page.visible, "the page closed")
	assert_true(screen.get_node("LegendPanel").visible, "the Map guide opened")
	screen.free()


func test_back_returns_to_the_lines() -> void:
	var screen := _open_screen(GameState.new_game(42, true))
	var page := _open_how_it_works(screen)
	var back := page.find_child("HowBackButton", true, false) as Button
	assert_eq(back.text, "‹", "a step back, not the X")
	back.pressed.emit()
	assert_true(not page.find_child("HowScroll", true, false).visible, "How it works hides")
	assert_true(page.find_child("HintScroll", true, false).visible, "the lines show")
	screen.free()


func _open_how_it_works(screen: Control) -> Control:
	var page := _open_page(screen)
	_tap(page.find_child("HowItWorksRow", true, false))
	assert_true(page.find_child("HowScroll", true, false).visible, "How it works opened")
	return page


func _answer_label(page: Control, index: int) -> Label:
	return page.find_child("Question%d" % index, true, false).find_child("Answer", true, false)


func _open_page(screen: Control) -> Control:
	screen.get_node("%HintButton").pressed.emit()
	var page: Control = screen.get_node("HintPanel")
	assert_true(page.visible, "the page opened")
	return page


## The first land card on the list.
func _land_card(page: Control) -> Control:
	for card: Node in page.find_child("HintList", true, false).get_children():
		if card.has_meta("land"):
			return card as Control
	assert_true(false, "a land card: %s" % [page.lines()])
	return null


## A press and a lift on the same spot, as a finger taps.
func _tap(card: Control) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.global_position = card.get_global_rect().get_center()
		card.gui_input.emit(event)


func _line(target: Dictionary) -> Dictionary:
	return {"text": "A line.", "why": "1 reason.", "kind": "info", "target": target}


func _open_screen(game: RefCounted) -> Control:
	var screen: Control = MapScreenScene.instantiate()
	screen.start_with(game)
	(Engine.get_main_loop() as SceneTree).root.add_child(screen)
	return screen
