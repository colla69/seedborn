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
const FightGame := preload("res://tests/game/fight_game.gd")
const Instinct := preload("res://src/game/instinct.gd")
const Niche := preload("res://src/game/niche.gd")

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
	var game := FitTraits.level_lands(OpenMap.home_everywhere(GameState.new_game(42, true)))
	var fits := FitTraits.full()
	fits.merge({"id": "fits", "name": "Fits", "tier": 1})
	var quarter := FitTraits.at(25)
	quarter.merge({"id": "quarter", "name": "Quarter", "tier": 1})
	game.tree = [fits, quarter]
	game.unlocked = ["fits"] as Array[String]
	FightGame.changed(game)
	game.populations = {0: 10000}
	var screen := _open_screen(game)
	assert_eq(_last_points_on_debug(game), "Last 1,000 years: none yet")
	MapClock.run_skip(screen)
	# One region at full fit: 2 base, as fewer than 5 regions add nothing, no pressure.
	assert_eq(
		_last_points_on_debug(game), "Last 1,000 years: +2 base (2 + 1 region / 5), +0 pressure"
	)
	game.unlocked = ["quarter"] as Array[String]
	FightGame.changed(game)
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


## A tap on a free hex opens a menu with one button, Head here, which makes it the heading
## and marks it. A second tap on it offers Stop heading, which clears it.
func test_head_here_on_a_free_hex_sets_the_heading_and_stop_heading_clears_it() -> void:
	var game := GameState.new_game(42, true)
	game.populations = {7: 1000}
	var target := _free_hex(game)
	var screen := _open_screen(game)
	var board: Control = screen.get_node("%Board")
	var menu: Control = screen.get_node("%ActionMenu")
	var head: Button = screen.get_node("%HeadChoice")
	board.region_tapped.emit(target)
	assert_true(menu.visible, "a menu on the free hex")
	var shown: Array[String] = []
	for choice: Button in screen.get_node("%ActionMenu/Choices").get_children():
		if choice.visible:
			shown.append(choice.text)
	assert_eq(shown, ["Head here"] as Array[String], "only Head here, no Spread or Move")
	head.pressed.emit()
	assert_eq(game.heading, target)
	assert_eq(board.heading, target, "the board marks the heading")
	assert_true(not menu.visible, "the menu closes")
	assert_eq(board.selected, target, "and the hex stays lifted")
	board.region_tapped.emit(target)
	assert_eq(board.selected, -1, "a second tap puts it down")
	board.region_tapped.emit(target)
	assert_eq(head.text, "Stop heading")
	head.pressed.emit()
	assert_eq(game.heading, GameState.NO_REGION)
	assert_eq(board.heading, GameState.NO_REGION, "the mark is gone")
	assert_eq(game.populations, {7: 1000}, "steering moves nobody")
	screen.free()


func test_each_mood_button_sets_the_mood_and_one_is_pressed_at_a_time() -> void:
	var game := GameState.new_game(42, true)
	var screen := _open_screen(game)
	var moods: Control = screen.get_node("%MoodButtons")
	var names := {
		Instinct.EXPAND: "ExpandButton",
		Instinct.SETTLE: "SettleButton",
		Instinct.HOLD: "HoldButton"
	}
	assert_true((moods.get_node(names[game.mood]) as Button).button_pressed, "the game's mood")
	for mood: String in Instinct.MOODS:
		var button: Button = moods.get_node(names[mood])
		button.button_pressed = true
		assert_eq(game.mood, mood)
		for other: Button in moods.get_children():
			assert_eq(other.button_pressed, other == button, other.name)
	screen.free()


## A closed hex offers no Head here: the species could never get there.
func test_a_closed_hex_offers_no_head_here() -> void:
	var game := GameState.new_game(42, true)
	game.populations = {7: 1000}
	var closed := _first_hex(game, func(id: int) -> bool: return not game.is_open(id))
	assert_true(closed >= 0, "seed 42 has a closed hex")
	var screen := _open_screen(game)
	screen.get_node("%Board").region_tapped.emit(closed)
	assert_true(not screen.get_node("%ActionMenu").visible, "no menu, so no Head here")
	screen.free()


## A hex none of the species lives on and no rival competes for.
func _free_hex(game: RefCounted) -> int:
	return _first_hex(
		game,
		func(id: int) -> bool:
			return (
				game.is_open(id)
				and not game.populations.has(id)
				and not Niche.competitor_at(game, id)
			)
	)


func _first_hex(game: RefCounted, wanted: Callable) -> int:
	for id: int in game.region_map.regions.size():
		if wanted.call(id):
			return id
	return -1


func test_a_tap_outside_closes_the_menu_and_a_tap_on_a_neighbor_moves_it() -> void:
	var game := GameState.new_game(42, true)
	var neighbors: Array[int] = RegionMap.neighbors_of(7)
	game.populations = {7: 1000}
	game.evolution_points = 3
	# The menu opens only on open hexes: give the neighbors the home biome.
	var home_biome: String = game.region_map.regions[game.start_region]["biome"]
	for id: int in neighbors:
		game.region_map.regions[id]["biome"] = home_biome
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
	# The other neighbor is one the menu does not cover, so the tap reaches the board.
	var other := neighbors[1]
	for id: int in neighbors.slice(1):
		if not menu.get_global_rect().has_point(board.global_position + board.center_of(id)):
			other = id
			break
	_tap(phone, board.global_position + board.center_of(other))
	assert_true(menu.visible, "the menu moves to the other neighbor")
	assert_true(menu.position != first, "at %s, as before" % menu.position)
	(screen.get_node("%Info") as RichTextLabel).text = "a line\n".repeat(10)
	await Phone.lay_out()
	var field: Rect2 = board.hex_rect(other)
	field.position += board.global_position
	assert_true(
		not menu.get_global_rect().intersects(field),
		"a taller info box moves the menu: %s on %s" % [menu.get_global_rect(), field]
	)
	_tap(phone, (screen.get_node("%InfoScroll") as Control).get_global_rect().get_center())
	assert_true(not menu.visible, "a tap outside closes the menu")
	assert_eq(board.selected, other, "and leaves the tapped hex lifted")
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


# Old tree: goes with its code
func test_tapping_a_hex_names_the_traits_its_biome_lets_evolve() -> void:
	var game := GameState.new_game(42, true, false)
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
