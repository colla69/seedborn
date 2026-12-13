extends "res://tests/test_case.gd"

const MapScreenScene := preload("res://src/game/map_screen.tscn")
const GameState := preload("res://src/game/game_state.gd")
const RegionMap := preload("res://src/world/region_map.gd")
const Phone := preload("res://tests/ui/phone.gd")
const Narration := preload("res://src/story/narration.gd")
const OpenMap := preload("res://tests/game/open_map.gd")
const DebugScene := preload("res://src/main.tscn")
const MapClock := preload("res://tests/game/map_clock.gd")
const FitTraits := preload("res://tests/game/fit_traits.gd")

## The land of the target in the travel tests: its weights give the numbers and stats in
## their menu texts, wherever the target lies on the map.
const TRAVEL_LAND := "deep_caves"

var _year_after_one_skip := "Year %s" % GameState.grouped(GameState.SKIP_YEARS)


func test_screen_opens_on_a_new_game() -> void:
	var screen := _open_screen(null)
	assert_eq(screen.get_node("%TopBar/%Turn").text, "Year 0")
	assert_eq(screen.get_node("%TopBar/%Points").text, "%d EP" % GameState.START_POINTS)
	screen.free()


func test_end_turn_raises_the_turn_by_one() -> void:
	var game := GameState.new_game(42, true)
	var screen := _open_screen(game)
	MapClock.run_skip(screen)
	assert_eq(game.turn, 2)
	assert_eq(screen.get_node("%TopBar/%Turn").text, _year_after_one_skip)
	# The bar counts the points in as they fly to it.
	screen.get("_point_fly").land_all()
	assert_eq(screen.get_node("%TopBar/%Points").text, "%d EP" % game.evolution_points)
	screen.free()


func test_end_turn_shows_the_narrators_text_of_the_turn() -> void:
	var game := GameState.new_game(42, true)
	var screen := _open_screen(game)
	var story: Label = screen.get_node("%Story")
	var strip: Control = screen.get_node("%StoryStrip")
	screen.get_node("%StayButton").pressed.emit()
	MapClock.run_skip(screen)
	assert_true(strip.visible, "a story after the first turn")
	assert_eq(story.text, Narration.text_of(game.last_story))
	assert_true(not story.text.is_empty(), "the text of the first turn")
	screen.free()


func test_debug_screen_shows_base_and_pressure_points_of_the_last_turn() -> void:
	var game := FitTraits.level_lands(GameState.new_game(42, true))
	var fits := FitTraits.full()
	fits.merge({"id": "fits", "name": "Fits", "tier": 1})
	var quarter := FitTraits.at(25)
	quarter.merge({"id": "quarter", "name": "Quarter", "tier": 1})
	game.tree = [fits, quarter]
	game.unlocked = ["fits"] as Array[String]
	game.populations = {0: 10000}
	var screen := _open_screen(game)
	assert_eq(_last_points_on_debug(game), "Last 1,000 years: none yet")
	MapClock.run_skip(screen)
	# One region at full fit: 2 base, as fewer than 5 regions add nothing, no pressure.
	assert_eq(
		_last_points_on_debug(game), "Last 1,000 years: +2 base (2 + 1 region / 5), +0 pressure"
	)
	game.unlocked = ["quarter"] as Array[String]
	MapClock.run_skip(screen)
	# Fit 25 feeds 20, and the hungry fall toward it over the skip's steps. 3 base, and
	# each step's share of the size after it, times 25 / 100 / 3, of pressure. 2 base.
	var pressure := 0
	for step: int in GameState.SKIP_STEPS:
		var size: int = game.last_steps[step][0]
		var per_skip := floori(floori(floori(size / 100.0) * 25 / 100.0) / 3.0)
		pressure += floori(per_skip * (step + 1) / 4.0) - floori(per_skip * step / 4.0)
	assert_true(pressure > 0, "pressure on %s" % str(game.last_steps))
	assert_eq(
		_last_points_on_debug(game),
		"Last 1,000 years: +2 base (2 + 1 region / 5), +%d pressure" % pressure
	)
	game.populations[1] = 5000
	MapClock.run_skip(screen)
	assert_eq(
		_last_points_on_debug(game),
		"Last 1,000 years: +2 base (2 + 2 regions / 5), +%d pressure" % game.last_pressure_points
	)
	assert_true(game.last_pressure_points >= 2, "pressure from both regions")
	screen.free()


