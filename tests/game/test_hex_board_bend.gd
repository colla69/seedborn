extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const HexBoard := preload("res://src/game/hex_board.gd")
const MapPlane := preload("res://src/game/map_plane.gd")

## The game's map on a phone's board: far out it fits the board's height.
const FULL_MAP := true
const BOARD := Vector2(720, 1280)


func test_close_in_the_map_does_not_bend() -> void:
	var board := _board()
	board.zoom_to(board.min_radius() * HexBoard.BEND_START, BOARD / 2.0)
	assert_eq(board.bend(), 0.0)
	var id := board.region_at(BOARD / 2.0)
	assert_eq(board.center_of(id), board._flat_center(id), "the hex is where it lies")
	assert_eq(board._dots.material, null, "no bend shader on the layers")
	board.free()


func test_a_tap_on_a_bent_hex_finds_it() -> void:
	for amount: float in [0.5, 1.0]:
		var board := _board()
		# smoothstep is 0.5 half way.
		var radius := (
			board.min_radius() * lerpf(HexBoard.BEND_START, 1.0, 0.5 if amount < 1.0 else 1.0)
		)
		board.zoom_to(radius, BOARD / 2.0)
		assert_true(is_equal_approx(board.bend(), amount), "bend %s: %s" % [amount, board.bend()])
		var middle := board.view_center()
		var found := 0
		for step: Vector2 in [
			Vector2(0, 0), Vector2(-3, -1), Vector2(3, 1), Vector2(5, 0), Vector2(-2, 2)
		]:
			var id := MapPlane.hex_at(middle + Vector2(step.x * MapPlane.SQRT3, step.y * 1.5))
			if id < 0:
				continue
			var at := board.center_of(id)
			assert_eq(board.region_at(at), id, "bend %s: hex %d at %s" % [amount, id, at])
			found += 1
		assert_true(found >= 4, "bend %s: tapped %d hexes" % [amount, found])
		board.free()


func test_a_tap_beside_the_ball_finds_nothing() -> void:
	var board := _board()
	board.zoom_to(board.min_radius(), BOARD / 2.0)
	assert_eq(board.bend(), 1.0)
	var rim: float = board._bend.scale.x
	# The ball is wider than the board, so beside it is below it.
	var beside := BOARD / 2.0 + Vector2(0, rim + 3.0)
	assert_true(Rect2(Vector2.ZERO, BOARD).has_point(beside), "on the board")
	assert_eq(board.region_at(beside), -1)
	board.free()


func test_rolled_up_a_pan_stops_at_the_pole() -> void:
	var board := _board()
	board.zoom_to(board.min_radius(), BOARD / 2.0)
	board.pan(Vector2(0, 5000))
	assert_true(not board.is_flipped(), "still on the upright map")
	assert_true(board.view_center().y > MapPlane.POLE_Y, "at the north pole")
	assert_eq(board.bend(), 1.0)
	board.free()


func test_rolled_up_a_focus_on_the_top_row_stops_at_the_pole() -> void:
	var board := _board()
	board.zoom_to(board.min_radius(), BOARD / 2.0)
	board.clear_area = Rect2(0, 600, BOARD.x, BOARD.y - 600)
	board.focus(0)
	assert_true(not board.is_flipped(), "still on the upright map")
	assert_eq(board.bend(), 1.0)
	board.free()


## Past a pole the map rolls up into the same ball, upside down, and keeps the hex in the
## middle.
func test_upside_down_the_map_rolls_up_around_the_same_hex() -> void:
	var board := _flipped_board()
	var middle_hex := MapPlane.hex_at(MapPlane.map_spot(board.view_center()))
	assert_eq(board.region_at(BOARD / 2.0), middle_hex, "flat")
	board.zoom_to(board.min_radius(), BOARD / 2.0)
	assert_eq(board.bend(), 1.0)
	assert_true(board.is_flipped(), "still upside down")
	assert_eq(board.region_at(BOARD / 2.0), middle_hex, "the same hex in the middle of the ball")
	board.free()


## On the ball upside down, the hexes lie around the middle as on the flat sheet: not
## mirrored, not moved, and a tap finds each.
func test_a_tap_on_the_upside_down_ball_finds_the_hex() -> void:
	var board := _flipped_board()
	board.zoom_to(board.min_radius(), BOARD / 2.0)
	var middle := board.view_center()
	var found := 0
	for step: Vector2 in [Vector2(-3, -1), Vector2(3, 1), Vector2(5, 0), Vector2(-2, 2)]:
		var id := MapPlane.hex_at(
			MapPlane.map_spot(middle + Vector2(step.x * MapPlane.SQRT3, step.y * 1.5))
		)
		if id < 0:
			continue
		var at := board.center_of(id)
		var shift := at - BOARD / 2.0
		assert_true(signf(shift.x) == signf(step.x), "hex %d on the side it lay: %s" % [id, shift])
		if step.y != 0.0:
			assert_true(signf(shift.y) == signf(step.y), "hex %d as high as it lay" % id)
		assert_eq(board.region_at(at), id, "hex %d at %s" % [id, at])
		found += 1
	assert_eq(found, 4)
	board.free()


