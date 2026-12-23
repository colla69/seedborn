## The skill tree opens over the map, and time runs on while it is open.
extends "res://tests/test_case.gd"

const MapScreenScene := preload("res://src/game/map_screen.tscn")
const GameState := preload("res://src/game/game_state.gd")
const GameClock := preload("res://src/game/game_clock.gd")
const TreeScreen := preload("res://src/game/tree_screen.gd")
const MapClock := preload("res://tests/game/map_clock.gd")
const ChoiceGame := preload("res://tests/game/choice_game.gd")
const Phone := preload("res://tests/ui/phone.gd")
const TideBox := preload("res://src/ui/tide_box.gd")
const TierTabs := preload("res://src/game/tier_tabs.gd")


func test_evolve_opens_the_tree_over_the_map_and_back_closes_it() -> void:
	var game := GameState.new_game(42, true)
	var map := _open_answered(game)
	var tree := _open_tree(map)
	assert_true(tree is TreeScreen, "the tree opened")
	assert_eq(tree.get_parent(), map, "over the map, not in its place")
	assert_true(map.is_inside_tree(), "the map stays")
	tree.get_node("%BackButton").pressed.emit()
	assert_eq(map.shown_screen(), map, "Back shows the map again")
	assert_true(not tree.is_inside_tree(), "the tree is gone")
	map.free()


func test_time_runs_while_the_tree_is_open() -> void:
	var game := GameState.new_game(42, true)
	var map := _open_answered(game)
	var tree := _open_tree(map)
	var year: Label = tree.get_node("%TopBar/%Turn")
	var before := year.text
	assert_true(map.clock_runs(), "the tree does not hold the clock")
	map.pass_time(MapClock.step_seconds(map) * 1.5)
	assert_true(map.get("_clock").years_into_skip() > 0.0, "the clock ran")
	assert_true(year.text != before, "the tree's year moved: %s" % year.text)
	assert_eq(year.text, (map.get_node("%TopBar/%Turn") as Label).text, "as on the map")
	map.free()


func test_the_clock_runs_while_a_panel_opened_from_the_tree_is_open() -> void:
	var game := GameState.new_game(42, true)
	var map := _open_answered(game)
	var tree := _open_tree(map)
	tree.get_node("%TopBar/%StatsButton").pressed.emit()
	assert_true(map.clock_runs(), "the Species sheet does not hold the clock")
	map.pass_time(MapClock.step_seconds(map) * 1.5)
	assert_true(map.get("_clock").years_into_skip() > 0.0, "years pass under it")
	map.free()


## A choice that opens while the tree lies open closes the tree, so the player sees its
## card on the map and why time stopped.
func test_a_choice_that_opens_closes_the_tree_and_holds_the_clock() -> void:
	var game := GameState.new_game(42, true)
	# The species may not flee its first event, and would die under it before the next
	# choice: the event misses its start region.
	game.events[0]["regions"].erase(game.start_region)
	var map := _open_answered(game)
	_set_speed(map, GameClock.SPEED_10X)
	var tree := _open_tree(map)
	var skips := 50
	map.pass_time(MapClock.step_seconds(map) * GameState.SKIP_STEPS * skips)
	var card: Control = map.get_node("%ChoiceCard")
	assert_true(game.turn < skips + 1, "something stopped the clock")
	assert_eq(map.shown_screen(), map, "the tree closed")
	assert_true(not tree.is_inside_tree(), "the tree is gone")
	assert_true(card.is_visible_in_tree(), "the choice's card shows")
	assert_true(not map.clock_runs(), "and holds the clock")
	map.free()


