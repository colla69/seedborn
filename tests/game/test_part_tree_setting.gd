## The Debug switch "Part trees": saved like the pace, counted for the next new game only,
## and the tree screen the map opens for each kind of game.
extends "res://tests/test_case.gd"

const DebugScene := preload("res://src/main.tscn")
const PartTreeScreen := preload("res://src/game/part_tree_screen.gd")
const ThreeTreeScreen := preload("res://src/game/three_tree_screen.gd")
const MapScene := preload("res://src/game/map_screen.tscn")
const GameState := preload("res://src/game/game_state.gd")
const ThreeTreeGame := preload("res://src/game/three_tree_game.gd")
const PartTreeSetting := preload("res://src/game/part_tree_setting.gd")

const SETTINGS_PATH := "user://test_part_tree_settings.cfg"
const SEED := 42


func test_the_switch_is_off_by_default_and_survives_a_restart() -> void:
	DirAccess.remove_absolute(SETTINGS_PATH)
	assert_true(not PartTreeSetting.is_on(SETTINGS_PATH), "off by default")
	var debug := _open_debug(null)
	assert_true(not debug.get_node("%PartTreesToggle").button_pressed, "shown off")
	debug.get_node("%PartTreesToggle").button_pressed = true
	debug.free()
	assert_true(PartTreeSetting.is_on(SETTINGS_PATH), "saved")
	var again := _open_debug(null)
	assert_true(again.get_node("%PartTreesToggle").button_pressed, "shown on after a restart")
	again.free()


func test_the_switch_does_not_change_a_running_game() -> void:
	PartTreeSetting.save(SETTINGS_PATH, false)
	var game := GameState.new_game(SEED, true)
	var debug := _open_debug(game)
	debug.get_node("%PartTreesToggle").button_pressed = true
	debug.get_node("%BackButton").pressed.emit()
	var root := (Engine.get_main_loop() as SceneTree).root
	var map: Control = root.get_child(root.get_child_count() - 1)
	assert_true(map.get("_game") == game, "Back gives back the running game")
	assert_true(not ThreeTreeGame.has_parts(game.three), "still on dealt paths")
	map.free()
	if is_instance_valid(debug):
		debug.free()


func test_a_new_game_from_debug_takes_the_kind_of_the_switch() -> void:
	PartTreeSetting.save(SETTINGS_PATH, true)
	var debug := _open_debug(null)
	debug.get_node("%BackButton").pressed.emit()
	var root := (Engine.get_main_loop() as SceneTree).root
	var map: Control = root.get_child(root.get_child_count() - 1)
	assert_true(ThreeTreeGame.has_parts(map.get("_game").three), "a game of part trees")
	map.free()
	if is_instance_valid(debug):
		debug.free()


func test_the_debug_screen_has_no_list_of_choices_any_more() -> void:
	var debug := _open_debug(GameState.new_game(SEED, true, true))
	assert_eq(debug.find_child("PartChoices", true, false), null, "the plain list is gone")
	debug.free()


func test_evolve_on_the_map_opens_the_part_tree_screen_for_a_game_of_part_trees() -> void:
	var map := _open_map(GameState.new_game(SEED, true, true))
	map.get_node("%EvolveButton").pressed.emit()
	var shown: Control = map.shown_screen()
	assert_eq(shown.get_script(), PartTreeScreen, "the screen of the part trees")
	map.free()


func test_evolve_on_the_map_opens_the_old_tree_screen_with_part_trees_off() -> void:
	var map := _open_map(GameState.new_game(SEED, true))
	map.get_node("%EvolveButton").pressed.emit()
	var shown: Control = map.shown_screen()
	assert_eq(shown.get_script(), ThreeTreeScreen, "the screen of the dealt paths")
	map.free()


func _open_map(game: RefCounted) -> Control:
	var map: Control = MapScene.instantiate()
	map.clock_settings_path = SETTINGS_PATH
	map.start_with(game)
	(Engine.get_main_loop() as SceneTree).root.add_child(map)
	return map


func _open_debug(game: RefCounted) -> Control:
	var debug: Control = DebugScene.instantiate()
	debug.clock_settings_path = SETTINGS_PATH
	debug.start_with(SEED, true)
	if game != null:
		debug.keep_game(game)
	(Engine.get_main_loop() as SceneTree).root.add_child(debug)
	return debug
