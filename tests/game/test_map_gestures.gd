extends "res://tests/test_case.gd"

const MapGestures := preload("res://src/game/map_gestures.gd")


func test_a_finger_that_lifts_without_a_drag_taps() -> void:
	var gestures := MapGestures.new()
	var seen := _watch(gestures)
	_touch(gestures, 0, Vector2(100, 100), true)
	_touch(gestures, 0, Vector2(100, 100), false)
	assert_eq(seen["taps"], [Vector2(100, 100)])
	assert_eq(seen["pans"], [])


func test_a_finger_that_drags_pans_and_does_not_tap() -> void:
	var gestures := MapGestures.new()
	var seen := _watch(gestures)
	_touch(gestures, 0, Vector2(100, 100), true)
	_drag(gestures, 0, Vector2(140, 100), Vector2(40, 0))
	_touch(gestures, 0, Vector2(140, 100), false)
	assert_eq(seen["taps"], [])
	assert_eq(seen["pans"], [Vector2(40, 0)])


func test_two_fingers_moving_apart_zoom_in() -> void:
	var gestures := MapGestures.new()
	var seen := _watch(gestures)
	_touch(gestures, 0, Vector2(100, 100), true)
	_touch(gestures, 1, Vector2(200, 100), true)
	_drag(gestures, 1, Vector2(300, 100), Vector2(100, 0))
	_touch(gestures, 1, Vector2(300, 100), false)
	_touch(gestures, 0, Vector2(100, 100), false)
	assert_eq(seen["zooms"], [2.0])
	assert_eq(seen["taps"], [])


func test_a_mouse_event_made_from_a_touch_is_left_alone() -> void:
	var gestures := MapGestures.new()
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.device = InputEvent.DEVICE_ID_EMULATION
	assert_true(not gestures.handle(click), "the touch handled it already")


func _watch(gestures: RefCounted) -> Dictionary:
	# The gestures hold the lambdas and the lambdas hold `seen`, so `seen` must not hold the
	# gestures: that cycle leaks them at exit, and test.sh fails the run on the leak.
	var seen := {"taps": [], "pans": [], "zooms": []}
	gestures.tapped.connect(func(at: Vector2) -> void: seen["taps"].append(at))
	gestures.panned.connect(func(shift: Vector2) -> void: seen["pans"].append(shift))
	gestures.zoomed.connect(func(factor: float, _at: Vector2) -> void: seen["zooms"].append(factor))
	return seen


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
