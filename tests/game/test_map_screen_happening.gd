extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const MapScreenScene := preload("res://src/game/map_screen.tscn")
const Happening := preload("res://src/game/happening.gd")


func test_a_line_on_a_region_closes_the_page_and_selects_the_region() -> void:
	var game := GameState.new_game(42, true)
	var screen := _open_screen(game)
	var region: int = game.populations.keys()[0]
	var page := _open_page(screen)
	page.line_chosen.emit(_line({"region": region}))
	assert_true(not page.visible, "the page closed")
	assert_eq(screen.get_node("%Board").selected, region)
	screen.free()


func test_a_line_on_a_trait_closes_the_page_and_opens_the_tree_on_it() -> void:
	var game := GameState.new_game(42, true)
	var screen := _open_screen(game)
	var trait_id: String = game.tree[0]["id"]
	var page := _open_page(screen)
	page.line_chosen.emit(_line({"trait": trait_id}))
	assert_true(not page.visible, "the page closed")
	var tree: Control = screen.shown_screen()
	assert_true(tree != screen, "the tree opened")
	assert_eq(tree.get("_focus"), trait_id)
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
	assert_eq(_title(page), "How it works")
	assert_true(page.find_child("BackButton", true, false).visible, "‹ back shows")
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
	(page.find_child("BackButton", true, false) as Button).pressed.emit()
	assert_eq(_title(page), "What's happening?")
	assert_true(not page.find_child("BackButton", true, false).visible, "no back on the lines")
	assert_true(page.find_child("HintList", true, false).visible, "the lines show")
	screen.free()


func _open_how_it_works(screen: Control) -> Control:
	var page := _open_page(screen)
	_tap(page.find_child("HowItWorksRow", true, false))
	assert_true(page.find_child("HowItWorks", true, false).visible, "How it works opened")
	return page


func _title(page: Control) -> String:
	return (page.find_child("Title", true, false) as Label).text


func _answer_label(page: Control, index: int) -> Label:
	return page.find_child("Question%d" % index, true, false).find_child("Answer", true, false)


## A press and a release on the same spot, as a finger's tap.
func _tap(target: Control) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.global_position = Vector2(10, 10)
		target.gui_input.emit(event)


func _open_page(screen: Control) -> Control:
	screen.get_node("%HintButton").pressed.emit()
	var page: Control = screen.get_node("HintPanel")
	assert_true(page.visible, "the page opened")
	return page


func _line(target: Dictionary) -> Dictionary:
	return {"text": "A line.", "why": "1 reason.", "kind": "info", "target": target}


func _open_screen(game: RefCounted) -> Control:
	var screen: Control = MapScreenScene.instantiate()
	screen.start_with(game)
	(Engine.get_main_loop() as SceneTree).root.add_child(screen)
	return screen
