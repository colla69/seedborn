extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const HexBoard := preload("res://src/game/hex_board.gd")
const MapPlane := preload("res://src/game/map_plane.gd")
const RegionMap := preload("res://src/world/region_map.gd")

## The game's map, whose rolled-up cover has thousands of hexes.
const FULL_MAP := true

## More frames than any cover needs to draw all its tiles.
const MAX_FRAMES := 600

## The speed of a fast roll, in px a frame: 4000 px/s at 60 frames a second.
const ROLL_STEP := 67.0


## Where the map starts to roll up, the board covers the whole map in one frame. Drawing
## all its land in that frame stood the zoom still for 100 ms and more (#559): the first
## frame draws the tiles on the board, and the others follow.
func test_the_land_of_the_rolled_up_map_draws_in_tiles_each_hex_once() -> void:
	var board: HexBoard = await _board()
	var builds := board._tile_builds
	var before := {}
	for node: Node in board._land_borders.get_children():
		before[node] = true
	board.zoom_to(board.min_radius() * HexBoard.BEND_START * 0.98, board.size / 2.0)
	assert_true(board.bend() > 0.0, "rolls up")
	await _frame()
	var first := board.land_hexes().size()
	assert_true(first > 0, "the first frame draws land")
	await _all_drawn(board)
	var all := board.land_hexes().size()
	assert_true(first < all, "only a part first: %d of %d" % [first, all])
	_assert_cover_has_land(board)
	var tiles := board._land_tiles.size()
	assert_eq(board._land_borders.get_child_count(), tiles, "one border node for each tile")
	assert_eq(board._land_props.get_child_count(), tiles, "one props node for each tile")
	var built := 0
	for node: Node in board._land_borders.get_children():
		built += 0 if before.has(node) else 1
	assert_eq(board._tile_builds - builds, built * 2, "each new tile built once")
	board.free()


## Until a tile of the new cover is drawn, the land drawn before stays where it was. The
## zoom is off the middle, so the view's middle moves and the kept tiles must move against
## it to stay at their place on the plane.
func test_every_hex_on_the_board_keeps_its_land_while_the_tiles_draw() -> void:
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


## A zoom back in while tiles of the rolled-up map wait drops those the new cover does not
## reach, and frees every drawn tile it does not reach.
func test_a_zoom_back_in_drops_the_waiting_tiles() -> void:
	var board: HexBoard = await _board()
	var close := board.zoom_radius
	board.zoom_to(board.min_radius() * HexBoard.BEND_START * 0.98, board.size / 2.0)
	await _frame()
	assert_true(board.land_waiting() > 0, "tiles wait")
	board.zoom_to(close, board.size / 2.0)
	assert_eq(board.bend(), 0.0, "flat again")
	var cover := {}
	for key: Vector3i in HexBoard._tile_keys_in(board._cover_area):
		cover[key] = true
	for tile: Dictionary in board._land_waiting:
		assert_true(cover.has(tile["key"]), "a waiting tile of the new cover")
	await _all_drawn(board)
	assert_eq(board._land_tiles.size(), cover.size(), "only the new cover's tiles")
	for key: Vector3i in board._land_tiles:
		assert_true(cover.has(key), "no tile of an older cover")
	assert_eq(board._land_borders.get_child_count(), cover.size(), "no old border node")
	assert_eq(board._land_props.get_child_count(), cover.size(), "no old props node")
	_assert_cover_has_land(board)
	board.free()


## Zoomed all the way out, the land hides. Zoomed back in to the same cover, it shows the
## tiles it built before: building them all again would stand the zoom still in one frame.
func test_the_land_shows_again_without_being_built_again() -> void:
	var board: HexBoard = await _board()
	board.zoom_to(board.min_radius() * HexBoard.BEND_START * 0.98, board.size / 2.0)
	await _all_drawn(board)
	var builds := board._tile_builds
	var cover := board._drawn
	board.zoom_to(board.min_radius(), board.size / 2.0)
	await _frame()
	assert_true(not board._detail.visible, "the land hides far out")
	board.zoom_to(board.min_radius() * HexBoard.BEND_START * 0.98, board.size / 2.0)
	await _frame()
	await _frame()
	assert_true(board._detail.visible, "and shows again")
	assert_true(board._drawn == cover, "the same cover")
	assert_eq(board._tile_builds, builds, "no tile built again")
	board.free()


