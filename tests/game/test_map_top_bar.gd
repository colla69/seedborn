## The map screen keeps turn, EP and life in one top bar, and leaves the seed and the EP
## breakdown to the debug screen, so the board gets the room.
extends "res://tests/test_case.gd"

const Phone := preload("res://tests/ui/phone.gd")
const GameState := preload("res://src/game/game_state.gd")
const MapScreenScene := preload("res://src/game/map_screen.tscn")
const ScriptedPlay := preload("res://tools/scripted_play.gd")
const DebugScene := preload("res://src/main.tscn")
const DragInput := preload("res://tests/ui/drag_input.gd")
const PlanetGenerator := preload("res://src/world/planet_generator.gd")
const GlobeMap := preload("res://src/render/globe_map.gd")
const PlanetPalettes := preload("res://src/render/planet_palettes.gd")
const RegionMap := preload("res://src/world/region_map.gd")

const SCRIPTED_TURNS := 20


## On seed 5 after SCRIPTED_TURNS turns, with the story strip and Info in their own rows,
## the board still shows at least three rows of hexes at the opening zoom.
func test_the_top_bar_leaves_the_board_room() -> void:
	var game := GameState.new_game(5, true)
	for turn: int in SCRIPTED_TURNS:
		ScriptedPlay.play_turn(game)
	var phone := Phone.open(MapScreenScene, func(screen: Control) -> void: screen.start_with(game))
	await Phone.lay_out()
	var board: Control = Phone.screen_of(phone).get_node("%Board")
	var hex_height: float = board.hex_rect(0).size.y
	assert_true(board.size.y >= hex_height * 3.0, "board %d px tall" % board.size.y)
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
	(screen.get_node("%Info") as RichTextLabel).text = "a line\n".repeat(20)
	await Phone.lay_out()
	var height: float = screen.INFO_HEIGHT
	assert_eq(area.size.y, height, "the area stops at INFO_HEIGHT")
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


## Every button of the rail is a round 76 px button, the least an icon button may be, and
## they stand top down along the right edge.
func test_every_rail_button_is_76_px_round_at_the_right_edge() -> void:
	var game := GameState.new_game(42, true)
	var phone := Phone.open(MapScreenScene, func(screen: Control) -> void: screen.start_with(game))
	await Phone.lay_out()
	var screen := Phone.screen_of(phone)
	var rail: Node = screen.get_node("%Rail")
	var above := 0.0
	for child: Node in rail.get_children():
		var button := child as Button
		assert_eq(button.size, Vector2(76, 76), child.name)
		var rect := button.get_global_rect()
		assert_true(
			is_equal_approx(rect.end.x, screen.size.x - 16.0), "%s at the edge" % child.name
		)
		assert_true(rect.position.y > above, "%s below the one before" % child.name)
		above = rect.position.y
		var style: StyleBoxFlat = button.get_theme_stylebox("normal") as StyleBoxFlat
		if style != null:
			assert_eq(style.corner_radius_top_left, 38, "%s is round" % child.name)
	phone.free()


func test_the_globe_button_shows_the_games_own_planet_without_seed_controls() -> void:
	var root := (Engine.get_main_loop() as SceneTree).root
	var game := GameState.new_game(42, true)
	var screen: Control = MapScreenScene.instantiate()
	screen.start_with(game)
	root.add_child(screen)
	screen.get_node("%GlobeButton").pressed.emit()
	var globe: Control = screen.get_node("GlobePreview")
	var shown := _shown_map(globe)
	var colors := PlanetPalettes.base_colors(game.planet)
	var expected := GlobeMap.image(game.region_map, game.populations.keys(), colors)
	assert_eq(shown, expected.get_data())
	var harsh_planet := PlanetGenerator.generate(42, false)
	var harsh_map := RegionMap.generate(42, harsh_planet)
	assert_true(shown != GlobeMap.image(harsh_map).get_data(), "the mild planet")
	for control: String in ["%SeedRow", "%NewSeedButton", "%MildToggle"]:
		assert_true(not globe.get_node(control).is_visible_in_tree(), control)
	screen.free()


func _shown_map(globe: Control) -> PackedByteArray:
	var material: ShaderMaterial = globe.get_node("%PlanetGlobe/Globe").material_override
	return (material.get_shader_parameter("biome_map") as ImageTexture).get_image().get_data()


func test_the_seed_and_the_ep_breakdown_are_only_on_the_debug_screen() -> void:
	var root := (Engine.get_main_loop() as SceneTree).root
	var game := GameState.new_game(42, true)
	game.end_turn()
	var screen: Control = MapScreenScene.instantiate()
	screen.start_with(game)
	root.add_child(screen)
	for label: Node in screen.find_children("*", "Label", true, false):
		var text: String = (label as Label).text
		assert_true(not text.contains("Seed") and not text.contains("Last 1,000 years"), text)
	screen.get_node("%DebugButton").pressed.emit()
	var debug: Control = root.get_node("Main")
	assert_eq(debug.get_node("%SeedEdit").text, "42")
	assert_true(debug.get_node("%LastPoints").visible, "the breakdown shows")
	assert_true(debug.get_node("%LastPoints").text.begins_with("Last 1,000 years: +"))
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
