## A finger whose release never reaches the board must not block its taps or turn its
## drags into zooms (#579). The events go through a viewport, as on a phone.
extends "res://tests/test_case.gd"

const HexBoard := preload("res://src/game/hex_board.gd")
const RegionMap := preload("res://src/world/region_map.gd")
const LOST := 7
const FINGER := 8


## Godot sends the board the drags of a finger whose control was freed, never its release.
func test_a_finger_on_a_freed_control_above_the_board_does_not_stay_down() -> void:
	var viewport := _viewport()
	var board: Control = viewport.get_child(0).get_child(0)
	var cover := Button.new()
	cover.position = Vector2(100, 100)
	cover.size = Vector2(300, 300)
	viewport.get_child(0).add_child(cover)
	await _frame()
	_touch(viewport, LOST, Vector2(200, 200), true)
	await _frame()
	cover.free()
	await _frame()
	_drag(viewport, LOST, Vector2(240, 200), Vector2(40, 0))
	await _frame()
	_touch(viewport, LOST, Vector2(240, 200), false)
	await _frame()
	await _check_taps_and_pans(viewport, board)
	viewport.free()


func test_a_finger_down_while_the_board_leaves_the_tree_does_not_stay_down() -> void:
	var viewport := _viewport()
	var holder: Control = viewport.get_child(0)
	var board: Control = holder.get_child(0)
	await _frame()
	_touch(viewport, LOST, Vector2(200, 200), true)
	await _frame()
	holder.remove_child(board)
	holder.add_child(board)
	await _frame()
	_drag(viewport, LOST, Vector2(240, 200), Vector2(40, 0))
	await _frame()
	await _check_taps_and_pans(viewport, board)
	viewport.free()


## The board passes the release on from _input() and again from _gui_input(); it taps
## once, on the hex under the finger, though the board does not sit at the viewport's corner.
func test_one_tap_on_the_board_taps_once_on_the_hex_under_the_finger() -> void:
	var viewport := _viewport()
	var board: Control = viewport.get_child(0).get_child(0)
	await _frame()
	var tapped := _watch(board)
	var at: Vector2 = board.center_of(board.region_at(board.size / 2.0))
	_touch(viewport, FINGER, board.position + at, true)
	_touch(viewport, FINGER, board.position + at, false)
	await _frame()
	assert_eq(tapped, [board.region_at(at)])
	viewport.free()


## The release of a finger that went down on the board reaches it even when the GUI does
## not pass the release to the board.
func test_a_release_the_gui_keeps_from_the_board_still_lifts_the_finger() -> void:
	var viewport := _viewport()
	var board: Control = viewport.get_child(0).get_child(0)
	await _frame()
	_touch(viewport, LOST, board.position + Vector2(200, 200), true)
	await _frame()
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_touch(viewport, LOST, board.position + Vector2(200, 200), false)
	await _frame()
	board.mouse_filter = Control.MOUSE_FILTER_STOP
	await _check_taps_and_pans(viewport, board)
	viewport.free()


## A tap on the board taps once, and a one-finger drag pans it without a zoom.
func _check_taps_and_pans(viewport: SubViewport, board: Control) -> void:
	var tapped := _watch(board)
	var at: Vector2 = board.center_of(board.region_at(board.size / 2.0))
	var id: int = board.region_at(at)
	_touch(viewport, FINGER, board.position + at, true)
	_touch(viewport, FINGER, board.position + at, false)
	await _frame()
	assert_eq(tapped, [id], "one tap on the hex")
	var radius: float = board.zoom_radius
	var from: Vector2 = board.size / 2.0
	var before: int = board.region_at(from)
	_touch(viewport, FINGER, board.position + from, true)
	for step: int in 6:
		var to: Vector2 = board.position + from + Vector2(0, 50 * (step + 1))
		_drag(viewport, FINGER, to, Vector2(0, 50))
		await _frame()
	_touch(viewport, FINGER, board.position + from + Vector2(0, 300), false)
	await _frame()
	assert_eq(board.zoom_radius, radius, "no zoom")
	assert_true(board.region_at(from) != before, "the map panned")


func _viewport() -> SubViewport:
	var map := RegionMap.new()
	for id: int in RegionMap.columns * RegionMap.rows:
		map.regions.append({"id": id, "biome": "ocean"})
	var viewport := SubViewport.new()
	viewport.size = Vector2i(720, 1280)
	var holder := Control.new()
	holder.size = Vector2(720, 1280)
	var board: Control = HexBoard.new()
	board.setup(map, 42)
	board.position = Vector2(0, 150)
	board.size = Vector2(720, 1100)
	board.focus(3)
	holder.add_child(board)
	viewport.add_child(holder)
	(Engine.get_main_loop() as SceneTree).root.add_child(viewport)
	return viewport


func _watch(board: Control) -> Array[int]:
	var tapped: Array[int] = []
	board.region_tapped.connect(func(id: int) -> void: tapped.append(id))
	return tapped


func _frame() -> void:
	await (Engine.get_main_loop() as SceneTree).process_frame


func _touch(viewport: SubViewport, finger: int, at: Vector2, down: bool) -> void:
	var touch := InputEventScreenTouch.new()
	touch.index = finger
	touch.position = at
	touch.pressed = down
	viewport.push_input(touch, true)


func _drag(viewport: SubViewport, finger: int, at: Vector2, relative: Vector2) -> void:
	var drag := InputEventScreenDrag.new()
	drag.index = finger
	drag.position = at
	drag.relative = relative
	viewport.push_input(drag, true)