## Evolve works while a choice waits: the player can look at the EP before answering.
## The card hides under the tree, the clock still waits, and Back shows the same choice.
func test_evolve_opens_the_tree_while_a_choice_waits() -> void:
	var game := ChoiceGame.new_game()
	var map: Control = MapScreenScene.instantiate()
	map.start_with(game)
	(Engine.get_main_loop() as SceneTree).root.add_child(map)
	var card: Control = map.get_node("%ChoiceCard")
	assert_true(card.visible, "the game opens on a choice")
	var text := (map.get_node("%ChoiceText") as Label).text
	var tree := _open_tree(map)
	assert_true(tree is TreeScreen, "Evolve opened the tree")
	assert_true(not card.visible, "the card hides under the tree")
	assert_true(not map.clock_runs(), "the choice still holds the clock")
	tree.get_node("%BackButton").pressed.emit()
	assert_eq(map.shown_screen(), map, "back on the map")
	assert_true(card.visible, "the card shows again")
	assert_eq((map.get_node("%ChoiceText") as Label).text, text, "with the same choice")
	assert_true(not map.clock_runs(), "still waiting for the answer")
	map.free()


func test_the_tree_shows_new_ep_and_what_the_species_can_afford() -> void:
	var game := GameState.new_game(42, true)
	var map := _open_answered(game)
	var id := _trait_only_ep_holds_back(game)
	assert_true(id != "", "seed 42 has a trait only EP holds back")
	game.evolution_points = 0
	var tree := _open_tree(map)
	assert_true(game.node_state(id) != GameState.NodeState.CAN_UNLOCK, "too dear at 0 EP")
	game.evolution_points = 100
	map.pass_time(MapClock.step_seconds(map) * 1.5)
	assert_eq(game.node_state(id), GameState.NodeState.CAN_UNLOCK, "affordable now")
	var points: Label = tree.get_node("%TopBar/%Points")
	assert_eq(points.text, "%d EP" % game.evolution_points)
	var button: Button = tree.get_node("%Canvas").get_node(NodePath(id))
	var style := button.get_theme_stylebox("normal") as TideBox
	assert_eq(style.line, TierTabs.DOT_COLOR, "the tree marks it affordable in gold")
	map.free()


func test_a_trait_evolved_on_the_open_tree_shows_on_the_map_after_back() -> void:
	var game := GameState.new_game(42, true)
	var map := _open_answered(game)
	var id := _trait_only_ep_holds_back(game)
	var tree := _open_tree(map)
	(tree.get_node("%Canvas").get_node(NodePath(id)) as Button).pressed.emit()
	tree.get_node("%UnlockButton").pressed.emit()
	assert_true(game.unlocked.has(id), "evolved")
	tree.get_node("%BackButton").pressed.emit()
	var points: Label = map.get_node("%TopBar/%Points")
	assert_eq(points.text, "%d EP" % game.evolution_points, "the map shows the EP it cost")
	map.free()


## A trait the species can evolve with 100 EP and not with none. Leaves game at 100 EP.
func _trait_only_ep_holds_back(game: RefCounted) -> String:
	for entry: Dictionary in game.tree:
		game.evolution_points = 0
		var too_dear: bool = game.can_unlock(entry["id"]) != ""
		game.evolution_points = 100
		if too_dear and game.can_unlock(entry["id"]) == "":
			return entry["id"]
	return ""


func _open_tree(map: Control) -> Control:
	map.get_node("%EvolveButton").pressed.emit()
	return map.shown_screen()


func _set_speed(map: Control, speed: int) -> void:
	var button: Button = map.get("_speed_buttons")[speed]
	button.button_pressed = true
	button.pressed.emit()


## Seed 42 opens on a choice, which holds the clock: Stay answers it.
func _open_answered(game: RefCounted) -> Control:
	var map: Control = MapScreenScene.instantiate()
	map.start_with(game)
	(Engine.get_main_loop() as SceneTree).root.add_child(map)
	map.get_node("%StayButton").pressed.emit()
	return map


## The tree hides the whole map, so Godot does not draw the map under it. Back shows it.
func test_the_map_is_not_drawn_under_the_open_tree() -> void:
	var game := GameState.new_game(42, true)
	var map := _open_answered(game)
	var board: Control = map.get_node("%Board")
	assert_true(board.is_visible_in_tree(), "the board shows")
	var tree := _open_tree(map)
	assert_true(not board.is_visible_in_tree(), "the board is hidden under the tree")
	assert_true(not (map.get("_map_globe") as Control).visible, "and so is the map globe")
	tree.get_node("%BackButton").pressed.emit()
	assert_true(board.is_visible_in_tree(), "Back shows the board again")
	map.free()


