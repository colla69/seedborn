extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const HexBoard := preload("res://src/game/hex_board.gd")
const MapPlane := preload("res://src/game/map_plane.gd")
const RegionMap := preload("res://src/world/region_map.gd")

const FRAMES := 6


## A pinch and a drag redraw the board on every frame. Each hex's borders and props are
## built the first time it shows and only drawn after that: rebuilding them on each frame
## made the zoom slow (#464).
func test_a_zoom_and_a_pan_build_each_hexs_art_once() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var board: HexBoard = await _board()
	var shown := {}
	for frame: int in FRAMES:
		board.zoom_by(1.03 if frame % 2 == 0 else 0.98, board.size / 2.0)
		await tree.process_frame
		_note_shown(board, shown)
	for frame: int in FRAMES:
		board.pan(Vector2(board.zoom_radius * 0.7, board.zoom_radius * 0.4))
		await tree.process_frame
		_note_shown(board, shown)
	await _land_drawn(board)
	assert_true(board.detail_alpha() > 0.0, "the detail shows")
	assert_true(shown.size() > 20, "%d hexes shown" % shown.size())
	for id: int in shown:
		assert_eq(board.art_builds.get(id, 0), 1, "hex %d built once" % id)
	board.free()


## An event that changes a hex's biome changes its props and its borders, and the borders
## of the hexes around it: their art is built again, and no other hex's.
func test_a_hex_whose_biome_changes_gets_its_art_built_again() -> void:
	var board: HexBoard = await _board()
	var id: int = board.region_at(board.size / 2.0)
	var neighbour := MapPlane.neighbour_across(id, 1)
	var builds: Dictionary = board.art_builds.duplicate()
	assert_eq(builds.get(id, 0), 1, "the middle hex was built")
	board._biomes[id] = "lava_field" if board._biomes[id] != "lava_field" else "ice_sheet"
	# A change of the biomes comes through setup(), which drops the land's tiles; a pan keeps
	# them. This drops only the tiles, since setup() would also forget the art.
	board._drop_land()
	board._redraw()
	await _land_drawn(board)
	assert_eq(board.art_builds[id], 2, "the changed hex")
	assert_eq(board.art_builds[neighbour], 2, "its neighbour, whose border changed")
	for other: int in builds:
		if _apart(id, other):
			assert_eq(board.art_builds[other], 1, "hex %d is not next to the change" % other)
	board.free()


func _board() -> HexBoard:
	var game: RefCounted = GameState.new_game(42, false)
	var board: HexBoard = HexBoard.new()
	board.setup(game.region_map, 42, game.planet)
	board.size = Vector2(672, 900)
	(Engine.get_main_loop() as SceneTree).root.add_child(board)
	board.focus(RegionMap.columns * floori(RegionMap.rows / 2.0) + 2)
	board.zoom_to(HexBoard.DETAIL_RADIUS * 1.3, board.size / 2.0)
	await _land_drawn(board)
	return board


## Until every tile of the land is drawn: the art of a tile is built when it draws.
func _land_drawn(board: HexBoard) -> void:
	await (Engine.get_main_loop() as SceneTree).process_frame
	while board.land_waiting() > 0:
		await (Engine.get_main_loop() as SceneTree).process_frame


func _note_shown(board: HexBoard, shown: Dictionary) -> void:
	for hex: Dictionary in board.visible_hexes():
		shown[hex["id"]] = true


## Whether other is neither id nor one of its neighbours.
func _apart(id: int, other: int) -> bool:
	if other == id:
		return false
	for side: int in MapPlane.SIDE_NEIGHBOURS.size():
		if MapPlane.neighbour_across(id, side) == other:
			return false
	return true
