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


func test_upside_down_the_map_stays_flat_into_the_globe() -> void:
	var board := _board()
	board.zoom_to(board.min_radius() * 2.0, BOARD / 2.0)
	board.pan(Vector2(0, board.view_center().y * board.zoom_radius + 20.0))
	assert_true(board.is_flipped(), "past the north pole")
	board.zoom_to(board.min_radius(), BOARD / 2.0)
	assert_eq(board.bend(), 0.0, "flat")
	assert_true(board.is_flipped(), "still upside down")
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