## The %LastPoints text of a debug screen opened from game.
func _last_points_on_debug(game: RefCounted) -> String:
	var debug: Control = DebugScene.instantiate()
	debug.start_with(game.world_seed, game.mild)
	debug.keep_game(game)
	(Engine.get_main_loop() as SceneTree).root.add_child(debug)
	var text: String = debug.get_node("%LastPoints").text
	debug.free()
	return text


func test_tap_a_population_then_a_neighbor_then_spread_spreads() -> void:
	var game := OpenMap.all_open(GameState.new_game(42, true))
	var target: int = RegionMap.neighbors_of(7)[0]
	game.region_map.regions[target]["biome"] = TRAVEL_LAND
	game.populations = {7: 2400}
	game.evolution_points = 3
	var screen := _open_screen(game)
	var board: Control = screen.get_node("%Board")
	var menu: Control = screen.get_node("%ActionMenu")
	board.region_tapped.emit(7)
	assert_eq(board.selected, 7)
	for neighbor: int in RegionMap.neighbors_of(7):
		assert_true(board.lit.has(neighbor), "every neighbour is lit, and the hexes a move reaches")
	assert_true(not menu.visible, "no menu before a target")
	board.region_tapped.emit(target)
	assert_eq(game.populations, {7: 2400}, "tapping a neighbor only opens the menu")
	assert_true(menu.visible, "menu on the target")
	# Of those who go, those whose travel fit fails them die on the way; the second line names
	# the stats that weigh most for the trip.
	assert_eq(
		screen.get_node("%SpreadChoice").text,
		"Spread\n1,200 go, 900 arrive, 1,200 stay · into 3 hexes\nSEN 5 · FER 5 · SPD 5"
	)
	assert_eq(
		screen.get_node("%MoveChoice").text,
		"Move\nall 2,400 go, 1,900 arrive\nSEN 5 · STL 5 · SPD 5"
	)
	screen.get_node("%SpreadChoice").pressed.emit()
	assert_eq(game.populations, {7: 1200, target: 300, 1: 300, 15: 300}, "as the menu said")
	assert_eq(game.evolution_points, 3, "a spread costs no points")
	assert_eq(board.selected, -1)
	assert_true(not menu.visible, "the menu closes after acting")
	screen.free()


func test_move_in_the_menu_moves_the_whole_population() -> void:
	var game := OpenMap.all_open(GameState.new_game(42, true))
	var target: int = RegionMap.neighbors_of(7)[0]
	game.region_map.regions[target]["biome"] = TRAVEL_LAND
	game.populations = {7: 1000}
	game.evolution_points = 0
	var screen := _open_screen(game)
	var board: Control = screen.get_node("%Board")
	board.region_tapped.emit(7)
	board.region_tapped.emit(target)
	screen.get_node("%MoveChoice").pressed.emit()
	assert_eq(game.populations, {target: 800}, "all go, and a travel fit below 100 loses some")
	assert_eq(game.evolution_points, 0)
	screen.free()