func test_the_map_is_not_drawn_under_the_globe_page() -> void:
	var game := GameState.new_game(42, true)
	var map := _open_answered(game)
	var board: Control = map.get_node("%Board")
	map.get_node("%GlobeButton").pressed.emit()
	var page: Control = map.get("_globe_page")
	assert_true(page != null and page.is_visible_in_tree(), "the globe page opened")
	assert_true(not board.is_visible_in_tree(), "the board is hidden under the globe page")
	page.closed.emit()
	assert_true(board.is_visible_in_tree(), "closing it shows the board again")
	map.free()


## The map globe shows again after the cover only when it showed before.
func test_the_map_globe_comes_back_only_if_it_showed() -> void:
	var game := GameState.new_game(42, true)
	var map := _open_answered(game)
	var globe: Control = map.get("_map_globe")
	globe.show_globe()
	_open_tree(map).get_node("%BackButton").pressed.emit()
	assert_true(globe.visible, "the map globe that showed shows again")
	globe.show_board()
	_open_tree(map).get_node("%BackButton").pressed.emit()
	assert_true(not globe.visible, "the hidden map globe stays hidden")
	map.free()


## Under the tree the game goes on: after Back the map shows the year and the
## populations of that moment, with the view and zoom it had.
func test_the_map_shows_the_present_with_its_view_after_the_tree() -> void:
	var game := GameState.new_game(42, true)
	var map := _open_answered(game)
	var board: Control = map.get_node("%Board")
	board.zoom_to(board.zoom_radius * 0.8, board.size / 2.0)
	var view: Vector2 = board.view_center()
	var zoom: float = board.zoom_radius
	var tree := _open_tree(map)
	var year_before := (map.get_node("%TopBar/%Turn") as Label).text
	map.pass_time(MapClock.step_seconds(map) * GameState.SKIP_STEPS * 2)
	tree.get_node("%BackButton").pressed.emit()
	var year := (map.get_node("%TopBar/%Turn") as Label).text
	assert_true(year != year_before, "the year moved under the tree: %s" % year)
	assert_eq(year, (tree.get_node("%TopBar/%Turn") as Label).text, "the map shows that year")
	var shown: Dictionary = board.drawn_populations()
	var drawn := {}
	for region_id: int in shown:
		drawn[region_id] = int(shown[region_id])
	assert_eq(drawn, game.populations, "and the populations of now")
	assert_eq(board.view_center(), view, "the same view")
	assert_eq(board.zoom_radius, zoom, "the same zoom")
	map.free()


## A hidden container is not laid out: after a resize under the tree, the map fits the new
## screen as soon as the tree closes.
func test_the_map_is_laid_out_after_a_resize_under_the_tree() -> void:
	var game := GameState.new_game(42, true)
	var phone := Phone.open(MapScreenScene, func(screen: Control) -> void: screen.start_with(game))
	var map := Phone.screen_of(phone)
	map.get_node("%StayButton").pressed.emit()
	await Phone.lay_out()
	var tree := _open_tree(map)
	await Phone.lay_out()
	var smaller := Vector2i(Phone.SIZE.x, Phone.SIZE.y - 200)
	phone.size = smaller
	await Phone.lay_out()
	tree.get_node("%BackButton").pressed.emit()
	await Phone.lay_out()
	var margin: Control = map.get_node("Margin")
	assert_eq(margin.size, Vector2(smaller), "the map fills the new screen")
	var evolve: Control = map.get_node("%EvolveButton")
	var bottom := evolve.get_global_rect().end.y
	assert_true(bottom <= smaller.y + Phone.SLACK, "Evolve is on the screen: %s" % bottom)
	phone.free()
