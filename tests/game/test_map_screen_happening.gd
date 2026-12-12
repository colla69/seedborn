extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const MapScreenScene := preload("res://src/game/map_screen.tscn")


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
