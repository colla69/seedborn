## The map screen on a phone at both zoom levels and as the globe, on the game's own map. Beside
## test_phone_screens.gd, which has reached the file length lint allows.
extends "res://tests/test_case.gd"

## The game's map, so the board can zoom out far enough to drop the detail.
const FULL_MAP := true

const Phone := preload("res://tests/ui/phone.gd")
const GameState := preload("res://src/game/game_state.gd")
const MapScreenScene := preload("res://src/game/map_screen.tscn")


## The map opens close up on the home region, with fewer than 60 hexes drawn, and fits the
## phone zoomed close and far out.
func test_the_map_screen_fits_a_phone_at_both_zoom_levels() -> void:
	var game := GameState.new_game(5, true)
	var phone := Phone.open(MapScreenScene, func(screen: Control) -> void: screen.start_with(game))
	await Phone.lay_out()
	var board: Control = Phone.screen_of(phone).get_node("%Board")
	assert_true(board.detailed(), "the map opens close up")
	var home: Vector2 = board.center_of(game.start_region)
	assert_true(Rect2(Vector2.ZERO, board.size).has_point(home), "on the home region")
	var drawn: int = board.visible_hexes().size()
	assert_true(drawn < 60, "%d hexes drawn on a %s board" % [drawn, board.size])
	assert_eq(Phone.problems(phone), [] as Array[String])
	board.zoom_to(0.0, board.size / 2.0)
	await Phone.lay_out()
	assert_true(not board.detailed(), "far out")
	assert_eq(Phone.problems(phone), [] as Array[String])
	phone.free()


## Zoomed out past the farthest zoom, the globe stands in the board's place and the screen
## still fits.
func test_the_map_screen_with_the_globe_fits_a_phone() -> void:
	var game := GameState.new_game(5, true)
	var phone := Phone.open(MapScreenScene, func(screen: Control) -> void: screen.start_with(game))
	await Phone.lay_out()
	var screen := Phone.screen_of(phone)
	var globe: Control = screen.get_node("MapGlobe")
	globe.show_globe()
	var tree := Engine.get_main_loop() as SceneTree
	await tree.create_timer(globe.FADE_SECONDS).timeout
	await Phone.lay_out()
	assert_true(globe.is_visible_in_tree(), "the globe shows")
	assert_eq(globe.modulate.a, 1.0, "faded in")
	var board: Control = screen.get_node("%Board")
	assert_eq(globe.get_global_rect(), board.get_global_rect(), "in the board's place")
	assert_eq(Phone.problems(phone), [] as Array[String])
	phone.free()
