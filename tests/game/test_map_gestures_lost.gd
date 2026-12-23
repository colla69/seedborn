## A release that never arrives must not leave a finger down for good (#579).
extends "res://tests/test_case.gd"

const MapGestures := preload("res://src/game/map_gestures.gd")


func test_a_drag_of_an_unknown_finger_does_nothing() -> void:
	var gestures := MapGestures.new()
	var seen := _watch(gestures)
	_drag(gestures, 5, Vector2(100, 100), Vector2(10, 0))
	assert_eq(seen["pans"], [])
	assert_true(not gestures.holds_finger(5))
	_tap(gestures, 0, Vector2(50, 50))
	assert_eq(seen["taps"], [Vector2(50, 50)])


func test_the_release_of_an_unknown_finger_does_nothing() -> void:
	var gestures := MapGestures.new()
	var seen := _watch(gestures)
	_touch(gestures, 5, Vector2(100, 100), false)
	assert_eq(seen["taps"], [])
	_touch(gestures, 0, Vector2(50, 50), true)
	_touch(gestures, 5, Vector2(100, 100), false)
	_touch(gestures, 0, Vector2(50, 50), false)
	assert_eq(seen["taps"], [Vector2(50, 50)])


func test_reset_forgets_the_fingers_and_stops_the_roll() -> void:
	var gestures := MapGestures.new()
	var seen := _watch(gestures)
	_touch(gestures, 0, Vector2(100, 100), true)
	_touch(gestures, 1, Vector2(200, 100), true)
	gestures.reset()
	assert_true(not gestures.holds_finger(0))
	_touch(gestures, 0, Vector2(100, 100), false)
	_touch(gestures, 1, Vector2(200, 100), false)
	assert_eq(seen["taps"], [])
	_touch(gestures, 2, Vector2(100, 100), true)
	for step: int in 5:
		_drag(gestures, 2, Vector2(100 + 20 * (step + 1), 100), Vector2(20, 0))
		gestures.advance(1.0 / 60.0)
	_touch(gestures, 2, Vector2(200, 100), false)
	gestures.reset()
	seen["pans"].clear()
	gestures.advance(1.0 / 60.0)
	assert_eq(seen["pans"], [], "the roll stops")
	assert_eq(seen["zooms"], [])
	_tap(gestures, 3, Vector2(50, 50))
	assert_eq(seen["taps"], [Vector2(50, 50)])


func test_reset_stops_the_wheel_glide_and_the_mouse_drag() -> void:
	var gestures := MapGestures.new()
	var seen := _watch(gestures)
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	wheel.pressed = true
	wheel.factor = 3.0
	gestures.handle(wheel)
	_click(gestures, Vector2(100, 100), true)
	gestures.reset()
	gestures.advance(1.0 / 60.0)
	assert_eq(seen["zooms"], [])
	_move_mouse(gestures, Vector2(140, 100), Vector2(40, 0), MOUSE_BUTTON_MASK_LEFT)
	assert_eq(seen["pans"], [], "the button is up for the gestures")


func test_a_finger_silent_past_the_limit_does_not_turn_a_drag_into_a_pinch() -> void:
	var gestures := MapGestures.new()
	var seen := _watch(gestures)
	_touch(gestures, 0, Vector2(100, 100), true)
	gestures.advance(MapGestures.STALE_FINGER_SECONDS + 0.1)
	_touch(gestures, 1, Vector2(300, 300), true)
	_drag(gestures, 1, Vector2(340, 300), Vector2(40, 0))
	assert_eq(seen["zooms"], [])
	assert_eq(seen["pans"], [Vector2(40, 0)])
	_touch(gestures, 1, Vector2(340, 300), false)
	_tap(gestures, 2, Vector2(50, 50))
	assert_eq(seen["taps"], [Vector2(50, 50)])


func test_a_finger_silent_under_the_limit_still_pinches() -> void:
	var gestures := MapGestures.new()
	var seen := _watch(gestures)
	_touch(gestures, 0, Vector2(100, 100), true)
	gestures.advance(MapGestures.STALE_FINGER_SECONDS - 0.5)
	_touch(gestures, 1, Vector2(300, 100), true)
	_drag(gestures, 1, Vector2(500, 100), Vector2(200, 0))
	assert_eq(seen["zooms"].size(), 1)
	assert_true(absf(float(seen["zooms"][0]) - 2.0) < 0.001, "zooms %s" % [seen["zooms"]])


func test_a_mouse_motion_without_the_button_ends_the_drag() -> void:
	var gestures := MapGestures.new()
	var seen := _watch(gestures)
	_click(gestures, Vector2(100, 100), true)
	for step: int in 5:
		_move_mouse(
			gestures, Vector2(100 + 20 * (step + 1), 100), Vector2(20, 0), MOUSE_BUTTON_MASK_LEFT
		)
		gestures.advance(1.0 / 60.0)
	seen["pans"].clear()
	_move_mouse(gestures, Vector2(220, 100), Vector2(20, 0), 0)
	_move_mouse(gestures, Vector2(240, 100), Vector2(20, 0), MOUSE_BUTTON_MASK_LEFT)
	gestures.advance(1.0 / 60.0)
	assert_eq(seen["pans"], [], "no pan and no roll")
	_click(gestures, Vector2(240, 100), false)
	assert_eq(seen["taps"], [])


func _watch(gestures: RefCounted) -> Dictionary:
	# `seen` must not hold the gestures: the cycle would leak them at exit.
	var seen := {"taps": [], "pans": [], "zooms": []}
	gestures.tapped.connect(func(at: Vector2) -> void: seen["taps"].append(at))
	gestures.panned.connect(func(shift: Vector2) -> void: seen["pans"].append(shift))
	gestures.zoomed.connect(func(factor: float, _at: Vector2) -> void: seen["zooms"].append(factor))
	return seen


func _tap(gestures: RefCounted, finger: int, at: Vector2) -> void:
	_touch(gestures, finger, at, true)
	_touch(gestures, finger, at, false)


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


func _click(gestures: RefCounted, at: Vector2, down: bool) -> void:
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = down
	click.position = at
	gestures.handle(click)


func _move_mouse(gestures: RefCounted, at: Vector2, relative: Vector2, mask: int) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = at
	motion.relative = relative
	motion.button_mask = mask
	gestures.handle(motion)