## A pan past the margin covers the board anew. Building the land of every hex again then
## made a rolling map jerk (#602): only the tiles not drawn before are built, and each tile
## that stays keeps its nodes.
func test_a_pan_past_the_margin_builds_only_the_new_tiles() -> void:
	var board: HexBoard = await _board()
	var before := _nodes_by_tile(board)
	var builds := board._tile_builds
	var anchor := board._anchor
	board.pan(Vector2(-board.size.x * 0.4, 0.0))
	assert_true(board._anchor != anchor, "a new cover")
	await _all_drawn(board)
	var kept := 0
	var built := 0
	var after := _nodes_by_tile(board)
	for key: Vector3i in after:
		if before.has(key):
			assert_true(after[key] == before[key], "tile %s keeps its node" % key)
			kept += 1
		else:
			built += 1
	assert_true(kept > 0 and built > 0, "kept %d, built %d" % [kept, built])
	assert_eq(board._tile_builds - builds, built * 2, "only the new tiles built")
	_assert_cover_has_land(board)
	board.free()


## Once around the planet, over the seam where _view.x wraps: a tile that stays in the cover
## from one step to the next keeps its nodes, and only tiles new to the cover are built.
func test_a_pan_around_the_planet_builds_no_tile_twice_while_it_stays() -> void:
	var board: HexBoard = await _board()
	var step := 200.0
	var steps := ceili(MapPlane.map_width() * board.zoom_radius / step) + 2
	var before := _nodes_around(board)
	var wraps := 0
	for index: int in steps:
		var builds := board._tile_builds
		var view_x: float = board._view.x
		board.pan(Vector2(-step, 0.0))
		wraps += 1 if board._view.x < view_x else 0
		await _all_drawn(board)
		var after := _nodes_around(board)
		var built := 0
		for spot: Vector3i in after:
			if before.has(spot):
				assert_true(after[spot] == before[spot], "step %d: %s rebuilt" % [index, spot])
			else:
				built += 1
		assert_eq(board._tile_builds - builds, built * 2, "step %d: only new tiles" % index)
		before = after
	assert_true(wraps > 0, "crossed the seam")
	board.free()


## A fast roll draws a new cover every few frames. Over the seam and, on the flat map, over
## a pole, every hex on the board has its land right after each step.
func test_a_fast_roll_leaves_no_hex_without_land() -> void:
	var board: HexBoard = await _board()
	var steps := {"seam": Vector2(ROLL_STEP, 0.0), "pole": Vector2(0.0, ROLL_STEP)}
	for crossing: String in steps:
		var crossed := false
		var view_x: float = board._view.x
		var flipped: bool = board.is_flipped()
		for index: int in 60:
			board.pan(steps[crossing])
			if crossing == "seam":
				crossed = crossed or board._view.x > view_x
			else:
				crossed = crossed or board.is_flipped() != flipped
			view_x = board._view.x
			_assert_land_on_board(board, "%s step %d" % [crossing, index])
			await _frame()
		assert_true(crossed, "crossed the %s" % crossing)
	board.free()


## Tile → its border node, by where the tile lies on the map: its column block taken round
## the planet, so a wrap of the view keeps the same spot.
func _nodes_around(board: HexBoard) -> Dictionary:
	var blocks := floori(RegionMap.columns / float(HexBoard.TILE_COLUMNS))
	var nodes := {}
	for key: Vector3i in board._land_tiles:
		var spot := Vector3i(key.x, posmod(key.y, blocks), key.z)
		nodes[spot] = board._land_tiles[key]["nodes"][0]
	return nodes


## Tile key → its border node.
func _nodes_by_tile(board: HexBoard) -> Dictionary:
	var nodes := {}
	for key: Vector3i in board._land_tiles:
		nodes[key] = board._land_tiles[key]["nodes"][0]
	return nodes


## Each hex of the cover has land at its place, from one tile only.
func _assert_cover_has_land(board: HexBoard) -> void:
	var land := {}
	for hex: Dictionary in board.land_hexes():
		var centers: Array = land.get_or_add(hex["id"], [])
		centers.append(hex["center"])
	var missing := 0
	var twice := 0
	for hex: Dictionary in board.drawn_hexes():
		var found := 0
		for center: Vector2 in land.get(hex["id"], []):
			found += 1 if center.distance_to(hex["center"]) < 0.01 else 0
		missing += 1 if found == 0 else 0
		twice += 1 if found > 1 else 0
	assert_eq(missing, 0, "hexes of the cover without land")
	assert_eq(twice, 0, "hexes drawn twice")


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


## Waits until no tile waits, and one frame more, in which the last tiles draw.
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
