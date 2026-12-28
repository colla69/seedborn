## The signals the creature's full view turns and moves the creature by: a drag, the move
## and the twist of two fingers, and a drag that stops where it lifts.
extends "res://tests/test_case.gd"

const MapGestures := preload("res://src/game/map_gestures.gd")

const FRAME := 1.0 / 60.0


## Two fingers tell how far their middle moved and how far they twisted, clockwise on the
## screen, and they still pan the map as before.
func test_two_fingers_that_twist_and_move_say_so() -> void:
	var gestures := MapGestures.new()
	var moves: Array[Vector2] = []
	var pans: Array[Vector2] = []
	var twists: Array[float] = []
	gestures.pinch_moved.connect(func(shift: Vector2) -> void: moves.append(shift))
	gestures.panned.connect(func(shift: Vector2) -> void: pans.append(shift))
	gestures.twisted.connect(func(angle: float) -> void: twists.append(angle))
	_touch(gestures, 0, Vector2(100, 100), true)
	_touch(gestures, 1, Vector2(200, 100), true)
	_drag(gestures, 1, Vector2(150, 150), Vector2(-50, 50))
	_touch(gestures, 1, Vector2(150, 150), false)
	_touch(gestures, 0, Vector2(100, 100), false)
	assert_eq(moves, [Vector2(-25, 25)] as Array[Vector2])
	assert_eq(pans, [Vector2(-25, 25)] as Array[Vector2])
	assert_eq(twists.size(), 1)
	assert_true(is_equal_approx(twists[0], PI / 4), "a twist of 45°: %f" % twists[0])


## Fingers that only move together wobble a little, since one moves before the other:
## that is no twist.
func test_a_twist_below_the_threshold_does_not_twist() -> void:
	var gestures := MapGestures.new()
	var twists: Array[float] = []
	gestures.twisted.connect(func(angle: float) -> void: twists.append(angle))
	_touch(gestures, 0, Vector2(100, 100), true)
	_touch(gestures, 1, Vector2(200, 100), true)
	_drag(gestures, 1, Vector2(200, 108), Vector2(0, 8))
	_drag(gestures, 0, Vector2(100, 108), Vector2(0, 8))
	assert_eq(twists, [] as Array[float])


func test_with_rolls_off_a_drag_stops_where_it_lifts_and_the_next_tap_taps() -> void:
	var gestures := MapGestures.new()
	gestures.rolls = false
	var pans: Array[Vector2] = []
	var taps: Array[Vector2] = []
	gestures.panned.connect(func(shift: Vector2) -> void: pans.append(shift))
	gestures.tapped.connect(func(at: Vector2) -> void: taps.append(at))
	_touch(gestures, 0, Vector2(100, 100), true)
	for step: int in range(1, 6):
		_drag(gestures, 0, Vector2(100 + 40 * step, 100), Vector2(40, 0))
		gestures.advance(FRAME)
	_touch(gestures, 0, Vector2(300, 100), false)
	var panned := pans.size()
	gestures.advance(FRAME)
	assert_eq(pans.size(), panned, "no roll")
	_touch(gestures, 0, Vector2(300, 100), true)
	_touch(gestures, 0, Vector2(300, 100), false)
	assert_eq(taps, [Vector2(300, 100)] as Array[Vector2])


## Only one finger or the mouse drags, and a pinch does not.
func test_a_drag_says_so_and_a_pinch_does_not() -> void:
	var gestures := MapGestures.new()
	var drags: Array[Vector2] = []
	gestures.dragged.connect(func(shift: Vector2) -> void: drags.append(shift))
	_touch(gestures, 0, Vector2(100, 100), true)
	_drag(gestures, 0, Vector2(130, 100), Vector2(30, 0))
	_touch(gestures, 1, Vector2(200, 100), true)
	_drag(gestures, 1, Vector2(250, 100), Vector2(50, 0))
	_touch(gestures, 1, Vector2(250, 100), false)
	_touch(gestures, 0, Vector2(130, 100), false)
	assert_eq(drags, [Vector2(30, 0)] as Array[Vector2])


## A finger moves a few pixels while it taps. That is a tap and no drag, and a drag past the
## threshold carries the whole way from the press.
func test_a_finger_that_shakes_while_it_taps_does_not_drag() -> void:
	var gestures := MapGestures.new()
	var drags: Array[Vector2] = []
	var taps: Array[Vector2] = []
	gestures.dragged.connect(func(shift: Vector2) -> void: drags.append(shift))
	gestures.tapped.connect(func(at: Vector2) -> void: taps.append(at))
	_touch(gestures, 0, Vector2(100, 100), true)
	_drag(gestures, 0, Vector2(103, 101), Vector2(3, 1))
	_touch(gestures, 0, Vector2(103, 101), false)
	assert_eq(drags, [] as Array[Vector2])
	assert_eq(taps.size(), 1)
	_touch(gestures, 0, Vector2(100, 100), true)
	_drag(gestures, 0, Vector2(108, 100), Vector2(8, 0))
	_drag(gestures, 0, Vector2(120, 100), Vector2(12, 0))
	_drag(gestures, 0, Vector2(130, 100), Vector2(10, 0))
	assert_eq(drags, [Vector2(20, 0), Vector2(10, 0)] as Array[Vector2])


func _touch(gestures: RefCounted, finger: int, at: Vector2, down: bool) -> void:
	var touch := InputEventScreenTouch.new()
	touch.index = finger
	touch.position = at
	touch.pressed = down
	gestures.handle(touch)


func _drag(gestures: RefCounted, finger: int, at: Vector2, relative: Vector2) -> void:
	var drag := InputEventScreenDrag.new()
	drag.index = finger
	drag.position = at
	drag.relative = relative
	gestures.handle(drag)