func test_move_says_how_many_stay_when_the_target_is_nearly_full() -> void:
	var game := OpenMap.all_open(GameState.new_game(42, true))
	game.region_map.regions[1]["biome"] = TRAVEL_LAND
	game.populations = {0: 3000, 1: GameState.MAX_POPULATION - 2000}
	var screen := _open_screen(game)
	var board: Control = screen.get_node("%Board")
	board.region_tapped.emit(0)
	board.region_tapped.emit(1)
	assert_eq(
		screen.get_node("%MoveChoice").text,
		"Move\n2,000 go, 1,600 arrive, 1,000 stay\nSEN 5 · STL 5 · SPD 5"
	)
	screen.get_node("%MoveChoice").pressed.emit()
	assert_eq(game.populations, {0: 1000, 1: GameState.MAX_POPULATION - 400}, "as the menu said")
	game.populations[1] = GameState.MAX_POPULATION
	board.region_tapped.emit(0)
	board.region_tapped.emit(1)
	assert_eq(screen.get_node("%MoveChoice").text, "Move\nno room there")
	assert_true(screen.get_node("%MoveChoice").disabled, "a full target")
	screen.free()


func test_spread_and_move_without_points_are_open() -> void:
	var game := OpenMap.all_open(GameState.new_game(42, true))
	game.region_map.regions[1]["biome"] = TRAVEL_LAND
	game.populations = {0: 1000}
	game.evolution_points = 0
	var screen := _open_screen(game)
	var board: Control = screen.get_node("%Board")
	board.region_tapped.emit(0)
	board.region_tapped.emit(1)
	var spread: Button = screen.get_node("%SpreadChoice")
	assert_true(not spread.disabled, "0 EP can spread")
	assert_eq(
		spread.text, "Spread\n500 go, 300 arrive, 500 stay · into 2 hexes\nSEN 5 · FER 5 · SPD 5"
	)
	assert_true(not screen.get_node("%MoveChoice").disabled, "0 EP can move")
	spread.pressed.emit()
	assert_eq(game.populations, {0: 500, 1: 200, 2: 100})
	assert_eq(game.evolution_points, 0)
	screen.free()


func test_a_small_population_cannot_spread_and_says_why() -> void:
	var game := OpenMap.all_open(GameState.new_game(42, true))
	game.populations = {0: GameState.SPREAD_MIN_POPULATION - 1}
	game.evolution_points = 5
	var screen := _open_screen(game)
	var board: Control = screen.get_node("%Board")
	board.region_tapped.emit(0)
	board.region_tapped.emit(1)
	var spread: Button = screen.get_node("%SpreadChoice")
	assert_true(spread.disabled, "too few to spread")
	assert_eq(spread.text, "Spread\nneeds 400 here")
	screen.free()


func test_tap_where_nothing_can_go_lights_nothing_and_says_why() -> void:
	var game := OpenMap.all_open(GameState.new_game(42, true))
	# Every other hex is full, so a move, which reaches past the neighbours, has nowhere to end.
	var populations := {0: GameState.SPREAD_MIN_POPULATION - 1}
	for id: int in range(1, game.region_map.regions.size()):
		populations[id] = GameState.MAX_POPULATION
	game.populations = populations.duplicate()
	var screen := _open_screen(game)
	var board: Control = screen.get_node("%Board")
	board.region_tapped.emit(0)
	assert_eq(board.lit, [] as Array[int])
	var info: String = screen.get_node("%Info").text
	assert_true(info.contains("To spread: a population of 400."), info)
	assert_true(not info.contains("EP"), info)
	board.region_tapped.emit(1)
	var move: Button = screen.get_node("%MoveChoice")
	assert_true(screen.get_node("%SpreadChoice").disabled, "spread disabled")
	assert_true(move.disabled, "move disabled")
	assert_eq(move.text, "Move\nno room there")
	move.pressed.emit()
	assert_eq(game.populations, populations)
	screen.free()


