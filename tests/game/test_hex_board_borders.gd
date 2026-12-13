extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const HexBoard := preload("res://src/game/hex_board.gd")
const RegionMap := preload("res://src/world/region_map.gd")


## Seed 42's map, and a map where every biome meets every other, so each kind of border
## and a biome with no entry in the tables get drawn. test.sh fails on any error logged.
func test_the_borders_draw_at_detail_zoom_without_an_error() -> void:
	var game: RefCounted = GameState.new_game(42, false)
	var mixed := RegionMap.new()
	var kinds: Array = HexBoard.BIOME_COLORS.keys() + ["ocean"]
	for id: int in RegionMap.columns * RegionMap.rows:
		var row := floori(id / float(RegionMap.columns))
		mixed.regions.append({"id": id, "biome": kinds[(id * 3 + row) % kinds.size()]})
	var tree := Engine.get_main_loop() as SceneTree
	for map: RefCounted in [game.region_map, mixed]:
		var board: Control = HexBoard.new()
		board.setup(map, 42)
		board.size = Vector2(672, 900)
		tree.root.add_child(board)
		board.focus(RegionMap.columns + 2)
		await tree.process_frame
		await tree.process_frame
		assert_true(board.detailed(), "the board is at detail zoom")
		board.free()
