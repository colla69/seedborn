## The map screen keeps turn, EP and life in one top bar, and leaves the seed and the EP
## breakdown to the debug screen, so the board gets the room.
extends "res://tests/test_case.gd"

const Phone := preload("res://tests/ui/phone.gd")
const GameState := preload("res://src/game/game_state.gd")
const MapScreenScene := preload("res://src/game/map_screen.tscn")
const ScriptedPlay := preload("res://tools/scripted_play.gd")
const DebugScene := preload("res://src/main.tscn")
const DragInput := preload("res://tests/ui/drag_input.gd")

const SCRIPTED_TURNS := 20


## On seed 5 after SCRIPTED_TURNS turns, with the story strip and Info in their own rows,
## the board is still tall enough that only its width limits the hexes.
func test_the_top_bar_leaves_the_board_room() -> void:
	var game := GameState.new_game(5, true)
	for turn: int in SCRIPTED_TURNS:
		ScriptedPlay.play_turn(game)
	var phone := Phone.open(MapScreenScene, func(screen: Control) -> void: screen.start_with(game))
	await Phone.lay_out()
	var board: Control = Phone.screen_of(phone).get_node("%Board")
	var hex_width: float = board.hex_rect(0).size.x
	var full_width: float = board.size.x / board.WIDTH_IN_HEXES
	assert_true(is_equal_approx(hex_width, full_width), "hexes %d px wide" % hex_width)
	assert_eq(Phone.problems(phone), [] as Array[String])
	phone.free()


## Info keeps its height and scrolls a long text, so a tap on a region moves neither the
## board nor its hexes, and the player can tap a neighbor next.
func test_a_longer_info_does_not_move_the_hexes() -> void:
	var game := GameState.new_game(5, true)
	for turn: int in SCRIPTED_TURNS:
		ScriptedPlay.play_turn(game)
	var phone := Phone.open(MapScreenScene, func(screen: Control) -> void: screen.start_with(game))
	await Phone.lay_out()
	var screen := Phone.screen_of(phone)
	var board: Control = screen.get_node("%Board")
	var held: int = game.populations.keys()[0]
	var before: Rect2 = board.get_global_rect()
	var hex: Rect2 = board.hex_rect(held)
	board.region_tapped.emit(held)
	await Phone.lay_out()
	assert_eq(board.get_global_rect(), before, "the region's text takes no room from the board")
	assert_eq(board.global_position + board.hex_rect(held).position, before.position + hex.position)
	phone.free()


## A text longer than Info's area scrolls inside it.
func test_a_long_info_scrolls_inside_its_area() -> void:
	var game := GameState.new_game(5, true)
	var phone := Phone.open(MapScreenScene, func(screen: Control) -> void: screen.start_with(game))
	await Phone.lay_out()
	var screen := Phone.screen_of(phone)
	var area: ScrollContainer = screen.get_node("%InfoScroll")
	var height := area.size.y
	(screen.get_node("%Info") as RichTextLabel).text = "a line\n".repeat(20)
	await Phone.lay_out()
	assert_eq(area.size.y, height, "the area keeps its height")
	assert_true(area.get_v_scroll_bar().max_value > height, "the text is taller than its area")
	phone.free()


## A finger on the Info text scrolls it, as on a phone, although the label inside stops
## the press. The screen sits in the root viewport, since DragInput feeds the root.
func test_a_drag_scrolls_the_info() -> void:
	var root := (Engine.get_main_loop() as SceneTree).root
	var screen: Control = MapScreenScene.instantiate()
	screen.start_with(GameState.new_game(5, true))
	root.add_child(screen)
	(screen.get_node("%Info") as RichTextLabel).text = "a line\n".repeat(20)
	await DragInput.lay_out()
	var area: ScrollContainer = screen.get_node("%InfoScroll")
	var start := area.get_global_rect().get_center() + Vector2(0, 40)
	await DragInput.drag(start, start - Vector2(0, 60))
	assert_true(area.scroll_vertical > 0, "the drag scrolled the Info text")
	screen.free()


func test_the_seed_and_the_ep_breakdown_are_only_on_the_debug_screen() -> void:
	var root := (Engine.get_main_loop() as SceneTree).root
	var game := GameState.new_game(42, true)
	game.end_turn()
	var screen: Control = MapScreenScene.instantiate()
	screen.start_with(game)
	root.add_child(screen)
	for label: Node in screen.find_children("*", "Label", true, false):
		var text: String = (label as Label).text
		assert_true(not text.contains("Seed") and not text.contains("Last skip"), text)
	screen.get_node("%DebugButton").pressed.emit()
	var debug: Control = root.get_node("Main")
	assert_eq(debug.get_node("%SeedEdit").text, "42")
	assert_true(debug.get_node("%LastPoints").visible, "the breakdown shows")
	assert_true(debug.get_node("%LastPoints").text.begins_with("Last skip: +"))
	screen.free()
	debug.free()


func test_the_breakdown_hides_while_the_debug_screen_shows_another_seed() -> void:
	var game := GameState.new_game(42, true)
	game.end_turn()
	var debug: Control = DebugScene.instantiate()
	debug.start_with(42, true)
	debug.keep_game(game)
	(Engine.get_main_loop() as SceneTree).root.add_child(debug)
	var label: Control = debug.get_node("%LastPoints")
	assert_true(label.visible, "the game's own seed")
	(debug.get_node("%SeedEdit") as LineEdit).text_submitted.emit("7")
	assert_true(not label.visible, "another seed")
	(debug.get_node("%SeedEdit") as LineEdit).text_submitted.emit("42")
	debug.get_node("%MildToggle").button_pressed = false
	assert_true(not label.visible, "another Mild")
	debug.free()


func test_the_debug_screen_without_a_game_hides_the_breakdown() -> void:
	var debug: Control = DebugScene.instantiate()
	debug.start_with(42, true)
	(Engine.get_main_loop() as SceneTree).root.add_child(debug)
	assert_true(not debug.get_node("%LastPoints").visible, "no game, no breakdown")
	debug.free()
