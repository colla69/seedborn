extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const HexBoard := preload("res://src/game/hex_board.gd")
const MapPlane := preload("res://src/game/map_plane.gd")
const RegionMap := preload("res://src/world/region_map.gd")

## The game's map, whose rolled-up cover has thousands of hexes.
const FULL_MAP := true

## More frames than any cover needs to draw all its strips.
const MAX_FRAMES := 600


## Where the map starts to roll up, the board covers the whole map in one frame. Drawing
## all its land in that frame stood the zoom still for 100 ms and more (#559): the first
## frame draws the strips nearest the middle, and the others follow.
func test_the_land_of_the_rolled_up_map_draws_in_strips_each_hex_once() -> void:
	var board: HexBoard = await _board()
	var builds := board._strip_builds
	board.zoom_to(board.min_radius() * HexBoard.BEND_START * 0.98, board.size / 2.0)
	assert_true(board.bend() > 0.0, "rolls up")
	await _frame()
	var first := _shown_hexes(board).size()
	assert_true(first > 0, "the first frame draws land")
	assert_true(first < board._drawn.size(), "only a part: %d of %d" % [first, board._drawn.size()])
	await _all_drawn(board)
	var times := {}
	for hex: Dictionary in _shown_hexes(board):
		times[hex] = times.get(hex, 0) + 1
	assert_eq(times.size(), board._drawn.size(), "every hex of the cover")
	assert_eq(times.values().max(), 1, "each hex in one strip")
	var strips := board._land_shown.size()
	assert_eq(board._land_borders.get_child_count(), strips, "one border node for each strip")
	assert_eq(board._land_props.get_child_count(), strips, "one props node for each strip")
	assert_eq(board._strip_builds - builds, strips * 2, "each strip's borders and props built once")
	board.free()


## Until a strip of the new cover is drawn, the land drawn before stays where it was. The
## zoom is off the middle, so the view's middle moves and the old strips must move against
## it to stay at their place on the plane.
func test_every_hex_on_the_board_keeps_its_land_while_the_strips_draw() -> void:
	var board: HexBoard = await _board()
	var frames := 0
	while board.land_waiting() > 0 or board.bend() <= 0.0:
		if board.bend() < 0.3:
			board.zoom_by(1.0 / 1.015, board.size * Vector2(0.2, 0.3))
		await _frame()
		_assert_land_on_board(board, "frame %d" % frames)
		frames += 1
		if frames > MAX_FRAMES:
			break
	assert_eq(board.land_waiting(), 0, "all drawn")
	board.free()


## A zoom back in while strips of the rolled-up map wait drops them: only the new cover's
## strips draw, and no strip of an older cover stays once they did.
func test_a_zoom_back_in_drops_the_waiting_strips() -> void:
	var board: HexBoard = await _board()
	var close := board.zoom_radius
	board.zoom_to(board.min_radius() * HexBoard.BEND_START * 0.98, board.size / 2.0)
	await _frame()
	assert_true(board.land_waiting() > 0, "strips wait")
	board.zoom_to(close, board.size / 2.0)
	assert_eq(board.bend(), 0.0, "flat again")
	var cover := {}
	for hex: Dictionary in board._drawn:
		cover[hex] = true
	for strip: Dictionary in board._land_waiting:
		for hex: Dictionary in strip["hexes"]:
			assert_true(cover.has(hex), "a waiting hex of the new cover")
	await _all_drawn(board)
	assert_eq(board._land_old.size(), 0, "no strip of an older cover")
	assert_eq(board._land_borders.get_child_count(), board._land_shown.size(), "only the new")
	assert_eq(board._land_props.get_child_count(), board._land_shown.size(), "only the new")
	assert_eq(_shown_hexes(board).size(), board._drawn.size(), "the whole new cover")
	board.free()


## Zoomed all the way out, the land hides. Zoomed back in to the same cover, it shows the
## strips it built before: building them all again would stand the zoom still in one frame.
func test_the_land_shows_again_without_being_built_again() -> void:
	var board: HexBoard = await _board()
	board.zoom_to(board.min_radius() * HexBoard.BEND_START * 0.98, board.size / 2.0)
	await _all_drawn(board)
	var builds := board._strip_builds
	var cover := board._drawn
	board.zoom_to(board.min_radius(), board.size / 2.0)
	await _frame()
	assert_true(not board._detail.visible, "the land hides far out")
	board.zoom_to(board.min_radius() * HexBoard.BEND_START * 0.98, board.size / 2.0)
	await _frame()
	await _frame()
	assert_true(board._detail.visible, "and shows again")
	assert_true(board._drawn == cover, "the same cover")
	assert_eq(board._strip_builds, builds, "no strip built again")
	board.free()


func _shown_hexes(board: HexBoard) -> Array[Dictionary]:
	var hexes: Array[Dictionary] = []
	for strip: Dictionary in board._land_shown:
		hexes.append_array(strip["hexes"])
	return hexes


## Each hex of visible_hexes() has land drawn at its place.
func _assert_land_on_board(board: HexBoard, when: String) -> void:
	var land := {}
	for hex: Dictionary in board.land_hexes():
		var centers: Array = land.get_or_add(hex["id"], [])
		centers.append(hex["center"])
	var missing := 0
	for hex: Dictionary in board.visible_hexes():
		var found := false
		for center: Vector2 in land.get(hex["id"], []):
			found = found or center.distance_to(hex["center"]) < 0.01
		if not found:
			missing += 1
	assert_eq(missing, 0, "hexes without land at %s" % when)
	var misplaced := 0
	for hex: Dictionary in board.land_hexes():
		if MapPlane.hex_at(board._to_plane(hex["center"])) != hex["id"]:
			misplaced += 1
	assert_eq(misplaced, 0, "land off its hex at %s" % when)


## Waits until no strip waits, and one frame more, in which the last strips draw.
func _all_drawn(board: HexBoard) -> void:
	for frame: int in MAX_FRAMES:
		if board.land_waiting() == 0:
			break
		await _frame()
	await _frame()


func _board() -> HexBoard:
	var game: RefCounted = GameState.new_game(42, false)
	var board: HexBoard = HexBoard.new()
	board.setup(game.region_map, 42, game.planet)
	board.size = Vector2(720, 1280)
	(Engine.get_main_loop() as SceneTree).root.add_child(board)
	board.set_process(false)
	board.focus(RegionMap.columns * floori(RegionMap.rows / 2.0) + 2)
	board.zoom_to(HexBoard.ZOOM_MAX_RADIUS, board.size / 2.0)
	await _frame()
	await _all_drawn(board)
	return board


func _frame() -> void:
	await (Engine.get_main_loop() as SceneTree).process_frame
