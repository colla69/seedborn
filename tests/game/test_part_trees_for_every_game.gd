## Every new game grows on the parts of the animal: from Debug, from the book and on first
## launch. The Debug switch "Part trees" is gone.
extends "res://tests/test_case.gd"

const DebugScene := preload("res://src/main.tscn")
const PartTreeScreen := preload("res://src/game/part_tree_screen.gd")
const MapScene := preload("res://src/game/map_screen.tscn")
const GameState := preload("res://src/game/game_state.gd")
const ThreeTreeGame := preload("res://src/game/three_tree_game.gd")

const SETTINGS_PATH := "user://test_part_trees_for_every_game.cfg"
const SEED := 42


func test_a_new_game_grows_on_the_parts_of_the_animal() -> void:
	for world_seed: int in [1, 7, 42]:
		var game := GameState.new_game(world_seed, world_seed != 7)
		assert_true(ThreeTreeGame.has_parts(game.three), "seed %d on the part trees" % world_seed)


func test_the_debug_screen_has_no_part_trees_switch() -> void:
	var debug := _open_debug(null)
	assert_eq(debug.find_child("PartTreesToggle", true, false), null, "the switch is gone")
	debug.free()


func test_a_new_game_from_debug_grows_on_the_parts() -> void:
	var debug := _open_debug(null)
	debug.get_node("%BackButton").pressed.emit()
	var root := (Engine.get_main_loop() as SceneTree).root
	var map: Control = root.get_child(root.get_child_count() - 1)
	assert_true(ThreeTreeGame.has_parts(map.get("_game").three), "a game of part trees")
	map.free()
	if is_instance_valid(debug):
		debug.free()


func test_evolve_on_the_map_opens_the_part_tree_screen() -> void:
	var map := _open_map(GameState.new_game(SEED, true))
	map.get_node("%EvolveButton").pressed.emit()
	var shown: Control = map.shown_screen()
	assert_eq(shown.get_script(), PartTreeScreen, "the screen of the part trees")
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
