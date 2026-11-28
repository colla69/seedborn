extends "res://tests/test_case.gd"

const MapScreenScene := preload("res://src/game/map_screen.tscn")
const GameState := preload("res://src/game/game_state.gd")
const RegionMap := preload("res://src/world/region_map.gd")


func test_screen_opens_on_a_new_game() -> void:
	var screen := _open_screen(null)
	assert_eq(screen.get_node("%Turn").text, "Turn 1")
	assert_eq(screen.get_node("%Points").text, "0 EP")
	screen.free()


func test_end_turn_raises_the_turn_by_one() -> void:
	var game := GameState.new_game(42, true)
	var screen := _open_screen(game)
	screen.get_node("%EndTurnButton").pressed.emit()
	assert_eq(game.turn, 2)
	assert_eq(screen.get_node("%Turn").text, "Turn 2")
	assert_eq(screen.get_node("%Points").text, "%d EP" % game.evolution_points)
	screen.free()


func test_end_turn_shows_base_and_pressure_points() -> void:
	var game := GameState.new_game(42, true)
	var fits := {"id": "fits", "tier": 1, "requires": {}}
	var never := {"id": "never", "tier": 1, "requires": {"light": {"min": 5}}}
	game.tree = [fits, never]
	game.unlocked = ["fits"] as Array[String]
	game.populations = {0: 100}
	var screen := _open_screen(game)
	assert_eq(screen.get_node("%LastPoints").text, "Last turn: none yet")
	screen.get_node("%EndTurnButton").pressed.emit()
	# One region at full fit: 2 + 1 = 3 base, no pressure.
	assert_eq(screen.get_node("%LastPoints").text, "Last turn: +3 base (2 + 1 region), +0 pressure")
	game.unlocked = ["fits", "never", "never", "never"] as Array[String]
	screen.get_node("%EndTurnButton").pressed.emit()
	# Fit 25: 100 shrinks to 65, 3 base, 65 * 25 / 100 / 3 = 5 pressure.
	assert_eq(screen.get_node("%LastPoints").text, "Last turn: +3 base (2 + 1 region), +5 pressure")
	game.populations[1] = 50
	screen.get_node("%EndTurnButton").pressed.emit()
	assert_eq(
		screen.get_node("%LastPoints").text, "Last turn: +4 base (2 + 2 regions), +5 pressure"
	)
	screen.free()


func test_tap_a_population_then_a_neighbor_then_spread_spreads() -> void:
	var game := GameState.new_game(42, true)
	game.populations = {0: 10}
	game.evolution_points = 3
	var screen := _open_screen(game)
	var board: Control = screen.get_node("%Board")
	board.region_tapped.emit(0)
	assert_eq(board.selected, 0)
	assert_eq(board.lit, RegionMap.neighbors_of(0))
	assert_true(not screen.get_node("%ActionBar").visible, "no buttons before a target")
	board.region_tapped.emit(1)
	assert_eq(game.populations, {0: 10}, "tapping a neighbor only shows the buttons")
	assert_true(screen.get_node("%ActionBar").visible, "buttons for the target")
	assert_eq(screen.get_node("%SpreadButton").text, "Spread (3)")
	assert_eq(screen.get_node("%MoveButton").text, "Move (1)")
	screen.get_node("%SpreadButton").pressed.emit()
	assert_eq(game.populations, {0: 5, 1: 5})
	assert_eq(game.evolution_points, 0)
	assert_eq(board.selected, -1)
	assert_true(not screen.get_node("%ActionBar").visible, "buttons hide after acting")
	screen.free()


func test_move_button_moves_the_whole_population() -> void:
	var game := GameState.new_game(42, true)
	game.populations = {0: 10}
	game.evolution_points = 1
	var screen := _open_screen(game)
	var board: Control = screen.get_node("%Board")
	board.region_tapped.emit(0)
	board.region_tapped.emit(1)
	screen.get_node("%MoveButton").pressed.emit()
	assert_eq(game.populations, {1: 10})
	assert_eq(game.evolution_points, 0)
	screen.free()


