## The map screen keeps turn, EP and life in one top bar, and leaves the seed and the EP
## breakdown to the debug screen, so the board gets the room.
extends "res://tests/test_case.gd"

const Phone := preload("res://tests/ui/phone.gd")
const GameState := preload("res://src/game/game_state.gd")
const MapScreenScene := preload("res://src/game/map_screen.tscn")
const ScriptedPlay := preload("res://tools/scripted_play.gd")

const SCRIPTED_TURNS := 20
## The board on seed 5 after SCRIPTED_TURNS turns, while turn, EP, life, seed and the EP
## breakdown took three rows above it.
const BOARD_HEIGHT_BEFORE := 548.0
const BOARD_GAIN := 250.0


func test_the_top_bar_leaves_the_board_room() -> void:
	var game := GameState.new_game(5, true)
	for turn: int in SCRIPTED_TURNS:
		ScriptedPlay.play_turn(game)
	var phone := Phone.open(MapScreenScene, func(screen: Control) -> void: screen.start_with(game))
	await Phone.lay_out()
	var board: Control = Phone.screen_of(phone).get_node("%Board")
	assert_true(
		board.size.y >= BOARD_HEIGHT_BEFORE + BOARD_GAIN, "the board is %d px high" % board.size.y
	)
	assert_eq(Phone.problems(phone), [] as Array[String])
	phone.free()


func test_the_seed_and_the_ep_breakdown_are_only_on_the_debug_screen() -> void:
	var root := (Engine.get_main_loop() as SceneTree).root
	var game := GameState.new_game(42, true)
	game.end_turn()
	var screen: Control = MapScreenScene.instantiate()
	screen.start_with(game)
	root.add_child(screen)
	for label: Node in screen.find_children("*", "Label", true, false):
		var text: String = (label as Label).text
		assert_true(not text.contains("Seed") and not text.contains("Last turn"), text)
	screen.get_node("%DebugButton").pressed.emit()
	var debug: Control = root.get_node("Main")
	assert_eq(debug.get_node("%SeedEdit").text, "42")
	assert_true(debug.get_node("%LastPoints").visible, "the breakdown shows")
	assert_true(debug.get_node("%LastPoints").text.begins_with("Last turn: +"))
	screen.free()
	debug.free()


func test_the_debug_screen_without_a_game_hides_the_breakdown() -> void:
	var debug: Control = (load("res://src/main.tscn") as PackedScene).instantiate()
	debug.start_with(42, true)
	(Engine.get_main_loop() as SceneTree).root.add_child(debug)
	assert_true(not debug.get_node("%LastPoints").visible, "no game, no breakdown")
	debug.free()
