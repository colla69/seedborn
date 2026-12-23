extends "res://tests/test_case.gd"

const HexBoard := preload("res://src/game/hex_board.gd")
const RegionMap := preload("res://src/world/region_map.gd")


## The map moves with the finger from the first pixel, so a tap that slid a little still
## lands on the hex it went down on (#555).
func test_a_press_that_slides_five_px_taps_the_hex_it_went_down_on() -> void:
	var board := _board()
	var tapped: Array[int] = []
	board.region_tapped.connect(func(id: int) -> void: tapped.append(id))
	var down_at: Vector2 = board.size / 2.0
	var id: int = board.region_at(down_at)
	assert_true(id >= 0, "a hex in the middle")
	var at: Vector2 = board.center_of(id)
	_touch(board, at, true)
	_drag(board, at + Vector2(5, 0), Vector2(5, 0))
	_touch(board, at + Vector2(5, 0), false)
	assert_eq(tapped, [id])
	board.free()


func _board() -> Control:
	var map := RegionMap.new()
	for id: int in RegionMap.columns * RegionMap.rows:
		map.regions.append({"id": id, "biome": "ocean"})
	var board: Control = HexBoard.new()
	board.setup(map, 42)
	board.size = Vector2(672, 700)
	board.focus(3)
	return board


func _touch(board: Control, at: Vector2, down: bool) -> void:
	var touch := InputEventScreenTouch.new()
	touch.position = at
	touch.pressed = down
	board._gui_input(touch)


func _drag(board: Control, at: Vector2, relative: Vector2) -> void:
	var drag := InputEventScreenDrag.new()
	drag.position = at
	drag.relative = relative
	board._gui_input(drag)