func test_unaffordable_buttons_are_disabled_with_the_reason() -> void:
	var game := GameState.new_game(42, true)
	game.populations = {0: 10}
	game.evolution_points = 1
	var screen := _open_screen(game)
	var board: Control = screen.get_node("%Board")
	board.region_tapped.emit(0)
	board.region_tapped.emit(1)
	assert_true(screen.get_node("%SpreadButton").disabled, "1 EP is too few to spread")
	assert_true(not screen.get_node("%MoveButton").disabled, "1 EP is enough to move")
	var info: String = screen.get_node("%Info").text
	assert_true(info.contains("Spread needs 2 more EP."), info)
	screen.free()


func test_tap_without_points_lights_nothing_and_says_why() -> void:
	var game := GameState.new_game(42, true)
	game.populations = {0: 10}
	var screen := _open_screen(game)
	var board: Control = screen.get_node("%Board")
	board.region_tapped.emit(0)
	assert_eq(board.lit, [] as Array[int])
	assert_true(screen.get_node("%Info").text.contains("To spread"), screen.get_node("%Info").text)
	board.region_tapped.emit(1)
	assert_true(screen.get_node("%SpreadButton").disabled, "spread disabled")
	assert_true(screen.get_node("%MoveButton").disabled, "move disabled")
	var info: String = screen.get_node("%Info").text
	assert_true(info.contains("Move needs 1 more EP."), info)
	screen.get_node("%MoveButton").pressed.emit()
	assert_eq(game.populations, {0: 10})
	screen.free()


func test_tapping_a_hex_shows_its_fit() -> void:
	var game := GameState.new_game(42, true)
	var screen := _open_screen(game)
	screen.get_node("%Board").region_tapped.emit(7)
	var info: String = screen.get_node("%Info").text
	assert_true(info.contains("fit %d%%" % game.fit(7)), info)
	screen.free()


func test_tapping_a_hex_names_the_traits_its_biome_lets_evolve() -> void:
	var game := GameState.new_game(42, true)
	var biome: String = game.region_map.regions[7]["biome"]
	game.tree = [
		{"id": "lava_lungs", "name": "Lava Lungs", "tier": 1, "needs_region": [biome]},
		{"id": "magma_crust", "name": "Magma Crust", "tier": 1, "needs_region": ["x", biome]},
		{"id": "elsewhere", "name": "Elsewhere", "tier": 1, "needs_region": ["x"]},
	]
	game.unlocked = [] as Array[String]
	var screen := _open_screen(game)
	screen.get_node("%Board").region_tapped.emit(7)
	var info: String = screen.get_node("%Info").text
	assert_true(info.contains("Here you can evolve: Lava Lungs, Magma Crust"), info)
	assert_true(not info.contains("Elsewhere"), info)
	screen.free()


func test_a_point_on_a_hex_center_finds_that_hex() -> void:
	var screen := _open_screen(GameState.new_game(42, true))
	var board: Control = screen.get_node("%Board")
	board.size = Vector2(672, 600)
	for id: int in RegionMap.COLUMNS * RegionMap.ROWS:
		assert_eq(board.region_at(board.center_of(id)), id)
	assert_eq(board.region_at(Vector2(-10, -10)), -1)
	var width: float = board.center_of(1).x - board.center_of(0).x
	assert_true(width >= 48.0, "hex width %s" % width)
	screen.free()


func test_debug_then_back_keeps_the_game() -> void:
	var root := (Engine.get_main_loop() as SceneTree).root
	var game := GameState.new_game(42, true)
	game.end_turn()
	var screen := _open_screen(game)
	screen.get_node("%DebugButton").pressed.emit()
	var debug: Control = root.get_node("Main")
	assert_eq(debug.get_node("%SeedEdit").text, "42")
	debug.get_node("%BackButton").pressed.emit()
	var back: Control = root.get_node("MapScreen")
	assert_eq(back.get_node("%Turn").text, "Turn 2")
	screen.free()
	debug.free()
	back.free()


func test_debug_new_seed_then_back_starts_a_game_on_that_seed() -> void:
	var root := (Engine.get_main_loop() as SceneTree).root
	var game := GameState.new_game(42, true)
	game.end_turn()
	var screen := _open_screen(game)
	screen.get_node("%DebugButton").pressed.emit()
	var debug: Control = root.get_node("Main")
	var edit: LineEdit = debug.get_node("%SeedEdit")
	edit.text = "7"
	edit.text_submitted.emit("7")
	debug.get_node("%BackButton").pressed.emit()
	var back: Control = root.get_node("MapScreen")
	assert_eq(back.get_node("%Turn").text, "Turn 1")
	var shown := _debug_view_of(back)
	assert_eq(shown.get_node("%SeedEdit").text, "7")
	assert_true(shown.get_node("%MildToggle").button_pressed, "Mild stays on")
	for node: Node in [screen, debug, back, shown]:
		node.free()


