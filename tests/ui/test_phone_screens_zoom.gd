## The map screen on a phone close up and zoomed out to the ball, on the game's own map.
## Beside test_phone_screens.gd, which has reached the file length lint allows.
extends "res://tests/test_case.gd"

## The game's map, so the board can zoom out far enough to drop the detail.
const FULL_MAP := true

const Phone := preload("res://tests/ui/phone.gd")
const GameState := preload("res://src/game/game_state.gd")
const MapScreenScene := preload("res://src/game/map_screen.tscn")


## The map opens close up on the home region, with fewer than 100 hexes drawn on a board that
## fills the whole screen, and fits the phone close up and at the farthest zoom, where the
## map has rolled up into a ball.
func test_the_map_screen_fits_a_phone_close_up_and_as_the_ball() -> void:
	var game := GameState.new_game(5, true)
	var phone := Phone.open(MapScreenScene, func(screen: Control) -> void: screen.start_with(game))
	await Phone.lay_out()
	var board: Control = Phone.screen_of(phone).get_node("%Board")
	assert_true(board.detailed(), "the map opens close up")
	var home: Vector2 = board.center_of(game.start_region)
	assert_true(Rect2(Vector2.ZERO, board.size).has_point(home), "on the home region")
	var drawn: int = board.visible_hexes().size()
	assert_true(drawn < 100, "%d hexes drawn on a %s board" % [drawn, board.size])
	assert_eq(Phone.problems(phone), [] as Array[String])
	board.zoom_to(0.0, board.size / 2.0)
	await Phone.lay_out()
	assert_eq(board.zoom_radius, board.min_radius(), "at the farthest zoom")
	assert_eq(board.bend(), 1.0, "rolled up into the ball")
	assert_eq(Phone.problems(phone), [] as Array[String])
	phone.free()