## Near the top of the sheet past the north pole, which is the south pole, the ball turns
## its top pole toward the player, as the upright ball does near the north pole.
func test_upside_down_near_the_top_pole_the_ball_tips_that_pole_forward() -> void:
	var board := _flipped_board(0.15)
	board.zoom_to(board.min_radius(), BOARD / 2.0)
	var theta: float = board._bend.theta
	assert_true(absf(theta - 0.15 * PI) < 0.05, "colatitude from the top pole: %f" % theta)
	board.free()


func test_rolled_up_upside_down_a_pan_stops_at_the_pole() -> void:
	var board := _flipped_board()
	board.zoom_to(board.min_radius(), BOARD / 2.0)
	var sheet := MapPlane.sheet_of(board.view_center().y)
	board.pan(Vector2(0, 5000))
	assert_eq(MapPlane.sheet_of(board.view_center().y), sheet, "held at the top pole")
	board.pan(Vector2(0, -10000))
	assert_eq(MapPlane.sheet_of(board.view_center().y), sheet, "held at the bottom pole")
	assert_eq(board.bend(), 1.0)
	board.free()


## The zoom ends at the ball: pinching out there changes nothing, and pinching in zooms in
## at once.
func test_at_the_ball_a_pinch_out_stops_and_a_pinch_in_zooms_in() -> void:
	var board := _board()
	board.zoom_to(board.min_radius(), BOARD / 2.0)
	var middle := board.view_center()
	board.zoom_by(0.5, Vector2(100, 200))
	assert_eq(board.zoom_radius, board.min_radius(), "the zoom stays")
	assert_eq(board.view_center(), middle, "the middle stays")
	board.zoom_by(1.1, Vector2(100, 200))
	assert_true(is_equal_approx(board.zoom_radius, board.min_radius() * 1.1), "zoomed in")
	board.free()


func test_the_map_spot_of_a_flipped_view_is_the_hex_shown_there() -> void:
	var board := _board()
	board.focus(3)
	board.pan(Vector2(0, 3.0 * board.zoom_radius))
	assert_true(board.is_flipped(), "flipped past the pole")
	var spot := MapPlane.map_spot(board.view_center())
	assert_eq(MapPlane.hex_at(spot), board.region_at(board.size / 2.0))
	board.free()


func test_rolled_up_a_pinch_holds_the_middle() -> void:
	var board := _board()
	board.zoom_to(board.min_radius() * 1.05, BOARD / 2.0)
	var middle := board.view_center()
	board.zoom_by(0.99, Vector2(10, 10))
	assert_true(board.view_center().distance_to(middle) < 0.1, "the middle stays nearly put")
	board.free()


func test_at_the_far_zoom_the_ball_is_the_globes_size_and_place() -> void:
	var board := _board()
	board.zoom_to(board.min_radius(), BOARD / 2.0)
	var start_radius := board.min_radius() * MapPlane.map_width() / TAU
	assert_true(is_equal_approx(board._bend.scale.x, start_radius), "the globe's first size")
	assert_eq(board._bend.middle, BOARD / 2.0, "in the board's middle, as the globe")
	var id := MapPlane.hex_at(board.view_center())
	assert_true(board.center_of(id).distance_to(BOARD / 2.0) < board.zoom_radius, "middle hex")
	board.free()


func _board() -> HexBoard:
	var game: RefCounted = GameState.new_game(42, false)
	var board: HexBoard = HexBoard.new()
	board.size = BOARD
	board.setup(game.region_map, 42, game.planet)
	board.focus(game.start_region)
	return board


## A board zoomed out to where the map does not bend yet, its middle the share down the
## sheet past the north pole.
func _flipped_board(share: float = 0.5) -> HexBoard:
	var board := _board()
	board.zoom_to(board.min_radius() * 2.0, BOARD / 2.0)
	var down := MapPlane.sheet_height() * (1.0 - share)
	var past_pole := board.view_center().y - MapPlane.POLE_Y + down
	board.pan(Vector2(0, past_pole * board.zoom_radius))
	assert_true(board.is_flipped(), "past the north pole")
	assert_eq(board.bend(), 0.0, "flat")
	return board