func test_debug_typed_seed_then_back_starts_a_game_on_that_seed() -> void:
	var root := (Engine.get_main_loop() as SceneTree).root
	var game := GameState.new_game(42, true)
	game.end_turn()
	var screen := _open_screen(game)
	screen.get_node("%DebugButton").pressed.emit()
	var debug: Control = root.get_node("Main")
	(debug.get_node("%SeedEdit") as LineEdit).text = "7"
	debug.get_node("%BackButton").pressed.emit()
	var back: Control = root.get_node("MapScreen")
	assert_eq(back.get_node("%Turn").text, "Turn 1")
	var shown := _debug_view_of(back)
	assert_eq(shown.get_node("%SeedEdit").text, "7")
	for node: Node in [screen, debug, back, shown]:
		node.free()


func test_debug_invalid_typed_seed_then_back_keeps_the_game() -> void:
	var root := (Engine.get_main_loop() as SceneTree).root
	var game := GameState.new_game(42, true)
	game.end_turn()
	var screen := _open_screen(game)
	screen.get_node("%DebugButton").pressed.emit()
	var debug: Control = root.get_node("Main")
	(debug.get_node("%SeedEdit") as LineEdit).text = "abc"
	debug.get_node("%BackButton").pressed.emit()
	var back: Control = root.get_node("MapScreen")
	assert_eq(back.get_node("%Turn").text, "Turn 2")
	var shown := _debug_view_of(back)
	assert_eq(shown.get_node("%SeedEdit").text, "42")
	for node: Node in [screen, debug, back, shown]:
		node.free()


func test_debug_mild_toggle_then_back_starts_a_game_with_that_setting() -> void:
	for mild: bool in [true, false]:
		var root := (Engine.get_main_loop() as SceneTree).root
		var game := GameState.new_game(42, mild)
		game.end_turn()
		var screen := _open_screen(game)
		screen.get_node("%DebugButton").pressed.emit()
		var debug: Control = root.get_node("Main")
		debug.get_node("%MildToggle").button_pressed = not mild
		debug.get_node("%BackButton").pressed.emit()
		var back: Control = root.get_node("MapScreen")
		assert_eq(back.get_node("%Turn").text, "Turn 1")
		var shown := _debug_view_of(back)
		assert_eq(shown.get_node("%SeedEdit").text, "42")
		assert_eq(shown.get_node("%MildToggle").button_pressed, not mild)
		for node: Node in [screen, debug, back, shown]:
			node.free()


func test_debug_globe_and_back_twice_keeps_the_game() -> void:
	var root := (Engine.get_main_loop() as SceneTree).root
	var game := GameState.new_game(42, true)
	game.end_turn()
	var screen := _open_screen(game)
	screen.get_node("%DebugButton").pressed.emit()
	var debug: Control = root.get_node("Main")
	debug.get_node("%GlobeButton").pressed.emit()
	var preview: Control = root.get_node("GlobePreview")
	preview.get_node("%BackButton").pressed.emit()
	var debug_again: Control = root.get_node("Main")
	debug_again.get_node("%BackButton").pressed.emit()
	var back: Control = root.get_node("MapScreen")
	assert_eq(back.get_node("%Turn").text, "Turn 2")
	for node: Node in [screen, debug, preview, debug_again, back]:
		node.free()


## Opens the debug screen from the map, which shows the seed and Mild of the map's game.
func _debug_view_of(map: Control) -> Control:
	map.get_node("%DebugButton").pressed.emit()
	return (Engine.get_main_loop() as SceneTree).root.get_node("Main")


func _open_screen(game: RefCounted) -> Control:
	var screen: Control = MapScreenScene.instantiate()
	if game != null:
		screen.start_with(game)
	(Engine.get_main_loop() as SceneTree).root.add_child(screen)
	return screen