func test_a_tap_outside_closes_the_menu_and_a_tap_on_a_neighbor_moves_it() -> void:
	var game := GameState.new_game(42, true)
	var neighbors: Array[int] = RegionMap.neighbors_of(7)
	game.populations = {7: 1000}
	game.evolution_points = 3
	var phone := Phone.open(MapScreenScene, func(screen: Control) -> void: screen.start_with(game))
	var screen := Phone.screen_of(phone)
	# Seed 42 opens on a choice, whose popup takes every tap until it is answered.
	screen.get_node("%StayButton").pressed.emit()
	await Phone.lay_out()
	var board: Control = screen.get_node("%Board")
	var menu: Control = screen.get_node("%ActionMenu")
	_tap(phone, board.global_position + board.center_of(7))
	_tap(phone, board.global_position + board.center_of(neighbors[0]))
	assert_true(menu.visible, "the menu opens on a tap")
	var first := menu.position
	_tap(phone, board.global_position + board.center_of(neighbors[1]))
	assert_true(menu.visible, "the menu moves to the other neighbor")
	assert_true(menu.position != first, "at %s, as before" % menu.position)
	(screen.get_node("%Info") as RichTextLabel).text = "a line\n".repeat(10)
	await Phone.lay_out()
	var field: Rect2 = board.hex_rect(neighbors[1])
	field.position += board.global_position
	assert_true(
		not menu.get_global_rect().intersects(field),
		"a shrunk board moves the menu: %s on %s" % [menu.get_global_rect(), field]
	)
	_tap(phone, (screen.get_node("%TopBar/%Turn") as Control).get_global_rect().get_center())
	assert_true(not menu.visible, "a tap outside closes the menu")
	assert_eq(board.selected, 7, "and keeps the selection")
	assert_eq(game.populations, {7: 1000})
	phone.free()


## The Map guide has no biome rows, so the tapped hex explains its biome right under its name.
func test_tapping_a_hex_shows_its_fit_and_its_biome_line_under_it() -> void:
	var game := GameState.new_game(42, true)
	game.region_map.regions[7]["biome"] = "shallows"
	var screen := _open_screen(game)
	screen.get_node("%Board").region_tapped.emit(7)
	var lines: PackedStringArray = (screen.get_node("%Info").text as String).split("\n")
	assert_eq(lines[0], "Shallows — fit %d%%" % game.fit(7))
	assert_eq(lines[1], "Shallow water along the coast.")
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
	var on_board := 0
	for id: int in RegionMap.columns * RegionMap.rows:
		var center: Vector2 = board.center_of(id)
		if Rect2(Vector2.ZERO, board.size).has_point(center):
			on_board += 1
			assert_eq(board.region_at(center), id)
	assert_true(on_board >= 10, "%d hexes on the board" % on_board)
	assert_eq(board.region_at(Vector2(-10, -10)), -1)
	assert_true(board.hex_rect(0).size.x >= 48.0, "hex width %s" % board.hex_rect(0).size.x)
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
	assert_eq(back.get_node("%TopBar/%Turn").text, _year_after_one_skip)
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
	assert_eq(back.get_node("%TopBar/%Turn").text, "Year 0")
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
	assert_eq(back.get_node("%TopBar/%Turn").text, "Year 0")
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
	assert_eq(back.get_node("%TopBar/%Turn").text, _year_after_one_skip)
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
		assert_eq(back.get_node("%TopBar/%Turn").text, "Year 0")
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
	assert_eq(back.get_node("%TopBar/%Turn").text, _year_after_one_skip)
	for node: Node in [screen, debug, preview, debug_again, back]:
		node.free()


## Opens the debug screen from the map, which shows the seed and Mild of the map's game.
func _debug_view_of(map: Control) -> Control:
	map.get_node("%DebugButton").pressed.emit()
	return (Engine.get_main_loop() as SceneTree).root.get_node("Main")


## A finger press and lift at a point in the phone's viewport.
static func _tap(phone: SubViewport, at: Vector2) -> void:
	for pressed: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.position = at
		click.global_position = at
		click.pressed = pressed
		phone.push_input(click, true)


func _open_screen(game: RefCounted) -> Control:
	var screen: Control = MapScreenScene.instantiate()
	if game != null:
		screen.start_with(game)
	(Engine.get_main_loop() as SceneTree).root.add_child(screen)
	return screen
